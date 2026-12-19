import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';

/// Contract for ticket booking, wallet retrieval, cancellation, and QR check-in.
abstract class TicketRepository {
  Future<Ticket> bookTicket(String eventId);

  Future<List<Ticket>> getMyTickets();

  Future<Ticket> getTicketById(String ticketId);

  Future<Ticket> cancelTicket(String ticketId);

  Future<CheckInResult> checkInByQr({
    required String qrCode,
    String? eventId,
  });
}
