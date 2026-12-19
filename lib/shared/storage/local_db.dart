import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:eventpass/features/events/data/event_dto.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/events/domain/event_filter.dart';
import 'package:eventpass/features/tickets/data/ticket_dto.dart';
import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/check_in_status.dart';
import 'package:eventpass/features/tickets/domain/ticket.dart';

abstract final class OutboxOpType {
  static const String bookTicket = 'book_ticket';
  static const String cancelTicket = 'cancel_ticket';
  static const String checkIn = 'check_in';
}

/// Durable queued write saved atomically when the device is offline.
class OutboxOp {
  const OutboxOp({
    required this.opId,
    required this.opType,
    required this.targetId,
    required this.payload,
    this.status = 'pending',
    this.attempts = 0,
    this.lastError,
    required this.createdAt,
  });

  final String opId;
  final String opType;
  final String targetId;
  final Map<String, dynamic> payload;
  final String status;
  final int attempts;
  final String? lastError;
  final DateTime createdAt;

  OutboxOp copyWith({
    String? status,
    int? attempts,
    String? lastError,
  }) {
    return OutboxOp(
      opId: opId,
      opType: opType,
      targetId: targetId,
      payload: payload,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt,
    );
  }
}

/// Offline-first local database backed by SQLite (`sqflite`) on mobile/desktop
/// and an in-memory store fallback on Web (where `sqflite` is unavailable) or
/// in unit tests.
class LocalDb {
  LocalDb({bool useInMemory = false}) : _useInMemory = useInMemory || kIsWeb;

  /// Creates an isolated in-memory store for unit testing and Web fallback.
  factory LocalDb.inMemory() => LocalDb(useInMemory: true);

  final bool _useInMemory;
  Database? _db;

  // Fallback stores used on Web / unit tests.
  final Map<String, Event> _memEvents = {};
  final Map<String, Ticket> _memTickets = {};
  final Map<String, OutboxOp> _memOutbox = {};

  static const String _dbFileName = 'eventpass_cache.db';
  static const int _dbVersion = 1;

  Future<Database> _open() async {
    final existing = _db;
    if (existing != null) return existing;

    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbFileName);

    final db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE events (
            id TEXT PRIMARY KEY,
            organizer_id TEXT NOT NULL,
            status TEXT NOT NULL,
            category TEXT NOT NULL,
            start_time TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await database.execute('''
          CREATE TABLE tickets (
            id TEXT PRIMARY KEY,
            event_id TEXT NOT NULL,
            user_id TEXT NOT NULL,
            qr_code TEXT NOT NULL UNIQUE,
            status TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await database.execute('''
          CREATE TABLE outbox (
            op_id TEXT PRIMARY KEY,
            op_type TEXT NOT NULL,
            target_id TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            status TEXT NOT NULL,
            attempts INTEGER NOT NULL DEFAULT 0,
            last_error TEXT,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );

    _db = db;
    return db;
  }

  /// Eagerly initializes the underlying SQLite database during bootstrap.
  Future<void> initialize() async {
    if (_useInMemory) return;
    await _open();
  }

  Future<void> close() async {
    final existing = _db;
    if (existing != null) {
      await existing.close();
      _db = null;
    }
  }

  // ---------------------------------------------------------------------------
  // Events cache
  // ---------------------------------------------------------------------------

  Future<void> upsertEvents(List<Event> events) async {
    if (_useInMemory) {
      for (final event in events) {
        _memEvents[event.id] = event;
      }
      return;
    }

    final db = await _open();
    final now = DateTime.now().toUtc().toIso8601String();
    final batch = db.batch();
    for (final event in events) {
      batch.insert(
        'events',
        _eventRow(event, now),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> upsertEvent(Event event) async {
    if (_useInMemory) {
      _memEvents[event.id] = event;
      return;
    }

    final db = await _open();
    await db.insert(
      'events',
      _eventRow(event, DateTime.now().toUtc().toIso8601String()),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCachedEvent(String eventId) async {
    if (_useInMemory) {
      _memEvents.remove(eventId);
      return;
    }
    final db = await _open();
    await db.delete('events', where: 'id = ?', whereArgs: [eventId]);
  }

  Future<List<Event>> getCachedEvents({
    EventFilter filter = const EventFilter(),
    String? organizerId,
  }) async {
    final all = await _loadAllEvents();
    final q = filter.query.trim().toLowerCase();
    final range = filter.computeDateRange();

    final filtered = all.where((event) {
      if (organizerId != null && event.organizerId != organizerId) {
        return false;
      }
      if (!filter.includeCancelled &&
          organizerId == null &&
          event.isCancelled) {
        return false;
      }
      if (filter.category != null && event.category != filter.category) {
        return false;
      }
      if (filter.availableOnly && event.isSoldOut) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack =
            '${event.title} ${event.description} ${event.venue}'.toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      final utcStart = event.startTime.toUtc();
      if (range.from != null && utcStart.isBefore(range.from!)) return false;
      if (range.to != null && utcStart.isAfter(range.to!)) return false;
      return true;
    }).toList();

    filtered.sort((a, b) => a.startTime.compareTo(b.startTime));
    return filtered;
  }

  Future<Event?> getCachedEventById(String eventId) async {
    if (_useInMemory) return _memEvents[eventId];

    final db = await _open();
    final rows = await db.query(
      'events',
      where: 'id = ?',
      whereArgs: [eventId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _eventFromRow(rows.first);
  }

  Future<List<Event>> _loadAllEvents() async {
    if (_useInMemory) return _memEvents.values.toList();

    final db = await _open();
    final rows = await db.query('events', orderBy: 'start_time ASC');
    return rows.map(_eventFromRow).toList();
  }

  // ---------------------------------------------------------------------------
  // Tickets cache (Offline QR wallet)
  // ---------------------------------------------------------------------------

  Future<void> upsertTickets(List<Ticket> tickets) async {
    if (_useInMemory) {
      for (final ticket in tickets) {
        _memTickets[ticket.id] = ticket;
      }
      return;
    }

    final db = await _open();
    final now = DateTime.now().toUtc().toIso8601String();
    final batch = db.batch();
    for (final ticket in tickets) {
      batch.insert(
        'tickets',
        _ticketRow(ticket, now),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> upsertTicket(Ticket ticket) async {
    if (_useInMemory) {
      _memTickets[ticket.id] = ticket;
      return;
    }

    final db = await _open();
    await db.insert(
      'tickets',
      _ticketRow(ticket, DateTime.now().toUtc().toIso8601String()),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> replaceOptimisticTicket({
    required String localTicketId,
    required Ticket syncedTicket,
  }) async {
    if (_useInMemory) {
      _memTickets.remove(localTicketId);
      _memTickets[syncedTicket.id] = syncedTicket;
      return;
    }

    final db = await _open();
    await db.transaction((txn) async {
      await txn.delete('tickets', where: 'id = ?', whereArgs: [localTicketId]);
      await txn.insert(
        'tickets',
        _ticketRow(syncedTicket, DateTime.now().toUtc().toIso8601String()),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<List<Ticket>> getCachedTickets({String? userId}) async {
    final all = await _loadAllTickets();
    final filtered =
        userId == null ? all : all.where((t) => t.userId == userId).toList();
    filtered.sort((a, b) => a.eventStartTime.compareTo(b.eventStartTime));
    return filtered;
  }

  Future<Ticket?> getCachedTicketById(String ticketId) async {
    if (_useInMemory) return _memTickets[ticketId];

    final db = await _open();
    final rows = await db.query(
      'tickets',
      where: 'id = ?',
      whereArgs: [ticketId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _ticketFromRow(rows.first);
  }

  Future<Ticket?> getCachedTicketByQr(String qrCode) async {
    if (_useInMemory) {
      for (final ticket in _memTickets.values) {
        if (ticket.qrCode == qrCode) return ticket;
      }
      return null;
    }

    final db = await _open();
    final rows = await db.query(
      'tickets',
      where: 'qr_code = ?',
      whereArgs: [qrCode],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _ticketFromRow(rows.first);
  }

  Future<List<Ticket>> _loadAllTickets() async {
    if (_useInMemory) return _memTickets.values.toList();

    final db = await _open();
    final rows = await db.query('tickets');
    return rows.map(_ticketFromRow).toList();
  }

  // ---------------------------------------------------------------------------
  // Atomic offline writes -> outbox queue (via SQLite db.transaction)
  // ---------------------------------------------------------------------------

  Future<Ticket> queueBookingAtomically({
    required String opId,
    required Ticket optimisticTicket,
  }) async {
    final op = OutboxOp(
      opId: opId,
      opType: OutboxOpType.bookTicket,
      targetId: optimisticTicket.eventId,
      payload: {
        'event_id': optimisticTicket.eventId,
        'local_ticket_id': optimisticTicket.id,
      },
      createdAt: DateTime.now().toUtc(),
    );

    if (_useInMemory) {
      _memTickets[optimisticTicket.id] = optimisticTicket;
      final cachedEvent = _memEvents[optimisticTicket.eventId];
      if (cachedEvent != null) {
        _memEvents[cachedEvent.id] = cachedEvent.copyWith(
          bookedCount: cachedEvent.bookedCount + 1,
        );
      }
      _memOutbox[op.opId] = op;
      return optimisticTicket;
    }

    final db = await _open();
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      await txn.insert(
        'tickets',
        _ticketRow(optimisticTicket, now),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      final eventRows = await txn.query(
        'events',
        where: 'id = ?',
        whereArgs: [optimisticTicket.eventId],
        limit: 1,
      );
      if (eventRows.isNotEmpty) {
        final ev = _eventFromRow(eventRows.first);
        final updatedEv = ev.copyWith(bookedCount: ev.bookedCount + 1);
        await txn.insert(
          'events',
          _eventRow(updatedEv, now),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await txn.insert(
        'outbox',
        _outboxRow(op),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    return optimisticTicket;
  }

  Future<Ticket?> queueCancelTicketAtomically({
    required String opId,
    required String ticketId,
  }) async {
    final nowUtc = DateTime.now().toUtc();
    final op = OutboxOp(
      opId: opId,
      opType: OutboxOpType.cancelTicket,
      targetId: ticketId,
      payload: {'ticket_id': ticketId},
      createdAt: nowUtc,
    );

    if (_useInMemory) {
      final ticket = _memTickets[ticketId];
      if (ticket == null) return null;
      final cancelled = ticket.copyWith(
        status: CheckInStatus.cancelled,
        cancelledAt: nowUtc.toLocal(),
      );
      _memTickets[ticketId] = cancelled;
      final cachedEvent = _memEvents[ticket.eventId];
      if (cachedEvent != null && cachedEvent.bookedCount > 0) {
        _memEvents[cachedEvent.id] = cachedEvent.copyWith(
          bookedCount: cachedEvent.bookedCount - 1,
        );
      }
      _memOutbox[op.opId] = op;
      return cancelled;
    }

    final db = await _open();
    final nowIso = nowUtc.toIso8601String();
    return db.transaction((txn) async {
      final ticketRows = await txn.query(
        'tickets',
        where: 'id = ?',
        whereArgs: [ticketId],
        limit: 1,
      );
      if (ticketRows.isEmpty) return null;

      final ticket = _ticketFromRow(ticketRows.first);
      final cancelled = ticket.copyWith(
        status: CheckInStatus.cancelled,
        cancelledAt: nowUtc.toLocal(),
      );
      await txn.insert(
        'tickets',
        _ticketRow(cancelled, nowIso),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      final eventRows = await txn.query(
        'events',
        where: 'id = ?',
        whereArgs: [ticket.eventId],
        limit: 1,
      );
      if (eventRows.isNotEmpty) {
        final ev = _eventFromRow(eventRows.first);
        if (ev.bookedCount > 0) {
          await txn.insert(
            'events',
            _eventRow(ev.copyWith(bookedCount: ev.bookedCount - 1), nowIso),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      await txn.insert(
        'outbox',
        _outboxRow(op),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return cancelled;
    });
  }

  /// Records an offline QR check-in atomically with local duplicate-scan
  /// prevention and queues it to the `outbox` table for background sync.
  Future<CheckInResult> queueCheckInAtomically({
    required String opId,
    required String qrCode,
    String? eventId,
  }) async {
    final nowUtc = DateTime.now().toUtc();
    final op = OutboxOp(
      opId: opId,
      opType: OutboxOpType.checkIn,
      targetId: qrCode,
      payload: {
        'qr_code': qrCode,
        'event_id': ?eventId,
      },
      createdAt: nowUtc,
    );

    if (_useInMemory) {
      final ticket = await getCachedTicketByQr(qrCode);
      if (ticket != null) {
        if (ticket.isCancelled) {
          return CheckInResult(
            outcome: CheckInOutcome.cancelled,
            message: 'Offline check: this ticket is cancelled.',
            ticket: ticket,
          );
        }
        if (ticket.isCheckedIn) {
          return CheckInResult(
            outcome: CheckInOutcome.alreadyCheckedIn,
            message: 'Offline duplicate scan blocked: already checked in.',
            ticket: ticket,
          );
        }
        final updated = ticket.copyWith(
          status: CheckInStatus.checkedIn,
          checkedInAt: nowUtc.toLocal(),
        );
        _memTickets[ticket.id] = updated;
        final cachedEvent = _memEvents[ticket.eventId];
        if (cachedEvent != null) {
          _memEvents[cachedEvent.id] = cachedEvent.copyWith(
            checkedInCount: cachedEvent.checkedInCount + 1,
          );
        }
        _memOutbox[op.opId] = op;
        return CheckInResult(
          outcome: CheckInOutcome.checkedIn,
          message: 'Checked in offline. Queued to sync when online.',
          ticket: updated,
        );
      }

      _memOutbox[op.opId] = op;
      return const CheckInResult(
        outcome: CheckInOutcome.checkedIn,
        message: 'Scan queued offline. Will verify and sync when online.',
      );
    }

    final db = await _open();
    final nowIso = nowUtc.toIso8601String();
    return db.transaction((txn) async {
      final ticketRows = await txn.query(
        'tickets',
        where: 'qr_code = ?',
        whereArgs: [qrCode],
        limit: 1,
      );

      if (ticketRows.isNotEmpty) {
        final ticket = _ticketFromRow(ticketRows.first);
        if (ticket.isCancelled) {
          return CheckInResult(
            outcome: CheckInOutcome.cancelled,
            message: 'Offline check: this ticket is cancelled.',
            ticket: ticket,
          );
        }
        if (ticket.isCheckedIn) {
          return CheckInResult(
            outcome: CheckInOutcome.alreadyCheckedIn,
            message: 'Offline duplicate scan blocked: already checked in.',
            ticket: ticket,
          );
        }

        final updated = ticket.copyWith(
          status: CheckInStatus.checkedIn,
          checkedInAt: nowUtc.toLocal(),
        );
        await txn.insert(
          'tickets',
          _ticketRow(updated, nowIso),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        final eventRows = await txn.query(
          'events',
          where: 'id = ?',
          whereArgs: [ticket.eventId],
          limit: 1,
        );
        if (eventRows.isNotEmpty) {
          final ev = _eventFromRow(eventRows.first);
          await txn.insert(
            'events',
            _eventRow(
              ev.copyWith(checkedInCount: ev.checkedInCount + 1),
              nowIso,
            ),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        await txn.insert(
          'outbox',
          _outboxRow(op),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return CheckInResult(
          outcome: CheckInOutcome.checkedIn,
          message: 'Checked in offline. Queued to sync when online.',
          ticket: updated,
        );
      }

      await txn.insert(
        'outbox',
        _outboxRow(op),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return const CheckInResult(
        outcome: CheckInOutcome.checkedIn,
        message: 'Scan queued offline. Will verify and sync when online.',
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Outbox queue queries
  // ---------------------------------------------------------------------------

  Future<List<OutboxOp>> getPendingOutboxOps() async {
    if (_useInMemory) {
      final ops = _memOutbox.values.toList();
      ops.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return ops;
    }

    final db = await _open();
    final rows = await db.query(
      'outbox',
      orderBy: 'created_at ASC',
    );
    return rows.map(_outboxFromRow).toList();
  }

  Future<int> countPendingOutboxOps() async {
    if (_useInMemory) return _memOutbox.length;

    final db = await _open();
    final result = await db.rawQuery('SELECT COUNT(*) AS cnt FROM outbox');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> markOutboxAttemptFailed({
    required String opId,
    required String error,
  }) async {
    if (_useInMemory) {
      final existing = _memOutbox[opId];
      if (existing != null) {
        _memOutbox[opId] = existing.copyWith(
          status: 'failed',
          attempts: existing.attempts + 1,
          lastError: error,
        );
      }
      return;
    }

    final db = await _open();
    await db.rawUpdate(
      '''
      UPDATE outbox
      SET status = 'failed', attempts = attempts + 1, last_error = ?
      WHERE op_id = ?
      ''',
      [error, opId],
    );
  }

  Future<void> removeOutboxOp(String opId) async {
    if (_useInMemory) {
      _memOutbox.remove(opId);
      return;
    }

    final db = await _open();
    await db.delete('outbox', where: 'op_id = ?', whereArgs: [opId]);
  }

  // ---------------------------------------------------------------------------
  // Row mappers
  // ---------------------------------------------------------------------------

  Map<String, Object?> _eventRow(Event event, String updatedAt) {
    return {
      'id': event.id,
      'organizer_id': event.organizerId,
      'status': event.status.apiValue,
      'category': event.category.apiValue,
      'start_time': event.startTime.toUtc().toIso8601String(),
      'payload_json': jsonEncode(EventDto.fromDomain(event).toJson()),
      'updated_at': updatedAt,
    };
  }

  Event _eventFromRow(Map<String, Object?> row) {
    final json =
        jsonDecode(row['payload_json'] as String) as Map<String, dynamic>;
    return EventDto.fromJson(json).toDomain();
  }

  Map<String, Object?> _ticketRow(Ticket ticket, String updatedAt) {
    return {
      'id': ticket.id,
      'event_id': ticket.eventId,
      'user_id': ticket.userId,
      'qr_code': ticket.qrCode,
      'status': ticket.status.apiValue,
      'payload_json': jsonEncode(TicketDto.fromDomain(ticket).toJson()),
      'updated_at': updatedAt,
    };
  }

  Ticket _ticketFromRow(Map<String, Object?> row) {
    final json =
        jsonDecode(row['payload_json'] as String) as Map<String, dynamic>;
    return TicketDto.fromJson(json).toDomain();
  }

  Map<String, Object?> _outboxRow(OutboxOp op) {
    return {
      'op_id': op.opId,
      'op_type': op.opType,
      'target_id': op.targetId,
      'payload_json': jsonEncode(op.payload),
      'status': op.status,
      'attempts': op.attempts,
      'last_error': op.lastError,
      'created_at': op.createdAt.toUtc().toIso8601String(),
    };
  }

  OutboxOp _outboxFromRow(Map<String, Object?> row) {
    return OutboxOp(
      opId: row['op_id'] as String,
      opType: row['op_type'] as String,
      targetId: row['target_id'] as String,
      payload:
          jsonDecode(row['payload_json'] as String) as Map<String, dynamic>,
      status: row['status'] as String,
      attempts: (row['attempts'] as int?) ?? 0,
      lastError: row['last_error'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    );
  }
}

final localDbProvider = Provider<LocalDb>((ref) {
  final db = LocalDb();
  ref.onDispose(db.close);
  return db;
});
