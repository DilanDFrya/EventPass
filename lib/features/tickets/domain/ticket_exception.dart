/// Typed exception thrown by ticket booking, cancellation, and scanning calls.
class TicketException implements Exception {
  const TicketException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'TicketException($statusCode): $message';
}
