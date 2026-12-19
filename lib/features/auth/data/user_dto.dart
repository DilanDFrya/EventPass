import 'package:json_annotation/json_annotation.dart';

import 'package:eventpass/features/auth/domain/role.dart';
import 'package:eventpass/features/auth/domain/user.dart';

part 'user_dto.g.dart';

/// Data transfer object for API user payloads.
@JsonSerializable()
class UserDto {
  const UserDto({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.department,
    this.photoUrl,
    this.createdAt,
  });

  factory UserDto.fromJson(Map<String, dynamic> json) =>
      _$UserDtoFromJson(json);

  factory UserDto.fromDomain(User user) {
    return UserDto(
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role.apiValue,
      department: user.department,
      photoUrl: user.photoUrl,
      createdAt: user.createdAt?.toIso8601String(),
    );
  }

  final String id;
  final String name;
  final String email;
  final String role;
  final String? department;

  @JsonKey(name: 'photo_url')
  final String? photoUrl;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  Map<String, dynamic> toJson() => _$UserDtoToJson(this);

  User toDomain() {
    return User(
      id: id,
      name: name,
      email: email,
      role: Role.fromApi(role),
      department: department,
      photoUrl: photoUrl,
      createdAt: createdAt != null ? DateTime.tryParse(createdAt!) : null,
    );
  }
}
