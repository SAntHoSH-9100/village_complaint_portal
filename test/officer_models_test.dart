import 'package:flutter_test/flutter_test.dart';
import 'package:village_complaint_portal/models/assignment_info.dart';
import 'package:village_complaint_portal/models/officer.dart';

void main() {
  group('Officer.fromJson Tests', () {
    test('Full valid row maps all fields correctly', () {
      final json = {
        'user_id': 'officer-uuid-101',
        'display_name': 'Officer Ramesh Kumar',
        'department': 'Water Supply',
      };

      final officer = Officer.fromJson(json);

      expect(officer.userId, 'officer-uuid-101');
      expect(officer.displayName, 'Officer Ramesh Kumar');
      expect(officer.department, 'Water Supply');
    });

    test('Null or missing optional fields use fallbacks and do not throw', () {
      final json = <String, dynamic>{
        'user_id': null,
        'display_name': null,
        'department': null,
      };

      final officer = Officer.fromJson(json);

      expect(officer.userId, '');
      expect(officer.displayName, '');
      expect(officer.department, null);
    });
  });

  group('AssignmentInfo.fromJson Tests', () {
    test('Full valid row maps all fields correctly', () {
      final json = {
        'officer_name': 'Officer Ramesh Kumar',
        'officer_department': 'Water Supply',
        'assigned_on': '2026-11-06T14:30:00.000Z',
      };

      final assignment = AssignmentInfo.fromJson(json);

      expect(assignment.officerName, 'Officer Ramesh Kumar');
      expect(assignment.officerDepartment, 'Water Supply');
      expect(assignment.assignedOn, DateTime.parse('2026-11-06T14:30:00.000Z'));
    });

    test('Null or missing optional fields use fallbacks and do not throw', () {
      final json = <String, dynamic>{
        'officer_name': null,
        'officer_department': null,
        'assigned_on': null,
      };

      final assignment = AssignmentInfo.fromJson(json);

      expect(assignment.officerName, '');
      expect(assignment.officerDepartment, null);
      expect(assignment.assignedOn, isA<DateTime>());
    });
  });
}
