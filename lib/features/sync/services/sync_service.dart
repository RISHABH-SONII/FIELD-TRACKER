import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/connectivity_service.dart';
import '../../visits/models/visit.dart';
import '../../visits/repositories/visit_repository.dart';
import 'mock_visit_api.dart';

/// Summary of a synchronization batch run.
class SyncBatchResult {
  const SyncBatchResult({
    required this.attempted,
    required this.succeeded,
    required this.failed,
    required this.skippedOffline,
    this.alreadyRunning = false,
  });

  final int attempted;
  final int succeeded;
  final int failed;
  final bool skippedOffline;
  final bool alreadyRunning;
}

/// Offline-first synchronization engine coordinating SQLite persistence,
/// connectivity state, and remote upload attempts.
class SyncService {
  SyncService({
    required VisitRepository visitRepository,
    required ConnectivityService connectivityService,
    required MockVisitApi mockApi,
    VoidCallback? onVisitsChanged,
  }) : _visitRepository = visitRepository,
       _connectivityService = connectivityService,
       _mockApi = mockApi,
       _onVisitsChanged = onVisitsChanged;

  final VisitRepository _visitRepository;
  final ConnectivityService _connectivityService;
  final MockVisitApi _mockApi;
  VoidCallback? _onVisitsChanged;

  final Set<String> _inFlightVisitIds = <String>{};
  bool _isBatchRunning = false;
  StreamSubscription<bool>? _connectivitySubscription;
  Timer? _periodicTimer;

  bool get isSyncing => _isBatchRunning || _inFlightVisitIds.isNotEmpty;

  void setOnVisitsChanged(VoidCallback? callback) {
    _onVisitsChanged = callback;
  }

  /// Initializes recovery of interrupted syncs, connectivity listeners,
  /// periodic foreground retry, and performs an initial sync check.
  Future<void> initialize() async {
    await _visitRepository.resetInterruptedSyncs();

    _connectivitySubscription?.cancel();
    _connectivitySubscription = _connectivityService.onConnectivityChanged
        .listen((online) {
          if (online) {
            unawaited(syncPendingVisits(includeFailed: true));
          }
        });

    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(AppConstants.periodicSyncInterval, (_) {
      if (_connectivityService.isOnline.value && !_isBatchRunning) {
        unawaited(syncPendingVisits(includeFailed: true));
      }
    });

    if (_connectivityService.isOnline.value) {
      await syncPendingVisits(includeFailed: true);
    }
  }

  /// Synchronizes all pending visits (and optionally retryable failed visits).
  ///
  /// Prevents concurrent batch runs and duplicate per-visit uploads.
  Future<SyncBatchResult> syncPendingVisits({
    bool includeFailed = true,
    bool isManualTrigger = false,
  }) async {
    if (_isBatchRunning) {
      return const SyncBatchResult(
        attempted: 0,
        succeeded: 0,
        failed: 0,
        skippedOffline: false,
        alreadyRunning: true,
      );
    }

    final online = await _connectivityService.checkConnectivity();
    if (!online) {
      return const SyncBatchResult(
        attempted: 0,
        succeeded: 0,
        failed: 0,
        skippedOffline: true,
      );
    }

    _isBatchRunning = true;
    int attempted = 0;
    int succeeded = 0;
    int failed = 0;

    try {
      final candidates = includeFailed
          ? await _visitRepository.getUnsyncedVisits()
          : await _visitRepository.getPendingVisits();

      for (final visit in candidates) {
        if (!_connectivityService.isOnline.value) {
          break;
        }

        // For automatic retries of failed visits, enforce max attempts and backoff.
        if (!isManualTrigger && visit.syncStatus == SyncStatus.failed) {
          if (visit.syncAttempts >= AppConstants.maxAutomaticRetryAttempts) {
            continue;
          }
          if (!_hasBackoffElapsed(visit)) {
            continue;
          }
        }

        attempted++;
        final result = await syncSingleVisit(
          visit.id,
          isManualTrigger: isManualTrigger,
        );
        if (result?.syncStatus == SyncStatus.synced) {
          succeeded++;
        } else if (result?.syncStatus == SyncStatus.failed) {
          failed++;
        }
      }
    } finally {
      _isBatchRunning = false;
      _notifyChanged();
    }

    return SyncBatchResult(
      attempted: attempted,
      succeeded: succeeded,
      failed: failed,
      skippedOffline: false,
    );
  }

  /// Synchronizes a single visit by [visitId].
  ///
  /// Never marks a visit as `Synced` unless [MockVisitApi.uploadVisit] succeeds.
  /// Preserves all visit data if upload fails or connectivity drops.
  Future<Visit?> syncSingleVisit(
    String visitId, {
    bool isManualTrigger = false,
  }) async {
    if (_inFlightVisitIds.contains(visitId)) {
      return _visitRepository.getVisitById(visitId);
    }

    // Reserve the lock synchronously before any `await` to prevent concurrent
    // callers from entering simultaneously.
    _inFlightVisitIds.add(visitId);
    try {
      final existing = await _visitRepository.getVisitById(visitId);
      if (existing == null || existing.syncStatus == SyncStatus.synced) {
        return existing;
      }

      final online = isManualTrigger
          ? await _connectivityService.checkConnectivity()
          : _connectivityService.isOnline.value;

      if (!online) {
        if (isManualTrigger) {
          final failedVisit = await _visitRepository.markSyncFailed(
            visitId,
            errorMessage:
                'No internet connection. Visit remains saved locally.',
          );
          _notifyChanged();
          return failedVisit;
        }
        return existing;
      }

      await _visitRepository.markSyncing(visitId);
      _notifyChanged();

      final syncedAt = await _mockApi.uploadVisit(existing);
      final syncedVisit = await _visitRepository.markSynced(
        visitId,
        syncedAt: syncedAt,
      );
      return syncedVisit;
    } on MockVisitApiException catch (error) {
      return await _visitRepository.markSyncFailed(
        visitId,
        errorMessage: error.message,
      );
    } catch (error) {
      return await _visitRepository.markSyncFailed(
        visitId,
        errorMessage: 'Unexpected sync error: $error',
      );
    } finally {
      _inFlightVisitIds.remove(visitId);
      _notifyChanged();
    }
  }

  bool _hasBackoffElapsed(Visit visit) {
    if (visit.lastSyncAttempt == null) {
      return true;
    }
    final exponent = min(visit.syncAttempts, 5);
    final delaySeconds =
        AppConstants.baseRetryDelay.inSeconds * pow(2, exponent).toInt();
    final nextAllowedAt = visit.lastSyncAttempt!.add(
      Duration(seconds: delaySeconds),
    );
    return DateTime.now().isAfter(nextAllowedAt);
  }

  void _notifyChanged() {
    _onVisitsChanged?.call();
  }

  void dispose() {
    _connectivitySubscription?.cancel();
    _periodicTimer?.cancel();
  }
}
