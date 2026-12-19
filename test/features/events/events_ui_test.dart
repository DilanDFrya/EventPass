import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eventpass/app/bootstrap.dart';
import 'package:eventpass/features/auth/application/auth_repository.dart';
import 'package:eventpass/features/auth/data/api_auth_repository.dart';
import 'package:eventpass/features/auth/domain/role.dart';
import 'package:eventpass/features/auth/domain/user.dart';
import 'package:eventpass/features/events/application/event_repository.dart';
import 'package:eventpass/features/events/data/event_repository_impl.dart';
import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/events/domain/event_filter.dart';
import 'package:eventpass/features/events/presentation/create_event_page.dart';
import 'package:eventpass/features/events/presentation/organizer_dashboard_page.dart';
import 'package:eventpass/features/tickets/application/ticket_repository.dart';
import 'package:eventpass/features/tickets/data/ticket_repository_impl.dart';
import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';
import 'package:eventpass/shared/storage/local_db.dart';
import 'package:eventpass/shared/storage/outbox_service.dart';
import 'package:eventpass/shared/storage/prefs_service.dart';

class _EmptyTicketRepo implements TicketRepository {
  @override
  Future<Ticket> bookTicket(String eventId) => throw UnimplementedError();

  @override
  Future<List<Ticket>> getMyTickets() async => const [];

  @override
  Future<Ticket> getTicketById(String ticketId) => throw UnimplementedError();

  @override
  Future<Ticket> cancelTicket(String ticketId) => throw UnimplementedError();

  @override
  Future<CheckInResult> checkInByQr({
    required String qrCode,
    String? eventId,
  }) => throw UnimplementedError();
}

class _StubAuthRepo implements AuthRepository {
  _StubAuthRepo(this.user);

  final User user;

  @override
  Future<User?> restoreSession() async => user;

  @override
  Future<User> login({required String email, required String password}) async =>
      user;

  @override
  Future<User> register({
    required String name,
    required String email,
    required String password,
    required Role role,
    String? department,
  }) async => user;

  @override
  Future<User> updateProfile({
    required String name,
    String? department,
    String? photoUrl,
  }) async => user;

  @override
  Future<void> logout() async {}
}

class _InMemoryEventRepo implements EventRepository {
  _InMemoryEventRepo(this._events);

  final List<Event> _events;

  @override
  Future<List<Event>> getEvents({
    EventFilter filter = const EventFilter(),
  }) async {
    return _events.where((e) {
      if (!filter.includeCancelled && e.isCancelled) return false;
      if (filter.category != null && e.category != filter.category) return false;
      if (filter.availableOnly && e.isSoldOut) return false;
      final q = filter.query.trim().toLowerCase();
      if (q.isNotEmpty &&
          !e.title.toLowerCase().contains(q) &&
          !e.venue.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<List<Event>> getMyEvents() async => List.of(_events);

  @override
  Future<Event> getEventById(String eventId) async =>
      _events.firstWhere((e) => e.id == eventId);

  @override
  Future<Event> createEvent(CreateEventParams params) async {
    final created = Event(
      id: 'ev-${_events.length + 1}',
      title: params.title,
      description: params.description,
      category: params.category,
      venue: params.venue,
      startTime: params.startTime,
      endTime: params.endTime,
      capacity: params.capacity,
      bookedCount: 0,
      status: EventStatus.active,
      organizerId: 'org-1',
      organizerName: 'Sara Organizer',
    );
    _events.add(created);
    return created;
  }

  @override
  Future<Event> updateEvent(UpdateEventParams params) async {
    final index = _events.indexWhere((e) => e.id == params.eventId);
    final updated = _events[index].copyWith(
      title: params.title,
      description: params.description,
      venue: params.venue,
      capacity: params.capacity,
      category: params.category,
    );
    _events[index] = updated;
    return updated;
  }

  @override
  Future<Event> cancelEvent(String eventId) async {
    final index = _events.indexWhere((e) => e.id == eventId);
    final cancelled = _events[index].copyWith(status: EventStatus.cancelled);
    _events[index] = cancelled;
    return cancelled;
  }

  @override
  Future<void> deleteEvent(String eventId) async {
    _events.removeWhere((e) => e.id == eventId);
  }
}

Future<PrefsService> _prefs() async {
  SharedPreferences.setMockInitialValues({
    'theme_mode': 'light',
    'locale_code': 'en',
  });
  return PrefsService(await SharedPreferences.getInstance());
}

List<Event> _seedEvents() => [
  Event(
    id: 'ev-1',
    title: 'Flutter Lab',
    description: 'Build apps with Flutter and Riverpod.',
    category: EventCategory.workshops,
    venue: 'Lab 204',
    startTime: DateTime.now().add(const Duration(hours: 4)),
    capacity: 40,
    bookedCount: 10,
    status: EventStatus.active,
    organizerId: 'org-1',
    organizerName: 'Sara Organizer',
    organizerDepartment: 'CS',
  ),
  Event(
    id: 'ev-2',
    title: 'Campus Football Cup',
    description: 'Annual evening tournament on Field 1.',
    category: EventCategory.sports,
    venue: 'Field 1',
    startTime: DateTime.now().add(const Duration(days: 2)),
    capacity: 20,
    bookedCount: 20,
    status: EventStatus.active,
    organizerId: 'org-1',
    organizerName: 'Sara Organizer',
  ),
];

void main() {
  testWidgets('attendee browses, filters by category, and opens Event Details', (
    WidgetTester tester,
  ) async {
    final prefsService = await _prefs();
    final eventRepo = _InMemoryEventRepo(_seedEvents());
    const attendee = User(
      id: 'att-1',
      name: 'Alan Student',
      email: 'alan@campus.edu',
      role: Role.attendee,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsServiceProvider.overrideWithValue(prefsService),
          localDbProvider.overrideWithValue(LocalDb.inMemory()),
          connectivityStreamProvider.overrideWithValue(const Stream.empty()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo(attendee)),
          eventRepositoryProvider.overrideWithValue(eventRepo),
          ticketRepositoryProvider.overrideWithValue(_EmptyTicketRepo()),
        ],
        child: const EventPassApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Flutter Lab'), findsOneWidget);
    expect(find.text('Campus Football Cup'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Workshops'));
    await tester.pumpAndSettle();

    expect(find.text('Flutter Lab'), findsOneWidget);
    expect(find.text('Campus Football Cup'), findsNothing);

    await tester.tap(find.text('Flutter Lab'));
    await tester.pumpAndSettle();

    expect(find.text('Event Details'), findsOneWidget);
    expect(find.text('Lab 204'), findsOneWidget);
    expect(find.text('Book Ticket'), findsOneWidget);
    expect(find.text('Edit Event'), findsNothing);
  });

  testWidgets('organizer creates a new event with validation on dashboard', (
    WidgetTester tester,
  ) async {
    final prefsService = await _prefs();
    final eventRepo = _InMemoryEventRepo(_seedEvents());
    const organizer = User(
      id: 'org-1',
      name: 'Sara Organizer',
      email: 'sara@campus.edu',
      role: Role.organizer,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsServiceProvider.overrideWithValue(prefsService),
          localDbProvider.overrideWithValue(LocalDb.inMemory()),
          connectivityStreamProvider.overrideWithValue(const Stream.empty()),
          authRepositoryProvider.overrideWithValue(_StubAuthRepo(organizer)),
          eventRepositoryProvider.overrideWithValue(eventRepo),
          ticketRepositoryProvider.overrideWithValue(_EmptyTicketRepo()),
        ],
        child: const EventPassApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Organizer'));
    await tester.pumpAndSettle();

    expect(find.text('Organizer Dashboard'), findsOneWidget);
    expect(find.text('Flutter Lab'), findsOneWidget);

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Create Event'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Event title'),
      'Security Talk',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Venue'),
      'Main Hall',
    );
    final formScrollable = find
        .descendant(
          of: find.byType(CreateEventPage),
          matching: find.byType(Scrollable),
        )
        .first;
    final descriptionField = find.widgetWithText(TextFormField, 'Description');
    await tester.scrollUntilVisible(
      descriptionField,
      200,
      scrollable: formScrollable,
    );
    await tester.enterText(
      descriptionField,
      'Practical mobile TLS and JWT security seminar.',
    );

    final publishButton = find.widgetWithText(FilledButton, 'Publish Event');
    await tester.scrollUntilVisible(
      publishButton,
      200,
      scrollable: formScrollable,
    );
    await tester.tap(publishButton);
    await tester.pumpAndSettle();

    expect(find.text('Organizer Dashboard'), findsOneWidget);
    final dashboardScrollable = find
        .descendant(
          of: find.byType(OrganizerDashboardPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Security Talk'),
      200,
      scrollable: dashboardScrollable,
    );
    expect(find.text('Security Talk'), findsOneWidget);
  });
}
