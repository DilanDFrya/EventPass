import 'package:eventpass/features/events/application/event_repository.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/events/domain/event_filter.dart';

class GetEventsUseCase {
  const GetEventsUseCase(this._repository);

  final EventRepository _repository;

  Future<List<Event>> call({EventFilter filter = const EventFilter()}) {
    return _repository.getEvents(filter: filter);
  }
}

class GetMyEventsUseCase {
  const GetMyEventsUseCase(this._repository);

  final EventRepository _repository;

  Future<List<Event>> call() => _repository.getMyEvents();
}

class GetEventByIdUseCase {
  const GetEventByIdUseCase(this._repository);

  final EventRepository _repository;

  Future<Event> call(String eventId) => _repository.getEventById(eventId);
}

class CreateEventUseCase {
  const CreateEventUseCase(this._repository);

  final EventRepository _repository;

  Future<Event> call(CreateEventParams params) {
    final trimmedBanner = params.bannerUrl?.trim();
    return _repository.createEvent(
      CreateEventParams(
        title: params.title.trim(),
        description: params.description.trim(),
        category: params.category,
        venue: params.venue.trim(),
        startTime: params.startTime.toUtc(),
        endTime: params.endTime?.toUtc(),
        capacity: params.capacity,
        bannerUrl:
            (trimmedBanner == null || trimmedBanner.isEmpty)
                ? null
                : trimmedBanner,
      ),
    );
  }
}

class UpdateEventUseCase {
  const UpdateEventUseCase(this._repository);

  final EventRepository _repository;

  Future<Event> call(UpdateEventParams params) {
    final trimmedBanner = params.bannerUrl?.trim();
    return _repository.updateEvent(
      UpdateEventParams(
        eventId: params.eventId,
        title: params.title?.trim(),
        description: params.description?.trim(),
        category: params.category,
        venue: params.venue?.trim(),
        startTime: params.startTime?.toUtc(),
        endTime: params.endTime?.toUtc(),
        clearEndTime: params.clearEndTime,
        capacity: params.capacity,
        bannerUrl:
            (trimmedBanner == null || trimmedBanner.isEmpty)
                ? null
                : trimmedBanner,
        clearBannerUrl: params.clearBannerUrl,
        status: params.status,
      ),
    );
  }
}

class CancelEventUseCase {
  const CancelEventUseCase(this._repository);

  final EventRepository _repository;

  Future<Event> call(String eventId) => _repository.cancelEvent(eventId);
}

class DeleteEventUseCase {
  const DeleteEventUseCase(this._repository);

  final EventRepository _repository;

  Future<void> call(String eventId) => _repository.deleteEvent(eventId);
}
