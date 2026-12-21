import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme/app_theme.dart';
import '../controllers/log_visit_controller.dart';
import '../models/visit.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';

/// Screen 2: Offline-first form to record a new shop visit.
class LogVisitScreen extends StatelessWidget {
  const LogVisitScreen({super.key});

  LogVisitController get _controller => Get.find<LogVisitController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log New Visit')),
      body: SafeArea(
        child: Obx(() {
          final isSaving = _controller.isSaving.value;
          final isPickingPhoto = _controller.isPickingPhoto.value;
          final selectedOutcome = _controller.selectedOutcome.value;
          final photoPath = _controller.photoPath.value;

          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTextField(
                  controller: _controller.shopNameController,
                  label: 'Shop Name',
                  hintText: 'e.g. Sharma General Store',
                  isRequired: true,
                  prefixIcon: Icons.storefront_outlined,
                  errorText: _controller.shopNameError.value,
                  onChanged: _controller.onShopNameChanged,
                ),
                const SizedBox(height: 22),
                const Row(
                  children: [
                    Text(
                      'Visit Outcome',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      ' *',
                      style: TextStyle(
                        color: AppTheme.failedFg,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: VisitOutcome.values.map((outcome) {
                    final isSelected = selectedOutcome == outcome;
                    return ChoiceChip(
                      label: Text(outcome.label),
                      selected: isSelected,
                      onSelected: (_) => _controller.selectOutcome(outcome),
                      selectedColor: AppTheme.navyPrimary,
                      backgroundColor: AppTheme.surfaceWhite,
                      side: BorderSide(
                        color: isSelected
                            ? AppTheme.navyPrimary
                            : AppTheme.borderSubtle,
                      ),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppTheme.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      showCheckmark: false,
                    );
                  }).toList(),
                ),
                if (_controller.outcomeError.value != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _controller.outcomeError.value!,
                    style: const TextStyle(
                      color: AppTheme.failedFg,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                AppTextField(
                  controller: _controller.noteController,
                  label: 'Visit Notes',
                  hintText:
                      'Add order quantities, stock feedback, or follow-up reminders...',
                  minLines: 4,
                  maxLines: 6,
                  textInputAction: TextInputAction.newline,
                ),
                const SizedBox(height: 22),
                const Text(
                  'Shop Front Photo (Optional)',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Saved locally on this device — works without internet.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                _PhotoAttachmentSection(
                  photoPath: photoPath,
                  isPicking: isPickingPhoto,
                  onPickCamera: () =>
                      _handlePickPhoto(context, ImageSource.camera),
                  onPickGallery: () =>
                      _handlePickPhoto(context, ImageSource.gallery),
                  onRemove: _controller.removePhoto,
                ),
                const SizedBox(height: 28),
                AppButton(
                  label: 'Save Visit',
                  icon: Icons.check_rounded,
                  isLoading: isSaving,
                  onPressed: () => _handleSave(context),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Future<void> _handlePickPhoto(
    BuildContext context,
    ImageSource source,
  ) async {
    final error = await _controller.pickPhoto(source);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _handleSave(BuildContext context) async {
    try {
      final saved = await _controller.saveVisit();
      if (saved == null || !context.mounted) return;

      Get.back<void>();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Visit for "${saved.shopName}" saved locally.'),
          ),
        );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Failed to save visit: $error')));
    }
  }
}

class _PhotoAttachmentSection extends StatelessWidget {
  const _PhotoAttachmentSection({
    required this.photoPath,
    required this.isPicking,
    required this.onPickCamera,
    required this.onPickGallery,
    required this.onRemove,
  });

  final String? photoPath;
  final bool isPicking;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (photoPath != null && File(photoPath!).existsSync()) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                File(photoPath!),
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isPicking ? null : onPickCamera,
                    icon: const Icon(Icons.camera_alt_outlined, size: 17),
                    label: const Text('Retake'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isPicking ? null : onRemove,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.failedFg,
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 17),
                    label: const Text('Remove'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isPicking ? null : onPickCamera,
            icon: const Icon(Icons.camera_alt_outlined, size: 18),
            label: const Text('Camera'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: isPicking ? null : onPickGallery,
            icon: const Icon(Icons.photo_library_outlined, size: 18),
            label: const Text('Gallery'),
          ),
        ),
      ],
    );
  }
}
