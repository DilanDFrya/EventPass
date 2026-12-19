// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'event_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EventDto _$EventDtoFromJson(Map<String, dynamic> json) => EventDto(
  id: json['id'] as String,
  title: json['title'] as String,
  description: json['description'] as String,
  category: json['category'] as String,
  venue: json['venue'] as String,
  startTime: json['start_time'] as String,
  endTime: json['end_time'] as String?,
  capacity: (json['capacity'] as num).toInt(),
  bookedCount: (json['booked_count'] as num?)?.toInt() ?? 0,
  checkedInCount: (json['checked_in_count'] as num?)?.toInt() ?? 0,
  bannerUrl: json['banner_url'] as String?,
  status: json['status'] as String? ?? 'active',
  organizerId: json['organizer_id'] as String,
  organizerName: json['organizer_name'] as String? ?? 'EventPass Organizer',
  organizerDepartment: json['organizer_department'] as String?,
  createdAt: json['created_at'] as String?,
  updatedAt: json['updated_at'] as String?,
);

Map<String, dynamic> _$EventDtoToJson(EventDto instance) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'description': instance.description,
  'category': instance.category,
  'venue': instance.venue,
  'start_time': instance.startTime,
  'end_time': instance.endTime,
  'capacity': instance.capacity,
  'booked_count': instance.bookedCount,
  'checked_in_count': instance.checkedInCount,
  'banner_url': instance.bannerUrl,
  'status': instance.status,
  'organizer_id': instance.organizerId,
  'organizer_name': instance.organizerName,
  'organizer_department': instance.organizerDepartment,
  'created_at': instance.createdAt,
  'updated_at': instance.updatedAt,
};
