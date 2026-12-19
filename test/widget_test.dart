import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eventpass/app/bootstrap.dart';
import 'package:eventpass/app/router.dart';
import 'package:eventpass/features/auth/application/auth_repository.dart';
import 'package:eventpass/features/auth/data/api_auth_repository.dart';
import 'package:eventpass/features/auth/domain/role.dart';
import 'package:eventpass/features/auth/domain/user.dart';
import 'package:eventpass/features/events/application/event_repository.dart';
import 'package:eventpass/features/events/data/event_repository_impl.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/events/domain/event_filter.dart';
import 'package:eventpass/features/tickets/application/ticket_repository.dart';
import 'package:eventpass/features/tickets/data/ticket_repository_impl.dart';
import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';
import 'package:eventpass/shared/storage/local_db.dart';
import 'package:eventpass/shared/storage/outbox_service.dart';
import 'package:eventpass/shared/storage/prefs_service.dart';

class _EmptyTicketRepository implements TicketRepository {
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

class _EmptyEventRepository implements EventRepository {
  @override
  Future<List<Event>> getEvents({
    EventFilter filter = const EventFilter(),
  }) async => const [];

  @override
  Future<List<Event>> getMyEvents() async => const [];

  @override
  Future<Event> getEventById(String eventId) =>
      throw UnimplementedError();

  @override
  Future<Event> createEvent(CreateEventParams params) =>
      throw UnimplementedError();

  @override
  Future<Event> updateEvent(UpdateEventParams params) =>
      throw UnimplementedError();

  @override
  Future<Event> cancelEvent(String eventId) =>
      throw UnimplementedError();

  @override
  Future<void> deleteEvent(String eventId) async {}
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.initialUser});

  User? initialUser;
  bool loggedOut = false;

  @override
  Future<User?> restoreSession() async => initialUser;

  @override
  Future<User> login({
    required String email,
    required String password,
  }) async {
    final user = User(
      id: 'u-1',
      name: 'Test User',
      email: email,
      role: email.contains('org') ? Role.organizer : Role.attendee,
      department: 'Computer Science',
    );
    initialUser = user;
    return user;
  }

  @override
  Future<User> register({
    required String name,
    required String email,
    required String password,
    required Role role,
    String? department,
  }) async {
    final user = User(
      id: 'u-2',
      name: name,
      email: email,
      role: role,
      department: department,
    );
    initialUser = user;
    return user;
  }

  @override
  Future<User> updateProfile({
    required String name,
    String? department,
    String? photoUrl,
  }) async {
    final updated = initialUser!.copyWith(
      name: name,
      department: department,
      clearDepartment: department == null || department.isEmpty,
      photoUrl: photoUrl,
    );
    initialUser = updated;
    return updated;
  }

  @override
  Future<void> logout() async {
    loggedOut = true;
    initialUser = null;
  }
}

Future<PrefsService> _createPrefsService([
  Map<String, Object> initialValues = const {},
]) async {
  SharedPreferences.setMockInitialValues(initialValues);
  final prefs = await SharedPreferences.getInstance();
  return PrefsService(prefs);
}

void main() {
  group('PrefsService', () {
    test('returns defaults when empty', () async {
      final service = await _createPrefsService();

      expect(service.getThemeMode(), ThemeMode.system);
      expect(service.getLocale(), const Locale('en'));
    });

    test('persists theme mode and locale changes', () async {
      final service = await _createPrefsService();

      await service.setThemeMode(ThemeMode.dark);
      await service.setLocale(const Locale('ku'));

      expect(service.getThemeMode(), ThemeMode.dark);
      expect(service.getLocale(), const Locale('ku'));
    });

    test('falls back to English for unsupported locale codes', () async {
      final service = await _createPrefsService({'locale_code': 'fr'});

      expect(service.getLocale(), const Locale('en'));
    });
  });

  group('Phase 2 Auth & Role-Based Navigation', () {
    testWidgets('redirects unauthenticated users to Login and validates input', (
      WidgetTester tester,
    ) async {
      final prefsService = await _createPrefsService({
        'theme_mode': 'light',
        'locale_code': 'en',
      });
      final fakeAuth = _FakeAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            prefsServiceProvider.overrideWithValue(prefsService),
            localDbProvider.overrideWithValue(LocalDb.inMemory()),
            connectivityStreamProvider.overrideWithValue(const Stream.empty()),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            eventRepositoryProvider.overrideWithValue(_EmptyEventRepository()),
            ticketRepositoryProvider.overrideWithValue(_EmptyTicketRepository()),
          ],
          child: const EventPassApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign In'), findsWidgets);
      expect(find.text('Create Account'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(find.text('Please enter your password.'), findsOneWidget);
    });

    testWidgets('attendee sees 3 tabs, toggles theme, switches RTL, and cannot enter /organizer', (
      WidgetTester tester,
    ) async {
      final prefsService = await _createPrefsService({
        'theme_mode': 'light',
        'locale_code': 'en',
      });
      const attendee = User(
        id: 'u-10',
        name: 'Sara Noor',
        email: 'sara@campus.edu',
        role: Role.attendee,
        department: 'Physics',
      );
      final fakeAuth = _FakeAuthRepository(initialUser: attendee);

      final container = ProviderContainer(
        overrides: [
          prefsServiceProvider.overrideWithValue(prefsService),
          localDbProvider.overrideWithValue(LocalDb.inMemory()),
          connectivityStreamProvider.overrideWithValue(const Stream.empty()),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          eventRepositoryProvider.overrideWithValue(_EmptyEventRepository()),
          ticketRepositoryProvider.overrideWithValue(_EmptyTicketRepository()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const EventPassApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Discover'), findsWidgets);
      expect(find.text('My Tickets'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Organizer'), findsNothing);

      container.read(routerProvider).go(AppRoutes.organizer);
      await tester.pumpAndSettle();
      expect(
        container.read(routerProvider).routeInformationProvider.value.uri.path,
        AppRoutes.discover,
      );

      await tester.tap(find.byTooltip('Toggle theme'));
      await tester.pumpAndSettle();
      expect(prefsService.getThemeMode(), ThemeMode.dark);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Sara Noor'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('Appearance'))),
        TextDirection.ltr,
      );

      await tester.scrollUntilVisible(find.text('کوردی (RTL)'), 150);
      await tester.tap(find.text('کوردی (RTL)'));
      await tester.pumpAndSettle();
      expect(prefsService.getLocale(), const Locale('ku'));
      expect(
        Directionality.of(tester.element(find.text('ڕووکار'))),
        TextDirection.rtl,
      );

      await tester.scrollUntilVisible(find.text('العربية (RTL)'), 150);
      await tester.tap(find.text('العربية (RTL)'));
      await tester.pumpAndSettle();
      expect(prefsService.getLocale(), const Locale('ar'));
      expect(
        Directionality.of(tester.element(find.text('المظهر'))),
        TextDirection.rtl,
      );
    });

    testWidgets('organizer sees Organizer tab, edits profile, and logs out to Login', (
      WidgetTester tester,
    ) async {
      final prefsService = await _createPrefsService({
        'theme_mode': 'light',
        'locale_code': 'en',
      });
      const organizer = User(
        id: 'u-20',
        name: 'Alan Karim',
        email: 'alan@campus.edu',
        role: Role.organizer,
        department: 'CS Dept',
      );
      final fakeAuth = _FakeAuthRepository(initialUser: organizer);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            prefsServiceProvider.overrideWithValue(prefsService),
            localDbProvider.overrideWithValue(LocalDb.inMemory()),
            connectivityStreamProvider.overrideWithValue(const Stream.empty()),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            eventRepositoryProvider.overrideWithValue(_EmptyEventRepository()),
            ticketRepositoryProvider.overrideWithValue(_EmptyTicketRepository()),
          ],
          child: const EventPassApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Organizer'), findsOneWidget);

      await tester.tap(find.text('Organizer'));
      await tester.pumpAndSettle();
      expect(find.text('Organizer Dashboard'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Alan Karim'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit Profile'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full name'),
        'Alan K.',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Alan K.'), findsOneWidget);

      final logoutButton = find.widgetWithText(OutlinedButton, 'Log Out');
      await tester.scrollUntilVisible(logoutButton, 200);
      await tester.tap(logoutButton);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Log Out'));
      await tester.pumpAndSettle();

      expect(fakeAuth.loggedOut, isTrue);
      expect(find.text('Create Account'), findsOneWidget);
    });
  });
}
