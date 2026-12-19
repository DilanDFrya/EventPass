import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eventpass/app/bootstrap.dart';
import 'package:eventpass/app/router.dart';
import 'package:eventpass/app/theme.dart';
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
import 'package:eventpass/features/tickets/domain/ticket.dart';
import 'package:eventpass/features/tickets/presentation/organizer_scanner_page.dart';
import 'package:eventpass/shared/hardware/biometric_guard.dart';
import 'package:eventpass/shared/storage/local_db.dart';
import 'package:eventpass/shared/storage/outbox_service.dart';
import 'package:eventpass/shared/storage/prefs_service.dart';

class _FakeBiometricGuard extends BiometricGuardService {
  _FakeBiometricGuard(this.shouldAllow);

  bool shouldAllow;
  int calls = 0;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> authenticate({required String reason}) async {
    calls++;
    return shouldAllow;
  }
}

class _FakeAuthRepo implements AuthRepository {
  User? currentUser;

  @override
  Future<User?> restoreSession() async => currentUser;

  @override
  Future<User> login({required String email, required String password}) async {
    final user = User(
      id: 'att-1',
      name: 'Alan Student',
      email: email,
      role: Role.attendee,
    );
    currentUser = user;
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
    currentUser = null;
  }
}

class _FakeEventRepo implements EventRepository {
  final Event _event = Event(
    id: '42',
    title: 'Deep Link Summit',
    description: 'Opening event 42 directly via shareable link.',
    category: EventCategory.tech,
    venue: 'Hall 42',
    startTime: DateTime.now().add(const Duration(days: 3)),
    capacity: 100,
    bookedCount: 12,
    status: EventStatus.active,
    organizerId: 'org-1',
    organizerName: 'Sara Organizer',
  );

  @override
  Future<List<Event>> getEvents({EventFilter filter = const EventFilter()}) async =>
      [_event];

  @override
  Future<List<Event>> getMyEvents() async => [_event];

  @override
  Future<Event> getEventById(String eventId) async => _event;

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

Future<PrefsService> _prefs(String localeCode) async {
  SharedPreferences.setMockInitialValues({
    'theme_mode': 'light',
    'locale_code': localeCode,
  });
  return PrefsService(await SharedPreferences.getInstance());
}

void main() {
  testWidgets('biometric guard locks OrganizerScannerPage until unlocked', (
    WidgetTester tester,
  ) async {
    final guard = _FakeBiometricGuard(false);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          biometricGuardProvider.overrideWithValue(guard),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizationConfig.delegates,
          supportedLocales: AppLocalizationConfig.supportedLocales,
          home: const OrganizerScannerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(guard.calls, 1);
    expect(find.text('Scanner Locked'), findsOneWidget);
    expect(find.text('Unlock Scanner'), findsOneWidget);
  });

  testWidgets('deep link /events/42 is preserved across login redirect', (
    WidgetTester tester,
  ) async {
    final prefs = await _prefs('en');
    final auth = _FakeAuthRepo();
    final container = ProviderContainer(
      overrides: [
        prefsServiceProvider.overrideWithValue(prefs),
        localDbProvider.overrideWithValue(LocalDb.inMemory()),
        connectivityStreamProvider.overrideWithValue(const Stream.empty()),
        authRepositoryProvider.overrideWithValue(auth),
        eventRepositoryProvider.overrideWithValue(_FakeEventRepo()),
        ticketRepositoryProvider.overrideWithValue(_EmptyTicketRepo()),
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

    // Opening deep link while signed out preserves `?next=/events/42`.
    container.read(routerProvider).go('/events/42');
    await tester.pumpAndSettle();
    expect(
      container.read(routerProvider).routeInformationProvider.value.uri.path,
      AppRoutes.login,
    );
    expect(
      container
          .read(routerProvider)
          .routeInformationProvider
          .value
          .uri
          .queryParameters['next'],
      '/events/42',
    );

    // Signing in lands straight on Event Details for event 42.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email address'),
      'alan@campus.edu',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Deep Link Summit'), findsOneWidget);
    expect(find.text('Hall 42'), findsOneWidget);
  });

  test('Phase 6 localization tables provide EN, KU, and AR translations', () {
    final en = AppLocalizations(const Locale('en'));
    final ku = AppLocalizations(const Locale('ku'));
    final ar = AppLocalizations(const Locale('ar'));

    expect(en.unlockScanner, isNotEmpty);
    expect(ku.unlockScanner, isNot(en.unlockScanner));
    expect(ar.unlockScanner, isNot(en.unlockScanner));
    expect(AppLocalizationConfig.isRtl(const Locale('en')), isFalse);
    expect(AppLocalizationConfig.isRtl(const Locale('ku')), isTrue);
    expect(AppLocalizationConfig.isRtl(const Locale('ar')), isTrue);
  });
}
