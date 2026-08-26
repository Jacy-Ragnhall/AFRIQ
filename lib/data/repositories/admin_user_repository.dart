import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/managed_user.dart';
import '../../domain/models/user_role.dart';

/// Super-admin account management.
///
/// Every call goes through a database function that re-checks the caller is a
/// super admin, so this cannot be misused even if reached by a lesser account.
class AdminUserRepository {
  const AdminUserRepository(this._client);

  final SupabaseClient _client;

  /// Every account, newest first.
  Future<List<ManagedUser>> listUsers() async {
    final rows = await _client.rpc<List<dynamic>>('admin_list_users');
    final users = <ManagedUser>[];
    for (final row in rows) {
      if (row is Map<String, dynamic>) {
        final u = ManagedUser.fromRow(row);
        if (u != null) users.add(u);
      }
    }
    return users;
  }

  Future<void> setRole(String userId, UserRole role) async {
    await _client.rpc<void>(
      'admin_set_user_role',
      params: {'target_user': userId, 'new_role': role.wireName},
    );
  }

  Future<void> setDisplayName(String userId, String name) async {
    await _client.rpc<void>(
      'admin_set_display_name',
      params: {'target_user': userId, 'new_name': name},
    );
  }
}
