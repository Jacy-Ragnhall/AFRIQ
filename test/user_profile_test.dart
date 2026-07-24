import 'package:afriq/domain/models/user_profile.dart';
import 'package:afriq/domain/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserProfile.fromRow', () {
    test('parses a well-formed row with the auth email', () {
      final profile = UserProfile.fromRow(
        {'id': 'u1', 'role': 'admin', 'display_name': 'Ada', 'language_code': 'en'},
        email: 'ada@example.com',
      );
      expect(profile.id, 'u1');
      expect(profile.role, UserRole.admin);
      expect(profile.displayName, 'Ada');
      expect(profile.email, 'ada@example.com');
    });

    // A role value the app does not know must not crash the session; treating
    // an unknown role as a student is the safe, least-privilege default.
    test('falls back to student for an unknown role', () {
      final profile = UserProfile.fromRow({'id': 'u1', 'role': 'wizard'});
      expect(profile.role, UserRole.student);
    });

    test('treats a blank display name as absent', () {
      final profile = UserProfile.fromRow(
        {'id': 'u1', 'role': 'student', 'display_name': '   '},
      );
      expect(profile.displayName, isNull);
    });
  });

  group('shortName', () {
    UserProfile p({String? name, String? email}) => UserProfile(
          id: 'u1',
          role: UserRole.student,
          displayName: name,
          email: email,
        );

    test('prefers the display name', () {
      expect(p(name: 'Ada', email: 'ada@example.com').shortName, 'Ada');
    });

    test('falls back to the local part of the email', () {
      expect(p(email: 'ada@example.com').shortName, 'ada');
    });

    test('has a neutral fallback when nothing is known', () {
      expect(p().shortName, 'there');
    });
  });

  group('permission gates', () {
    UserProfile withRole(UserRole role) =>
        UserProfile(id: 'u1', role: role);

    test('only admins and super admins manage content', () {
      expect(withRole(UserRole.student).canManageContent, isFalse);
      expect(withRole(UserRole.parent).canManageContent, isFalse);
      expect(withRole(UserRole.admin).canManageContent, isTrue);
      expect(withRole(UserRole.superAdmin).canManageContent, isTrue);
    });

    test('only super admins manage users', () {
      expect(withRole(UserRole.admin).canManageUsers, isFalse);
      expect(withRole(UserRole.superAdmin).canManageUsers, isTrue);
    });
  });

  group('UserRole wire format', () {
    test('round-trips through the stable wire name', () {
      for (final role in UserRole.values) {
        expect(UserRole.fromWire(role.wireName), role);
      }
    });

    test('an unrecognised wire value becomes a student', () {
      expect(UserRole.fromWire('nonsense'), UserRole.student);
    });
  });
}
