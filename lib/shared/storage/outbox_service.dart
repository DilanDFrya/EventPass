import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:workmanager/workmanager.dart';

import 'package:eventpass/features/tickets/data/ticket_dto.dart';
import 'package:eventpass/shared/network/auth_interceptor.dart';
import 'package:eventpass/shared/network/dio_client.dart';
import 'package:eventpass/shared/storage/local_db.dart';
import 'package:eventpass/shared/storage/secure_vault.dart';

const String kOutboxSyncTaskName = 'eventpass.outbox.sync';
const String kOutboxSyncUniqueName = 'eventpass-outbox-sync-task';

const _uuid = Uuid();

String generateOpId() => _uuid.v4();

/// Background Workmanager entrypoint triggered when network connectivity returns.
@pragma('vm:entry-point')
void outboxSyncCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != kOutboxSyncTaskName) return true;
    final db = LocalDb();
    await db.initialize();
    final vault = SecureVault();
    final dio = createBaseDio();
    dio.interceptors.add(
      AuthInterceptor(
        vault: vault,
        retryDio: dio,
        onRefreshToken: (_) async => null,
      ),
    );
    final service = OutboxService(dio: dio, db: db);
    final result = await service.flushOutbox();
    await db.close();
    dio.close();
    return result.remaining == 0;
  });
}

/// Summary returned after an outbox sync attempt.
class SyncFlushResult {
  const SyncFlushResult({
    required this.synced,
    required this.dropped,
    required this.remaining,
    this.lastError,
  });

  final int synced;
  final int dropped;
  final int remaining;
  final String? lastError;
}

/// Replays queued durable offline mutations against the REST API using
/// `X-Op-Id` headers for idempotent processing.
class OutboxService {
  OutboxService({
    required this._dio,
    required this._db,
  });

  final Dio _dio;
  final LocalDb _db;
  bool _isFlushing = false;

  static bool get supportsWorkmanager {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  static Future<void> initializeWorkmanager() async {
    if (!supportsWorkmanager) return;
    await Workmanager().initialize(outboxSyncCallbackDispatcher);
  }

  Future<void> scheduleBackgroundSync() async {
    if (!supportsWorkmanager) return;
    await Workmanager().registerOneOffTask(
      kOutboxSyncUniqueName,
      kOutboxSyncTaskName,
      existingWorkPolicy: ExistingWorkPolicy.replace,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  Future<int> pendingCount() => _db.countPendingOutboxOps();

  Future<SyncFlushResult> flushOutbox() async {
    if (_isFlushing) {
      final remaining = await _db.countPendingOutboxOps();
      return SyncFlushResult(synced: 0, dropped: 0, remaining: remaining);
    }

    _isFlushing = true;
    var synced = 0;
    var dropped = 0;
    String? lastError;

    try {
      final ops = await _db.getPendingOutboxOps();
      for (final op in ops) {
        try {
          await _replayOp(op);
          await _db.removeOutboxOp(op.opId);
          synced++;
        } on DioException catch (err) {
          final statusCode = err.response?.statusCode;
          // Non-retryable client conflict (already cancelled / invalid / sold out).
          if (statusCode != null &&
              statusCode >= 400 &&
              statusCode < 500 &&
              statusCode != 401 &&
              statusCode != 408 &&
              statusCode != 429) {
            await _db.removeOutboxOp(op.opId);
            dropped++;
            continue;
          }

          lastError = err.message ?? 'Network error while syncing.';
          await _db.markOutboxAttemptFailed(
            opId: op.opId,
            error: lastError,
          );
          // Stop FIFO replay so ordering is preserved once connectivity returns.
          break;
        } catch (err) {
          lastError = err.toString();
          await _db.markOutboxAttemptFailed(
            opId: op.opId,
            error: lastError,
          );
          break;
        }
      }
    } finally {
      _isFlushing = false;
    }

    final remaining = await _db.countPendingOutboxOps();
    return SyncFlushResult(
      synced: synced,
      dropped: dropped,
      remaining: remaining,
      lastError: lastError,
    );
  }

  Future<void> _replayOp(OutboxOp op) async {
    final headers = Options(headers: {'X-Op-Id': op.opId});

    switch (op.opType) {
      case OutboxOpType.bookTicket:
        final eventId = op.payload['event_id'] as String;
        final localTicketId = op.payload['local_ticket_id'] as String?;
        final response = await _dio.post<Map<String, dynamic>>(
          '/tickets',
          data: {'event_id': eventId},
          options: headers,
        );
        final data = response.data;
        if (data != null) {
          final syncedTicket = TicketDto.fromJson(data).toDomain();
          if (localTicketId != null) {
            await _db.replaceOptimisticTicket(
              localTicketId: localTicketId,
              syncedTicket: syncedTicket,
            );
          } else {
            await _db.upsertTicket(syncedTicket);
          }
        }
      case OutboxOpType.cancelTicket:
        final ticketId = op.payload['ticket_id'] as String;
        final response = await _dio.post<Map<String, dynamic>>(
          '/tickets/$ticketId/cancel',
          options: headers,
        );
        final data = response.data;
        if (data != null) {
          await _db.upsertTicket(TicketDto.fromJson(data).toDomain());
        }
      case OutboxOpType.checkIn:
        final qrCode = op.payload['qr_code'] as String;
        final eventId = op.payload['event_id'] as String?;
        final response = await _dio.post<Map<String, dynamic>>(
          '/tickets/check-in',
          data: {
            'qr_code': qrCode,
            'event_id': ?eventId,
          },
          options: headers,
        );
        final ticketJson = response.data?['ticket'];
        if (ticketJson is Map<String, dynamic>) {
          await _db.upsertTicket(TicketDto.fromJson(ticketJson).toDomain());
        }
    }
  }
}

final outboxServiceProvider = Provider<OutboxService>((ref) {
  return OutboxService(
    dio: ref.watch(dioProvider),
    db: ref.watch(localDbProvider),
  );
});

/// UI-facing connectivity and pending outbox status for [OfflineBanner].
class SyncStatusState {
  const SyncStatusState({
    this.isOffline = false,
    this.pendingCount = 0,
    this.isSyncing = false,
    this.lastSyncedAt,
    this.lastError,
  });

  final bool isOffline;
  final int pendingCount;
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final String? lastError;

  SyncStatusState copyWith({
    bool? isOffline,
    int? pendingCount,
    bool? isSyncing,
    DateTime? lastSyncedAt,
    String? lastError,
    bool clearError = false,
  }) {
    return SyncStatusState(
      isOffline: isOffline ?? this.isOffline,
      pendingCount: pendingCount ?? this.pendingCount,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

/// Optional stream override for deterministic connectivity testing.
final connectivityStreamProvider = Provider<Stream<List<ConnectivityResult>>>((
  ref,
) {
  return Connectivity().onConnectivityChanged;
});

/// Tracks online/offline transitions via `connectivity_plus` and triggers
/// automatic outbox sync when internet connectivity returns.
class SyncStatusController extends Notifier<SyncStatusState> {
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  @override
  SyncStatusState build() {
    final stream = ref.watch(connectivityStreamProvider);
    _connectivitySub?.cancel();
    _connectivitySub = stream.listen((results) {
      final nowOffline = _isOfflineResult(results);
      final wasOffline = state.isOffline;
      state = state.copyWith(isOffline: nowOffline);
      if (wasOffline && !nowOffline) {
        syncNow();
      }
    });

    ref.onDispose(() {
      _connectivitySub?.cancel();
    });

    Future.microtask(refreshPendingCount);
    return const SyncStatusState();
  }

  bool _isOfflineResult(List<ConnectivityResult> results) {
    return results.isEmpty ||
        results.every((result) => result == ConnectivityResult.none);
  }

  Future<void> refreshPendingCount() async {
    final count = await ref.read(outboxServiceProvider).pendingCount();
    if (!ref.mounted) return;
    state = state.copyWith(pendingCount: count);
  }

  Future<void> setOffline(bool isOffline) async {
    state = state.copyWith(isOffline: isOffline);
    await refreshPendingCount();
  }

  Future<SyncFlushResult> syncNow() async {
    state = state.copyWith(isSyncing: true, clearError: true);
    final result = await ref.read(outboxServiceProvider).flushOutbox();
    if (!ref.mounted) return result;
    state = state.copyWith(
      isSyncing: false,
      pendingCount: result.remaining,
      lastSyncedAt: DateTime.now(),
      lastError: result.lastError,
    );
    return result;
  }
}

final syncStatusProvider =
    NotifierProvider<SyncStatusController, SyncStatusState>(
      SyncStatusController.new,
    );
