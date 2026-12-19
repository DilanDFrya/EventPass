import 'package:eventpass/features/auth/application/auth_repository.dart';
import 'package:eventpass/features/auth/domain/role.dart';
import 'package:eventpass/features/auth/domain/user.dart';

class RestoreSessionUseCase {
  const RestoreSessionUseCase(this._repository);

  final AuthRepository _repository;

  Future<User?> call() => _repository.restoreSession();
}

class LoginUseCase {
  const LoginUseCase(this._repository);

  final AuthRepository _repository;

  Future<User> call({
    required String email,
    required String password,
  }) {
    return _repository.login(
      email: email.trim(),
      password: password,
    );
  }
}

class RegisterUseCase {
  const RegisterUseCase(this._repository);

  final AuthRepository _repository;

  Future<User> call({
    required String name,
    required String email,
    required String password,
    required Role role,
    String? department,
  }) {
    final trimmedDepartment = department?.trim();
    return _repository.register(
      name: name.trim(),
      email: email.trim(),
      password: password,
      role: role,
      department:
          (trimmedDepartment == null || trimmedDepartment.isEmpty)
              ? null
              : trimmedDepartment,
    );
  }
}

class UpdateProfileUseCase {
  const UpdateProfileUseCase(this._repository);

  final AuthRepository _repository;

  Future<User> call({
    required String name,
    String? department,
    String? photoUrl,
  }) {
    final trimmedDepartment = department?.trim();
    return _repository.updateProfile(
      name: name.trim(),
      department:
          (trimmedDepartment == null || trimmedDepartment.isEmpty)
              ? null
              : trimmedDepartment,
      photoUrl: photoUrl,
    );
  }
}

class LogoutUseCase {
  const LogoutUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.logout();
}
