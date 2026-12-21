import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:eventpass/features/tickets/application/ticket_repository.dart';
import 'package:eventpass/features/tickets/data/ticket_dto.dart';
import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';
import 'package:eventpass/features/tickets/domain/ticket_exception.dart';
import 'package:eventpass/shared/network/circuit_breaker.dart';
import 'package:eventpass/shared/network/dio_client.dart';

/// REST API implementation of [TicketRepository] backed by [Dio].
class TicketRepositoryImpl implements TicketRepository {
  TicketRepositoryImpl({
    required this._dio,
  });

  final Dio _dio;

  @override
  Future<Ticket> bookTicket(String eventId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/tickets',
        data: {'event_id': eventId},
      );
      final data = response.data;
      if (data == null) {
        throw const TicketException('Empty booking response from server.');
      }
      return TicketDto.fromJson(data).toDomain();
    } on DioException catch (err) {
      throw _mapDioError(err, fallbackMessage: 'Unable to book ticket.');
    }
  }

  @override
  Future<List<Ticket>> getMyTickets() async {
    try {
      final response = await _dio.get<List<dynamic>>('/tickets/me');
      final items = response.data ?? const [];
      return items
          .whereType<Map<String, dynamic>>()
          .map((json) => TicketDto.fromJson(json).toDomain())
          .toList();
    } on DioException catch (err) {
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
      return TicketDto.fromJson(data).toDomain();
    } on DioException catch (err) {
      throw _mapDioError(err, fallbackMessage: 'Unable to load ticket.');
    }
  }

  @override
  Future<Ticket> cancelTicket(String ticketId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/tickets/$ticketId/cancel',
      );
      final data = response.data;
      if (data == null) {
        throw const TicketException('Empty cancellation response from server.');
      }
      return TicketDto.fromJson(data).toDomain();
    } on DioException catch (err) {
      throw _mapDioError(err, fallbackMessage: 'Unable to cancel booking.');
    }
  }

  @override
  Future<CheckInResult> checkInByQr({
    required String qrCode,
    String? eventId,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/tickets/check-in',
        data: {
          'qr_code': qrCode,
          'event_id': ?eventId,
        },
      );
      return _parseCheckInResponse(response.data);
    } on DioException catch (err) {
      final data = err.response?.data;
      if (data is Map<String, dynamic> && data.containsKey('result')) {
        return _parseCheckInResponse(data);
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
  );
});
