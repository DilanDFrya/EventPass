import 'package:json_annotation/json_annotation.dart';

import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/tickets/domain/check_in_status.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';

part 'ticket_dto.g.dart';

/// Data transfer object for API ticket payloads.
@JsonSerializable()
class TicketDto {
  const TicketDto({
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
    this.eventStatus = 'active',
    this.eventBannerUrl,
  });

  factory TicketDto.fromJson(Map<String, dynamic> json) =>
      _$TicketDtoFromJson(json);

  factory TicketDto.fromDomain(Ticket ticket) {
    return TicketDto(
      id: ticket.id,
      eventId: ticket.eventId,
      userId: ticket.userId,
      attendeeName: ticket.attendeeName,
      attendeeEmail: ticket.attendeeEmail,
      qrCode: ticket.qrCode,
      status: ticket.status.apiValue,
      bookedAt: ticket.bookedAt.toUtc().toIso8601String(),
      checkedInAt: ticket.checkedInAt?.toUtc().toIso8601String(),
      cancelledAt: ticket.cancelledAt?.toUtc().toIso8601String(),
      eventTitle: ticket.eventTitle,
      eventCategory: ticket.eventCategory.apiValue,
      eventVenue: ticket.eventVenue,
      eventStartTime: ticket.eventStartTime.toUtc().toIso8601String(),
      eventEndTime: ticket.eventEndTime?.toUtc().toIso8601String(),
      eventStatus: ticket.eventStatus.apiValue,
      eventBannerUrl: ticket.eventBannerUrl,
    );
  }

  final String id;

  @JsonKey(name: 'event_id')
  final String eventId;

  @JsonKey(name: 'user_id')
  final String userId;

  @JsonKey(name: 'attendee_name', defaultValue: 'Attendee')
  final String attendeeName;

  @JsonKey(name: 'attendee_email', defaultValue: '')
  final String attendeeEmail;

  @JsonKey(name: 'qr_code')
  final String qrCode;

  final String status;

  @JsonKey(name: 'booked_at')
  final String bookedAt;

  @JsonKey(name: 'checked_in_at')
  final String? checkedInAt;

  @JsonKey(name: 'cancelled_at')
  final String? cancelledAt;

  @JsonKey(name: 'event_title')
  final String eventTitle;

  @JsonKey(name: 'event_category', defaultValue: 'tech')
  final String eventCategory;

  @JsonKey(name: 'event_venue')
  final String eventVenue;

  @JsonKey(name: 'event_start_time')
  final String eventStartTime;

  @JsonKey(name: 'event_end_time')
  final String? eventEndTime;

  @JsonKey(name: 'event_status', defaultValue: 'active')
  final String eventStatus;

  @JsonKey(name: 'event_banner_url')
  final String? eventBannerUrl;

  Map<String, dynamic> toJson() => _$TicketDtoToJson(this);

  Ticket toDomain() {
    return Ticket(
      id: id,
      eventId: eventId,
      userId: userId,
      attendeeName: attendeeName,
      attendeeEmail: attendeeEmail,
      qrCode: qrCode,
      status: CheckInStatus.fromApi(status),
      bookedAt: DateTime.parse(bookedAt).toLocal(),
      checkedInAt:
          checkedInAt != null
              ? DateTime.tryParse(checkedInAt!)?.toLocal()
              : null,
      cancelledAt:
          cancelledAt != null
              ? DateTime.tryParse(cancelledAt!)?.toLocal()
              : null,
      eventTitle: eventTitle,
      eventCategory: EventCategory.fromApi(eventCategory),
      eventVenue: eventVenue,
      eventStartTime: DateTime.parse(eventStartTime).toLocal(),
      eventEndTime:
          eventEndTime != null
              ? DateTime.tryParse(eventEndTime!)?.toLocal()
              : null,
      eventStatus: EventStatus.fromApi(eventStatus),
      eventBannerUrl: eventBannerUrl,
    );
  }
}
