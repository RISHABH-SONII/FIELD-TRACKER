import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../models/visit.dart';

/// Displays a distinct icon and pill badge for each [SyncStatus].
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status, this.compact = false});

  final SyncStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(status);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == SyncStatus.syncing)
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                valueColor: AlwaysStoppedAnimation<Color>(style.foreground),
              ),
            )
          else
            Icon(style.icon, size: 13, color: style.foreground),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: TextStyle(
              color: style.foreground,
              fontSize: compact ? 11.5 : 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  _BadgeStyle _styleFor(SyncStatus status) {
    switch (status) {
      case SyncStatus.pending:
        return const _BadgeStyle(
          background: AppTheme.pendingBg,
          foreground: AppTheme.pendingFg,
          icon: Icons.schedule_rounded,
        );
      case SyncStatus.syncing:
        return const _BadgeStyle(
          background: AppTheme.syncingBg,
          foreground: AppTheme.syncingFg,
          icon: Icons.sync_rounded,
        );
      case SyncStatus.synced:
        return const _BadgeStyle(
          background: AppTheme.syncedBg,
          foreground: AppTheme.syncedFg,
          icon: Icons.check_circle_rounded,
        );
      case SyncStatus.failed:
        return const _BadgeStyle(
          background: AppTheme.failedBg,
          foreground: AppTheme.failedFg,
          icon: Icons.error_outline_rounded,
        );
    }
  }
}

class _BadgeStyle {
  const _BadgeStyle({
    required this.background,
    required this.foreground,
    required this.icon,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
}
