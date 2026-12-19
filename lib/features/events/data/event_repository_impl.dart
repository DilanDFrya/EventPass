import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:eventpass/features/auth/presentation/auth_controller.dart';
import 'package:eventpass/features/events/application/event_repository.dart';
import 'package:eventpass/features/events/data/event_dto.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/events/domain/event_exception.dart';
import 'package:eventpass/features/events/domain/event_filter.dart';
import 'package:eventpass/shared/network/circuit_breaker.dart';
import 'package:eventpass/shared/network/dio_client.dart';
import 'package:eventpass/shared/storage/local_db.dart';

/// Offline-first implementation of [EventRepository] backed by [Dio] and
/// SQLite ([LocalDb]). Falls back cleanly to cached events when offline or
/// when the circuit breaker is open.
class EventRepositoryImpl implements EventRepository {
  EventRepositoryImpl({
    required this._dio,
    this._localDb,
    this._onOfflineStateChanged,
    this._currentUserId,
  });

  final Dio _dio;
  final LocalDb? _localDb;
  final void Function(bool isOffline)? _onOfflineStateChanged;
  final String? Function()? _currentUserId;

  bool _isConnectivityError(DioException err) {
    return err.error is CircuitBreakerOpenException ||
        err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError;
  }

  @override
  Future<List<Event>> getEvents({
    EventFilter filter = const EventFilter(),
  }) async {
    final range = filter.computeDateRange();
    final queryParams = <String, dynamic>{
      if (filter.query.trim().isNotEmpty) 'q': filter.query.trim(),
      if (filter.category != null) 'category': filter.category!.apiValue,
      if (range.from != null) 'date_from': range.from!.toIso8601String(),
      if (range.to != null) 'date_to': range.to!.toIso8601String(),
      if (filter.availableOnly) 'available_only': true,
      if (filter.includeCancelled) 'include_cancelled': true,
    };

    try {
      final response = await _dio.get<List<dynamic>>(
        '/events',
        queryParameters: queryParams,
      );
      final items = response.data ?? const [];
      final events = items
          .whereType<Map<String, dynamic>>()
          .map((json) => EventDto.fromJson(json).toDomain())
          .toList();
      _onOfflineStateChanged?.call(false);
      await _localDb?.upsertEvents(events);
      return events;
    } on DioException catch (err) {
      if (_isConnectivityError(err) && _localDb != null) {
        _onOfflineStateChanged?.call(true);
        return _localDb.getCachedEvents(filter: filter);
      }
      throw _mapDioError(err, fallbackMessage: 'Unable to load events.');
    }
  }

  @override
  Future<List<Event>> getMyEvents() async {
    try {
      final response = await _dio.get<List<dynamic>>('/events/mine');
      final items = response.data ?? const [];
      final events = items
          .whereType<Map<String, dynamic>>()
          .map((json) => EventDto.fromJson(json).toDomain())
          .toList();
      _onOfflineStateChanged?.call(false);
      await _localDb?.upsertEvents(events);
      return events;
    } on DioException catch (err) {
      if (_isConnectivityError(err) && _localDb != null) {
        _onOfflineStateChanged?.call(true);
        return _localDb.getCachedEvents(
          filter: const EventFilter(includeCancelled: true),
          organizerId: _currentUserId?.call(),
        );
      }
      throw _mapDioError(
        err,
        fallbackMessage: 'Unable to load your organizer events.',
      );
    }
  }

  @override
  Future<Event> getEventById(String eventId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/events/$eventId');
      final data = response.data;
      if (data == null) {
        throw const EventException('Empty event response from server.');
      }
      final event = EventDto.fromJson(data).toDomain();
      _onOfflineStateChanged?.call(false);
      await _localDb?.upsertEvent(event);
      return event;
    } on DioException catch (err) {
      if (_isConnectivityError(err) && _localDb != null) {
        _onOfflineStateChanged?.call(true);
        final cached = await _localDb.getCachedEventById(eventId);
        if (cached != null) return cached;
      }
      throw _mapDioError(err, fallbackMessage: 'Unable to load event details.');
    }
  }

  @override
  Future<Event> createEvent(CreateEventParams params) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/events',
        data: {
          'title': params.title,
          'description': params.description,
          'category': params.category.apiValue,
          'venue': params.venue,
          'start_time': params.startTime.toUtc().toIso8601String(),
          if (params.endTime != null)
            'end_time': params.endTime!.toUtc().toIso8601String(),
          'capacity': params.capacity,
          if (params.bannerUrl != null) 'banner_url': params.bannerUrl,
        },
      );
      final data = response.data;
      if (data == null) {
        throw const EventException('Empty response after creating event.');
      }
      final created = EventDto.fromJson(data).toDomain();
      await _localDb?.upsertEvent(created);
      return created;
    } on DioException catch (err) {
      throw _mapDioError(err, fallbackMessage: 'Unable to create event.');
    }
  }

  @override
  Future<Event> updateEvent(UpdateEventParams params) async {
    final payload = <String, dynamic>{
      'title': ?params.title,
      'description': ?params.description,
      if (params.category != null) 'category': params.category!.apiValue,
      'venue': ?params.venue,
      if (params.startTime != null)
        'start_time': params.startTime!.toUtc().toIso8601String(),
      if (params.clearEndTime)
        'end_time': null
      else if (params.endTime != null)
        'end_time': params.endTime!.toUtc().toIso8601String(),
      'capacity': ?params.capacity,
      if (params.clearBannerUrl)
        'banner_url': null
      else if (params.bannerUrl != null)
        'banner_url': params.bannerUrl,
      if (params.status != null) 'status': params.status!.apiValue,
    };

    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/events/${params.eventId}',
        data: payload,
      );
      final data = response.data;
      if (data == null) {
        throw const EventException('Empty response after updating event.');
      }
      final updated = EventDto.fromJson(data).toDomain();
      await _localDb?.upsertEvent(updated);
      return updated;
    } on DioException catch (err) {
      throw _mapDioError(err, fallbackMessage: 'Unable to update event.');
    }
  }

  @override
  Future<Event> cancelEvent(String eventId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/events/$eventId/cancel',
      );
      final data = response.data;
      if (data == null) {
        throw const EventException('Empty response after cancelling event.');
      }
      final cancelled = EventDto.fromJson(data).toDomain();
      await _localDb?.upsertEvent(cancelled);
      return cancelled;
    } on DioException catch (err) {
      throw _mapDioError(err, fallbackMessage: 'Unable to cancel event.');
    }
  }

  @override
  Future<void> deleteEvent(String eventId) async {
    try {
      await _dio.delete<void>('/events/$eventId');
      await _localDb?.deleteCachedEvent(eventId);
    } on DioException catch (err) {
      throw _mapDioError(err, fallbackMessage: 'Unable to delete event.');
    }
  }

  EventException _mapDioError(
    DioException err, {
    required String fallbackMessage,
  }) {
    final statusCode = err.response?.statusCode;
    final data = err.response?.data;
    if (data is Map<String, dynamic>) {
      final serverMessage = data['message'] ?? data['error'];
      if (serverMessage is String && serverMessage.trim().isNotEmpty) {
        return EventException(serverMessage.trim(), statusCode: statusCode);
      }
    }

    if (err.error is CircuitBreakerOpenException) {
      return EventException(
        (err.error as CircuitBreakerOpenException).message,
        statusCode: statusCode,
      );
    }

    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout) {
      return EventException(
        'Connection timed out. Please try again.',
        statusCode: statusCode,
      );
    }

    if (err.type == DioExceptionType.connectionError) {
      return EventException(
        'Cannot reach the server. Check your internet connection.',
        statusCode: statusCode,
      );
    }

    return EventException(fallbackMessage, statusCode: statusCode);
  }
}

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  return EventRepositoryImpl(
    dio: ref.watch(dioProvider),
    localDb: ref.watch(localDbProvider),
    currentUserId: () => ref.read(authControllerProvider).user?.id,
  );
});
