import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:eventpass/features/auth/application/auth_use_cases.dart';
import 'package:eventpass/features/auth/data/api_auth_repository.dart';
import 'package:eventpass/features/auth/domain/auth_exception.dart';
import 'package:eventpass/features/auth/domain/role.dart';
import 'package:eventpass/features/auth/domain/user.dart';
import 'package:eventpass/shared/network/dio_client.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  authenticated,
}

/// Immutable authentication state exposed to UI widgets and `GoRouter`.
class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.isSubmitting = false,
    this.errorMessage,
  });

  const AuthState.initializing() : this(status: AuthStatus.initializing);

  const AuthState.unauthenticated({String? errorMessage})
    : this(status: AuthStatus.unauthenticated, errorMessage: errorMessage);

  const AuthState.authenticated(
    User user, {
    bool isSubmitting = false,
    String? errorMessage,
  }) : this(
         status: AuthStatus.authenticated,
         user: user,
         isSubmitting: isSubmitting,
         errorMessage: errorMessage,
       );

  final AuthStatus status;
  final User? user;
  final bool isSubmitting;
  final String? errorMessage;

  bool get isInitializing => status == AuthStatus.initializing;
  bool get isAuthenticated => status == AuthStatus.authenticated && user != null;
  bool get isOrganizer => user?.isOrganizer ?? false;
  bool get isSuperAdmin => user?.isSuperAdmin ?? false;

  AuthState copyWith({
    AuthStatus? status,
    User? user,
    bool clearUser = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Coordinates authentication lifecycle, secure session restoration, and
/// profile updates via auth use cases.
class AuthController extends Notifier<AuthState> {
  StreamSubscription<void>? _sessionExpiredSub;
  bool _restoreScheduled = false;

  @override
  AuthState build() {
    final sessionBus = ref.watch(sessionEventBusProvider);
    _sessionExpiredSub?.cancel();
    _sessionExpiredSub = sessionBus.onSessionExpired.listen((_) {
      if (state.status != AuthStatus.unauthenticated) {
        state = const AuthState.unauthenticated(
          errorMessage: 'Your session expired. Please sign in again.',
        );
      }
    });

    ref.onDispose(() {
      _sessionExpiredSub?.cancel();
    });

    if (!_restoreScheduled) {
      _restoreScheduled = true;
      Future.microtask(restoreSession);
    }

    return const AuthState.initializing();
  }

  Future<void> restoreSession() async {
    try {
      final useCase = RestoreSessionUseCase(ref.read(authRepositoryProvider));
      final user = await useCase();
      if (!ref.mounted) return;
      state = user != null
          ? AuthState.authenticated(user)
          : const AuthState.unauthenticated();
    } on AuthException catch (err) {
      if (!ref.mounted) return;
      state = AuthState.unauthenticated(errorMessage: err.message);
    } catch (_) {
      if (!ref.mounted) return;
      state = const AuthState.unauthenticated();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final useCase = LoginUseCase(ref.read(authRepositoryProvider));
      final user = await useCase(email: email, password: password);
      if (!ref.mounted) return false;
      state = AuthState.authenticated(user);
      return true;
    } on AuthException catch (err) {
      if (!ref.mounted) return false;
      state = AuthState.unauthenticated(errorMessage: err.message);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = const AuthState.unauthenticated(
        errorMessage: 'Unable to sign in right now. Please try again.',
      );
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required Role role,
    String? department,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final useCase = RegisterUseCase(ref.read(authRepositoryProvider));
      final user = await useCase(
        name: name,
        email: email,
        password: password,
        role: role,
        department: department,
      );
      if (!ref.mounted) return false;
      state = AuthState.authenticated(user);
      return true;
    } on AuthException catch (err) {
      if (!ref.mounted) return false;
      state = AuthState.unauthenticated(errorMessage: err.message);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = const AuthState.unauthenticated(
        errorMessage: 'Unable to create your account right now.',
      );
      return false;
    }
  }

  Future<bool> updateProfile({
    required String name,
    String? department,
    String? photoUrl,
  }) async {
    final currentUser = state.user;
    if (currentUser == null) return false;

    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final useCase = UpdateProfileUseCase(ref.read(authRepositoryProvider));
      final updated = await useCase(
        name: name,
        department: department,
        photoUrl: photoUrl,
      );
      if (!ref.mounted) return false;
      state = AuthState.authenticated(updated);
      return true;
    } on AuthException catch (err) {
      if (!ref.mounted) return false;
      state = AuthState.authenticated(currentUser, errorMessage: err.message);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = AuthState.authenticated(
        currentUser,
        errorMessage: 'Unable to update your profile right now.',
      );
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final useCase = LogoutUseCase(ref.read(authRepositoryProvider));
      await useCase();
    } finally {
      if (ref.mounted) {
        state = const AuthState.unauthenticated();
      }
    }
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
