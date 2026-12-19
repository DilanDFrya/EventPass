import 'dart:math';

import 'package:dio/dio.dart';

import 'package:eventpass/shared/network/circuit_breaker.dart';

typedef RetryDelayFn = Future<void> Function(Duration delay);

/// Retries transient failures (`503`, `429`, `502`, `504`, timeouts, and
/// connection errors) using exponential backoff with jitter.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required this._dio,
    this.maxRetries = 3,
    this.baseDelay = const Duration(milliseconds: 300),
    this.maxDelay = const Duration(seconds: 8),
    Random? random,
    RetryDelayFn? delayFn,
  }) : _random = random ?? Random(),
       _delayFn = delayFn ?? Future<void>.delayed;

  final Dio _dio;
  final int maxRetries;
  final Duration baseDelay;
  final Duration maxDelay;
  final Random _random;
  final RetryDelayFn _delayFn;

  static const String _attemptKey = 'retry_attempt';
  static const Set<int> _retryableStatusCodes = {429, 502, 503, 504};
  static const Set<String> _idempotentMethods = {
    'GET',
    'HEAD',
    'OPTIONS',
    'PUT',
    'DELETE',
  };

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[_attemptKey] as int?) ?? 0;

    if (!_shouldRetry(err, options, attempt)) {
      handler.next(err);
      return;
    }

    final delay = computeDelay(attempt: attempt, response: err.response);
    await _delayFn(delay);

    try {
      final updatedExtra = Map<String, dynamic>.from(options.extra)
        ..[_attemptKey] = attempt + 1;

      final response = await _dio.fetch<dynamic>(
        options.copyWith(extra: updatedExtra),
      );
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  bool _shouldRetry(
    DioException err,
    RequestOptions options,
    int attempt,
  ) {
    if (attempt >= maxRetries) return false;
    if (err.error is CircuitBreakerOpenException) return false;
    if (!_isMethodSafeToRetry(options)) return false;

    final statusCode = err.response?.statusCode;
    if (statusCode != null) {
      return _retryableStatusCodes.contains(statusCode);
    }

    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError;
  }

  bool _isMethodSafeToRetry(RequestOptions options) {
    final method = options.method.toUpperCase();
    if (_idempotentMethods.contains(method)) {
      return true;
    }
    // Non-idempotent writes (POST/PATCH) are retried only when guarded by X-Op-Id.
    final opId = options.headers['X-Op-Id'] ?? options.headers['x-op-id'];
    return opId is String && opId.trim().isNotEmpty;
  }

  /// Calculates exponential backoff with jitter (respecting `Retry-After`).
  Duration computeDelay({
    required int attempt,
    Response<dynamic>? response,
  }) {
    final retryAfterRaw = response?.headers.value('retry-after');
    if (retryAfterRaw != null) {
      final seconds = int.tryParse(retryAfterRaw.trim());
      if (seconds != null && seconds >= 0) {
        final headerDelay = Duration(seconds: seconds);
        return headerDelay > maxDelay ? maxDelay : headerDelay;
      }
    }

    final exponentialMs = baseDelay.inMilliseconds * pow(2, attempt);
    final cappedMs = min(exponentialMs.toDouble(), maxDelay.inMilliseconds.toDouble());
    // Full jitter in [0.5 * capped, capped] avoids thundering-herd retries.
    final jitterFactor = 0.5 + (_random.nextDouble() * 0.5);
    return Duration(milliseconds: (cappedMs * jitterFactor).round());
  }
}
