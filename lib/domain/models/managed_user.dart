import 'package:flutter/foundation.dart';

import 'user_role.dart';

/// An account as seen in the super-admin console.
@immutable
class ManagedUser {
  const ManagedUser({
    required this.id,
    required this.role,
    this.email,
    this.displayName,
    this.createdAt,
  });

  final String id;
  final UserRole role;
  final String? email;
  final String? displayName;
  final DateTime? createdAt;

  static ManagedUser? fromRow(Map<String, dynamic> row) {
    final id = row['id'];
    if (id is! String) return null;
    return ManagedUser(
      id: id,
      role: UserRole.fromWire(row['role']?.toString() ?? 'student'),
      email: row['email']?.toString(),
      displayName: (row['display_name'] as String?)?.trim().isNotEmpty ?? false
          ? (row['display_name'] as String).trim()
          : null,
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? ''),
    );
  }

  /// What to show as the account's name.
  String get label {
    if (displayName != null && displayName!.isNotEmpty) return displayName!;
    final mail = email;
    if (mail != null && mail.contains('@')) return mail.split('@').first;
    return 'Account';
  }
}
