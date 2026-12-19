import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import 'package:eventpass/features/events/application/event_repository.dart';
import 'package:eventpass/features/events/data/event_repository_impl.dart';
import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/events/domain/event_exception.dart';
import 'package:eventpass/features/events/domain/event_filter.dart';

Map<String, dynamic> _eventJson({
  String id = 'ev-1',
  String title = 'AI Summit',
  String category = 'tech',
  String status = 'active',
  int capacity = 100,
  int bookedCount = 25,
}) {
  return {
    'id': id,
    'title': title,
    'description': 'A deep dive into mobile AI and FastAPI.',
    'category': category,
    'venue': 'Hall A',
    'start_time': '2026-12-22T10:00:00Z',
    'end_time': '2026-12-22T12:00:00Z',
    'capacity': capacity,
    'booked_count': bookedCount,
    'banner_url': null,
    'status': status,
    'organizer_id': 'org-1',
    'organizer_name': 'Sara Organizer',
    'organizer_department': 'Computer Science',
    'created_at': '2026-12-19T10:00:00Z',
    'updated_at': '2026-12-19T10:00:00Z',
  };
}

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late EventRepositoryImpl repository;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    repository = EventRepositoryImpl(dio: dio);
  });

  test('getEvents parses DTOs and sends search/category/availability params', () async {
    adapter.onGet(
      '/events',
      (server) => server.reply(200, [_eventJson()]),
      queryParameters: {
        'q': 'summit',
        'category': 'tech',
        'available_only': true,
      },
    );

    final events = await repository.getEvents(
      filter: const EventFilter(
        query: 'summit',
        category: EventCategory.tech,
        availableOnly: true,
      ),
    );

    expect(events, hasLength(1));
    expect(events.first.title, 'AI Summit');
    expect(events.first.category, EventCategory.tech);
    expect(events.first.remainingSeats, 75);
    expect(events.first.organizerName, 'Sara Organizer');
  });

  test('getMyEvents returns organizer events including cancelled', () async {
    adapter.onGet(
      '/events/mine',
      (server) => server.reply(200, [
        _eventJson(id: 'ev-1'),
        _eventJson(id: 'ev-2', status: 'cancelled'),
      ]),
    );

    final events = await repository.getMyEvents();
    expect(events, hasLength(2));
    expect(events.last.status, EventStatus.cancelled);
    expect(events.last.isCancelled, isTrue);
  });

  test('createEvent posts snake_case payload and returns created Event', () async {
    final start = DateTime.utc(2026, 12, 25, 14);
    adapter.onPost(
      '/events',
      (server) => server.reply(201, _eventJson(id: 'ev-new', title: 'Dart Lab')),
      data: {
        'title': 'Dart Lab',
        'description': 'Hands-on Dart and Riverpod session.',
        'category': 'workshops',
        'venue': 'Lab 101',
        'start_time': start.toIso8601String(),
        'capacity': 40,
      },
    );

    final created = await repository.createEvent(
      CreateEventParams(
        title: 'Dart Lab',
        description: 'Hands-on Dart and Riverpod session.',
        category: EventCategory.workshops,
        venue: 'Lab 101',
        startTime: start,
        capacity: 40,
      ),
    );

    expect(created.id, 'ev-new');
    expect(created.title, 'Dart Lab');
  });

  test('cancelEvent and deleteEvent succeed, errors map to EventException', () async {
    adapter.onPost(
      '/events/ev-1/cancel',
      (server) => server.reply(200, _eventJson(status: 'cancelled')),
    );
    final cancelled = await repository.cancelEvent('ev-1');
    expect(cancelled.isCancelled, isTrue);

    adapter.onDelete('/events/ev-1', (server) => server.reply(204, null));
    await repository.deleteEvent('ev-1');

    adapter.onGet(
      '/events/missing',
      (server) => server.reply(404, {'message': 'Event not found.'}),
    );
    await expectLater(
      repository.getEventById('missing'),
      throwsA(
        isA<EventException>()
            .having((e) => e.statusCode, 'statusCode', 404)
            .having((e) => e.message, 'message', 'Event not found.'),
      ),
    );
  });
}
