import 'dart:io';

import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../models/visit.dart';
import 'app_button.dart';
import 'status_badge.dart';

/// Bottom sheet displaying complete details and sync diagnostics for a [Visit].
class VisitDetailSheet extends StatelessWidget {
  const VisitDetailSheet({super.key, required this.visit, this.onRetrySync});

  final Visit visit;
  final VoidCallback? onRetrySync;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: AppTheme.surfaceWhite,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              visit.shopName,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          StatusBadge(status: visit.syncStatus),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppDateUtils.formatFullDateTime(visit.createdAt),
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _SectionCard(
                        title: 'Visit Details',
                        children: [
                          _DetailRow(
                            label: 'Outcome',
                            value: visit.outcome.label,
                          ),
                          const Divider(
                            height: 20,
                            color: AppTheme.borderSubtle,
                          ),
                          const Text(
                            'Notes',
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            visit.hasNote
                                ? visit.note!
                                : 'No additional notes recorded.',
                            style: TextStyle(
                              color: visit.hasNote
                                  ? AppTheme.textPrimary
                                  : AppTheme.textMuted,
                              fontSize: 14,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                      if (visit.hasPhoto) ...[
                        const SizedBox(height: 14),
                        _SectionCard(
                          title: 'Shop Front Photo',
                          children: [_PhotoPreview(path: visit.photoPath!)],
                        ),
                      ],
                      const SizedBox(height: 14),
                      _SectionCard(
                        title: 'Synchronization Status',
                        children: [
                          _DetailRow(
                            label: 'Current Status',
                            value: visit.syncStatus.label,
                          ),
                          const SizedBox(height: 10),
                          _DetailRow(
                            label: 'Sync Attempts',
                            value: visit.syncAttempts.toString(),
                          ),
                          if (visit.lastSyncAttempt != null) ...[
                            const SizedBox(height: 10),
                            _DetailRow(
                              label: 'Last Attempt',
                              value: AppDateUtils.formatFullDateTime(
                                visit.lastSyncAttempt!,
                              ),
                            ),
                          ],
                          if (visit.syncedAt != null) ...[
                            const SizedBox(height: 10),
                            _DetailRow(
                              label: 'Synced At',
                              value: AppDateUtils.formatFullDateTime(
                                visit.syncedAt!,
                              ),
                            ),
                          ],
                          if (visit.lastSyncError != null &&
                              visit.lastSyncError!.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppTheme.failedBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                visit.lastSyncError!,
                                style: const TextStyle(
                                  color: AppTheme.failedFg,
                                  fontSize: 13,
                                  height: 1.4,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (visit.canRetry && onRetrySync != null) ...[
                        const SizedBox(height: 20),
                        AppButton(
                          label: visit.syncStatus == SyncStatus.failed
                              ? 'Retry Sync Now'
                              : 'Sync Now',
                          icon: Icons.sync_rounded,
                          onPressed: onRetrySync,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.scaffoldBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppTheme.navyPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final file = File(path);
    if (!file.existsSync()) {
      return Container(
        height: 120,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.broken_image_outlined, color: AppTheme.textMuted),
            SizedBox(height: 6),
            Text(
              'Photo file is no longer available on this device.',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(
        file,
        height: 190,
        width: double.infinity,
        fit: BoxFit.cover,
      ),
    );
  }
}
