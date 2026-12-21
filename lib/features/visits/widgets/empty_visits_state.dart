import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import 'app_button.dart';

/// Empty state displayed when no visits have been logged today.
class EmptyVisitsState extends StatelessWidget {
  const EmptyVisitsState({super.key, required this.onLogFirstVisit});

  final VoidCallback onLogFirstVisit;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppTheme.navyPrimary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.storefront_outlined,
                size: 36,
                color: AppTheme.navyPrimary,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'No visits recorded today.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Start tracking your shop visits.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            AppButton(
              label: 'Log Your First Visit',
              icon: Icons.add_rounded,
              isFullWidth: false,
              onPressed: onLogFirstVisit,
            ),
          ],
        ),
      ),
    );
  }
}
