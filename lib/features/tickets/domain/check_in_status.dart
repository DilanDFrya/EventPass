/// Lifecycle status of a booked event ticket.
enum CheckInStatus {
  booked,
  checkedIn,
  cancelled;

  String get apiValue {
    return switch (this) {
      CheckInStatus.booked => 'booked',
      CheckInStatus.checkedIn => 'checked_in',
      CheckInStatus.cancelled => 'cancelled',
    };
  }

  static CheckInStatus fromApi(String? value) {
    return switch (value?.toLowerCase()) {
      'checked_in' || 'checkedin' => CheckInStatus.checkedIn,
      'cancelled' => CheckInStatus.cancelled,
      _ => CheckInStatus.booked,
    };
  }
}
