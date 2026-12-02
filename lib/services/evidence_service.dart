import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/file_helper.dart';
import 'auth_service.dart';

class EvidenceService {
  static final ImagePicker _picker = ImagePicker();
  static const String evidenceBucket = 'evidence';

  static Future<XFile?> takePhoto() async {
    return await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
  }

  static Future<XFile?> choosePhoto() async {
    return await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
  }

  static Future<XFile?> recordVideo() async {
    return await _picker.pickVideo(
      source: ImageSource.camera,
      maxDuration: const Duration(minutes: 2),
    );
  }

  static Future<XFile?> chooseVideo() async {
    return await _picker.pickVideo(source: ImageSource.gallery);
  }

  /// Sanitizes file names to allow letters, digits, dot, dash, and underscore only.
  static String sanitizeFileName(String fileName) {
    final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9.\-_]'), '_');
    if (sanitized.trim().isEmpty) {
      return 'file_${DateTime.now().millisecondsSinceEpoch}';
    }
    return sanitized;
  }

  /// Extracts the relative storage object path from a raw path or legacy HTTP URL.
  static String extractStoragePath(String rawPath) {
    var p = rawPath.trim();
    if (p.startsWith('http://') || p.startsWith('https://')) {
      if (p.contains('/evidence/')) {
        p = p.substring(p.indexOf('/evidence/') + '/evidence/'.length);
      }
      if (p.contains('?')) {
        p = p.split('?').first;
      }
    }
    return p;
  }

  /// Uploads media file to Supabase Storage if Supabase is initialized and user is signed in.
  /// Returns the relative storage object path (e.g. `<userId>/<clientSubmissionId>/photo_xxx.jpg`),
  /// or null if skipped/failed.
  static Future<String?> uploadEvidenceFile({
    required XFile file,
    required String clientSubmissionId,
    required String mediaType,
  }) async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      // Skip upload entirely when Supabase is uninitialized or user is signed out
      return null;
    }

    final userId = AuthService.currentUser!.id;
    final rawFileName = FileHelper.getFileName(file);
    final sanitizedFileName = sanitizeFileName(rawFileName);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final storagePath =
        '$userId/$clientSubmissionId/${mediaType}_${timestamp}_$sanitizedFileName';

    try {
      final bytes = await file.readAsBytes();
      await Supabase.instance.client.storage
          .from(evidenceBucket)
          .uploadBinary(
            storagePath,
            bytes,
            fileOptions: const FileOptions(upsert: false),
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
      debugPrint('Evidence upload skipped or failed: $e');
      return null;
    }
  }

  /// Generates a signed URL (3600 seconds) for viewing private photo evidence.
  static Future<String?> getSignedPhotoUrl(String rawPhotoPath) async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return null;
    }

    try {
      final cleanPath = extractStoragePath(rawPhotoPath);
      if (cleanPath.isEmpty) return null;

      final signedUrl = await Supabase.instance.client.storage
          .from(evidenceBucket)
          .createSignedUrl(cleanPath, 3600);

      return signedUrl;
    } catch (e) {
      debugPrint('Failed to create signed URL for photo: $e');
      return null;
    }
  }
}
