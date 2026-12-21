import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:eventpass/features/auth/application/auth_repository.dart';
import 'package:eventpass/features/auth/data/user_dto.dart';
import 'package:eventpass/features/auth/domain/auth_exception.dart';
import 'package:eventpass/features/auth/domain/auth_tokens.dart';
import 'package:eventpass/features/auth/domain/role.dart';
import 'package:eventpass/features/auth/domain/user.dart';
import 'package:eventpass/shared/network/dio_client.dart';
import 'package:eventpass/shared/storage/secure_vault.dart';

/// REST API implementation of [AuthRepository] backed by [Dio] and
/// [SecureVault].
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({
    required this._dio,
    required this._vault,
  });

  final Dio _dio;
  final SecureVault _vault;

  @override
  Future<User?> restoreSession() async {
    final hasSession = await _vault.hasSession();
    if (!hasSession) {
      return null;
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>('/auth/me');
      final data = response.data;
      if (data == null) {
        return null;
      }
      final userJson = _extractUserMap(data);
      final user = UserDto.fromJson(userJson).toDomain();
      if (user.isSuperAdmin) {
        await _vault.clearTokens();
        return null;
      }
      return user;
    } on DioException catch (err) {
      if (err.response?.statusCode == 401) {
        await _vault.clearTokens();
        return null;
      }
      throw _mapDioError(err, fallbackMessage: 'Unable to restore session.');
    }
  }

  @override
  Future<User> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
          'client': 'mobile',
        },
      );
      final user = await _persistAuthPayload(response.data);
      if (user.isSuperAdmin) {
        await _vault.clearTokens();
        throw const AuthException(
          'Super Admin accounts can only sign in to the web dashboard.',
          statusCode: 403,
        );
      }
      return user;
    } on DioException catch (err) {
      throw _mapDioError(err, fallbackMessage: 'Invalid email or password.');
    }
  }

  @override
  Future<User> register({
    required String name,
    required String email,
    required String password,
    required Role role,
    String? department,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'name': name,
          'email': email,
          'password': password,
          'role': role.apiValue,
          if (department != null && department.isNotEmpty)
            'department': department,
        },
      );
      return await _persistAuthPayload(response.data);
    } on DioException catch (err) {
      throw _mapDioError(err, fallbackMessage: 'Unable to create account.');
    }
  }

  @override
  Future<User> updateProfile({
    required String name,
    String? department,
    String? photoUrl,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/auth/me',
        data: {
          'name': name,
          'department': department,
          'photo_url': ?photoUrl,
        },
      );
      final data = response.data;
      if (data == null) {
        throw const AuthException('Empty profile response from server.');
      }
      final userJson = _extractUserMap(data);
      return UserDto.fromJson(userJson).toDomain();
    } on DioException catch (err) {
      throw _mapDioError(err, fallbackMessage: 'Unable to update profile.');
    }
  }

  @override
  Future<void> logout() async {
    try {
      final refreshToken = await _vault.readRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _dio.post<void>(
          '/auth/logout',
          data: {'refresh_token': refreshToken},
        );
      }
    } on DioException {
      // Best-effort remote revocation; always clear local tokens cleanly.
    } finally {
      await _vault.clearTokens();
    }
  }

  Future<User> _persistAuthPayload(Map<String, dynamic>? data) async {
    if (data == null) {
      throw const AuthException('Empty authentication response from server.');
    }

    final accessToken = data['access_token'] as String?;
    final refreshToken = data['refresh_token'] as String?;
    if (accessToken == null ||
        accessToken.isEmpty ||
        refreshToken == null ||
        refreshToken.isEmpty) {
      throw const AuthException('Authentication response is missing tokens.');
    }

    await _vault.saveTokens(
      AuthTokens(accessToken: accessToken, refreshToken: refreshToken),
    );

    final userJson = _extractUserMap(data);
    return UserDto.fromJson(userJson).toDomain();
  }

  Map<String, dynamic> _extractUserMap(Map<String, dynamic> data) {
    final nested = data['user'];
    if (nested is Map<String, dynamic>) {
      return nested;
    }
    return data;
  }

  AuthException _mapDioError(
    DioException err, {
    required String fallbackMessage,
  }) {
    final statusCode = err.response?.statusCode;
    final data = err.response?.data;
    if (data is Map<String, dynamic>) {
      final serverMessage = data['message'] ?? data['error'];
      if (serverMessage is String && serverMessage.trim().isNotEmpty) {
        return AuthException(serverMessage.trim(), statusCode: statusCode);
      }
    }

    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout) {
      return AuthException(
        'Connection timed out. Please try again.',
        statusCode: statusCode,
      );
    }

    if (err.type == DioExceptionType.connectionError) {
      return AuthException(
        'Cannot reach the server. Check your internet connection.',
        statusCode: statusCode,
      );
    }

    return AuthException(fallbackMessage, statusCode: statusCode);
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return ApiAuthRepository(
    dio: ref.watch(dioProvider),
    vault: ref.watch(secureVaultProvider),
  );
});
