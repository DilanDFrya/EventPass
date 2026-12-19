// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ticket_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TicketDto _$TicketDtoFromJson(Map<String, dynamic> json) => TicketDto(
  id: json['id'] as String,
  eventId: json['event_id'] as String,
  userId: json['user_id'] as String,
  attendeeName: json['attendee_name'] as String? ?? 'Attendee',
  attendeeEmail: json['attendee_email'] as String? ?? '',
  qrCode: json['qr_code'] as String,
  status: json['status'] as String,
  bookedAt: json['booked_at'] as String,
  checkedInAt: json['checked_in_at'] as String?,
  cancelledAt: json['cancelled_at'] as String?,
  eventTitle: json['event_title'] as String,
  eventCategory: json['event_category'] as String? ?? 'tech',
  eventVenue: json['event_venue'] as String,
  eventStartTime: json['event_start_time'] as String,
  eventEndTime: json['event_end_time'] as String?,
  eventStatus: json['event_status'] as String? ?? 'active',
  eventBannerUrl: json['event_banner_url'] as String?,
);

Map<String, dynamic> _$TicketDtoToJson(TicketDto instance) => <String, dynamic>{
  'id': instance.id,
  'event_id': instance.eventId,
  'user_id': instance.userId,
  'attendee_name': instance.attendeeName,
  'attendee_email': instance.attendeeEmail,
  'qr_code': instance.qrCode,
  'status': instance.status,
  'booked_at': instance.bookedAt,
  'checked_in_at': instance.checkedInAt,
  'cancelled_at': instance.cancelledAt,
  'event_title': instance.eventTitle,
  'event_category': instance.eventCategory,
  'event_venue': instance.eventVenue,
  'event_start_time': instance.eventStartTime,
  'event_end_time': instance.eventEndTime,
  'event_status': instance.eventStatus,
  'event_banner_url': instance.eventBannerUrl,
};
