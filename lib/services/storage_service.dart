import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/file_helper.dart';
import 'auth_service.dart';
import 'evidence_service.dart';

class StorageException implements Exception {
  final String message;
  StorageException(this.message);

  @override
  String toString() => message;
}

/// Sanitizes file names to preserve letters, digits, dot, dash, and underscore only.
String sanitizeFileName(String fileName) {
  final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9.\-_]'), '_');
  if (sanitized.replaceAll('_', '').trim().isEmpty) {
    return 'file_${DateTime.now().millisecondsSinceEpoch}';
  }
  return sanitized;
}

/// Validates file byte size and extension BEFORE reading bytes or uploading to storage.
void validateEvidenceFile({
  required int byteLength,
  required String fileName,
  required String type,
}) {
  final ext = fileName.contains('.')
      ? fileName.split('.').last.toLowerCase()
      : '';

  if (type == 'photo') {
    if (byteLength > 5 * 1024 * 1024) {
      throw StorageException('Photo file size exceeds maximum limit of 5 MB.');
    }
    const allowedPhotoExts = ['jpg', 'jpeg', 'png', 'webp'];
    if (!allowedPhotoExts.contains(ext)) {
      throw StorageException(
        'Invalid photo format ".$ext". Allowed photo types: JPG, PNG, WEBP.',
      );
    }
  } else if (type == 'video') {
    if (byteLength > 20 * 1024 * 1024) {
      throw StorageException('Video file size exceeds maximum limit of 20 MB.');
    }
    const allowedVideoExts = ['mp4', 'mov', 'webm'];
    if (!allowedVideoExts.contains(ext)) {
      throw StorageException(
        'Invalid video format ".$ext". Allowed video types: MP4, MOV, WEBM.',
      );
    }
  }
}

/// Derives Content-Type MIME string from file extension.
String getDerivedContentType(String fileName, String type) {
  final ext = fileName.contains('.')
      ? fileName.split('.').last.toLowerCase()
      : '';
  switch (ext) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'webp':
      return 'image/webp';
    case 'mp4':
      return 'video/mp4';
    case 'mov':
      return 'video/quicktime';
    case 'webm':
      return 'video/webm';
    default:
      return type == 'photo' ? 'image/jpeg' : 'video/mp4';
  }
}

class StorageService {
  static const String evidenceBucket = 'evidence';

  /// Uploads media file to Supabase Storage if Supabase is initialized and user is signed in.
  /// Validates file size and extension BEFORE reading bytes or uploading.
  /// Returns the relative storage object path (e.g. `<userId>/<clientSubmissionId>/<type>_<sanitizedOriginalFileName>`),
  /// or null if signed out/skipped.
  static Future<String?> uploadEvidence({
    required XFile file,
    required String clientSubmissionId,
    required String type,
  }) async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return null;
    }

    final rawFileName = FileHelper.getFileName(file);
    final length = await file.length();

    // Validate size and extension before reading bytes or uploading
    validateEvidenceFile(byteLength: length, fileName: rawFileName, type: type);

    final userId = AuthService.currentUser!.id;
    final sanitizedFileName = sanitizeFileName(rawFileName);
    final storagePath =
        '$userId/$clientSubmissionId/${type}_$sanitizedFileName';
    final contentType = getDerivedContentType(rawFileName, type);

    try {
      final bytes = await file.readAsBytes();
      await Supabase.instance.client.storage
          .from(evidenceBucket)
          .uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(contentType: contentType, upsert: false),
          );

      return storagePath;
    } catch (e) {
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('already exists') ||
          errStr.contains('409') ||
          errStr.contains('duplicate')) {
        debugPrint(
          'File already exists in storage, treating retry as success: $storagePath',
        );
        return storagePath;
      }
      debugPrint('Evidence storage upload failed: $e');
      if (e is StorageException) rethrow;
      throw StorageException('Could not upload $type evidence file.');
    }
  }

  /// Generates a signed URL (default 300 seconds / 5 minutes) for viewing private evidence objects.
  static Future<String?> createSignedUrl(
    String path, {
    int seconds = 300,
  }) async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return null;
    }

    try {
      final cleanPath = EvidenceService.extractStoragePath(path);
      if (cleanPath.isEmpty) return null;

      final signedUrl = await Supabase.instance.client.storage
          .from(evidenceBucket)
          .createSignedUrl(cleanPath, seconds);

      return signedUrl;
    } catch (e) {
      debugPrint('Failed to create signed URL: $e');
      return null;
    }
  }
}
