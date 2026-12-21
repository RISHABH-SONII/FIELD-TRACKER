import 'package:sqflite/sqflite.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/database/app_database.dart';
import '../models/visit.dart';

/// Abstraction over local persistence for shop visits.
abstract class VisitRepository {
  Future<Visit> saveVisit(Visit visit);
  Future<Visit?> getVisitById(String id);
  Future<List<Visit>> getTodaysVisits({DateTime? referenceDate});
  Future<List<Visit>> getAllVisits();
  Future<List<Visit>> getPendingVisits();
  Future<List<Visit>> getFailedVisits();
  Future<List<Visit>> getUnsyncedVisits();
  Future<Visit> markSyncing(String visitId);
  Future<Visit> markSynced(String visitId, {DateTime? syncedAt});
  Future<Visit> markSyncFailed(String visitId, {required String errorMessage});
  Future<void> resetInterruptedSyncs();
}

/// SQLite-backed implementation of [VisitRepository].
class SqliteVisitRepository implements VisitRepository {
  SqliteVisitRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<Database> get _db => _appDatabase.database;

  @override
  Future<Visit> saveVisit(Visit visit) async {
    try {
      final db = await _db;
      final now = DateTime.now();
      final visitToSave = visit.copyWith(updatedAt: visit.updatedAt ?? now);

      await db.insert(
        AppConstants.visitsTable,
        visitToSave.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return visitToSave;
    } catch (error) {
      if (error is DatabaseOperationException) rethrow;
      throw DatabaseOperationException('Could not save visit locally.', error);
    }
  }

  @override
  Future<Visit?> getVisitById(String id) async {
    try {
      final db = await _db;
      final rows = await db.query(
        AppConstants.visitsTable,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) {
        return null;
      }
      return Visit.fromMap(rows.first);
    } catch (error) {
      if (error is DatabaseOperationException) rethrow;
      throw DatabaseOperationException('Could not load visit details.', error);
    }
  }

  @override
  Future<List<Visit>> getTodaysVisits({DateTime? referenceDate}) async {
    try {
      final db = await _db;
      final targetDate = referenceDate ?? DateTime.now();
      final startUtc = AppDateUtils.startOfDay(
        targetDate,
      ).toUtc().toIso8601String();
      final endUtc = AppDateUtils.endOfDayExclusive(
        targetDate,
      ).toUtc().toIso8601String();

      final rows = await db.query(
        AppConstants.visitsTable,
        where: 'created_at >= ? AND created_at < ?',
        whereArgs: [startUtc, endUtc],
        orderBy: 'created_at DESC',
      );
      return rows.map(Visit.fromMap).toList();
    } catch (error) {
      if (error is DatabaseOperationException) rethrow;
      throw DatabaseOperationException("Could not load today's visits.", error);
    }
  }

  @override
  Future<List<Visit>> getAllVisits() async {
    try {
      final db = await _db;
      final rows = await db.query(
        AppConstants.visitsTable,
        orderBy: 'created_at DESC',
      );
      return rows.map(Visit.fromMap).toList();
    } catch (error) {
      if (error is DatabaseOperationException) rethrow;
      throw DatabaseOperationException('Could not load visits.', error);
    }
  }

  @override
  Future<List<Visit>> getPendingVisits() async {
    return _getVisitsByStatuses([SyncStatus.pending]);
  }

  @override
  Future<List<Visit>> getFailedVisits() async {
    return _getVisitsByStatuses([SyncStatus.failed]);
  }

  @override
  Future<List<Visit>> getUnsyncedVisits() async {
    return _getVisitsByStatuses([SyncStatus.pending, SyncStatus.failed]);
  }

  Future<List<Visit>> _getVisitsByStatuses(List<SyncStatus> statuses) async {
    try {
      final db = await _db;
      final placeholders = List.filled(statuses.length, '?').join(', ');
      final args = statuses.map((s) => s.storageValue).toList();

      final rows = await db.query(
        AppConstants.visitsTable,
        where: 'sync_status IN ($placeholders)',
        whereArgs: args,
        orderBy: 'created_at ASC',
      );
      return rows.map(Visit.fromMap).toList();
    } catch (error) {
      if (error is DatabaseOperationException) rethrow;
      throw DatabaseOperationException(
        'Could not load unsynced visits.',
        error,
      );
    }
  }

  @override
  Future<Visit> markSyncing(String visitId) async {
    try {
      final db = await _db;
      final existing = await getVisitById(visitId);
      if (existing == null) {
        throw DatabaseOperationException('Visit not found for sync.');
      }

      final now = DateTime.now();
      final updated = existing.copyWith(
        syncStatus: SyncStatus.syncing,
        updatedAt: now,
        lastSyncAttempt: now,
      );

      await db.update(
        AppConstants.visitsTable,
        {
          'sync_status': SyncStatus.syncing.storageValue,
          'updated_at': now.toUtc().toIso8601String(),
          'last_sync_attempt': now.toUtc().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [visitId],
      );
      return updated;
    } catch (error) {
      if (error is DatabaseOperationException) rethrow;
      throw DatabaseOperationException(
        'Could not update visit sync state.',
        error,
      );
    }
  }

  @override
  Future<Visit> markSynced(String visitId, {DateTime? syncedAt}) async {
    try {
      final db = await _db;
      final existing = await getVisitById(visitId);
      if (existing == null) {
        throw DatabaseOperationException('Visit not found to mark as synced.');
      }

      final timestamp = syncedAt ?? DateTime.now();
      final updated = existing.copyWith(
        syncStatus: SyncStatus.synced,
        updatedAt: timestamp,
        syncedAt: timestamp,
        clearLastSyncError: true,
      );

      await db.update(
        AppConstants.visitsTable,
        {
          'sync_status': SyncStatus.synced.storageValue,
          'updated_at': timestamp.toUtc().toIso8601String(),
          'synced_at': timestamp.toUtc().toIso8601String(),
          'last_sync_error': null,
        },
        where: 'id = ?',
        whereArgs: [visitId],
      );
      return updated;
    } catch (error) {
      if (error is DatabaseOperationException) rethrow;
      throw DatabaseOperationException(
        'Could not mark visit as synced.',
        error,
      );
    }
  }

  @override
  Future<Visit> markSyncFailed(
    String visitId, {
    required String errorMessage,
  }) async {
    try {
      final db = await _db;
      final existing = await getVisitById(visitId);
      if (existing == null) {
        throw DatabaseOperationException(
          'Visit not found to record sync failure.',
        );
      }

      final now = DateTime.now();
      final nextAttempts = existing.syncAttempts + 1;
      final updated = existing.copyWith(
        syncStatus: SyncStatus.failed,
        syncAttempts: nextAttempts,
        lastSyncAttempt: now,
        updatedAt: now,
        lastSyncError: errorMessage,
      );

      await db.update(
        AppConstants.visitsTable,
        {
          'sync_status': SyncStatus.failed.storageValue,
          'sync_attempts': nextAttempts,
          'last_sync_attempt': now.toUtc().toIso8601String(),
          'updated_at': now.toUtc().toIso8601String(),
          'last_sync_error': errorMessage,
        },
        where: 'id = ?',
        whereArgs: [visitId],
      );
      return updated;
    } catch (error) {
      if (error is DatabaseOperationException) rethrow;
      throw DatabaseOperationException('Could not record sync failure.', error);
    }
  }

  @override
  Future<void> resetInterruptedSyncs() {
    return _appDatabase.recoverInterruptedSyncs();
  }
}
