import 'package:flutter/foundation.dart';

import 'user_role.dart';

/// The signed-in account: identity plus role.
///
/// Distinct from [UserRole], which is just the permission level. This is the
/// whole account as the app knows it, loaded from the `profiles` table.
@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.role,
    this.email,
    this.displayName,
    this.languageCode = 'en',
  });

  final String id;
  final UserRole role;
  final String? email;
  final String? displayName;
  final String languageCode;

  /// Builds a profile from a `profiles` row joined with the auth email.
  ///
  /// Tolerant of a missing or malformed row: a signed-in user whose profile
  /// has not yet been created is treated as a student rather than crashing.
  static UserProfile fromRow(
    Map<String, dynamic> row, {
    String? email,
  }) {
    return UserProfile(
      id: row['id']?.toString() ?? '',
      role: UserRole.fromWire(row['role']?.toString() ?? 'student'),
      email: email,
      displayName: (row['display_name'] as String?)?.trim().isNotEmpty ?? false
          ? (row['display_name'] as String).trim()
          : null,
      languageCode: row['language_code']?.toString() ?? 'en',
    );
  }

  /// What to show when greeting the user: their name, else the local part of
  /// their email, else a neutral fallback.
  String get shortName {
    if (displayName != null && displayName!.isNotEmpty) return displayName!;
    final mail = email;
    if (mail != null && mail.contains('@')) return mail.split('@').first;
    return 'there';
  }

  bool get canManageContent => role.canManageContent;
  bool get canManageUsers => role.canManageUsers;

  /// Copies with the only two fields that change after sign-up: an admin can
  /// reassign the role, and the user can rename themselves. Identity (id,
  /// email, languageCode) is carried through unchanged.
  UserProfile copyWith({UserRole? role, String? displayName}) {
    return UserProfile(
      id: id,
      role: role ?? this.role,
      email: email,
      displayName: displayName ?? this.displayName,
      languageCode: languageCode,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfile &&
          other.id == id &&
          other.role == role &&
          other.displayName == displayName;

  @override
  int get hashCode => Object.hash(id, role, displayName);
}
