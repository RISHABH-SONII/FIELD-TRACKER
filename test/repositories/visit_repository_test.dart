import 'package:flutter_test/flutter_test.dart';
import 'package:log_visit/data/database/app_database.dart';
import 'package:log_visit/features/visits/models/visit.dart';
import 'package:log_visit/features/visits/repositories/visit_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase appDatabase;
  late SqliteVisitRepository repository;

  setUp(() async {
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    repository = SqliteVisitRepository(appDatabase);
    await appDatabase.database;
  });

  tearDown(() async {
    await appDatabase.close();
  });

  Visit buildVisit({
    String id = 'visit-1',
    String shopName = 'Sunrise Mart',
    VisitOutcome outcome = VisitOutcome.orderPlaced,
    String? note = 'Ordered 10 cartons',
    String? photoPath,
    DateTime? createdAt,
    SyncStatus syncStatus = SyncStatus.pending,
  }) {
    final now = createdAt ?? DateTime.now();
    return Visit(
      id: id,
      shopName: shopName,
      outcome: outcome,
      note: note,
      photoPath: photoPath,
      createdAt: now,
      updatedAt: now,
      syncStatus: syncStatus,
    );
  }

  test('saves a visit locally and retrieves it by id', () async {
    final visit = buildVisit(photoPath: '/tmp/shop_front.jpg');

    await repository.saveVisit(visit);
    final loaded = await repository.getVisitById(visit.id);

    expect(loaded, isNotNull);
    expect(loaded!.id, visit.id);
    expect(loaded.shopName, 'Sunrise Mart');
    expect(loaded.outcome, VisitOutcome.orderPlaced);
    expect(loaded.note, 'Ordered 10 cartons');
    expect(loaded.photoPath, '/tmp/shop_front.jpg');
    expect(loaded.syncStatus, SyncStatus.pending);
  });

  test(
    "retrieves only today's visits while preserving historical records",
    () async {
      final now = DateTime.now();
      final yesterday = now.subtract(const Duration(days: 1));

      await repository.saveVisit(buildVisit(id: 'today-1', createdAt: now));
      await repository.saveVisit(
        buildVisit(
          id: 'yesterday-1',
          shopName: 'Old Corner Shop',
          createdAt: yesterday,
        ),
      );

      final todays = await repository.getTodaysVisits(referenceDate: now);
      final all = await repository.getAllVisits();

      expect(todays.map((v) => v.id), ['today-1']);
      expect(all.length, 2);
    },
  );

  test('marks visit synced and clears previous sync error', () async {
    final visit = buildVisit();
    await repository.saveVisit(visit);

    await repository.markSyncFailed(
      visit.id,
      errorMessage: '503 Service Unavailable',
    );
    final synced = await repository.markSynced(visit.id);

    expect(synced.syncStatus, SyncStatus.synced);
    expect(synced.syncedAt, isNotNull);
    expect(synced.lastSyncError, isNull);
    expect(synced.syncAttempts, 1);
  });

  test('records sync failure without deleting the visit', () async {
    final visit = buildVisit();
    await repository.saveVisit(visit);

    final failed1 = await repository.markSyncFailed(
      visit.id,
      errorMessage: 'Timeout',
    );
    final failed2 = await repository.markSyncFailed(
      visit.id,
      errorMessage: 'Server Error',
    );

    expect(failed1.syncAttempts, 1);
    expect(failed2.syncAttempts, 2);
    expect(failed2.syncStatus, SyncStatus.failed);
    expect(failed2.lastSyncError, 'Server Error');

    final persisted = await repository.getVisitById(visit.id);
    expect(persisted, isNotNull);
    expect(persisted!.shopName, visit.shopName);
  });

  test('recovers interrupted syncing records back to pending', () async {
    final visit = buildVisit(syncStatus: SyncStatus.syncing);
    await repository.saveVisit(visit);

    await repository.resetInterruptedSyncs();
    final recovered = await repository.getVisitById(visit.id);

    expect(recovered, isNotNull);
    expect(recovered!.syncStatus, SyncStatus.pending);
  });
}
