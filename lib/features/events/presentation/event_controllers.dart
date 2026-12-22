import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:eventpass/features/auth/presentation/auth_controller.dart';
import 'package:eventpass/features/events/application/event_repository.dart';
import 'package:eventpass/features/events/application/event_use_cases.dart';
import 'package:eventpass/features/events/data/event_repository_impl.dart';
import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/events/domain/event_filter.dart';

/// Holds active search and filter criteria for the Event Feed.
class EventFilterController extends Notifier<EventFilter> {
  @override
  EventFilter build() => const EventFilter();

  void setQuery(String query) {
    if (state.query == query) return;
    state = state.copyWith(query: query);
  }

  void selectCategory(EventCategory? category) {
    if (category == null || state.category == category) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(category: category);
    }
  }

  void setDatePreset(EventDatePreset preset) {
    state = state.copyWith(datePreset: preset);
  }

  void toggleAvailableOnly() {
    state = state.copyWith(availableOnly: !state.availableOnly);
  }

  void clearAll() {
    state = const EventFilter();
  }
}

final eventFilterProvider =
    NotifierProvider<EventFilterController, EventFilter>(
      EventFilterController.new,
    );

/// Loads the filtered public event discovery feed and silently polls for
/// updates from other devices.
class EventFeedController extends AsyncNotifier<List<Event>> {
  @override
  Future<List<Event>> build() {
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    final filter = ref.watch(eventFilterProvider);
    final useCase = GetEventsUseCase(ref.watch(eventRepositoryProvider));

    if (userId != null) {
      final timer = Timer.periodic(
        const Duration(seconds: 8),
        (_) => silentRefresh(),
      );
      ref.onDispose(timer.cancel);
    }

    return useCase(filter: filter);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      final filter = ref.read(eventFilterProvider);
      return GetEventsUseCase(ref.read(eventRepositoryProvider))(filter: filter);
    });
  }

  Future<void> silentRefresh() async {
    if (ref.read(authControllerProvider).user?.id == null) return;
    try {
      final filter = ref.read(eventFilterProvider);
      final events = await GetEventsUseCase(
        ref.read(eventRepositoryProvider),
      )(filter: filter);
      if (ref.mounted) {
        state = AsyncData(events);
      }
    } catch (_) {
      // Ignore background refresh errors so existing UI stays intact.
    }
  }
}

final eventFeedProvider =
    AsyncNotifierProvider<EventFeedController, List<Event>>(
      EventFeedController.new,
    );

/// Loads all events owned by the currently authenticated organizer.
/// Scoped to the active organizer ID so switching accounts never leaks events.
class OrganizerEventsController extends AsyncNotifier<List<Event>> {
  @override
  Future<List<Event>> build() async {
    final userId = ref.watch(
      authControllerProvider.select((s) => s.user?.id),
    );
    final isOrganizer = ref.watch(
      authControllerProvider.select((s) => s.isOrganizer),
    );
    if (userId == null || !isOrganizer) {
      return const [];
    }

    final timer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => silentRefresh(),
    );
    ref.onDispose(timer.cancel);

    final useCase = GetMyEventsUseCase(ref.watch(eventRepositoryProvider));
    return useCase();
  }

  Future<void> refresh() async {
    final auth = ref.read(authControllerProvider);
    if (auth.user?.id == null || !auth.isOrganizer) {
      state = const AsyncData([]);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => GetMyEventsUseCase(ref.read(eventRepositoryProvider))(),
    );
  }

  Future<void> silentRefresh() async {
    final auth = ref.read(authControllerProvider);
    if (auth.user?.id == null || !auth.isOrganizer) return;
    try {
      final events = await GetMyEventsUseCase(
        ref.read(eventRepositoryProvider),
      )();
      if (ref.mounted) {
        state = AsyncData(events);
      }
    } catch (_) {
      // Ignore background refresh errors so existing UI stays intact.
    }
  }
}

final organizerEventsProvider =
    AsyncNotifierProvider<OrganizerEventsController, List<Event>>(
      OrganizerEventsController.new,
    );

/// Fetches a single event by ID for the Event Details & Edit Event screens.
final eventDetailsProvider = FutureProvider.autoDispose.family<Event, String>((
  ref,
  eventId,
) {
  final useCase = GetEventByIdUseCase(ref.watch(eventRepositoryProvider));
  return useCase(eventId);
});

/// Handles create, update, cancel, and delete mutations and keeps feed,
/// organizer dashboard, and event details providers fresh.
class EventMutationController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<Event?> createEvent(CreateEventParams params) async {
    state = const AsyncLoading();
    try {
      final created = await CreateEventUseCase(
        ref.read(eventRepositoryProvider),
      )(params);
      _invalidateLists();
      if (ref.mounted) {
        state = const AsyncData(null);
      }
      return created;
    } catch (err, st) {
      if (ref.mounted) {
        state = AsyncError(err, st);
      }
      return null;
    }
  }

  Future<Event?> updateEvent(UpdateEventParams params) async {
    state = const AsyncLoading();
    try {
      final updated = await UpdateEventUseCase(
        ref.read(eventRepositoryProvider),
      )(params);
      _invalidateLists(eventId: params.eventId);
      if (ref.mounted) {
        state = const AsyncData(null);
      }
      return updated;
    } catch (err, st) {
      if (ref.mounted) {
        state = AsyncError(err, st);
      }
      return null;
    }
  }

  Future<Event?> cancelEvent(String eventId) async {
    state = const AsyncLoading();
    try {
      final cancelled = await CancelEventUseCase(
        ref.read(eventRepositoryProvider),
      )(eventId);
      _invalidateLists(eventId: eventId);
      if (ref.mounted) {
        state = const AsyncData(null);
      }
      return cancelled;
    } catch (err, st) {
      if (ref.mounted) {
        state = AsyncError(err, st);
      }
      return null;
    }
  }

  Future<bool> deleteEvent(String eventId) async {
    state = const AsyncLoading();
    try {
      await DeleteEventUseCase(ref.read(eventRepositoryProvider))(eventId);
      _invalidateLists(eventId: eventId);
      if (ref.mounted) {
        state = const AsyncData(null);
      }
      return true;
    } catch (err, st) {
      if (ref.mounted) {
        state = AsyncError(err, st);
      }
      return false;
    }
  }

  void _invalidateLists({String? eventId}) {
    ref.invalidate(eventFeedProvider);
    ref.invalidate(organizerEventsProvider);
    if (eventId != null) {
      ref.invalidate(eventDetailsProvider(eventId));
    }
  }
}

final eventMutationControllerProvider =
    NotifierProvider<EventMutationController, AsyncValue<void>>(
      EventMutationController.new,
    );
