import 'package:eventpass/features/tickets/application/ticket_repository.dart';
import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';

class BookTicketUseCase {
  const BookTicketUseCase(this._repository);

  final TicketRepository _repository;

  Future<Ticket> call(String eventId) => _repository.bookTicket(eventId);
}

class GetMyTicketsUseCase {
  const GetMyTicketsUseCase(this._repository);

  final TicketRepository _repository;

  Future<List<Ticket>> call() => _repository.getMyTickets();
}

class GetTicketByIdUseCase {
  const GetTicketByIdUseCase(this._repository);

  final TicketRepository _repository;

  Future<Ticket> call(String ticketId) => _repository.getTicketById(ticketId);
}

class CancelTicketUseCase {
  const CancelTicketUseCase(this._repository);

  final TicketRepository _repository;

  Future<Ticket> call(String ticketId) => _repository.cancelTicket(ticketId);
}

class ScanTicketUseCase {
  const ScanTicketUseCase(this._repository);

  final TicketRepository _repository;

  Future<CheckInResult> call({
    required String qrCode,
    String? eventId,
  }) {
    return _repository.checkInByQr(
      qrCode: qrCode.trim(),
      eventId: eventId,
    );
  }
}
