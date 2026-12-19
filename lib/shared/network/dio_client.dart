import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:eventpass/features/auth/domain/auth_tokens.dart';
import 'package:eventpass/shared/network/auth_interceptor.dart';
import 'package:eventpass/shared/storage/secure_vault.dart';

/// Runtime API configuration supplied via `--dart-define=API_BASE_URL=...`.
/// In debug builds without an explicit override, defaults to the local FastAPI
/// server (`10.0.2.2:8000` on Android emulators, `localhost:8000` elsewhere).
abstract final class ApiConfig {
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl;
    }
    if (kDebugMode) {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        return 'http://10.0.2.2:8000/v1';
      }
      return 'http://localhost:8000/v1';
    }
    return 'https://api.eventpass.app/v1';
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 15);
}

/// Broadcasts forced session expiry events from [AuthInterceptor] without
/// creating circular provider dependencies with `AuthController`.
class SessionEventBus {
  final StreamController<void> _expiredController =
      StreamController<void>.broadcast();

  Stream<void> get onSessionExpired => _expiredController.stream;

  void emitSessionExpired() {
    if (!_expiredController.isClosed) {
      _expiredController.add(null);
    }
  }

  void dispose() {
    _expiredController.close();
  }
}

final sessionEventBusProvider = Provider<SessionEventBus>((ref) {
  final bus = SessionEventBus();
  ref.onDispose(bus.dispose);
  return bus;
});

/// Creates a base [Dio] client configured with timeouts and JSON headers.
Dio createBaseDio({String? baseUrl}) {
  return Dio(
    BaseOptions(
      baseUrl: baseUrl ?? ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      sendTimeout: ApiConfig.sendTimeout,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );
}

/// Clean un-intercepted [Dio] client dedicated to `/auth/refresh` requests
/// so refresh calls cannot recursively trigger [AuthInterceptor].
final authRefreshDioProvider = Provider<Dio>((ref) {
  final dio = createBaseDio();
  if (kDebugMode) {
    dio.interceptors.add(const RedactedLogInterceptor());
  }
  ref.onDispose(dio.close);
  return dio;
});

/// Primary [Dio] client used by repositories across EventPass.
/// Phase 5 attaches `RetryInterceptor`, `CircuitBreakerInterceptor`, and
/// SSL certificate pinning here.
final dioProvider = Provider<Dio>((ref) {
  final dio = createBaseDio();
  final refreshDio = ref.watch(authRefreshDioProvider);
  final vault = ref.watch(secureVaultProvider);
  final sessionBus = ref.watch(sessionEventBusProvider);

  dio.interceptors.add(
    AuthInterceptor(
      vault: vault,
      retryDio: dio,
      onRefreshToken: (refreshToken) async {
        final response = await refreshDio.post<Map<String, dynamic>>(
          '/auth/refresh',
          data: {'refresh_token': refreshToken},
        );
        final data = response.data;
        if (data == null) return null;
        final access = data['access_token'] as String?;
        final refresh = data['refresh_token'] as String? ?? refreshToken;
        if (access == null || access.isEmpty) return null;
        return AuthTokens(accessToken: access, refreshToken: refresh);
      },
      onSessionExpired: sessionBus.emitSessionExpired,
    ),
  );

  if (kDebugMode) {
    dio.interceptors.add(const RedactedLogInterceptor());
  }

  ref.onDispose(dio.close);
  return dio;
});

/// Lightweight debug logger that redacts sensitive credentials and tokens.
class RedactedLogInterceptor extends Interceptor {
  const RedactedLogInterceptor();

  static const Set<String> _sensitiveKeys = {
    'authorization',
    'access_token',
    'refresh_token',
    'password',
    'token',
    'cookie',
    'set-cookie',
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('[HTTP] -> ${options.method} ${options.uri}');
    if (options.headers.isNotEmpty) {
      debugPrint('[HTTP]    headers: ${redactMap(options.headers)}');
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    debugPrint(
      '[HTTP] <- ${response.statusCode} ${response.requestOptions.uri}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint(
      '[HTTP] !! ${err.response?.statusCode ?? err.type.name} '
      '${err.requestOptions.uri}',
    );
    handler.next(err);
  }

  /// Returns a copy of [input] with sensitive fields masked.
  @visibleForTesting
  static Map<String, dynamic> redactMap(Map<String, dynamic> input) {
    final result = <String, dynamic>{};
    for (final entry in input.entries) {
      final lowerKey = entry.key.toLowerCase();
      if (_sensitiveKeys.contains(lowerKey)) {
        result[entry.key] = '<REDACTED>';
      } else if (entry.value is Map<String, dynamic>) {
        result[entry.key] = redactMap(entry.value as Map<String, dynamic>);
      } else {
        result[entry.key] = entry.value;
      }
    }
    return result;
  }
}
