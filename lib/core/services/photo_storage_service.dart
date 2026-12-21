import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Result returned when picking or capturing a shop front photo.
class PhotoPickResult {
  const PhotoPickResult.success(this.savedPath) : errorMessage = null;
  const PhotoPickResult.cancelled() : savedPath = null, errorMessage = null;
  const PhotoPickResult.failure(this.errorMessage) : savedPath = null;

  final String? savedPath;
  final String? errorMessage;

  bool get isSuccess => savedPath != null;
  bool get isCancelled => savedPath == null && errorMessage == null;
}

/// Handles picking/capturing shop photos and persisting them in app storage.
class PhotoStorageService {
  PhotoStorageService({ImagePicker? imagePicker, Uuid? uuid})
    : _imagePicker = imagePicker ?? ImagePicker(),
      _uuid = uuid ?? const Uuid();

  final ImagePicker _imagePicker;
  final Uuid _uuid;

  /// Picks an image from [source] and copies it to a persistent app directory.
  Future<PhotoPickResult> pickAndSavePhoto(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );

      if (picked == null) {
        return const PhotoPickResult.cancelled();
      }

      final appDir = await getApplicationDocumentsDirectory();
      final photosDir = Directory(p.join(appDir.path, 'visit_photos'));
      if (!await photosDir.exists()) {
        await photosDir.create(recursive: true);
      }

      final extension = p.extension(picked.path).isNotEmpty
          ? p.extension(picked.path)
          : '.jpg';
      final fileName = '${_uuid.v4()}$extension';
      final destinationPath = p.join(photosDir.path, fileName);

      final sourceFile = File(picked.path);
      if (!await sourceFile.exists()) {
        return const PhotoPickResult.failure(
          'Selected image file could not be accessed.',
        );
      }

      await sourceFile.copy(destinationPath);
      return PhotoPickResult.success(destinationPath);
    } on PlatformException catch (error) {
      if (error.code.contains('access_denied') ||
          error.code.contains('permission')) {
        final target = source == ImageSource.camera
            ? 'Camera'
            : 'Photo library';
        return PhotoPickResult.failure(
          '$target permission was denied. Please enable it in device settings.',
        );
      }
      return PhotoPickResult.failure(
        error.message ?? 'Could not access ${source.name}.',
      );
    } catch (_) {
      return const PhotoPickResult.failure(
        'Failed to save the selected photo locally.',
      );
    }
  }

  /// Safely removes a locally stored photo if it exists.
  Future<void> deletePhotoIfExists(String? path) async {
    if (path == null || path.trim().isEmpty) {
      return;
    }
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Non-critical cleanup failure; ignore safely.
    }
  }
}
