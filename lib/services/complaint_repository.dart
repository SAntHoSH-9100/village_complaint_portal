import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/file_helper.dart';
import '../models/complaint_model.dart';
import '../models/public_complaint_summary.dart';
import 'auth_service.dart';
import 'storage_service.dart';

class ComplaintSyncException implements Exception {
  final String message;
  ComplaintSyncException(this.message);

  @override
  String toString() => message;
}

class ComplaintRepository {
  static const String _storageKey = 'village_complaints_v1';

  /// Saves a complaint locally first, then attempts remote Supabase synchronization if authenticated.
  /// Uploads photoFile/videoFile via StorageService FIRST so storage paths are written into evidence_metadata during insert.
  /// If an evidence upload fails, the complaint is still preserved locally with filenames, and an exception is raised
  /// with message "Complaint saved. Evidence could not be uploaded."
  static Future<ComplaintModel> saveComplaint(
    ComplaintModel complaint, {
    XFile? photoFile,
    XFile? videoFile,
  }) async {
    final currentUserId = AuthService.currentUser?.id;

    String? pName = complaint.photoName;
    if ((pName == null || pName.isEmpty) && photoFile != null) {
      pName = FileHelper.getFileName(photoFile);
    }
    String? vName = complaint.videoName;
    if ((vName == null || vName.isEmpty) && videoFile != null) {
      vName = FileHelper.getFileName(videoFile);
    }

    var activeComplaint = complaint.copyWith(
      citizenId: currentUserId ?? complaint.citizenId,
      photoName: pName,
      videoName: vName,
    );

    // Step 1: Save locally to SharedPreferences first (deduped by clientSubmissionId)
    await _saveLocalComplaint(activeComplaint);

    // Step 2: Attempt remote Supabase synchronization if authenticated & initialized
    if (AuthService.isInitialized && currentUserId != null) {
      bool uploadFailed = false;
      String? uploadedPhotoPath = activeComplaint.photoPath;
      if (photoFile != null) {
        try {
          final res = await StorageService.uploadEvidence(
            file: photoFile,
            clientSubmissionId: activeComplaint.clientSubmissionId,
            type: 'photo',
          );
          if (res != null) {
            uploadedPhotoPath = res;
          }
        } catch (e) {
          debugPrint('Photo evidence upload error: $e');
          uploadFailed = true;
        }
      }

      String? uploadedVideoPath = activeComplaint.videoPath;
      if (videoFile != null) {
        try {
          final res = await StorageService.uploadEvidence(
            file: videoFile,
            clientSubmissionId: activeComplaint.clientSubmissionId,
            type: 'video',
          );
          if (res != null) {
            uploadedVideoPath = res;
          }
        } catch (e) {
          debugPrint('Video evidence upload error: $e');
          uploadFailed = true;
        }
      }

      // Set uploaded relative storage object paths on activeComplaint before insert
      activeComplaint = activeComplaint.copyWith(
        photoPath: uploadedPhotoPath,
        videoPath: uploadedVideoPath,
      );

      try {
        final supabaseData = activeComplaint.toSupabaseJson();
        await Supabase.instance.client.from('complaints').insert(supabaseData);

        activeComplaint = activeComplaint.copyWith(syncStatus: 'synced');
        await _updateLocalComplaintRecord(activeComplaint);
      } on PostgrestException catch (e) {
        if (e.code == '23505') {
          // Duplicate client_submission_id: already synced remotely
          activeComplaint = activeComplaint.copyWith(syncStatus: 'synced');
          await _updateLocalComplaintRecord(activeComplaint);
        } else {
          debugPrint('Remote Supabase sync deferred: ${e.message}');
          activeComplaint = activeComplaint.copyWith(syncStatus: 'pending');
          await _updateLocalComplaintRecord(activeComplaint);
        }
      } catch (e) {
        debugPrint('Remote Supabase sync deferred: $e');
        activeComplaint = activeComplaint.copyWith(syncStatus: 'pending');
        await _updateLocalComplaintRecord(activeComplaint);
      }

      if (uploadFailed) {
        throw ComplaintSyncException(
          'Complaint saved. Evidence could not be uploaded.',
        );
      }
    }

    return activeComplaint;
  }

  /// Retries remote synchronization for a local pending or failed complaint.
  static Future<ComplaintModel> retrySyncComplaint(
    ComplaintModel complaint,
  ) async {
    final currentUserId = AuthService.currentUser?.id;
    if (!AuthService.isInitialized || currentUserId == null) {
      throw ComplaintSyncException(
        'Remote synchronization requires being signed in.',
      );
    }

    try {
      final activeComplaint = complaint.copyWith(citizenId: currentUserId);
      final supabaseData = activeComplaint.toSupabaseJson();

      await Supabase.instance.client.from('complaints').insert(supabaseData);

      final syncedComplaint = activeComplaint.copyWith(syncStatus: 'synced');
      await _updateLocalComplaintRecord(syncedComplaint);
      return syncedComplaint;
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        // Duplicate client_submission_id: already synced remotely
        final syncedComplaint = complaint.copyWith(syncStatus: 'synced');
        await _updateLocalComplaintRecord(syncedComplaint);
        return syncedComplaint;
      }
      debugPrint('Remote Supabase retry sync failed: ${e.message}');
      final failedComplaint = complaint.copyWith(syncStatus: 'failed');
      await _updateLocalComplaintRecord(failedComplaint);
      throw ComplaintSyncException('Sync failed: ${e.message}');
    } catch (e) {
      debugPrint('Remote Supabase retry sync failed: $e');
      final failedComplaint = complaint.copyWith(syncStatus: 'failed');
      await _updateLocalComplaintRecord(failedComplaint);
      throw ComplaintSyncException(
        'Sync failed. Please check network connection or Supabase settings.',
      );
    }
  }

  /// Retrieves user's complaints merging local SharedPreferences records and remote Supabase records.
  static Future<List<ComplaintModel>> getMyComplaints() async {
    final localList = await getLocalComplaints();
    final currentUserId = AuthService.currentUser?.id;

    if (!AuthService.isInitialized || currentUserId == null) {
      return localList;
    }

    try {
      final response = await Supabase.instance.client
          .from('complaints')
          .select()
          .eq('citizen_id', currentUserId)
          .order('created_at', ascending: false);

      final List<ComplaintModel> remoteList = (response as List)
          .map(
            (item) =>
                ComplaintModel.fromSupabaseJson(item as Map<String, dynamic>),
          )
          .toList();

      // Merge local and remote complaints using clientSubmissionId to avoid duplicates
      final Map<String, ComplaintModel> mergedMap = {};

      // 1. Add remote complaints
      for (final remote in remoteList) {
        mergedMap[remote.clientSubmissionId] = remote;
      }

      // 2. Add/override local complaints (preserving unsynced pending/failed items)
      for (final local in localList) {
        if (!mergedMap.containsKey(local.clientSubmissionId) ||
            local.syncStatus != 'synced') {
          mergedMap[local.clientSubmissionId] = local;
        }
      }

      final mergedList = mergedMap.values.toList();
      mergedList.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return mergedList;
    } catch (e) {
      debugPrint('My complaints remote fetch failed: $e');
      return localList;
    }
  }

  /// Retrieves public community complaints for All Village Complaints feed.
  static Future<List<PublicComplaintSummary>> getVillageComplaints() async {
    if (!AuthService.isInitialized) {
      throw ComplaintSyncException(
        'Community complaint feed connects in production when Supabase is active.',
      );
    }

    try {
      final response = await Supabase.instance.client
          .from('village_public_complaint_summaries')
          .select(
            'public_id, public_reference, department, priority, status, summary, published_at',
          )
          .order('published_at', ascending: false);

      return (response as List)
          .map(
            (item) =>
                PublicComplaintSummary.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      debugPrint('Failed to load community complaints: $e');
      throw ComplaintSyncException(
        'Could not load community complaints. Please check your connection and try again.',
      );
    }
  }

  /// Retrieves raw local complaints from SharedPreferences.
  static Future<List<ComplaintModel>> getLocalComplaints() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawData = prefs.getString(_storageKey);

      if (rawData == null || rawData.isEmpty) {
        return [];
      }

      final List<dynamic> decodedList = jsonDecode(rawData) as List<dynamic>;
      return decodedList
          .map((item) => ComplaintModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Alias for backward compatibility.
  static Future<List<ComplaintModel>> getComplaints() async {
    return getMyComplaints();
  }

  /// Helper saving a complaint to local SharedPreferences list (deduped by clientSubmissionId).
  static Future<void> _saveLocalComplaint(ComplaintModel complaint) async {
    await _updateLocalComplaintRecord(complaint);
  }

  /// Helper updating an existing local complaint record in SharedPreferences.
  static Future<void> _updateLocalComplaintRecord(
    ComplaintModel complaint,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final complaints = await getLocalComplaints();

    final index = complaints.indexWhere(
      (c) => c.clientSubmissionId == complaint.clientSubmissionId,
    );
    if (index != -1) {
      complaints[index] = complaint;
    } else {
      complaints.insert(0, complaint);
    }

    final jsonList = complaints.map((c) => c.toJson()).toList();
    await prefs.setString(_storageKey, jsonEncode(jsonList));
  }

  /// Clears all local saved complaints.
  static Future<bool> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.remove(_storageKey);
    } catch (e) {
      return false;
    }
  }
}
