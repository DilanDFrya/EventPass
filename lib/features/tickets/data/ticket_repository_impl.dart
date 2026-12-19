import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:eventpass/features/auth/presentation/auth_controller.dart';
import 'package:eventpass/features/tickets/application/ticket_repository.dart';
import 'package:eventpass/features/tickets/data/ticket_dto.dart';
import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/check_in_status.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';
import 'package:eventpass/features/tickets/domain/ticket_exception.dart';
import 'package:eventpass/shared/network/circuit_breaker.dart';
import 'package:eventpass/shared/network/dio_client.dart';
import 'package:eventpass/shared/storage/local_db.dart';
import 'package:eventpass/shared/storage/outbox_service.dart';

/// Offline-first implementation of [TicketRepository] backed by [Dio],
/// SQLite ([LocalDb]), and durable outbox queueing ([OutboxService]).
class TicketRepositoryImpl implements TicketRepository {
  TicketRepositoryImpl({
    required this._dio,
    this._localDb,
    this._outboxService,
    this._onOutboxChanged,
    this._currentUserId,
  });

  final Dio _dio;
  final LocalDb? _localDb;
  final OutboxService? _outboxService;
  final Future<void> Function()? _onOutboxChanged;
  final String? Function()? _currentUserId;

  bool _isConnectivityError(DioException err) {
    return err.error is CircuitBreakerOpenException ||
        err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError;
  }

  @override
  Future<Ticket> bookTicket(String eventId) async {
    final opId = generateOpId();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/tickets',
        data: {'event_id': eventId},
        options: Options(headers: {'X-Op-Id': opId}),
      );
      final data = response.data;
      if (data == null) {
        throw const TicketException('Empty booking response from server.');
      }
      final ticket = TicketDto.fromJson(data).toDomain();
      await _localDb?.upsertTicket(ticket);
      return ticket;
    } on DioException catch (err) {
      if (_isConnectivityError(err) && _localDb != null) {
        final cachedEvent = await _localDb.getCachedEventById(eventId);
        if (cachedEvent != null) {
          final optimistic = Ticket(
            id: 'local-$opId',
            eventId: cachedEvent.id,
            userId: _currentUserId?.call() ?? 'offline-user',
            attendeeName: 'Pending Sync',
            attendeeEmail: '',
            qrCode: 'EP:PENDING:${opId.substring(0, 8).toUpperCase()}',
            status: CheckInStatus.booked,
            bookedAt: DateTime.now(),
            eventTitle: cachedEvent.title,
            eventCategory: cachedEvent.category,
            eventVenue: cachedEvent.venue,
            eventStartTime: cachedEvent.startTime,
            eventEndTime: cachedEvent.endTime,
            eventStatus: cachedEvent.status,
            eventBannerUrl: cachedEvent.bannerUrl,
          );
          await _localDb.queueBookingAtomically(
            opId: opId,
            optimisticTicket: optimistic,
          );
          await _outboxService?.scheduleBackgroundSync();
          await _onOutboxChanged?.call();
          return optimistic;
        }
      }
      throw _mapDioError(err, fallbackMessage: 'Unable to book ticket.');
    }
  }

  @override
  Future<List<Ticket>> getMyTickets() async {
    try {
      final response = await _dio.get<List<dynamic>>('/tickets/me');
      final items = response.data ?? const [];
      final tickets = items
          .whereType<Map<String, dynamic>>()
          .map((json) => TicketDto.fromJson(json).toDomain())
          .toList();
      await _localDb?.upsertTickets(tickets);
      return tickets;
    } on DioException catch (err) {
      if (_isConnectivityError(err) && _localDb != null) {
        return _localDb.getCachedTickets(userId: _currentUserId?.call());
      }
      throw _mapDioError(err, fallbackMessage: 'Unable to load your tickets.');
    }
  }

  @override
  Future<Ticket> getTicketById(String ticketId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/tickets/$ticketId',
      );
      final data = response.data;
      if (data == null) {
        throw const TicketException('Empty ticket response from server.');
      }
      final ticket = TicketDto.fromJson(data).toDomain();
      await _localDb?.upsertTicket(ticket);
      return ticket;
    } on DioException catch (err) {
      if (_isConnectivityError(err) && _localDb != null) {
        final cached = await _localDb.getCachedTicketById(ticketId);
        if (cached != null) return cached;
      }
      throw _mapDioError(err, fallbackMessage: 'Unable to load ticket.');
    }
  }

  @override
  Future<Ticket> cancelTicket(String ticketId) async {
    final opId = generateOpId();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/tickets/$ticketId/cancel',
        options: Options(headers: {'X-Op-Id': opId}),
      );
      final data = response.data;
      if (data == null) {
        throw const TicketException('Empty cancellation response from server.');
      }
      final cancelled = TicketDto.fromJson(data).toDomain();
      await _localDb?.upsertTicket(cancelled);
      return cancelled;
    } on DioException catch (err) {
      if (_isConnectivityError(err) && _localDb != null) {
        final queued = await _localDb.queueCancelTicketAtomically(
          opId: opId,
          ticketId: ticketId,
        );
        if (queued != null) {
          await _outboxService?.scheduleBackgroundSync();
          await _onOutboxChanged?.call();
          return queued;
        }
      }
      throw _mapDioError(err, fallbackMessage: 'Unable to cancel booking.');
    }
  }

  @override
  Future<CheckInResult> checkInByQr({
    required String qrCode,
    String? eventId,
  }) async {
    final opId = generateOpId();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/tickets/check-in',
        data: {
          'qr_code': qrCode,
          'event_id': ?eventId,
        },
        options: Options(headers: {'X-Op-Id': opId}),
      );
      final result = _parseCheckInResponse(response.data);
      if (result.ticket != null) {
        await _localDb?.upsertTicket(result.ticket!);
      }
      return result;
    } on DioException catch (err) {
      final data = err.response?.data;
      if (data is Map<String, dynamic> && data.containsKey('result')) {
        final result = _parseCheckInResponse(data);
        if (result.ticket != null) {
          await _localDb?.upsertTicket(result.ticket!);
        }
        return result;
      }

      if (_isConnectivityError(err) && _localDb != null) {
        final queuedResult = await _localDb.queueCheckInAtomically(
          opId: opId,
          qrCode: qrCode,
          eventId: eventId,
        );
        await _outboxService?.scheduleBackgroundSync();
        await _onOutboxChanged?.call();
        return queuedResult;
      }

      throw _mapDioError(err, fallbackMessage: 'Unable to validate QR code.');
    }
  }

  CheckInResult _parseCheckInResponse(Map<String, dynamic>? data) {
    if (data == null) {
      return const CheckInResult(
        outcome: CheckInOutcome.invalid,
        message: 'Empty response from check-in server.',
      );
    }
    final ticketJson = data['ticket'];
    final ticket =
        ticketJson is Map<String, dynamic>
            ? TicketDto.fromJson(ticketJson).toDomain()
            : null;
    final message =
        data['message'] is String
            ? data['message'] as String
            : 'Ticket scan processed.';
    return CheckInResult(
      outcome: CheckInOutcome.fromApi(data['result'] as String?),
      message: message,
      ticket: ticket,
    );
  }

  TicketException _mapDioError(
    DioException err, {
    required String fallbackMessage,
  }) {
    final statusCode = err.response?.statusCode;
    final data = err.response?.data;
    if (data is Map<String, dynamic>) {
      final serverMessage = data['message'] ?? data['error'];
      if (serverMessage is String && serverMessage.trim().isNotEmpty) {
        return TicketException(serverMessage.trim(), statusCode: statusCode);
      }
    }

    if (err.error is CircuitBreakerOpenException) {
      return TicketException(
        (err.error as CircuitBreakerOpenException).message,
        statusCode: statusCode,
      );
    }

    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout) {
      return TicketException(
        'Connection timed out. Please try again.',
        statusCode: statusCode,
      );
    }

    if (err.type == DioExceptionType.connectionError) {
      return TicketException(
        'Cannot reach the server. Check your internet connection.',
        statusCode: statusCode,
      );
    }

    return TicketException(fallbackMessage, statusCode: statusCode);
  }
}

final ticketRepositoryProvider = Provider<TicketRepository>((ref) {
  return TicketRepositoryImpl(
    dio: ref.watch(dioProvider),
    localDb: ref.watch(localDbProvider),
    outboxService: ref.watch(outboxServiceProvider),
    onOutboxChanged: () =>
        ref.read(syncStatusProvider.notifier).refreshPendingCount(),
    currentUserId: () => ref.read(authControllerProvider).user?.id,
  );
});
