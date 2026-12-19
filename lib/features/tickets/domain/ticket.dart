import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/tickets/domain/check_in_status.dart';

/// Immutable domain entity representing an attendee's booked ticket and QR pass.
class Ticket {
  const Ticket({
    required this.id,
    required this.eventId,
    required this.userId,
    required this.attendeeName,
    required this.attendeeEmail,
    required this.qrCode,
    required this.status,
    required this.bookedAt,
    this.checkedInAt,
    this.cancelledAt,
    required this.eventTitle,
    required this.eventCategory,
    required this.eventVenue,
    required this.eventStartTime,
    this.eventEndTime,
    this.eventStatus = EventStatus.active,
    this.eventBannerUrl,
  });

  final String id;
  final String eventId;
  final String userId;
  final String attendeeName;
  final String attendeeEmail;
  final String qrCode;
  final CheckInStatus status;
  final DateTime bookedAt;
  final DateTime? checkedInAt;
  final DateTime? cancelledAt;
  final String eventTitle;
  final EventCategory eventCategory;
  final String eventVenue;
  final DateTime eventStartTime;
  final DateTime? eventEndTime;
  final EventStatus eventStatus;
  final String? eventBannerUrl;

  bool get isBooked => status == CheckInStatus.booked;
  bool get isCheckedIn => status == CheckInStatus.checkedIn;
  bool get isCancelled => status == CheckInStatus.cancelled;

  bool get isPast {
    final reference = eventEndTime ?? eventStartTime;
    return isCancelled || reference.isBefore(DateTime.now());
  }

  bool get isUpcoming => !isPast;

  Ticket copyWith({
    CheckInStatus? status,
    DateTime? checkedInAt,
    DateTime? cancelledAt,
  }) {
    return Ticket(
      id: id,
      eventId: eventId,
      userId: userId,
      attendeeName: attendeeName,
      attendeeEmail: attendeeEmail,
      qrCode: qrCode,
      status: status ?? this.status,
      bookedAt: bookedAt,
      checkedInAt: checkedInAt ?? this.checkedInAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      eventTitle: eventTitle,
      eventCategory: eventCategory,
      eventVenue: eventVenue,
      eventStartTime: eventStartTime,
      eventEndTime: eventEndTime,
      eventStatus: eventStatus,
      eventBannerUrl: eventBannerUrl,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Ticket &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            eventId == other.eventId &&
            userId == other.userId &&
            qrCode == other.qrCode &&
            status == other.status &&
            checkedInAt == other.checkedInAt &&
            cancelledAt == other.cancelledAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    eventId,
    userId,
    qrCode,
    status,
    checkedInAt,
    cancelledAt,
  );
}
