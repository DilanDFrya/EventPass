import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/events/domain/event_filter.dart';

/// Input payload for creating a new event.
class CreateEventParams {
  const CreateEventParams({
    required this.title,
    required this.description,
    required this.category,
    required this.venue,
    required this.startTime,
    this.endTime,
    required this.capacity,
    this.bannerUrl,
  });

  final String title;
  final String description;
  final EventCategory category;
  final String venue;
  final DateTime startTime;
  final DateTime? endTime;
  final int capacity;
  final String? bannerUrl;
}

/// Input payload for updating an existing event.
class UpdateEventParams {
  const UpdateEventParams({
    required this.eventId,
    this.title,
    this.description,
    this.category,
    this.venue,
    this.startTime,
    this.endTime,
    this.clearEndTime = false,
    this.capacity,
    this.bannerUrl,
    this.clearBannerUrl = false,
    this.status,
  });

  final String eventId;
  final String? title;
  final String? description;
  final EventCategory? category;
  final String? venue;
  final DateTime? startTime;
  final DateTime? endTime;
  final bool clearEndTime;
  final int? capacity;
  final String? bannerUrl;
  final bool clearBannerUrl;
  final EventStatus? status;
}

/// Contract for event discovery and organizer CRUD operations.
abstract class EventRepository {
  Future<List<Event>> getEvents({EventFilter filter = const EventFilter()});

  Future<List<Event>> getMyEvents();

  Future<Event> getEventById(String eventId);

  Future<Event> createEvent(CreateEventParams params);

  Future<Event> updateEvent(UpdateEventParams params);

  Future<Event> cancelEvent(String eventId);

  Future<void> deleteEvent(String eventId);
}
