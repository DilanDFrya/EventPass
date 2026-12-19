import 'package:dio/dio.dart';

/// Circuit breaker states preventing battery drain and UI freezes during outages.
enum CircuitState { closed, open, halfOpen }

/// Error raised immediately when a request is blocked by an open circuit breaker.
class CircuitBreakerOpenException implements Exception {
  const CircuitBreakerOpenException(this.message, {required this.retryAfter});

  final String message;
  final Duration retryAfter;

  @override
  String toString() => 'CircuitBreakerOpenException: $message';
}

/// Standalone circuit breaker state machine (`closed` -> `open` -> `halfOpen`).
class CircuitBreaker {
  CircuitBreaker({
    this.failureThreshold = 5,
    this.openDuration = const Duration(seconds: 30),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final int failureThreshold;
  final Duration openDuration;
  final DateTime Function() _clock;

  CircuitState _state = CircuitState.closed;
  int _consecutiveFailures = 0;
  DateTime? _openedAt;

  CircuitState get state {
    _maybeTransitionToHalfOpen();
    return _state;
  }

  int get consecutiveFailures => _consecutiveFailures;

  bool allowRequest() {
    _maybeTransitionToHalfOpen();
    return _state != CircuitState.open;
  }

  Duration remainingOpenDuration() {
    final openedAt = _openedAt;
    if (openedAt == null || _state != CircuitState.open) {
      return Duration.zero;
    }
    final elapsed = _clock().difference(openedAt);
    final remaining = openDuration - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  void recordSuccess() {
    _consecutiveFailures = 0;
    _openedAt = null;
    _state = CircuitState.closed;
  }

  void recordFailure() {
    _consecutiveFailures++;
    if (_state == CircuitState.halfOpen ||
        _consecutiveFailures >= failureThreshold) {
      _state = CircuitState.open;
      _openedAt = _clock();
    }
  }

  void reset() {
    _state = CircuitState.closed;
    _consecutiveFailures = 0;
    _openedAt = null;
  }

  void _maybeTransitionToHalfOpen() {
    if (_state == CircuitState.open && _openedAt != null) {
      if (_clock().difference(_openedAt!) >= openDuration) {
        _state = CircuitState.halfOpen;
      }
    }
  }
}

/// Dio interceptor that fast-fails requests when the backend appears down
/// and probes recovery automatically after [CircuitBreaker.openDuration].
class CircuitBreakerInterceptor extends Interceptor {
  CircuitBreakerInterceptor(this.breaker);

  final CircuitBreaker breaker;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!breaker.allowRequest()) {
      final retryAfter = breaker.remainingOpenDuration();
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: CircuitBreakerOpenException(
            'Server temporarily unavailable. Pausing requests to retry shortly.',
            retryAfter: retryAfter,
          ),
          message: 'Circuit breaker is open.',
        ),
      );
      return;
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    breaker.recordSuccess();
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // Do not trip the breaker on requests we rejected ourselves while open.
    if (err.error is CircuitBreakerOpenException) {
      handler.next(err);
      return;
    }

    if (_isOutageError(err)) {
      breaker.recordFailure();
    } else if (err.response != null) {
      // Any 4xx response proves the server is reachable and healthy.
      breaker.recordSuccess();
    }
    handler.next(err);
  }

  bool _isOutageError(DioException err) {
    final statusCode = err.response?.statusCode;
    if (statusCode != null && statusCode >= 500) {
      return true;
    }
    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError;
  }
}
