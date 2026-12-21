import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_theme.dart';
import '../../sync/services/mock_visit_api.dart';
import '../controllers/visits_controller.dart';

/// Developer/reviewer control sheet to simulate offline mode and mock API failures.
class SyncSimulationSheet extends StatelessWidget {
  const SyncSimulationSheet({super.key, required this.controller});

  final VisitsController controller;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: const BoxDecoration(
          color: AppTheme.surfaceWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Obx(() {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Sync & Network Simulation',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Test offline persistence, reconnection sync, and retry behavior.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Simulate Offline Mode',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
                subtitle: const Text(
                  'Overrides network status to test offline visit logging.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                ),
                value: controller.simulatedOfflineRx.value,
                activeTrackColor: AppTheme.navyPrimary,
                onChanged: controller.setSimulatedOffline,
              ),
              const Divider(height: 24, color: AppTheme.borderSubtle),
              const Text(
                'Mock API Behavior',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              RadioGroup<MockApiFailureMode>(
                groupValue: controller.failureMode.value,
                onChanged: (value) {
                  if (value != null) {
                    controller.setMockFailureMode(value);
                  }
                },
                child: Column(
                  children: MockApiFailureMode.values.map((mode) {
                    final selected = controller.failureMode.value == mode;
                    return RadioListTile<MockApiFailureMode>(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: mode,
                      activeColor: AppTheme.navyPrimary,
                      title: Text(
                        mode.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
