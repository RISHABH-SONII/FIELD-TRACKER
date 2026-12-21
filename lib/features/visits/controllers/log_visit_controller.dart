import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../core/services/photo_storage_service.dart';
import '../models/visit.dart';
import '../repositories/visit_repository.dart';
import 'visits_controller.dart';

/// GetX controller for Screen 2: Log New Visit.
class LogVisitController extends GetxController {
  LogVisitController({
    required VisitRepository visitRepository,
    required PhotoStorageService photoStorageService,
    required VisitsController visitsController,
    Uuid? uuid,
  }) : _visitRepository = visitRepository,
       _photoStorageService = photoStorageService,
       _visitsController = visitsController,
       _uuid = uuid ?? const Uuid();

  final VisitRepository _visitRepository;
  final PhotoStorageService _photoStorageService;
  final VisitsController _visitsController;
  final Uuid _uuid;

  final TextEditingController shopNameController = TextEditingController();
  final TextEditingController noteController = TextEditingController();

  final Rxn<VisitOutcome> selectedOutcome = Rxn<VisitOutcome>();
  final RxnString photoPath = RxnString();
  final RxBool isSaving = false.obs;
  final RxBool isPickingPhoto = false.obs;

  final RxnString shopNameError = RxnString();
  final RxnString outcomeError = RxnString();

  void selectOutcome(VisitOutcome outcome) {
    selectedOutcome.value = outcome;
    outcomeError.value = null;
  }

  void onShopNameChanged(String value) {
    if (shopNameError.value != null && value.trim().isNotEmpty) {
      shopNameError.value = null;
    }
  }

  /// Captures or selects a photo and stores it locally.
  Future<String?> pickPhoto(ImageSource source) async {
    if (isPickingPhoto.value) return null;
    isPickingPhoto.value = true;
    try {
      final result = await _photoStorageService.pickAndSavePhoto(source);
      if (result.isSuccess) {
        final previous = photoPath.value;
        photoPath.value = result.savedPath;
        if (previous != null && previous != result.savedPath) {
          await _photoStorageService.deletePhotoIfExists(previous);
        }
        return null;
      }
      return result.errorMessage;
    } finally {
      isPickingPhoto.value = false;
    }
  }

  Future<void> removePhoto() async {
    final current = photoPath.value;
    photoPath.value = null;
    await _photoStorageService.deletePhotoIfExists(current);
  }

  bool validateForm() {
    final trimmedShop = shopNameController.text.trim();
    bool valid = true;

    if (trimmedShop.isEmpty) {
      shopNameError.value = 'Please enter the shop name.';
      valid = false;
    } else if (trimmedShop.length < 2) {
      shopNameError.value = 'Shop name must be at least 2 characters.';
      valid = false;
    } else {
      shopNameError.value = null;
    }

    if (selectedOutcome.value == null) {
      outcomeError.value = 'Please select a visit outcome.';
      valid = false;
    } else {
      outcomeError.value = null;
    }

    return valid;
  }

  /// Saves the visit to SQLite immediately with Pending status.
  /// Never waits for network connectivity.
  Future<Visit?> saveVisit() async {
    if (isSaving.value) return null;
    if (!validateForm()) return null;

    isSaving.value = true;
    try {
      final now = DateTime.now();
      final trimmedNote = noteController.text.trim();

      final visit = Visit(
        id: _uuid.v4(),
        shopName: shopNameController.text.trim(),
        outcome: selectedOutcome.value!,
        note: trimmedNote.isEmpty ? null : trimmedNote,
        photoPath: photoPath.value,
        createdAt: now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
      );

      final saved = await _visitRepository.saveVisit(visit);
      await _visitsController.onVisitSaved(saved);
      return saved;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    shopNameController.dispose();
    noteController.dispose();
    super.onClose();
  }
}
