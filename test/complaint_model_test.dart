import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:village_complaint_portal/models/complaint_model.dart';
import 'package:village_complaint_portal/services/complaint_repository.dart';
import 'package:village_complaint_portal/services/evidence_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ComplaintModel Supabase Serialization Tests', () {
    test(
      '(a) toSupabaseJson contains no photo_name, video_name, or created_at keys and builds evidence_metadata correctly with relative storage object paths',
      () {
        final model = ComplaintModel(
          id: 'VCP-1001',
          clientSubmissionId: '11111111-2222-3333-4444-555555555555',
          complaintText: 'Broken water tap',
          translatedText: 'Broken water tap',
          language: 'English',
          department: 'Water Supply',
          priority: 'High',
          confidence: 95,
          reason: 'Water issue',
          locationText: 'Main Street',
          photoName: 'tap_photo.jpg',
          videoName: 'tap_video.mp4',
          photoPath:
              'user123/11111111-2222-3333-4444-555555555555/photo_123_tap_photo.jpg',
          videoPath:
              'user123/11111111-2222-3333-4444-555555555555/video_123_tap_video.mp4',
          timestamp: DateTime(2026, 11, 1),
          complaintName: 'Broken Tap',
          subject: 'Water Supply',
          villageArea: 'Ward 1',
        );

        final supabaseJson = model.toSupabaseJson();

        // Verify omitted keys
        expect(supabaseJson.containsKey('photo_name'), false);
        expect(supabaseJson.containsKey('video_name'), false);
        expect(supabaseJson.containsKey('created_at'), false);

        // Verify included keys
        expect(
          supabaseJson['client_submission_id'],
          '11111111-2222-3333-4444-555555555555',
        );
        expect(supabaseJson['reference_code'], 'VCP-1001');
        expect(supabaseJson['complaint_name'], 'Broken Tap');
        expect(supabaseJson['subject'], 'Water Supply');
        expect(supabaseJson['village_area'], 'Ward 1');
        expect(supabaseJson['location_text'], 'Main Street');

        // Verify evidence_metadata list with relative storage path & name
        final evidence = supabaseJson['evidence_metadata'] as List;
        expect(evidence.length, 2);
        expect(evidence[0], {
          'type': 'photo',
          'name': 'tap_photo.jpg',
          'path':
              'user123/11111111-2222-3333-4444-555555555555/photo_123_tap_photo.jpg',
        });
        expect(evidence[1], {
          'type': 'video',
          'name': 'tap_video.mp4',
          'path':
              'user123/11111111-2222-3333-4444-555555555555/video_123_tap_video.mp4',
        });
      },
    );

    test('toSupabaseJson converts percentage confidence to 0-1 fraction', () {
      final model70 = ComplaintModel(
        id: 'VCP-1',
        complaintText: 'Test',
        language: 'English',
        department: 'General',
        priority: 'Low',
        confidence: 70,
        reason: 'Test',
        timestamp: DateTime.now(),
      );
      expect(model70.toSupabaseJson()['ai_confidence'], 0.7);

      final model100 = model70.copyWith(confidence: 100);
      expect(model100.toSupabaseJson()['ai_confidence'], 1.0);

      final model0 = model70.copyWith(confidence: 0);
      expect(model0.toSupabaseJson()['ai_confidence'], 0.0);
    });

    test(
      '(b) fromSupabaseJson prefers reference_code, falls back to VCP-<complaint_number>, and parses evidence_metadata safely',
      () {
        // Test case 1: Preferred reference_code
        final jsonWithRef = {
          'id': 'uuid-1234',
          'reference_code': 'VCP-8888',
          'complaint_number': 42,
          'original_text': 'Pothole on road',
          'ai_confidence': 0.7,
          'evidence_metadata': [
            {
              'type': 'photo',
              'name': 'road_hole.jpg',
              'path': 'user123/sub-uuid/photo_road_hole.jpg',
            },
            {
              'type': 'video',
              'name': 'road_clip.mp4',
              'path': 'user123/sub-uuid/video_road_clip.mp4',
            },
          ],
        };
        final modelWithRef = ComplaintModel.fromSupabaseJson(jsonWithRef);
        expect(modelWithRef.id, 'VCP-8888');
        expect(modelWithRef.confidence, 70);
        expect(modelWithRef.photoName, 'road_hole.jpg');
        expect(modelWithRef.videoName, 'road_clip.mp4');
        expect(modelWithRef.photoPath, 'user123/sub-uuid/photo_road_hole.jpg');
        expect(modelWithRef.videoPath, 'user123/sub-uuid/video_road_clip.mp4');

        // Test case 2: Fallback to VCP-<complaint_number> when reference_code is missing/empty and fraction vs percentage confidence
        final jsonWithNum = {
          'id': 'uuid-5678',
          'reference_code': '',
          'complaint_number': 105,
          'original_text': 'Street light off',
          'ai_confidence': 85, // whole number percentage
          'evidence_metadata': null, // null evidence
        };
        final modelWithNum = ComplaintModel.fromSupabaseJson(jsonWithNum);
        expect(modelWithNum.id, 'VCP-105');
        expect(modelWithNum.confidence, 85);
        expect(modelWithNum.photoName, null);
        expect(modelWithNum.videoName, null);

        // Test case 3: Malformed evidence_metadata (non-list, malformed entries)
        final jsonMalformed = {
          'id': 'uuid-9999',
          'reference_code': null,
          'complaint_number': null,
          'original_text': 'Sanitation issue',
          'evidence_metadata': 'not-a-list-string', // invalid type
        };
        final modelMalformed = ComplaintModel.fromSupabaseJson(jsonMalformed);
        expect(modelMalformed.id, 'uuid-9999');
        expect(modelMalformed.confidence, 70); // default fallback
        expect(modelMalformed.photoName, null);
        expect(modelMalformed.videoName, null);
      },
    );

    test(
      'fromSupabaseJson safely parses legacy evidence_metadata entries without paths',
      () {
        final legacyJson = {
          'id': 'uuid-legacy',
          'reference_code': 'VCP-2020',
          'original_text': 'Water pipeline leak',
          'evidence_metadata': [
            {'type': 'photo', 'name': 'legacy_photo.jpg'},
            {'type': 'video', 'name': 'legacy_video.mp4'},
          ],
        };

        final model = ComplaintModel.fromSupabaseJson(legacyJson);
        expect(model.photoName, 'legacy_photo.jpg');
        expect(model.photoPath, null);
        expect(model.videoName, 'legacy_video.mp4');
        expect(model.videoPath, null);
      },
    );

    test(
      '(c) Saving the same clientSubmissionId twice via local-save leaves one record',
      () async {
        SharedPreferences.setMockInitialValues({});

        final model1 = ComplaintModel(
          id: 'VCP-1',
          clientSubmissionId: 'unique-sub-uuid-100',
          complaintText: 'Initial complaint text',
          language: 'English',
          department: 'Health',
          priority: 'High',
          confidence: 90,
          reason: 'Health issue',
          timestamp: DateTime.now(),
          syncStatus: 'pending',
        );

        final model1Updated = model1.copyWith(
          complaintText: 'Updated complaint text',
          syncStatus: 'synced',
        );

        // Save initial record
        await ComplaintRepository.saveComplaint(model1);

        // Save again with same clientSubmissionId
        await ComplaintRepository.saveComplaint(model1Updated);

        // Verify only 1 record exists in SharedPreferences
        final localComplaints = await ComplaintRepository.getLocalComplaints();
        expect(localComplaints.length, 1);
        expect(localComplaints.first.clientSubmissionId, 'unique-sub-uuid-100');
        expect(localComplaints.first.complaintText, 'Updated complaint text');
      },
    );

    test(
      '(d) Local sandbox behavior skips upload when Supabase uninitialized or signed out',
      () async {
        SharedPreferences.setMockInitialValues({});

        final complaint = ComplaintModel(
          id: 'VCP-999',
          complaintText: 'Uninitialized Supabase test',
          language: 'English',
          department: 'Electricity',
          priority: 'Medium',
          confidence: 80,
          reason: 'Test sandbox',
          photoName: 'test_photo.jpg',
          photoPath: '/local/path/test_photo.jpg',
          timestamp: DateTime.now(),
        );

        // Save without Supabase session
        final saved = await ComplaintRepository.saveComplaint(complaint);

        expect(saved.photoName, 'test_photo.jpg');
        expect(saved.photoPath, '/local/path/test_photo.jpg');
        expect(saved.syncStatus, 'local');

        final local = await ComplaintRepository.getLocalComplaints();
        expect(local.length, 1);
        expect(local.first.photoName, 'test_photo.jpg');
      },
    );

    test(
      'Sanitizes file names to allow letters, digits, dot, dash, and underscore only',
      () {
        expect(
          EvidenceService.sanitizeFileName('my photo (1).jpg'),
          'my_photo__1_.jpg',
        );
        expect(
          EvidenceService.sanitizeFileName('broken tap #2!.png'),
          'broken_tap__2_.png',
        );
        expect(
          EvidenceService.sanitizeFileName('clean_file-01.jpg'),
          'clean_file-01.jpg',
        );
      },
    );

    test('Extracts storage path from legacy HTTP URLs and raw object paths', () {
      const rawObjPath = 'user123/sub-uuid/photo_123.jpg';
      const legacyUrl =
          'https://supabase.co/storage/v1/object/public/evidence/user123/sub-uuid/photo_123.jpg?t=999';

      expect(
        EvidenceService.extractStoragePath(rawObjPath),
        'user123/sub-uuid/photo_123.jpg',
      );
      expect(
        EvidenceService.extractStoragePath(legacyUrl),
        'user123/sub-uuid/photo_123.jpg',
      );
    });
  });
}
