import 'package:supabase_flutter/supabase_flutter.dart';

/// Writes to the signed-in user's own profile.
///
/// Deliberately narrow: the only thing a user may change about themselves is
/// their display name. The role is excluded here *and* in the database policy,
/// so a student cannot promote themselves even by crafting the request by hand.
class ProfileRepository {
  const ProfileRepository(this._client);

  final SupabaseClient _client;

  /// Sets — or clears — the signed-in user's display name.
  ///
  /// A name that trims to empty is written as null rather than "", so the app
  /// falls back to a default instead of rendering a blank. The updated_at
  /// stamp lets other devices tell which write is the newer one.
  Future<void> updateDisplayName(String displayName) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Not signed in');

    final trimmed = displayName.trim();
    await _client.from('profiles').update({
      'display_name': trimmed.isEmpty ? null : trimmed,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', user.id);
  }
}
