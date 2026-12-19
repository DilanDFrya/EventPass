import 'package:eventpass/features/auth/domain/role.dart';
import 'package:eventpass/features/auth/domain/user.dart';

/// Contract for authentication and profile session management.
abstract class AuthRepository {
  /// Restores an existing session from secure storage, or returns `null`.
  Future<User?> restoreSession();

  /// Signs in an existing user using email and password.
  Future<User> login({
    required String email,
    required String password,
  });

  /// Creates a new user account and establishes an authenticated session.
  Future<User> register({
    required String name,
    required String email,
    required String password,
    required Role role,
    String? department,
  });

  /// Updates the current user's profile details.
  Future<User> updateProfile({
    required String name,
    String? department,
    String? photoUrl,
  });

  /// Ends the active session and wipes local tokens.
  Future<void> logout();
}
