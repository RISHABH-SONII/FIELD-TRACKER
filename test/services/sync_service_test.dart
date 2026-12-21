import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:log_visit/core/services/connectivity_service.dart';
import 'package:log_visit/data/database/app_database.dart';
import 'package:log_visit/features/sync/services/mock_visit_api.dart';
import 'package:log_visit/features/sync/services/sync_service.dart';
import 'package:log_visit/features/visits/models/visit.dart';
import 'package:log_visit/features/visits/repositories/visit_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({bool initialOnline = true})
    : isOnline = initialOnline.obs;

  @override
  final RxBool isOnline;

  @override
  final RxBool isSimulatedOffline = false.obs;

  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  void setOnline(bool online) {
    final prev = isOnline.value;
    isOnline.value = online;
    if (prev != online) {
      _controller.add(online);
    }
  }

  @override
  Future<bool> checkConnectivity() async => isOnline.value;

  @override
  Future<void> initialize() async {}

  @override
  void setSimulatedOffline(bool value) {
    isSimulatedOffline.value = value;
    setOnline(!value);
  }

  @override
  void dispose() {
    _controller.close();
  }
}

class CountingMockVisitApi extends MockVisitApi {
  CountingMockVisitApi({
    super.networkDelay = Duration.zero,
    super.failureMode = MockApiFailureMode.none,
  });

  int uploadCallCount = 0;

  @override
  Future<DateTime> uploadVisit(Visit visit) async {
    uploadCallCount++;
    return super.uploadVisit(visit);
  }
}

void main() {
  sqfliteFfiInit();

  late AppDatabase appDatabase;
  late SqliteVisitRepository repository;
  late FakeConnectivityService connectivity;
  late CountingMockVisitApi mockApi;
  late SyncService syncService;

  setUp(() async {
    appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    repository = SqliteVisitRepository(appDatabase);
    await appDatabase.database;

    connectivity = FakeConnectivityService(initialOnline: true);
    mockApi = CountingMockVisitApi();
    syncService = SyncService(
      visitRepository: repository,
      connectivityService: connectivity,
      mockApi: mockApi,
    );
    await syncService.initialize();
  });

  tearDown(() async {
    syncService.dispose();
    connectivity.dispose();
    await appDatabase.close();
  });

  Visit makeVisit({String id = 'v-1', String shopName = 'Metro Store'}) {
    final now = DateTime.now();
    return Visit(
      id: id,
      shopName: shopName,
      outcome: VisitOutcome.interested,
      note: 'Needs catalog',
      createdAt: now,
      updatedAt: now,
      syncStatus: SyncStatus.pending,
    );
  }

  test(
    'saving while offline retains Pending status without calling API',
    () async {
      connectivity.setOnline(false);
      final visit = makeVisit();
      await repository.saveVisit(visit);

      final result = await syncService.syncPendingVisits();
      final saved = await repository.getVisitById(visit.id);

      expect(result.skippedOffline, isTrue);
      expect(mockApi.uploadCallCount, 0);
      expect(saved!.syncStatus, SyncStatus.pending);
    },
  );

  test('successful sync updates status to Synced', () async {
    final visit = makeVisit();
    await repository.saveVisit(visit);

    final synced = await syncService.syncSingleVisit(visit.id);

    expect(synced, isNotNull);
    expect(synced!.syncStatus, SyncStatus.synced);
    expect(synced.syncedAt, isNotNull);
    expect(mockApi.uploadCallCount, 1);
  });

  test(
    'failed sync updates status to Failed and never deletes the visit',
    () async {
      mockApi.failureMode = MockApiFailureMode.alwaysFail;
      final visit = makeVisit();
      await repository.saveVisit(visit);

      final failed = await syncService.syncSingleVisit(visit.id);
      final persisted = await repository.getVisitById(visit.id);

      expect(failed!.syncStatus, SyncStatus.failed);
      expect(failed.syncAttempts, 1);
      expect(failed.lastSyncError, isNotNull);
      expect(persisted, isNotNull);
      expect(persisted!.shopName, 'Metro Store');
    },
  );

  test('retry after failure succeeds when API recovers', () async {
    mockApi.failureMode = MockApiFailureMode.alwaysFail;
    final visit = makeVisit();
    await repository.saveVisit(visit);

    final failed = await syncService.syncSingleVisit(visit.id);
    expect(failed!.syncStatus, SyncStatus.failed);
    expect(failed.syncAttempts, 1);

    mockApi.failureMode = MockApiFailureMode.none;
    final retried = await syncService.syncSingleVisit(
      visit.id,
      isManualTrigger: true,
    );

    expect(retried!.syncStatus, SyncStatus.synced);
    expect(retried.lastSyncError, isNull);
    expect(retried.syncedAt, isNotNull);
  });

  test('connectivity restoration automatically syncs pending visits', () async {
    connectivity.setOnline(false);
    final visit = makeVisit();
    await repository.saveVisit(visit);

    connectivity.setOnline(true);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final updated = await repository.getVisitById(visit.id);
    expect(updated!.syncStatus, SyncStatus.synced);
  });

  test('prevents duplicate simultaneous sync for the same visit', () async {
    mockApi.networkDelay = const Duration(milliseconds: 80);
    final visit = makeVisit();
    await repository.saveVisit(visit);

    await Future.wait([
      syncService.syncSingleVisit(visit.id),
      syncService.syncSingleVisit(visit.id),
    ]);

    expect(mockApi.uploadCallCount, 1);
  });
}
