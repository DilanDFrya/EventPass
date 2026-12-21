/// User roles controlling navigation tabs and permissions across EventPass.
enum Role {
  attendee,
  organizer,
  superAdmin;

  String get apiValue => switch (this) {
    Role.attendee => 'attendee',
    Role.organizer => 'organizer',
    Role.superAdmin => 'super_admin',
  };

  static Role fromApi(String? value) {
    return switch (value?.toLowerCase()) {
      'organizer' => Role.organizer,
      'super_admin' => Role.superAdmin,
      _ => Role.attendee,
    };
  }
}
