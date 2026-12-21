import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';

/// Subtle animated banner communicating offline persistence or reconnection sync.
class ConnectivityBanner extends StatelessWidget {
  const ConnectivityBanner({
    super.key,
    required this.isOnline,
    required this.showBackOnlineBanner,
  });

  final bool isOnline;
  final bool showBackOnlineBanner;

  @override
  Widget build(BuildContext context) {
    final bool visible = !isOnline || showBackOnlineBanner;

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: visible
          ? Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: !isOnline ? AppTheme.pendingBg : AppTheme.syncedBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (!isOnline ? AppTheme.pendingFg : AppTheme.syncedFg)
                        .withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      !isOnline
                          ? Icons.cloud_off_rounded
                          : Icons.cloud_done_rounded,
                      size: 18,
                      color: !isOnline ? AppTheme.pendingFg : AppTheme.syncedFg,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        !isOnline
                            ? "You're offline. Your visits are safely saved on this device."
                            : "You're back online. Syncing pending visits...",
                        style: TextStyle(
                          color: !isOnline
                              ? AppTheme.pendingFg
                              : AppTheme.syncedFg,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
