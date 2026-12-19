import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import 'package:eventpass/shared/network/circuit_breaker.dart';
import 'package:eventpass/shared/network/dio_client.dart';
import 'package:eventpass/shared/network/retry_interceptor.dart';

class _DynamicAdapter implements HttpClientAdapter {
  _DynamicAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(
  int statusCode,
  Map<String, dynamic> body, {
  Map<String, List<String>>? headers,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      ...?headers,
    },
  );
}

void main() {
  group('RetryInterceptor', () {
    test('retries 503 with exponential backoff + jitter and succeeds', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      final recordedDelays = <Duration>[];
      var calls = 0;

      dio.httpClientAdapter = _DynamicAdapter((_) async {
        calls++;
        if (calls <= 2) {
          return _json(503, {'message': 'Temporarily unavailable'});
        }
        return _json(200, {'ok': true});
      });

      dio.interceptors.add(
        RetryInterceptor(
          dio: dio,
          maxRetries: 3,
          baseDelay: const Duration(milliseconds: 100),
          random: Random(42),
          delayFn: (d) async => recordedDelays.add(d),
        ),
      );

      final res = await dio.get<Map<String, dynamic>>('/events');
      expect(res.statusCode, 200);
      expect(calls, 3);
      expect(recordedDelays, hasLength(2));
      expect(recordedDelays[0].inMilliseconds, inInclusiveRange(50, 100));
      expect(recordedDelays[1].inMilliseconds, inInclusiveRange(100, 200));
    });

    test('respects Retry-After header on 429 rate-limit response', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      final recordedDelays = <Duration>[];
      var calls = 0;

      dio.httpClientAdapter = _DynamicAdapter((_) async {
        calls++;
        if (calls == 1) {
          return _json(
            429,
            {'message': 'Too many requests'},
            headers: {'retry-after': ['2']},
          );
        }
        return _json(200, {'ok': true});
      });

      dio.interceptors.add(
        RetryInterceptor(
          dio: dio,
          maxRetries: 2,
          delayFn: (d) async => recordedDelays.add(d),
        ),
      );

      final res = await dio.get<Map<String, dynamic>>('/events');
      expect(res.statusCode, 200);
      expect(calls, 2);
      expect(recordedDelays.single, const Duration(seconds: 2));
    });

    test('skips retry on non-idempotent POST without X-Op-Id and on 404', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      var calls = 0;

      dio.httpClientAdapter = _DynamicAdapter((options) async {
        calls++;
        if (options.path == '/events/missing') {
          return _json(404, {'message': 'Not found'});
        }
        return _json(503, {'message': 'Down'});
      });

      dio.interceptors.add(
        RetryInterceptor(
          dio: dio,
          maxRetries: 3,
          delayFn: (_) async {},
        ),
      );

      await expectLater(
        dio.post<dynamic>('/tickets', data: {'event_id': '1'}),
        throwsA(isA<DioException>()),
      );
      expect(calls, 1);

      await expectLater(
        dio.get<dynamic>('/events/missing'),
        throwsA(isA<DioException>()),
      );
      expect(calls, 2);
    });

    test('retries POST when X-Op-Id idempotency header is attached', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      var calls = 0;

      dio.httpClientAdapter = _DynamicAdapter((_) async {
        calls++;
        if (calls == 1) {
          return _json(503, {'message': 'Down'});
        }
        return _json(201, {'id': 't-1'});
      });

      dio.interceptors.add(
        RetryInterceptor(
          dio: dio,
          maxRetries: 2,
          delayFn: (_) async {},
        ),
      );

      final res = await dio.post<Map<String, dynamic>>(
        '/tickets',
        data: {'event_id': '1'},
        options: Options(headers: {'X-Op-Id': 'op-123'}),
      );
      expect(res.statusCode, 201);
      expect(calls, 2);
    });
  });

  group('CircuitBreakerInterceptor', () {
    test('opens after threshold, fast-fails, transitions to half-open, and closes on recovery', () async {
      var now = DateTime.utc(2026, 12, 19, 12);
      final breaker = CircuitBreaker(
        failureThreshold: 2,
        openDuration: const Duration(seconds: 30),
        clock: () => now,
      );
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      var networkCalls = 0;
      var serverHealthy = false;

      dio.httpClientAdapter = _DynamicAdapter((_) async {
        networkCalls++;
        if (!serverHealthy) {
          return _json(503, {'message': 'Outage'});
        }
        return _json(200, {'ok': true});
      });
      dio.interceptors.add(CircuitBreakerInterceptor(breaker));

      // Two 503s trip the breaker open.
      await expectLater(dio.get<dynamic>('/events'), throwsA(isA<DioException>()));
      await expectLater(dio.get<dynamic>('/events'), throwsA(isA<DioException>()));
      expect(breaker.state, CircuitState.open);
      expect(networkCalls, 2);

      // While open, request fails immediately without hitting the adapter.
      await expectLater(
        dio.get<dynamic>('/events'),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<CircuitBreakerOpenException>(),
          ),
        ),
      );
      expect(networkCalls, 2);

      // After cooldown, half-open probe succeeds and closes the circuit.
      now = now.add(const Duration(seconds: 31));
      serverHealthy = true;
      expect(breaker.state, CircuitState.halfOpen);

      final res = await dio.get<Map<String, dynamic>>('/events');
      expect(res.statusCode, 200);
      expect(breaker.state, CircuitState.closed);
      expect(networkCalls, 3);
    });
  });

  group('http_mock_adapter resiliency integration', () {
    test('RetryInterceptor exhausts maxRetries on persistent 503 and 429', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      final adapter = DioAdapter(dio: dio);
      dio.httpClientAdapter = adapter;
      final delays = <Duration>[];

      dio.interceptors.add(
        RetryInterceptor(
          dio: dio,
          maxRetries: 2,
          baseDelay: const Duration(milliseconds: 50),
          random: Random(7),
          delayFn: (d) async => delays.add(d),
        ),
      );

      adapter.onGet(
        '/events-503',
        (server) => server.reply(503, {'message': 'Service Unavailable'}),
      );
      await expectLater(
        dio.get<dynamic>('/events-503'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            503,
          ),
        ),
      );
      expect(delays, hasLength(2));

      delays.clear();
      adapter.onGet(
        '/events-429',
        (server) => server.reply(
          429,
          {'message': 'Rate limited'},
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            'retry-after': ['1'],
          },
        ),
      );
      await expectLater(
        dio.get<dynamic>('/events-429'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            429,
          ),
        ),
      );
      expect(delays, [const Duration(seconds: 1), const Duration(seconds: 1)]);
    });

    test('CircuitBreakerInterceptor trips open on repeated http_mock_adapter 503s', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      final adapter = DioAdapter(dio: dio);
      dio.httpClientAdapter = adapter;
      final breaker = CircuitBreaker(failureThreshold: 2);

      dio.interceptors.add(CircuitBreakerInterceptor(breaker));
      adapter.onGet(
        '/outage',
        (server) => server.reply(503, {'message': 'Down'}),
      );

      await expectLater(dio.get<dynamic>('/outage'), throwsA(isA<DioException>()));
      await expectLater(dio.get<dynamic>('/outage'), throwsA(isA<DioException>()));
      expect(breaker.state, CircuitState.open);

      await expectLater(
        dio.get<dynamic>('/outage'),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<CircuitBreakerOpenException>(),
          ),
        ),
      );
    });
  });

  group('RedactedLogInterceptor runtime output check', () {
    test('never prints raw JWT tokens or passwords to debugPrint', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      final adapter = DioAdapter(dio: dio);
      dio.httpClientAdapter = adapter;
      dio.interceptors.add(const RedactedLogInterceptor());

      final capturedLogs = <String>[];
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) capturedLogs.add(message);
      };
      addTearDown(() => debugPrint = originalDebugPrint);

      const secretJwt = 'eyJhbGciOiJIUzI1NiJ9.SUPER_SECRET_PAYLOAD.SIGNATURE';
      adapter.onGet('/secure', (server) => server.reply(200, {'ok': true}));

      await dio.get<Map<String, dynamic>>(
        '/secure',
        options: Options(headers: {'Authorization': 'Bearer $secretJwt'}),
      );

      final combined = capturedLogs.join('\n');
      expect(combined, contains('<REDACTED>'));
      expect(combined, isNot(contains(secretJwt)));
      expect(combined, isNot(contains('SUPER_SECRET_PAYLOAD')));
    });
  });
}
