import 'dart:async';

import 'package:dio/dio.dart';

import 'package:eventpass/features/auth/domain/auth_tokens.dart';
import 'package:eventpass/shared/storage/secure_vault.dart';

typedef TokenRefresher = Future<AuthTokens?> Function(String refreshToken);
typedef SessionExpiredCallback = FutureOr<void> Function();

/// Attaches the Bearer access token to outgoing requests and silently
/// refreshes expired tokens once upon receiving HTTP `401 Unauthorized`.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._vault,
    required this._retryDio,
    required this._onRefreshToken,
    this._onSessionExpired,
  });

  final SecureVault _vault;
  final Dio _retryDio;
  final TokenRefresher _onRefreshToken;
  final SessionExpiredCallback? _onSessionExpired;

  static const String _retriedFlagKey = 'auth_retried';

  static const Set<String> _unauthenticatedPaths = {
    '/auth/login',
    '/auth/register',
    '/auth/refresh',
  };

  Completer<String?>? _refreshCompleter;

  bool _isAuthEndpoint(String path) {
    final normalized = path.split('?').first;
    return _unauthenticatedPaths.any(normalized.endsWith);
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isAuthEndpoint(options.path)) {
      final token = await _vault.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final options = err.requestOptions;
    final alreadyRetried = options.extra[_retriedFlagKey] == true;

    if (statusCode != 401 || alreadyRetried || _isAuthEndpoint(options.path)) {
      handler.next(err);
      return;
    }

    final newAccessToken = await _coordinateRefresh();
    if (newAccessToken == null || newAccessToken.isEmpty) {
      await _vault.clearTokens();
      await _onSessionExpired?.call();
      handler.next(err);
      return;
    }

    try {
      final updatedHeaders = Map<String, dynamic>.from(options.headers)
        ..['Authorization'] = 'Bearer $newAccessToken';
      final updatedExtra = Map<String, dynamic>.from(options.extra)
        ..[_retriedFlagKey] = true;

      final retryResponse = await _retryDio.fetch<dynamic>(
        options.copyWith(
          headers: updatedHeaders,
          extra: updatedExtra,
        ),
      );
      handler.resolve(retryResponse);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  /// Ensures concurrent 401 responses share a single refresh network request.
  Future<String?> _coordinateRefresh() async {
    final activeCompleter = _refreshCompleter;
    if (activeCompleter != null) {
      return activeCompleter.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await _vault.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        completer.complete(null);
        return null;
      }

      final newTokens = await _onRefreshToken(refreshToken);
      if (newTokens == null ||
          newTokens.accessToken.isEmpty ||
          newTokens.refreshToken.isEmpty) {
        completer.complete(null);
        return null;
      }

      await _vault.saveTokens(newTokens);
      completer.complete(newTokens.accessToken);
      return newTokens.accessToken;
    } catch (_) {
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }
}
