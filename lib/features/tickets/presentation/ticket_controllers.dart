import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:eventpass/features/auth/presentation/auth_controller.dart';
import 'package:eventpass/features/events/presentation/event_controllers.dart';
import 'package:eventpass/features/tickets/application/ticket_use_cases.dart';
import 'package:eventpass/features/tickets/data/ticket_repository_impl.dart';
import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';

/// Loads all tickets booked by the currently authenticated user.
/// Watches the active user ID so logging out or switching accounts always
/// resets and fetches the new user's tickets instead of showing stale state.
class MyTicketsController extends AsyncNotifier<List<Ticket>> {
  @override
  Future<List<Ticket>> build() async {
    final userId = ref.watch(
      authControllerProvider.select((s) => s.user?.id),
    );
    if (userId == null) {
      return const [];
    }
    final useCase = GetMyTicketsUseCase(ref.watch(ticketRepositoryProvider));
    return useCase();
  }

  Future<void> refresh() async {
    final userId = ref.read(authControllerProvider).user?.id;
    if (userId == null) {
      state = const AsyncData([]);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => GetMyTicketsUseCase(ref.read(ticketRepositoryProvider))(),
    );
  }
}

final myTicketsProvider =
    AsyncNotifierProvider<MyTicketsController, List<Ticket>>(
      MyTicketsController.new,
    );

/// Fetches a single ticket by ID for the QR pass view.
final ticketDetailsProvider = FutureProvider.autoDispose.family<Ticket, String>(
  (ref, ticketId) {
    final useCase = GetTicketByIdUseCase(ref.watch(ticketRepositoryProvider));
    return useCase(ticketId);
  },
);

/// Handles one-tap booking and booking cancellation with instant seat-count
/// refresh across event and ticket providers.
class TicketMutationController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<Ticket?> bookTicket(String eventId) async {
    state = const AsyncLoading();
    try {
      final ticket = await BookTicketUseCase(
        ref.read(ticketRepositoryProvider),
      )(eventId);
      _invalidateAll(eventId: eventId, ticketId: ticket.id);
      if (ref.mounted) {
        state = const AsyncData(null);
      }
      return ticket;
    } catch (err, st) {
      if (ref.mounted) {
        state = AsyncError(err, st);
      }
      return null;
    }
  }

  Future<Ticket?> cancelTicket(Ticket ticket) async {
    state = const AsyncLoading();
    try {
      final cancelled = await CancelTicketUseCase(
        ref.read(ticketRepositoryProvider),
      )(ticket.id);
      _invalidateAll(eventId: ticket.eventId, ticketId: ticket.id);
      if (ref.mounted) {
        state = const AsyncData(null);
      }
      return cancelled;
    } catch (err, st) {
      if (ref.mounted) {
        state = AsyncError(err, st);
      }
      return null;
    }
  }

  void _invalidateAll({String? eventId, String? ticketId}) {
    ref.invalidate(myTicketsProvider);
    ref.invalidate(eventFeedProvider);
    ref.invalidate(organizerEventsProvider);
    if (eventId != null) {
      ref.invalidate(eventDetailsProvider(eventId));
    }
    if (ticketId != null) {
      ref.invalidate(ticketDetailsProvider(ticketId));
    }
  }
}

final ticketMutationControllerProvider =
    NotifierProvider<TicketMutationController, AsyncValue<void>>(
      TicketMutationController.new,
    );

/// Processes organizer QR scans and keeps live check-in counts refreshed.
class ScannerController extends Notifier<AsyncValue<CheckInResult?>> {
  @override
  AsyncValue<CheckInResult?> build() {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    return const AsyncData(null);
  }

  Future<CheckInResult?> scanQr({
    required String qrCode,
    String? eventId,
  }) async {
    final trimmed = qrCode.trim();
    if (trimmed.isEmpty) return null;

    state = const AsyncLoading();
    try {
      final result = await ScanTicketUseCase(
        ref.read(ticketRepositoryProvider),
      )(qrCode: trimmed, eventId: eventId);
      if (result.isSuccess) {
        ref.invalidate(organizerEventsProvider);
        ref.invalidate(eventFeedProvider);
        final targetEventId = eventId ?? result.ticket?.eventId;
        if (targetEventId != null) {
          ref.invalidate(eventDetailsProvider(targetEventId));
        }
      }
      if (ref.mounted) {
        state = AsyncData(result);
      }
      return result;
    } catch (err, st) {
      if (ref.mounted) {
        state = AsyncError(err, st);
      }
      return null;
    }
  }

  void clear() {
    state = const AsyncData(null);
  }
}

final scannerControllerProvider =
    NotifierProvider<ScannerController, AsyncValue<CheckInResult?>>(
      ScannerController.new,
    );
