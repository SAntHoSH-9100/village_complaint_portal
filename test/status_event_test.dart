import 'package:flutter_test/flutter_test.dart';
import 'package:village_complaint_portal/models/status_event.dart';

void main() {
  group('StatusEvent.fromJson Tests', () {
    test('Full valid row maps all fields correctly', () {
      final json = {
        'id': 'event-uuid-101',
        'old_status': 'Submitted',
        'new_status': 'In Progress',
        'changed_at': '2026-11-06T15:30:00.000Z',
      };

      final event = StatusEvent.fromJson(json);

      expect(event.id, 'event-uuid-101');
      expect(event.oldStatus, 'Submitted');
      expect(event.newStatus, 'In Progress');
      expect(event.changedAt, DateTime.parse('2026-11-06T15:30:00.000Z'));
    });

    test('Null or missing fields use default fallbacks and do not throw', () {
      final json = <String, dynamic>{
        'id': null,
        'old_status': null,
        'new_status': null,
        'changed_at': null,
      };

      final event = StatusEvent.fromJson(json);

      expect(event.id, '');
      expect(event.oldStatus, null);
      expect(event.newStatus, 'Submitted');
      expect(event.changedAt, isA<DateTime>());
    });
  });
}
