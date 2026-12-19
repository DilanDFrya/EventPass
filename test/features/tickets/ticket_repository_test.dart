import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import 'package:eventpass/features/tickets/data/ticket_repository_impl.dart';
import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/check_in_status.dart';
import 'package:eventpass/features/tickets/domain/ticket_exception.dart';

Map<String, dynamic> _ticketJson({
  String id = 't-1',
  String status = 'booked',
  String? checkedInAt,
}) {
  return {
    'id': id,
    'event_id': 'ev-1',
    'user_id': 'att-1',
    'attendee_name': 'Alan Student',
    'attendee_email': 'alan@campus.edu',
    'qr_code': 'EP:T1234567:ABCDEF123456',
    'status': status,
    'booked_at': '2026-12-19T12:00:00Z',
    'checked_in_at': checkedInAt,
    'cancelled_at': null,
    'event_title': 'Flutter Lab',
    'event_category': 'workshops',
    'event_venue': 'Lab 204',
    'event_start_time': '2026-12-25T10:00:00Z',
    'event_end_time': '2026-12-25T12:00:00Z',
    'event_status': 'active',
    'event_banner_url': null,
  };
}

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late TicketRepositoryImpl repository;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    repository = TicketRepositoryImpl(dio: dio);
  });

  test('bookTicket, getMyTickets, and cancelTicket parse DTOs cleanly', () async {
    adapter.onPost(
      '/tickets',
      (server) => server.reply(201, _ticketJson()),
      data: {'event_id': 'ev-1'},
    );
    final booked = await repository.bookTicket('ev-1');
    expect(booked.id, 't-1');
    expect(booked.status, CheckInStatus.booked);
    expect(booked.qrCode, 'EP:T1234567:ABCDEF123456');

    adapter.onGet(
      '/tickets/me',
      (server) => server.reply(200, [_ticketJson()]),
    );
    final list = await repository.getMyTickets();
    expect(list, hasLength(1));

    adapter.onPost(
      '/tickets/t-1/cancel',
      (server) => server.reply(200, _ticketJson(status: 'cancelled')),
    );
    final cancelled = await repository.cancelTicket('t-1');
    expect(cancelled.isCancelled, isTrue);
  });

  test('checkInByQr handles 200 success and 409 duplicate-scan responses', () async {
    adapter.onPost(
      '/tickets/check-in',
      (server) => server.reply(200, {
        'result': 'checked_in',
        'message': 'Alan Student checked in successfully.',
        'ticket': _ticketJson(
          status: 'checked_in',
          checkedInAt: '2026-12-25T09:50:00Z',
        ),
      }),
      data: {'qr_code': 'EP:VALID:111', 'event_id': 'ev-1'},
    );
    final ok = await repository.checkInByQr(
      qrCode: 'EP:VALID:111',
      eventId: 'ev-1',
    );
    expect(ok.outcome, CheckInOutcome.checkedIn);
    expect(ok.isSuccess, isTrue);
    expect(ok.ticket?.isCheckedIn, isTrue);

    adapter.onPost(
      '/tickets/check-in',
      (server) => server.reply(409, {
        'result': 'already_checked_in',
        'message': 'Duplicate scan blocked.',
        'ticket': _ticketJson(
          status: 'checked_in',
          checkedInAt: '2026-12-25T09:50:00Z',
        ),
      }),
      data: {'qr_code': 'EP:DUP:222'},
    );
    final dup = await repository.checkInByQr(qrCode: 'EP:DUP:222');
    expect(dup.outcome, CheckInOutcome.alreadyCheckedIn);
    expect(dup.isSuccess, isFalse);
  });

  test('maps 409 sold-out booking response into TicketException', () async {
    adapter.onPost(
      '/tickets',
      (server) => server.reply(409, {'message': 'This event is sold out.'}),
      data: {'event_id': 'ev-full'},
    );
    await expectLater(
      repository.bookTicket('ev-full'),
      throwsA(
        isA<TicketException>()
            .having((e) => e.statusCode, 'statusCode', 409)
            .having((e) => e.message, 'message', 'This event is sold out.'),
      ),
    );
  });
}
