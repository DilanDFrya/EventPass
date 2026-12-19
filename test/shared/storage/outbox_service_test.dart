import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/events/domain/category.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/tickets/data/ticket_dto.dart';
import 'package:eventpass/features/tickets/data/ticket_repository_impl.dart';
import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/check_in_status.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';
import 'package:eventpass/shared/storage/local_db.dart';
import 'package:eventpass/shared/storage/outbox_service.dart';
import 'package:eventpass/shared/ui/offline_banner.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

Ticket _sampleTicket({CheckInStatus status = CheckInStatus.booked}) => Ticket(
  id: 't-100',
  eventId: 'ev-1',
  userId: 'att-1',
  attendeeName: 'Alan Student',
  attendeeEmail: 'alan@campus.edu',
  qrCode: 'EP:T100:AABBCC',
  status: status,
  bookedAt: DateTime.utc(2026, 12, 19, 10),
  eventTitle: 'Offline Lab',
  eventCategory: EventCategory.tech,
  eventVenue: 'Hall 1',
  eventStartTime: DateTime.utc(2026, 12, 24, 10),
);

Event _sampleEvent() => Event(
  id: 'ev-1',
  title: 'Offline Lab',
  description: 'Testing offline cache and durable outbox sync.',
  category: EventCategory.tech,
  venue: 'Hall 1',
  startTime: DateTime.utc(2026, 12, 24, 10),
  capacity: 20,
  bookedCount: 5,
  status: EventStatus.active,
  organizerId: 'org-1',
  organizerName: 'Sara Org',
);

void main() {
  test('TicketRepository serves cached QR tickets offline and prevents duplicate offline scans', () async {
    final db = LocalDb.inMemory();
    await db.upsertEvent(_sampleEvent());
    await db.upsertTicket(_sampleTicket());

    final offlineDio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
    offlineDio.httpClientAdapter = _StubAdapter((options) async {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'Airplane Mode',
      );
    });

    final repo = TicketRepositoryImpl(dio: offlineDio, localDb: db);

    // Offline wallet reads cached QR code seamlessly.
    final cachedTickets = await repo.getMyTickets();
    expect(cachedTickets, hasLength(1));
    expect(cachedTickets.first.qrCode, 'EP:T100:AABBCC');

    // First offline scan marks ticket checked in and queues an outbox op.
    final firstScan = await repo.checkInByQr(
      qrCode: 'EP:T100:AABBCC',
      eventId: 'ev-1',
    );
    expect(firstScan.outcome, CheckInOutcome.checkedIn);
    expect(await db.countPendingOutboxOps(), 1);

    // Second offline scan is blocked locally!
    final duplicateScan = await repo.checkInByQr(
      qrCode: 'EP:T100:AABBCC',
      eventId: 'ev-1',
    );
    expect(duplicateScan.outcome, CheckInOutcome.alreadyCheckedIn);
    expect(await db.countPendingOutboxOps(), 1);
  });

  test('OutboxService replays queued check-in with X-Op-Id when online', () async {
    final db = LocalDb.inMemory();
    await db.upsertTicket(_sampleTicket());
    await db.queueCheckInAtomically(
      opId: 'op-sync-1',
      qrCode: 'EP:T100:AABBCC',
      eventId: 'ev-1',
    );
    expect(await db.countPendingOutboxOps(), 1);

    String? capturedOpId;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
    dio.httpClientAdapter = _StubAdapter((options) async {
      capturedOpId = options.headers['X-Op-Id'] as String?;
      final checkedInJson =
          TicketDto.fromDomain(
            _sampleTicket(status: CheckInStatus.checkedIn),
          ).toJson();
      return ResponseBody.fromString(
        jsonEncode({
          'result': 'checked_in',
          'message': 'Synced',
          'ticket': checkedInJson,
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final outbox = OutboxService(dio: dio, db: db);
    final result = await outbox.flushOutbox();

    expect(capturedOpId, 'op-sync-1');
    expect(result.synced, 1);
    expect(result.remaining, 0);
    expect(await db.countPendingOutboxOps(), 0);
  });

  testWidgets('OfflineBanner hides when online with zero pending ops and shows Sync button when pending', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizationConfig.delegates,
        supportedLocales: AppLocalizationConfig.supportedLocales,
        home: const Scaffold(
          body: OfflineBanner(isOffline: false, pendingCount: 0),
        ),
      ),
    );
    expect(find.text('Pending sync: 0'), findsNothing);

    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizationConfig.delegates,
        supportedLocales: AppLocalizationConfig.supportedLocales,
        home: Scaffold(
          body: OfflineBanner(
            isOffline: false,
            pendingCount: 2,
            onSyncTap: () => tapped = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pending sync: 2'), findsOneWidget);
    await tester.tap(find.text('Sync'));
    expect(tapped, isTrue);
  });
}
