import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/moderator_complaint.dart';
import '../models/public_complaint_summary.dart';
import '../models/summary_link.dart';
import 'auth_service.dart';
import 'complaint_repository.dart';

class ModeratorException implements Exception {
  final String message;
  ModeratorException(this.message);

  @override
  String toString() => message;
}

class ModeratorService {
  /// Checks whether the currently authenticated user has the moderator role.
  static Future<bool> isModerator() async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return false;
    }

    try {
      final response = await Supabase.instance.client.rpc('is_moderator');
      return (response as bool?) ?? false;
    } catch (e) {
      debugPrint('isModerator RPC error: $e');
      return false;
    }
  }

  /// Retrieves all complaints from Postgres for moderator inspection.
  static Future<List<ModeratorComplaint>> fetchAllComplaints() async {
    _ensureAuthenticated();

    try {
      final response = await Supabase.instance.client
          .from('complaints')
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map(
            (item) => ModeratorComplaint.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      debugPrint('fetchAllComplaints error: $e');
      throw ModeratorException(
        'Failed to load complaints. Please check your connection and try again.',
      );
    }
  }

  /// Updates status of a complaint via set_complaint_status RPC.
  static Future<void> setStatus({
    required String complaintId,
    required String status,
  }) async {
    _ensureAuthenticated();

    try {
      await Supabase.instance.client.rpc(
        'set_complaint_status',
        params: {'p_complaint_id': complaintId, 'p_status': status},
      );
    } catch (e) {
      debugPrint('setStatus error: $e');
      throw ModeratorException(
        'Failed to update complaint status. Please try again.',
      );
    }
  }

  /// Publishes or updates a sanitized summary via publish_complaint_summary RPC.
  static Future<String> publishSummary({
    required String complaintId,
    required String department,
    required String priority,
    required String status,
    required String summary,
  }) async {
    _ensureAuthenticated();

    try {
      final response = await Supabase.instance.client.rpc(
        'publish_complaint_summary',
        params: {
          'p_complaint_id': complaintId,
          'p_department': department,
          'p_priority': priority,
          'p_status': status,
          'p_summary': summary,
        },
      );

      return response?.toString() ?? 'Published';
    } catch (e) {
      debugPrint('publishSummary error: $e');
      throw ModeratorException(
        'Failed to publish complaint summary. Please try again.',
      );
    }
  }

  /// Retrieves summary links mapping raw complaints to public summaries.
  static Future<List<SummaryLink>> fetchSummaryLinks() async {
    _ensureAuthenticated();

    try {
      final response = await Supabase.instance.client.rpc('get_summary_links');

      return (response as List)
          .map((item) => SummaryLink.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('fetchSummaryLinks error: $e');
      throw ModeratorException(
        'Failed to load summary links. Please check your connection and try again.',
      );
    }
  }

  /// Retrieves all published public summaries for moderator management.
  static Future<List<PublicComplaintSummary>> fetchPublishedSummaries() async {
    _ensureAuthenticated();

    try {
      return await ComplaintRepository.getVillageComplaints();
    } catch (e) {
      debugPrint('fetchPublishedSummaries error: $e');
      throw ModeratorException(
        'Failed to load published summaries. Please try again.',
      );
    }
  }

  /// Unpublishes a public summary via unpublish_summary RPC.
  static Future<void> unpublish(String publicId) async {
    _ensureAuthenticated();

    try {
      await Supabase.instance.client.rpc(
        'unpublish_summary',
        params: {'p_public_id': publicId},
      );
    } catch (e) {
      debugPrint('unpublish error: $e');
      throw ModeratorException(
        'Failed to unpublish summary. Please try again.',
      );
    }
  }

  static void _ensureAuthenticated() {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      throw ModeratorException(
        'Moderator operations require an active authenticated moderator session.',
      );
    }
  }
}
