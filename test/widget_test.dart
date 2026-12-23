import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:log_visit/app/app.dart';
import 'package:log_visit/app/routes/app_routes.dart';
import 'package:log_visit/core/services/connectivity_service.dart';
import 'package:log_visit/core/services/photo_storage_service.dart';
import 'package:log_visit/features/sync/services/mock_visit_api.dart';
import 'package:log_visit/features/sync/services/sync_service.dart';
import 'package:log_visit/features/visits/controllers/visits_controller.dart';
import 'package:log_visit/features/visits/models/visit.dart';
import 'package:log_visit/features/visits/repositories/visit_repository.dart';

class _InMemoryVisitRepository implements VisitRepository {
  final Map<String, Visit> _store = <String, Visit>{};

  @override
  Future<List<Visit>> getAllVisits() async => _store.values.toList();

  @override
  Future<List<Visit>> getFailedVisits() async =>
      _store.values.where((v) => v.syncStatus == SyncStatus.failed).toList();

  @override
  Future<List<Visit>> getPendingVisits() async =>
      _store.values.where((v) => v.syncStatus == SyncStatus.pending).toList();

  @override
  Future<List<Visit>> getTodaysVisits({DateTime? referenceDate}) async =>
      _store.values.toList().reversed.toList();

  @override
  Future<List<Visit>> getUnsyncedVisits() async => _store.values
      .where(
        (v) =>
            v.syncStatus == SyncStatus.pending ||
            v.syncStatus == SyncStatus.failed,
      )
      .toList();

  @override
  Future<Visit?> getVisitById(String id) async => _store[id];

  @override
  Future<Visit> markSyncFailed(
    String visitId, {
    required String errorMessage,
  }) async {
    final existing = _store[visitId]!;
    final updated = existing.copyWith(
      syncStatus: SyncStatus.failed,
      syncAttempts: existing.syncAttempts + 1,
      lastSyncAttempt: DateTime.now(),
      lastSyncError: errorMessage,
    );
    _store[visitId] = updated;
    return updated;
  }

  @override
  Future<Visit> markSynced(String visitId, {DateTime? syncedAt}) async {
    final existing = _store[visitId]!;
    final updated = existing.copyWith(
      syncStatus: SyncStatus.synced,
      syncedAt: syncedAt ?? DateTime.now(),
      clearLastSyncError: true,
    );
    _store[visitId] = updated;
    return updated;
  }

  @override
  Future<Visit> markSyncing(String visitId) async {
    final existing = _store[visitId]!;
    final updated = existing.copyWith(
      syncStatus: SyncStatus.syncing,
      lastSyncAttempt: DateTime.now(),
    );
    _store[visitId] = updated;
    return updated;
  }

  @override
  Future<void> resetInterruptedSyncs() async {}

  @override
  Future<Visit> saveVisit(Visit visit) async {
    _store[visit.id] = visit;
    return visit;
  }
}

class _TestConnectivityService implements ConnectivityService {
  @override
  final RxBool isOnline = true.obs;

  @override
  final RxBool isSimulatedOffline = false.obs;

  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  @override
  Future<bool> checkConnectivity() async => isOnline.value;

  @override
  Future<void> initialize() async {}

  @override
  void setSimulatedOffline(bool value) {
    isSimulatedOffline.value = value;
    isOnline.value = !value;
  }

  @override
  void dispose() {
    _controller.close();
  }
}

void main() {
  setUp(() {
    Get.reset();
    final repository = _InMemoryVisitRepository();
    final connectivity = _TestConnectivityService();
    final mockApi = MockVisitApi(networkDelay: Duration.zero);
    final syncService = SyncService(
      visitRepository: repository,
      connectivityService: connectivity,
      mockApi: mockApi,
    );

    Get.put<VisitRepository>(repository);
    Get.put<ConnectivityService>(connectivity);
    Get.put<MockVisitApi>(mockApi);
    Get.put<SyncService>(syncService);
    Get.put<PhotoStorageService>(PhotoStorageService());
    Get.put<VisitsController>(
      VisitsController(
        visitRepository: repository,
        syncService: syncService,
        connectivityService: connectivity,
        mockApi: mockApi,
      ),
    );
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets('renders empty state, validates form, and saves visit', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const FieldTrackApp(initialRoute: AppRoutes.todaysVisits),
    );
    await tester.pumpAndSettle();

    expect(find.text('FieldTrack'), findsOneWidget);
    expect(find.text('No visits recorded today.'), findsOneWidget);
    expect(find.text('Log Your First Visit'), findsOneWidget);

    await tester.tap(find.text('Log Your First Visit'));
    await tester.pumpAndSettle();

    expect(find.text('Log New Visit'), findsOneWidget);

    await tester.ensureVisible(find.text('Save Visit'));
    await tester.tap(find.text('Save Visit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Please enter the shop name.'), findsOneWidget);
    expect(find.text('Please select a visit outcome.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Green Valley Mart');
    await tester.ensureVisible(find.text('Order Placed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Order Placed'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save Visit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Visit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Green Valley Mart'), findsOneWidget);
    expect(find.text('Synced'), findsAtLeastNWidgets(1));
  });
}
