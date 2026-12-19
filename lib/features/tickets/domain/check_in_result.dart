import 'package:eventpass/features/tickets/domain/ticket.dart';

enum CheckInOutcome {
  checkedIn,
  alreadyCheckedIn,
  cancelled,
  invalid;

  static CheckInOutcome fromApi(String? value) {
    return switch (value?.toLowerCase()) {
      'checked_in' => CheckInOutcome.checkedIn,
      'already_checked_in' => CheckInOutcome.alreadyCheckedIn,
      'cancelled' => CheckInOutcome.cancelled,
      _ => CheckInOutcome.invalid,
    };
  }
}

/// Structured result returned after scanning an attendee's QR code.
class CheckInResult {
  const CheckInResult({
    required this.outcome,
    required this.message,
    this.ticket,
  });

  final CheckInOutcome outcome;
  final String message;
  final Ticket? ticket;

  bool get isSuccess => outcome == CheckInOutcome.checkedIn;
}
