/// User roles controlling navigation tabs and permissions across EventPass.
enum Role {
  attendee,
  organizer;

  String get apiValue => name;

  static Role fromApi(String? value) {
    return switch (value?.toLowerCase()) {
      'organizer' => Role.organizer,
      _ => Role.attendee,
    };
  }
}
