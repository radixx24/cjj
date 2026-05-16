import 'package:cjj_notifications/features/case_files/models/case_file_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CaseFileRole', () {
    test('parses known roles', () {
      expect(CaseFileRole.fromString('owner'), CaseFileRole.owner);
      expect(CaseFileRole.fromString('admin'), CaseFileRole.admin);
      expect(CaseFileRole.fromString('viewer'), CaseFileRole.viewer);
    });

    test('unknown role falls back', () {
      expect(CaseFileRole.fromString(null), CaseFileRole.unknown);
      expect(CaseFileRole.fromString('other'), CaseFileRole.unknown);
    });

    test('owner has full capabilities', () {
      const r = CaseFileRole.owner;
      expect(r.canEdit, isTrue);
      expect(r.canDelete, isTrue);
      expect(r.canShare, isTrue);
      expect(r.canChangeRoles, isTrue);
    });

    test('admin can edit and share but not delete or change roles', () {
      const r = CaseFileRole.admin;
      expect(r.canEdit, isTrue);
      expect(r.canShare, isTrue);
      expect(r.canDelete, isFalse);
      expect(r.canChangeRoles, isFalse);
    });

    test('viewer is read-only', () {
      const r = CaseFileRole.viewer;
      expect(r.canEdit, isFalse);
      expect(r.canShare, isFalse);
      expect(r.canDelete, isFalse);
      expect(r.canChangeRoles, isFalse);
      expect(r.canViewNotifications, isTrue);
    });
  });
}
