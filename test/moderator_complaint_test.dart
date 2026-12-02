import 'package:flutter_test/flutter_test.dart';
import 'package:village_complaint_portal/models/moderator_complaint.dart';
import 'package:village_complaint_portal/models/summary_link.dart';
import 'package:village_complaint_portal/services/evidence_service.dart';
import 'package:village_complaint_portal/utils/pii_helper.dart';

void main() {
  group('ModeratorComplaint.fromJson Tests', () {
    test('Full valid row maps all fields correctly', () {
      final json = {
        'id': '11111111-2222-3333-4444-555555555555',
        'complaint_number': 101,
        'reference_code': 'VCP-101',
        'original_text': 'Maniroopa: Broken pipe',
        'translated_text': 'Broken pipe',
        'language_code': 'English',
        'department': 'Water Supply',
        'priority': 'High',
        'status': 'Submitted',
        'village_area': 'Ward 2',
        'subject': 'Water Supply',
        'location_text': 'Near Panchayat office',
        'created_at': '2026-11-01T15:30:00.000Z',
      };

      final complaint = ModeratorComplaint.fromJson(json);

      expect(complaint.id, '11111111-2222-3333-4444-555555555555');
      expect(complaint.complaintNumber, 101);
      expect(complaint.referenceCode, 'VCP-101');
      expect(complaint.originalText, 'Maniroopa: Broken pipe');
      expect(complaint.translatedText, 'Broken pipe');
      expect(complaint.languageCode, 'English');
      expect(complaint.department, 'Water Supply');
      expect(complaint.priority, 'High');
      expect(complaint.status, 'Submitted');
      expect(complaint.villageArea, 'Ward 2');
      expect(complaint.subject, 'Water Supply');
      expect(complaint.locationText, 'Near Panchayat office');
      expect(complaint.createdAt, DateTime.parse('2026-11-01T15:30:00.000Z'));
    });

    test('Row with null optional fields uses fallbacks and does not throw', () {
      final json = <String, dynamic>{
        'id': '22222222-3333-4444-5555-666666666666',
        'complaint_number': null,
        'reference_code': null,
        'original_text': null,
        'translated_text': null,
        'language_code': null,
        'department': null,
        'priority': null,
        'status': null,
        'village_area': null,
        'subject': null,
        'location_text': null,
        'created_at': null,
      };

      final complaint = ModeratorComplaint.fromJson(json);

      expect(complaint.id, '22222222-3333-4444-5555-666666666666');
      expect(complaint.complaintNumber, null);
      expect(complaint.referenceCode, null);
      expect(complaint.originalText, '');
      expect(complaint.translatedText, '');
      expect(complaint.languageCode, 'English');
      expect(complaint.department, 'General Administration');
      expect(complaint.priority, 'Medium');
      expect(complaint.status, 'Submitted');
      expect(complaint.villageArea, null);
      expect(complaint.subject, null);
      expect(complaint.locationText, null);
      expect(complaint.createdAt, isA<DateTime>());
      expect(complaint.photoName, null);
      expect(complaint.photoPath, null);
      expect(complaint.videoName, null);
      expect(complaint.videoPath, null);
    });

    test('Parses fromJson with no evidence_metadata correctly', () {
      final json = {
        'id': 'uuid-no-evidence',
        'original_text': 'No evidence test',
        'evidence_metadata': null,
      };

      final complaint = ModeratorComplaint.fromJson(json);

      expect(complaint.photoName, null);
      expect(complaint.photoPath, null);
      expect(complaint.videoName, null);
      expect(complaint.videoPath, null);
    });

    test('Parses fromJson with photo only evidence_metadata correctly', () {
      final json = {
        'id': 'uuid-photo-only',
        'original_text': 'Photo evidence test',
        'evidence_metadata': [
          {
            'type': 'photo',
            'name': 'leak.jpg',
            'path': 'user1/sub-uuid/photo_leak.jpg',
          },
        ],
      };

      final complaint = ModeratorComplaint.fromJson(json);

      expect(complaint.photoName, 'leak.jpg');
      expect(complaint.photoPath, 'user1/sub-uuid/photo_leak.jpg');
      expect(complaint.videoName, null);
      expect(complaint.videoPath, null);
    });

    test('Parses fromJson with photo + video evidence_metadata correctly', () {
      final json = {
        'id': 'uuid-photo-video',
        'original_text': 'Photo and video test',
        'evidence_metadata': [
          {
            'type': 'photo',
            'name': 'leak.jpg',
            'path': 'user1/sub-uuid/photo_leak.jpg',
          },
          {
            'type': 'video',
            'name': 'flow.mp4',
            'path': 'user1/sub-uuid/video_flow.mp4',
          },
        ],
      };

      final complaint = ModeratorComplaint.fromJson(json);

      expect(complaint.photoName, 'leak.jpg');
      expect(complaint.photoPath, 'user1/sub-uuid/photo_leak.jpg');
      expect(complaint.videoName, 'flow.mp4');
      expect(complaint.videoPath, 'user1/sub-uuid/video_flow.mp4');
    });

    test('Parses fromJson with legacy "http" path and extracts storage path', () {
      const legacyHttpUrl =
          'https://xyz.supabase.co/storage/v1/object/public/evidence/user2/sub-uuid/photo_legacy.jpg';
      final json = {
        'id': 'uuid-legacy-http',
        'original_text': 'Legacy HTTP path test',
        'evidence_metadata': [
          {'type': 'photo', 'name': 'photo_legacy.jpg', 'path': legacyHttpUrl},
        ],
      };

      final complaint = ModeratorComplaint.fromJson(json);

      expect(complaint.photoName, 'photo_legacy.jpg');
      expect(complaint.photoPath, legacyHttpUrl);
      expect(
        EvidenceService.extractStoragePath(complaint.photoPath!),
        'user2/sub-uuid/photo_legacy.jpg',
      );
    });
  });

  group('SummaryLink.fromJson Tests', () {
    test('Full valid row maps all seven fields correctly', () {
      final json = {
        'complaint_id': 'c-uuid-1111',
        'public_id': 'p-uuid-2222',
        'public_reference': 'PUB-8888',
        'department': 'Electricity',
        'priority': 'High',
        'status': 'In Progress',
        'summary': 'Street light pole repair in Ward 3.',
      };

      final link = SummaryLink.fromJson(json);

      expect(link.complaintId, 'c-uuid-1111');
      expect(link.publicId, 'p-uuid-2222');
      expect(link.publicReference, 'PUB-8888');
      expect(link.department, 'Electricity');
      expect(link.priority, 'High');
      expect(link.status, 'In Progress');
      expect(link.summary, 'Street light pole repair in Ward 3.');
    });

    test(
      'Row with null or missing fields uses default fallbacks including status Submitted',
      () {
        final json = <String, dynamic>{
          'complaint_id': null,
          'public_id': null,
          'public_reference': null,
          'department': null,
          'priority': null,
          'status': null,
          'summary': null,
        };

        final link = SummaryLink.fromJson(json);

        expect(link.complaintId, '');
        expect(link.publicId, '');
        expect(link.publicReference, '');
        expect(link.department, 'General Administration');
        expect(link.priority, 'Medium');
        expect(link.status, 'Submitted');
        expect(link.summary, '');
      },
    );
  });

  group('containsPii Helper Tests', () {
    test('Detects email address in text', () {
      expect(containsPii('Contact me at citizen@example.com'), true);
    });

    test('Detects 10-digit phone number in text', () {
      expect(containsPii('Call 9876543210 for water leak'), true);
    });

    test('Detects phone number with spaces in text', () {
      expect(containsPii('Call 98765 43210 now'), true);
    });

    test('Allows clean normal sentence without PII', () {
      expect(containsPii('Water pipeline leaking near main square'), false);
    });

    test(
      'Allows short numbers like Ward 4 or 3 pipes without triggering PII',
      () {
        expect(containsPii('Ward 4, 3 pipes broken near the school'), false);
      },
    );
  });
}
