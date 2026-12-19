import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eventpass/features/auth/domain/auth_tokens.dart';
import 'package:eventpass/shared/network/auth_interceptor.dart';
import 'package:eventpass/shared/network/dio_client.dart';
import 'package:eventpass/shared/storage/secure_vault.dart';

class _InMemoryVault extends SecureVault {
  _InMemoryVault({AuthTokens? initial}) : _tokens = initial;

  AuthTokens? _tokens;

  @override
  Future<String?> readAccessToken() async => _tokens?.accessToken;

  @override
  Future<String?> readRefreshToken() async => _tokens?.refreshToken;

  @override
  Future<AuthTokens?> readTokens() async => _tokens;

  @override
  Future<void> saveTokens(AuthTokens tokens) async {
    _tokens = tokens;
  }

  @override
  Future<void> clearTokens() async {
    _tokens = null;
  }

  @override
  Future<bool> hasSession() async => _tokens != null;
}

class _DynamicMockAdapter implements HttpClientAdapter {
  _DynamicMockAdapter(this._handler);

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

ResponseBody _jsonResponse(int statusCode, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('AuthInterceptor', () {
    test('attaches Bearer token on protected routes and skips auth routes', () async {
      final vault = _InMemoryVault(
        initial: const AuthTokens(
          accessToken: 'access-123',
          refreshToken: 'refresh-123',
        ),
      );
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      final capturedHeaders = <String, String?>{};
      dio.httpClientAdapter = _DynamicMockAdapter((options) async {
        capturedHeaders[options.path] =
            options.headers['Authorization'] as String?;
        return _jsonResponse(200, {'ok': true});
      });

      dio.interceptors.add(
        AuthInterceptor(
          vault: vault,
          retryDio: dio,
          onRefreshToken: (_) async => null,
        ),
      );

      await dio.get<Map<String, dynamic>>('/events');
      await dio.post<Map<String, dynamic>>('/auth/login');

      expect(capturedHeaders['/events'], 'Bearer access-123');
      expect(capturedHeaders['/auth/login'], isNull);
    });

    test('refreshes expired token on 401 and replays request', () async {
      final vault = _InMemoryVault(
        initial: const AuthTokens(
          accessToken: 'expired-access',
          refreshToken: 'valid-refresh',
        ),
      );
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      var refreshCalls = 0;
      var attempt = 0;
      final seenHeaders = <String?>[];

      dio.httpClientAdapter = _DynamicMockAdapter((options) async {
        attempt++;
        seenHeaders.add(options.headers['Authorization'] as String?);
        if (attempt == 1) {
          return _jsonResponse(401, {'message': 'Token expired'});
        }
        return _jsonResponse(200, {'id': 'u1', 'name': 'Ava'});
      });

      dio.interceptors.add(
        AuthInterceptor(
          vault: vault,
          retryDio: dio,
          onRefreshToken: (refreshToken) async {
            refreshCalls++;
            expect(refreshToken, 'valid-refresh');
            return const AuthTokens(
              accessToken: 'fresh-access',
              refreshToken: 'fresh-refresh',
            );
          },
        ),
      );

      final response = await dio.get<Map<String, dynamic>>('/auth/me');

      expect(response.statusCode, 200);
      expect(response.data?['id'], 'u1');
      expect(refreshCalls, 1);
      expect(await vault.readAccessToken(), 'fresh-access');
      expect(await vault.readRefreshToken(), 'fresh-refresh');
      expect(seenHeaders, ['Bearer expired-access', 'Bearer fresh-access']);
    });

    test('coalesces concurrent 401 responses into a single refresh call', () async {
      final vault = _InMemoryVault(
        initial: const AuthTokens(
          accessToken: 'expired-access',
          refreshToken: 'valid-refresh',
        ),
      );
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      var refreshCalls = 0;
      final attempts = <String, int>{};

      dio.httpClientAdapter = _DynamicMockAdapter((options) async {
        final count = (attempts[options.path] ?? 0) + 1;
        attempts[options.path] = count;
        if (count == 1) {
          return _jsonResponse(401, {'message': 'Expired'});
        }
        return _jsonResponse(200, {'path': options.path});
      });

      dio.interceptors.add(
        AuthInterceptor(
          vault: vault,
          retryDio: dio,
          onRefreshToken: (refreshToken) async {
            refreshCalls++;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return const AuthTokens(
              accessToken: 'new-access',
              refreshToken: 'new-refresh',
            );
          },
        ),
      );

      final responses = await Future.wait([
        dio.get<Map<String, dynamic>>('/events'),
        dio.get<Map<String, dynamic>>('/tickets'),
      ]);

      expect(responses[0].statusCode, 200);
      expect(responses[1].statusCode, 200);
      expect(refreshCalls, 1);
    });

    test('clears tokens and triggers onSessionExpired when refresh fails', () async {
      final vault = _InMemoryVault(
        initial: const AuthTokens(
          accessToken: 'expired-access',
          refreshToken: 'revoked-refresh',
        ),
      );
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
      var expiredCalled = false;

      dio.httpClientAdapter = _DynamicMockAdapter((_) async {
        return _jsonResponse(401, {'message': 'Unauthorized'});
      });

      dio.interceptors.add(
        AuthInterceptor(
          vault: vault,
          retryDio: dio,
          onRefreshToken: (_) async => null,
          onSessionExpired: () {
            expiredCalled = true;
          },
        ),
      );

      await expectLater(
        dio.get<Map<String, dynamic>>('/auth/me'),
        throwsA(isA<DioException>()),
      );

      expect(expiredCalled, isTrue);
      expect(await vault.readTokens(), isNull);
    });
  });

  group('RedactedLogInterceptor', () {
    test('masks sensitive authorization and token fields', () {
      final redacted = RedactedLogInterceptor.redactMap({
        'Authorization': 'Bearer super-secret',
        'access_token': 'abc',
        'refresh_token': 'def',
        'password': 'pw',
        'Accept': 'application/json',
        'nested': {
          'token': 'xyz',
          'email': 'ava@example.com',
        },
      });

      expect(redacted['Authorization'], '<REDACTED>');
      expect(redacted['access_token'], '<REDACTED>');
      expect(redacted['refresh_token'], '<REDACTED>');
      expect(redacted['password'], '<REDACTED>');
      expect(redacted['Accept'], 'application/json');
      expect((redacted['nested'] as Map<String, dynamic>)['token'], '<REDACTED>');
      expect(
        (redacted['nested'] as Map<String, dynamic>)['email'],
        'ava@example.com',
      );
    });
  });
}
