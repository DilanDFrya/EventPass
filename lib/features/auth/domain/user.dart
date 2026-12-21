import 'package:eventpass/features/auth/domain/role.dart';

/// Authenticated user domain entity.
class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.department,
    this.photoUrl,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final Role role;
  final String? department;
  final String? photoUrl;
  final DateTime? createdAt;

  bool get isOrganizer => role == Role.organizer;
  bool get isSuperAdmin => role == Role.superAdmin;

  User copyWith({
    String? id,
    String? name,
    String? email,
    Role? role,
    String? department,
    bool clearDepartment = false,
    String? photoUrl,
    bool clearPhotoUrl = false,
    DateTime? createdAt,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      department: clearDepartment ? null : (department ?? this.department),
      photoUrl: clearPhotoUrl ? null : (photoUrl ?? this.photoUrl),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is User &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            name == other.name &&
            email == other.email &&
            role == other.role &&
            department == other.department &&
            photoUrl == other.photoUrl &&
            createdAt == other.createdAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    email,
    role,
    department,
    photoUrl,
    createdAt,
  );
}
