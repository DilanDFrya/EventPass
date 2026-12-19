import 'package:json_annotation/json_annotation.dart';

import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event.dart';

part 'event_dto.g.dart';

/// Data transfer object for API event payloads.
@JsonSerializable()
class EventDto {
  const EventDto({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.venue,
    required this.startTime,
    this.endTime,
    required this.capacity,
    required this.bookedCount,
    this.checkedInCount = 0,
    this.bannerUrl,
    required this.status,
    required this.organizerId,
    required this.organizerName,
    this.organizerDepartment,
    this.createdAt,
    this.updatedAt,
  });

  factory EventDto.fromJson(Map<String, dynamic> json) =>
      _$EventDtoFromJson(json);

  factory EventDto.fromDomain(Event event) {
    return EventDto(
      id: event.id,
      title: event.title,
      description: event.description,
      category: event.category.apiValue,
      venue: event.venue,
      startTime: event.startTime.toUtc().toIso8601String(),
      endTime: event.endTime?.toUtc().toIso8601String(),
      capacity: event.capacity,
      bookedCount: event.bookedCount,
      checkedInCount: event.checkedInCount,
      bannerUrl: event.bannerUrl,
      status: event.status.apiValue,
      organizerId: event.organizerId,
      organizerName: event.organizerName,
      organizerDepartment: event.organizerDepartment,
      createdAt: event.createdAt?.toUtc().toIso8601String(),
      updatedAt: event.updatedAt?.toUtc().toIso8601String(),
    );
  }

  final String id;
  final String title;
  final String description;
  final String category;
  final String venue;

  @JsonKey(name: 'start_time')
  final String startTime;

  @JsonKey(name: 'end_time')
  final String? endTime;

  final int capacity;

  @JsonKey(name: 'booked_count', defaultValue: 0)
  final int bookedCount;

  @JsonKey(name: 'checked_in_count', defaultValue: 0)
  final int checkedInCount;

  @JsonKey(name: 'banner_url')
  final String? bannerUrl;

  @JsonKey(defaultValue: 'active')
  final String status;

  @JsonKey(name: 'organizer_id')
  final String organizerId;

  @JsonKey(name: 'organizer_name', defaultValue: 'EventPass Organizer')
  final String organizerName;

  @JsonKey(name: 'organizer_department')
  final String? organizerDepartment;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  Map<String, dynamic> toJson() => _$EventDtoToJson(this);

  Event toDomain() {
    return Event(
      id: id,
      title: title,
      description: description,
      category: EventCategory.fromApi(category),
      venue: venue,
      startTime: DateTime.parse(startTime).toLocal(),
      endTime: endTime != null ? DateTime.tryParse(endTime!)?.toLocal() : null,
      capacity: capacity,
      bookedCount: bookedCount,
      checkedInCount: checkedInCount,
      bannerUrl: bannerUrl,
      status: EventStatus.fromApi(status),
      organizerId: organizerId,
      organizerName: organizerName,
      organizerDepartment: organizerDepartment,
      createdAt:
          createdAt != null ? DateTime.tryParse(createdAt!)?.toLocal() : null,
      updatedAt:
          updatedAt != null ? DateTime.tryParse(updatedAt!)?.toLocal() : null,
    );
  }
}
