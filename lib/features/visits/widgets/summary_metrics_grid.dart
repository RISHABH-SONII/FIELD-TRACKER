import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';

/// Displays today's visit counts broken down by sync status.
class SummaryMetricsGrid extends StatelessWidget {
  const SummaryMetricsGrid({
    super.key,
    required this.total,
    required this.synced,
    required this.pending,
    required this.failed,
  });

  final int total;
  final int synced;
  final int pending;
  final int failed;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 360;
        return Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'Total',
                count: total,
                color: AppTheme.navyPrimary,
                background: AppTheme.surfaceWhite,
                compact: isCompact,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricTile(
                label: 'Synced',
                count: synced,
                color: AppTheme.syncedFg,
                background: AppTheme.surfaceWhite,
                compact: isCompact,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricTile(
                label: 'Pending',
                count: pending,
                color: AppTheme.pendingFg,
                background: AppTheme.surfaceWhite,
                compact: isCompact,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricTile(
                label: 'Failed',
                count: failed,
                color: AppTheme.failedFg,
                background: AppTheme.surfaceWhite,
                compact: isCompact,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.count,
    required this.color,
    required this.background,
    required this.compact,
  });

  final String label;
  final int count;
  final Color color;
  final Color background;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count.toString(),
            style: TextStyle(
              color: color,
              fontSize: compact ? 19 : 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
