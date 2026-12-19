/// Typed exception thrown by event discovery and management operations.
class EventException implements Exception {
  const EventException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'EventException($statusCode): $message';
}
