import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_utils.dart';
import '../controllers/visits_controller.dart';
import '../models/visit.dart';
import '../widgets/connectivity_banner.dart';
import '../widgets/empty_visits_state.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/summary_metrics_grid.dart';
import '../widgets/sync_simulation_sheet.dart';
import '../widgets/visit_card.dart';
import '../widgets/visit_detail_sheet.dart';

/// Screen 1: Today's Visits dashboard and primary landing screen.
class TodaysVisitsScreen extends StatelessWidget {
  const TodaysVisitsScreen({super.key});

  VisitsController get _controller => Get.find<VisitsController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppTheme.navyPrimary,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.store_mall_directory_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text(AppConstants.appName),
          ],
        ),
        actions: [
          Obx(() => _NetworkStatusPill(isOnline: _controller.onlineRx.value)),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Sync & Network Simulation',
            icon: const Icon(Icons.tune_rounded, size: 22),
            onPressed: () => _openSimulationSheet(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final isLoading = _controller.isLoading.value;
          final isOnline = _controller.onlineRx.value;
          final showBackOnline = _controller.showBackOnlineBanner.value;
          final visits = _controller.todaysVisits;
          final isSyncing = _controller.isSyncing.value;

          return RefreshIndicator(
            color: AppTheme.navyPrimary,
            onRefresh: _controller.refreshDashboard,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DashboardHeader(
                          isSyncing: isSyncing,
                          onSyncNow: () => _handleSyncNow(context),
                        ),
                        const SizedBox(height: 16),
                        ConnectivityBanner(
                          isOnline: isOnline,
                          showBackOnlineBanner: showBackOnline,
                        ),
                        SummaryMetricsGrid(
                          total: _controller.totalCount,
                          synced: _controller.syncedCount,
                          pending: _controller.pendingCount,
                          failed: _controller.failedCount,
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Today's Visits",
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                            if (visits.isNotEmpty)
                              Text(
                                '${visits.length} ${visits.length == 1 ? 'visit' : 'visits'}',
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                if (isLoading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: AppLoadingIndicator(),
                  )
                else if (visits.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyVisitsState(
                      onLogFirstVisit: () => _openLogVisit(),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    sliver: SliverList.separated(
                      itemCount: visits.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final visit = visits[index];
                        return VisitCard(
                          visit: visit,
                          onTap: () => _openVisitDetail(context, visit),
                          onRetry: visit.syncStatus == SyncStatus.failed
                              ? () => _handleRetryVisit(context, visit.id)
                              : null,
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openLogVisit,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Log Visit',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  void _openLogVisit() {
    Get.toNamed(AppRoutes.logVisit);
  }

  void _openSimulationSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SyncSimulationSheet(controller: _controller),
    );
  }

  void _openVisitDetail(BuildContext context, Visit visit) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => VisitDetailSheet(
        visit: visit,
        onRetrySync: visit.canRetry
            ? () {
                Navigator.of(sheetContext).pop();
                _handleRetryVisit(context, visit.id);
              }
            : null,
      ),
    );
  }

  Future<void> _handleSyncNow(BuildContext context) async {
    final result = await _controller.syncNow();
    if (!context.mounted) return;

    String message;
    if (result.alreadyRunning) {
      message = 'Synchronization is already in progress.';
    } else if (result.skippedOffline) {
      message = "You're offline. Visits remain safely saved on this device.";
    } else if (result.attempted == 0) {
      message = 'All visits are already synced.';
    } else if (result.failed == 0) {
      message =
          'Synced ${result.succeeded} ${result.succeeded == 1 ? 'visit' : 'visits'}.';
    } else {
      message =
          'Synced ${result.succeeded}, failed ${result.failed}. Tap Retry on failed visits.';
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleRetryVisit(BuildContext context, String visitId) async {
    final updated = await _controller.retryVisit(visitId);
    if (!context.mounted || updated == null) return;

    final message = updated.syncStatus == SyncStatus.synced
        ? 'Visit "${updated.shopName}" synced successfully.'
        : (updated.lastSyncError ??
              'Sync failed. Visit remains saved locally.');

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.isSyncing, required this.onSyncNow});

  final bool isSyncing;
  final VoidCallback onSyncNow;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppDateUtils.greeting(),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                AppDateUtils.formatHeaderDate(),
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: isSyncing ? null : onSyncNow,
          icon: isSyncing
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppTheme.navyPrimary,
                    ),
                  ),
                )
              : const Icon(Icons.sync_rounded, size: 18),
          label: Text(isSyncing ? 'Syncing' : 'Sync Now'),
        ),
      ],
    );
  }
}

class _NetworkStatusPill extends StatelessWidget {
  const _NetworkStatusPill({required this.isOnline});

  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    final bg = isOnline ? AppTheme.syncedBg : AppTheme.pendingBg;
    final fg = isOnline ? AppTheme.syncedFg : AppTheme.pendingFg;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            isOnline ? 'Online' : 'Offline',
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
