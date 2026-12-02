import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';
import 'auth_service.dart';

class NotificationException implements Exception {
  final String message;
  NotificationException(this.message);

  @override
  String toString() => message;
}

class NotificationService {
  /// Fetches up to 100 recent notifications for the authenticated user.
  static Future<List<AppNotification>> fetchNotifications() async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return [];
    }

    try {
      final response = await Supabase.instance.client
          .from('notifications')
          .select()
          .order('created_at', ascending: false)
          .limit(100);

      return (response as List)
          .map((item) => AppNotification.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('fetchNotifications error: $e');
      throw NotificationException(
        'Could not load notifications. Please check your connection and try again.',
      );
    }
  }

  /// Returns the count of unread notifications for the authenticated user.
  static Future<int> unreadCount() async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return 0;
    }

    try {
      final response = await Supabase.instance.client
          .from('notifications')
          .select('id')
          .eq('is_read', false);

      return (response as List).length;
    } catch (e) {
      debugPrint('unreadCount error: $e');
      return 0;
    }
  }

  /// Marks an individual notification as read via mark_notification_read RPC.
  static Future<void> markRead(String id) async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return;
    }

    try {
      await Supabase.instance.client.rpc(
        'mark_notification_read',
        params: {'p_id': id},
      );
    } catch (e) {
      debugPrint('markRead error: $e');
      throw NotificationException('Failed to update notification read status.');
    }
  }

  /// Marks all notifications as read via mark_all_notifications_read RPC.
  static Future<void> markAllRead() async {
    if (!AuthService.isInitialized || AuthService.currentUser == null) {
      return;
    }

    try {
      await Supabase.instance.client.rpc('mark_all_notifications_read');
    } catch (e) {
      debugPrint('markAllRead error: $e');
      throw NotificationException('Failed to mark all notifications as read.');
    }
  }
}
