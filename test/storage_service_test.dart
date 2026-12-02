import 'package:flutter_test/flutter_test.dart';
import 'package:village_complaint_portal/services/storage_service.dart';

void main() {
  group('sanitizeFileName Pure Helper Tests', () {
    test('Preserves letters, digits, dot, dash, and underscore', () {
      expect(sanitizeFileName('photo_123-clean.jpg'), 'photo_123-clean.jpg');
    });

    test('Replaces spaces and special characters with underscores', () {
      expect(
        sanitizeFileName('my photo (1) #special!.png'),
        'my_photo__1___special_.png',
      );
    });

    test('Handles empty or whitespace filenames gracefully', () {
      expect(sanitizeFileName('   '), startsWith('file_'));
    });
  });

  group('validateEvidenceFile Pure Helper Tests', () {
    test('Valid photo under 5 MB passes validation', () {
      expect(
        () => validateEvidenceFile(
          byteLength: 4 * 1024 * 1024,
          fileName: 'tap.jpg',
          type: 'photo',
        ),
        returnsNormally,
      );
    });

    test('Photo exceeding 5 MB throws StorageException', () {
      expect(
        () => validateEvidenceFile(
          byteLength: 6 * 1024 * 1024,
          fileName: 'large.png',
          type: 'photo',
        ),
        throwsA(isA<StorageException>()),
      );
    });

    test('Photo with invalid extension throws StorageException', () {
      expect(
        () => validateEvidenceFile(
          byteLength: 1024 * 1024,
          fileName: 'document.pdf',
          type: 'photo',
        ),
        throwsA(isA<StorageException>()),
      );
    });

    test('Valid video under 20 MB passes validation', () {
      expect(
        () => validateEvidenceFile(
          byteLength: 18 * 1024 * 1024,
          fileName: 'leak.mp4',
          type: 'video',
        ),
        returnsNormally,
      );
    });

    test('Video exceeding 20 MB throws StorageException', () {
      expect(
        () => validateEvidenceFile(
          byteLength: 22 * 1024 * 1024,
          fileName: 'heavy.mov',
          type: 'video',
        ),
        throwsA(isA<StorageException>()),
      );
    });

    test('Video with invalid extension throws StorageException', () {
      expect(
        () => validateEvidenceFile(
          byteLength: 5 * 1024 * 1024,
          fileName: 'clip.avi',
          type: 'video',
        ),
        throwsA(isA<StorageException>()),
      );
    });
  });

  group('getDerivedContentType Pure Helper Tests', () {
    test('Maps photo extensions to correct MIME content-type', () {
      expect(getDerivedContentType('image.jpg', 'photo'), 'image/jpeg');
      expect(getDerivedContentType('image.jpeg', 'photo'), 'image/jpeg');
      expect(getDerivedContentType('image.png', 'photo'), 'image/png');
      expect(getDerivedContentType('image.webp', 'photo'), 'image/webp');
    });

    test('Maps video extensions to correct MIME content-type', () {
      expect(getDerivedContentType('video.mp4', 'video'), 'video/mp4');
      expect(getDerivedContentType('video.mov', 'video'), 'video/quicktime');
      expect(getDerivedContentType('video.webm', 'video'), 'video/webm');
    });
  });
}
