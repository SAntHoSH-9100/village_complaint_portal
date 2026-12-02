import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/status_event.dart';
import 'auth_service.dart';

class TimelineSyncException implements Exception {
  final String message;
  TimelineSyncException(this.message);

  @override
  String toString() => message;
}

class TimelineService {
  static const String _columns = 'id, old_status, new_status, changed_at';

  /// Fetches status history timeline by complaint reference code (e.g. "VCP-1793...").
  static Future<List<StatusEvent>> fetchByReference(
    String referenceCode,
  ) async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return [];
    }

    try {
      final response = await Supabase.instance.client
          .from('complaint_status_history')
          .select(_columns)
          .eq('reference_code', referenceCode)
          .order('changed_at', ascending: true);

      return (response as List)
          .map((item) => StatusEvent.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Timeline fetch by reference error: $e');
      throw TimelineSyncException(
        'Could not load status timeline. Please check connection.',
      );
    }
  }

  /// Fetches status history timeline by complaint database UUID (e.g. "11111111-...").
  static Future<List<StatusEvent>> fetchByComplaintId(
    String complaintId,
  ) async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return [];
    }

    try {
      final response = await Supabase.instance.client
          .from('complaint_status_history')
          .select(_columns)
          .eq('complaint_id', complaintId)
          .order('changed_at', ascending: true);

      return (response as List)
          .map((item) => StatusEvent.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Timeline fetch by complaint ID error: $e');
      throw TimelineSyncException(
        'Could not load status timeline. Please check connection.',
      );
    }
  }
}
