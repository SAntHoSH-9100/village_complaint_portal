import 'package:flutter_test/flutter_test.dart';
import 'package:village_complaint_portal/models/app_notification.dart';

void main() {
  group('AppNotification.fromJson Tests', () {
    test('Full valid row maps all fields correctly', () {
      final json = {
        'id': 'notif-uuid-1111',
        'title': 'Status Update',
        'body': 'Your complaint status changed to In Progress.',
        'is_read': true,
        'created_at': '2026-11-04T12:00:00.000Z',
        'complaint_id': 'comp-uuid-9999',
      };

      final notification = AppNotification.fromJson(json);

      expect(notification.id, 'notif-uuid-1111');
      expect(notification.title, 'Status Update');
      expect(
        notification.body,
        'Your complaint status changed to In Progress.',
      );
      expect(notification.isRead, true);
      expect(
        notification.createdAt,
        DateTime.parse('2026-11-04T12:00:00.000Z'),
      );
      expect(notification.complaintId, 'comp-uuid-9999');
    });

    test(
      'Row with null or missing fields uses default fallbacks and does not throw',
      () {
        final json = <String, dynamic>{
          'id': null,
          'title': null,
          'body': null,
          'is_read': null,
          'created_at': null,
          'complaint_id': null,
        };

        final notification = AppNotification.fromJson(json);

        expect(notification.id, '');
        expect(notification.title, 'Notification');
        expect(notification.body, '');
        expect(notification.isRead, false);
        expect(notification.createdAt, isA<DateTime>());
        expect(notification.complaintId, null);
      },
    );
  });

  group('Unread Badge Formatting Tests', () {
    String formatUnreadBadge(int count) {
      if (count <= 0) return '';
      if (count > 9) return '9+';
      return '$count';
    }

    test('Zero or negative count hides badge', () {
      expect(formatUnreadBadge(0), '');
      expect(formatUnreadBadge(-1), '');
    });

    test('Count between 1 and 9 displays exact string', () {
      expect(formatUnreadBadge(1), '1');
      expect(formatUnreadBadge(5), '5');
      expect(formatUnreadBadge(9), '9');
    });

    test('Count greater than 9 displays 9+', () {
      expect(formatUnreadBadge(10), '9+');
      expect(formatUnreadBadge(99), '9+');
    });
  });
}
