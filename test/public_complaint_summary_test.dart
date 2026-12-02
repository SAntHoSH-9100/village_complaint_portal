import 'package:flutter_test/flutter_test.dart';
import 'package:village_complaint_portal/models/public_complaint_summary.dart';

void main() {
  group('PublicComplaintSummary.fromJson Tests', () {
    test('(1) Full valid row maps all seven fields correctly', () {
      final json = {
        'public_id': 'pub-uuid-1234',
        'public_reference': 'VCP-REF-99',
        'department': 'Water Supply',
        'priority': 'High',
        'status': 'In Progress',
        'summary': 'Water pipe repair underway near Gram Panchayat office.',
        'published_at': '2026-11-01T10:30:00.000Z',
      };

      final summary = PublicComplaintSummary.fromJson(json);

      expect(summary.publicId, 'pub-uuid-1234');
      expect(summary.publicReference, 'VCP-REF-99');
      expect(summary.department, 'Water Supply');
      expect(summary.priority, 'High');
      expect(summary.status, 'In Progress');
      expect(
        summary.summary,
        'Water pipe repair underway near Gram Panchayat office.',
      );
      expect(summary.publishedAt, DateTime.parse('2026-11-01T10:30:00.000Z'));
    });

    test(
      '(2) Row with null or missing fields uses defaults and does not throw',
      () {
        final json = <String, dynamic>{
          'public_id': null,
          'public_reference': null,
          'department': null,
          'priority': null,
          'status': null,
          'summary': null,
          'published_at': null,
        };

        final summary = PublicComplaintSummary.fromJson(json);

        expect(summary.publicId, '');
        expect(summary.publicReference, '');
        expect(summary.department, 'General Administration');
        expect(summary.priority, 'Medium');
        expect(summary.status, 'Published');
        expect(summary.summary, '');
        expect(summary.publishedAt, isA<DateTime>());
      },
    );

    test('(3) public_reference falls back to public_id when empty or null', () {
      final jsonWithEmptyRef = {
        'public_id': 'pub-uuid-5555',
        'public_reference': '',
      };

      final summary1 = PublicComplaintSummary.fromJson(jsonWithEmptyRef);
      expect(summary1.publicId, 'pub-uuid-5555');
      expect(summary1.publicReference, 'pub-uuid-5555');

      final jsonWithNullRef = {
        'public_id': 'pub-uuid-7777',
        'public_reference': null,
      };

      final summary2 = PublicComplaintSummary.fromJson(jsonWithNullRef);
      expect(summary2.publicId, 'pub-uuid-7777');
      expect(summary2.publicReference, 'pub-uuid-7777');
    });
  });
}
