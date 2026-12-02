import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/assignment_info.dart';
import '../models/officer.dart';
import 'auth_service.dart';

class AssignmentException implements Exception {
  final String message;
  AssignmentException(this.message);

  @override
  String toString() => message;
}

class AssignmentService {
  /// Fetches list of active officers (moderator only).
  static Future<List<Officer>> listOfficers() async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return [];
    }

    try {
      final response = await Supabase.instance.client.rpc('list_officers');

      return (response as List)
          .map((item) => Officer.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('List officers error: $e');
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('permission') ||
          errStr.contains('denied') ||
          errStr.contains('moderator') ||
          errStr.contains('403')) {
        throw AssignmentException('Only moderators can list officers.');
      }
      throw AssignmentException(
        'Could not load officers list. Please try again.',
      );
    }
  }

  /// Assigns a complaint UUID to an officer (moderator only).
  static Future<void> assign({
    required String complaintId,
    required String officerId,
    String? note,
  }) async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      throw AssignmentException('Must be signed in to assign complaints.');
    }

    final trimmedNote = note?.trim();
    final pNote = (trimmedNote != null && trimmedNote.isNotEmpty)
        ? trimmedNote
        : null;

    try {
      await Supabase.instance.client.rpc(
        'assign_complaint',
        params: {
          'p_complaint_id': complaintId,
          'p_officer_id': officerId,
          'p_note': pNote,
        },
      );
    } catch (e) {
      debugPrint('Assign complaint error: $e');
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('permission') ||
          errStr.contains('denied') ||
          errStr.contains('moderator') ||
          errStr.contains('403')) {
        throw AssignmentException('Only moderators can assign complaints.');
      }
      throw AssignmentException(
        'Failed to assign complaint. Please try again.',
      );
    }
  }

  /// Fetches current complaint assignment info by display reference (e.g. "VCP-1793...").
  static Future<AssignmentInfo?> fetchByReference(String reference) async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return null;
    }

    try {
      final response = await Supabase.instance.client.rpc(
        'get_complaint_assignment',
        params: {'p_reference': reference},
      );

      if (response is List && response.isNotEmpty) {
        return AssignmentInfo.fromJson(response.first as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      debugPrint('Fetch assignment error: $e');
      return null;
    }
  }
}
