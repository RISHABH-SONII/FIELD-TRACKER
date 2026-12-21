import 'dart:async';

import 'package:get/get.dart';

import '../../../core/services/connectivity_service.dart';
import '../../sync/services/mock_visit_api.dart';
import '../../sync/services/sync_service.dart';
import '../models/visit.dart';
import '../repositories/visit_repository.dart';

/// GetX controller for the Today's Visits dashboard.
class VisitsController extends GetxController {
  VisitsController({
    required VisitRepository visitRepository,
    required SyncService syncService,
    required ConnectivityService connectivityService,
    required MockVisitApi mockApi,
  }) : _visitRepository = visitRepository,
       _syncService = syncService,
       _connectivityService = connectivityService,
       _mockApi = mockApi;

  final VisitRepository _visitRepository;
  final SyncService _syncService;
  final ConnectivityService _connectivityService;
  final MockVisitApi _mockApi;

  final RxList<Visit> todaysVisits = <Visit>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isSyncing = false.obs;
  final RxBool showBackOnlineBanner = false.obs;
  final RxnString errorMessage = RxnString();
  final Rx<MockApiFailureMode> failureMode = MockApiFailureMode.none.obs;

  StreamSubscription<bool>? _connectivitySubscription;
  Timer? _backOnlineBannerTimer;

  bool get isOnline => _connectivityService.isOnline.value;
  bool get isSimulatedOffline => _connectivityService.isSimulatedOffline.value;
  RxBool get onlineRx => _connectivityService.isOnline;
  RxBool get simulatedOfflineRx => _connectivityService.isSimulatedOffline;

  int get totalCount => todaysVisits.length;
  int get syncedCount =>
      todaysVisits.where((v) => v.syncStatus == SyncStatus.synced).length;
  int get pendingCount => todaysVisits
      .where(
        (v) =>
            v.syncStatus == SyncStatus.pending ||
            v.syncStatus == SyncStatus.syncing,
      )
      .length;
  int get failedCount =>
      todaysVisits.where((v) => v.syncStatus == SyncStatus.failed).length;

  @override
  void onInit() {
    super.onInit();
    failureMode.value = _mockApi.failureMode;
    _syncService.setOnVisitsChanged(_handleSyncUpdate);

    _connectivitySubscription = _connectivityService.onConnectivityChanged
        .listen((online) {
          if (online) {
            _triggerBackOnlineBanner();
          } else {
            showBackOnlineBanner.value = false;
          }
        });

    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    await loadTodaysVisits();
    isSyncing.value = _syncService.isSyncing;
    if (isOnline) {
      await _syncService.syncPendingVisits(includeFailed: true);
    }
  }

  void _triggerBackOnlineBanner() {
    _backOnlineBannerTimer?.cancel();
    showBackOnlineBanner.value = true;
    _backOnlineBannerTimer = Timer(const Duration(seconds: 4), () {
      showBackOnlineBanner.value = false;
    });
  }

  void _handleSyncUpdate() {
    isSyncing.value = _syncService.isSyncing;
    unawaited(loadTodaysVisits(showLoadingIndicator: false));
  }

  /// Loads today's visits from SQLite.
  Future<void> loadTodaysVisits({bool showLoadingIndicator = false}) async {
    if (showLoadingIndicator) {
      isLoading.value = true;
    }
    try {
      final visits = await _visitRepository.getTodaysVisits();
      todaysVisits.assignAll(visits);
      errorMessage.value = null;
    } catch (error) {
      errorMessage.value = error.toString();
    } finally {
      isLoading.value = false;
    }
  }

  /// Handles pull-to-refresh by reloading local visits and syncing if online.
  Future<void> refreshDashboard() async {
    await loadTodaysVisits();
    if (isOnline) {
      await syncNow(silentIfEmpty: true);
    }
  }

  /// Called immediately after a new visit is saved locally.
  Future<void> onVisitSaved(Visit visit) async {
    await loadTodaysVisits();
    if (isOnline) {
      unawaited(_syncService.syncSingleVisit(visit.id));
    }
  }

  /// Manually triggers synchronization of all pending and failed visits.
  Future<SyncBatchResult> syncNow({bool silentIfEmpty = false}) async {
    final result = await _syncService.syncPendingVisits(
      includeFailed: true,
      isManualTrigger: true,
    );
    await loadTodaysVisits();
    isSyncing.value = _syncService.isSyncing;
    return result;
  }

  /// Manually retries synchronization for a single visit.
  Future<Visit?> retryVisit(String visitId) async {
    final result = await _syncService.syncSingleVisit(
      visitId,
      isManualTrigger: true,
    );
    await loadTodaysVisits();
    isSyncing.value = _syncService.isSyncing;
    return result;
  }

  /// Toggles simulated offline mode for testing offline-first behavior.
  void setSimulatedOffline(bool value) {
    _connectivityService.setSimulatedOffline(value);
  }

  /// Updates the mock API failure mode for testing failure & retry flows.
  void setMockFailureMode(MockApiFailureMode mode) {
    _mockApi.failureMode = mode;
    failureMode.value = mode;
  }

  @override
  void onClose() {
    _connectivitySubscription?.cancel();
    _backOnlineBannerTimer?.cancel();
    _syncService.setOnVisitsChanged(null);
    super.onClose();
  }
}
