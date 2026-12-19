import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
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
import 'package:eventpass/features/tickets/application/ticket_repository.dart';
import 'package:eventpass/features/tickets/data/ticket_repository_impl.dart';
import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/check_in_status.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';
import 'package:eventpass/features/tickets/presentation/ticket_qr_page.dart';
import 'package:eventpass/shared/storage/local_db.dart';
import 'package:eventpass/shared/storage/outbox_service.dart';
import 'package:eventpass/shared/storage/prefs_service.dart';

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
  }) async => List.of(_events);

  @override
  Future<List<Event>> getMyEvents() async => List.of(_events);

  @override
  Future<Event> getEventById(String eventId) async =>
      _events.firstWhere((e) => e.id == eventId);

  @override
  Future<Event> createEvent(CreateEventParams params) =>
      throw UnimplementedError();

  @override
  Future<Event> updateEvent(UpdateEventParams params) =>
      throw UnimplementedError();

  @override
  Future<Event> cancelEvent(String eventId) => throw UnimplementedError();

  @override
  Future<void> deleteEvent(String eventId) async {}
}

class _InMemoryTicketRepo implements TicketRepository {
  _InMemoryTicketRepo(this._events);

  final List<Event> _events;
  final List<Ticket> _tickets = [];

  @override
  Future<Ticket> bookTicket(String eventId) async {
    final idx = _events.indexWhere((e) => e.id == eventId);
    final ev = _events[idx];
    _events[idx] = ev.copyWith(bookedCount: ev.bookedCount + 1);

    final ticket = Ticket(
      id: 't-${_tickets.length + 1}',
      eventId: ev.id,
      userId: 'att-1',
      attendeeName: 'Alan Student',
      attendeeEmail: 'alan@campus.edu',
      qrCode: 'EP:TEST0001:AABBCCDD1122',
      status: CheckInStatus.booked,
      bookedAt: DateTime.now(),
      eventTitle: ev.title,
      eventCategory: ev.category,
      eventVenue: ev.venue,
      eventStartTime: ev.startTime,
    );
    _tickets.add(ticket);
    return ticket;
  }

  @override
  Future<List<Ticket>> getMyTickets() async => List.of(_tickets);

  @override
  Future<Ticket> getTicketById(String ticketId) async =>
      _tickets.firstWhere((t) => t.id == ticketId);

  @override
  Future<Ticket> cancelTicket(String ticketId) async {
    final idx = _tickets.indexWhere((t) => t.id == ticketId);
    final cancelled = _tickets[idx].copyWith(
      status: CheckInStatus.cancelled,
      cancelledAt: DateTime.now(),
    );
    _tickets[idx] = cancelled;
    return cancelled;
  }

  @override
  Future<CheckInResult> checkInByQr({
    required String qrCode,
    String? eventId,
  }) async {
    final idx = _tickets.indexWhere((t) => t.qrCode == qrCode);
    if (idx < 0) {
      return const CheckInResult(
        outcome: CheckInOutcome.invalid,
        message: 'Invalid QR code.',
      );
    }
    final ticket = _tickets[idx];
    if (ticket.isCheckedIn) {
      return CheckInResult(
        outcome: CheckInOutcome.alreadyCheckedIn,
        message: 'Already scanned.',
        ticket: ticket,
      );
    }
    final updated = ticket.copyWith(
      status: CheckInStatus.checkedIn,
      checkedInAt: DateTime.now(),
    );
    _tickets[idx] = updated;
    return CheckInResult(
      outcome: CheckInOutcome.checkedIn,
      message: 'Checked in successfully.',
      ticket: updated,
    );
  }
}

Future<PrefsService> _prefs() async {
  SharedPreferences.setMockInitialValues({
    'theme_mode': 'light',
    'locale_code': 'en',
  });
  return PrefsService(await SharedPreferences.getInstance());
}

class _SwitchableAuthRepo implements AuthRepository {
  _SwitchableAuthRepo(this._currentUser);

  User? _currentUser;

  @override
  Future<User?> restoreSession() async => _currentUser;

  @override
  Future<User> login({required String email, required String password}) async {
    final user = email.contains('org')
        ? User(
            id: 'org-1',
            name: 'Sara Organizer',
            email: email,
            role: Role.organizer,
          )
        : User(
            id: 'att-1',
            name: 'Alan Student',
            email: email,
            role: Role.attendee,
          );
    _currentUser = user;
    return user;
  }

  @override
  Future<User> register({
    required String name,
    required String email,
    required String password,
    required Role role,
    String? department,
  }) => throw UnimplementedError();

  @override
  Future<User> updateProfile({
    required String name,
    String? department,
    String? photoUrl,
  }) => throw UnimplementedError();

  @override
  Future<void> logout() async {
    _currentUser = null;
  }
}

class _PerUserTicketRepo implements TicketRepository {
  _PerUserTicketRepo(this._currentUserId, this._ticketsByUser);

  final String? Function() _currentUserId;
  final Map<String, List<Ticket>> _ticketsByUser;

  @override
  Future<List<Ticket>> getMyTickets() async {
    final uid = _currentUserId();
    return List.of(_ticketsByUser[uid] ?? const []);
  }

  @override
  Future<Ticket> bookTicket(String eventId) => throw UnimplementedError();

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

void main() {
  testWidgets('switching accounts refreshes My Tickets for the new user', (
    WidgetTester tester,
  ) async {
    final prefsService = await _prefs();
    final authRepo = _SwitchableAuthRepo(
      const User(
        id: 'org-1',
        name: 'Sara Organizer',
        email: 'organizer@eventpass.dev',
        role: Role.organizer,
      ),
    );
    final attendeeTicket = Ticket(
      id: 't-att-1',
      eventId: 'ev-1',
      userId: 'att-1',
      attendeeName: 'Alan Student',
      attendeeEmail: 'attendee@eventpass.dev',
      qrCode: 'EP:ATT1:1234',
      status: CheckInStatus.booked,
      bookedAt: DateTime.now(),
      eventTitle: 'Flutter & Riverpod Architecture Lab',
      eventCategory: EventCategory.workshops,
      eventVenue: 'Lab 204',
      eventStartTime: DateTime.now().add(const Duration(hours: 4)),
    );
    final ticketRepo = _PerUserTicketRepo(
      () => authRepo._currentUser?.id,
      {
        'org-1': const [],
        'att-1': [attendeeTicket],
      },
    );
    final eventRepo = _InMemoryEventRepo(const []);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsServiceProvider.overrideWithValue(prefsService),
          localDbProvider.overrideWithValue(LocalDb.inMemory()),
          connectivityStreamProvider.overrideWithValue(const Stream.empty()),
          authRepositoryProvider.overrideWithValue(authRepo),
          eventRepositoryProvider.overrideWithValue(eventRepo),
          ticketRepositoryProvider.overrideWithValue(ticketRepo),
        ],
        child: const EventPassApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Organizer checks My Tickets -> empty.
    await tester.tap(find.text('My Tickets'));
    await tester.pumpAndSettle();
    expect(find.text('No upcoming tickets'), findsOneWidget);

    // Log out of Organizer.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    final logoutButton = find.widgetWithText(OutlinedButton, 'Log Out');
    await tester.scrollUntilVisible(logoutButton, 200);
    await tester.drag(find.byType(ListView).last, const Offset(0, -140));
    await tester.pumpAndSettle();
    await tester.tap(logoutButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log Out'));
    await tester.pumpAndSettle();

    // Sign in as Attendee -> My Tickets MUST show Attendee's ticket!
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email address'),
      'attendee@eventpass.dev',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'Attendee123!',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('My Tickets'));
    await tester.pumpAndSettle();
    expect(find.text('Flutter & Riverpod Architecture Lab'), findsOneWidget);
    expect(find.text('No upcoming tickets'), findsNothing);
  });

  testWidgets('attendee books ticket, opens QR pass, and cancels booking', (
    WidgetTester tester,
  ) async {
    final prefsService = await _prefs();
    final events = [
      Event(
        id: 'ev-1',
        title: 'Flutter Lab',
        description: 'Build apps with Flutter and QR codes.',
        category: EventCategory.workshops,
        venue: 'Lab 204',
        startTime: DateTime.now().add(const Duration(days: 2)),
        capacity: 10,
        bookedCount: 2,
        status: EventStatus.active,
        organizerId: 'org-1',
        organizerName: 'Sara Organizer',
      ),
    ];
    final eventRepo = _InMemoryEventRepo(events);
    final ticketRepo = _InMemoryTicketRepo(events);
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
          ticketRepositoryProvider.overrideWithValue(ticketRepo),
        ],
        child: const EventPassApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flutter Lab'));
    await tester.pumpAndSettle();

    final detailsScrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .last;
    await tester.scrollUntilVisible(
      find.text('8 seats left'),
      150,
      scrollable: detailsScrollable,
    );
    expect(find.text('8 seats left'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Book Ticket'));
    await tester.pumpAndSettle();

    expect(find.text('7 seats left'), findsOneWidget);
    expect(find.text('View QR'), findsWidgets);

    await tester.tap(find.widgetWithText(SnackBarAction, 'View QR'));
    await tester.pumpAndSettle();

    expect(find.text('Digital Ticket Pass'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('EP:TEST0001:AABBCCDD1122'), findsOneWidget);

    final cancelButton = find.widgetWithText(OutlinedButton, 'Cancel Booking');
    final qrScrollable = find
        .descendant(
          of: find.byType(TicketQrPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      cancelButton,
      200,
      scrollable: qrScrollable,
    );
    await tester.tap(cancelButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('Cancelled'), findsOneWidget);
  });

  testWidgets('organizer dashboard displays live check-in progress bar', (
    WidgetTester tester,
  ) async {
    final prefsService = await _prefs();
    final events = [
      Event(
        id: 'ev-1',
        title: 'AI Summit',
        description: 'Live check-in dashboard test.',
        category: EventCategory.tech,
        venue: 'Main Hall',
        startTime: DateTime.now().add(const Duration(days: 1)),
        capacity: 50,
        bookedCount: 20,
        checkedInCount: 10,
        status: EventStatus.active,
        organizerId: 'org-1',
        organizerName: 'Sara Organizer',
      ),
    ];
    final eventRepo = _InMemoryEventRepo(events);
    final ticketRepo = _InMemoryTicketRepo(events);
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
          ticketRepositoryProvider.overrideWithValue(ticketRepo),
        ],
        child: const EventPassApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Organizer'));
    await tester.pumpAndSettle();

    expect(find.text('Live check-in progress'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('10 / 20 checked in • 20 / 50'), findsOneWidget);
  });
}
