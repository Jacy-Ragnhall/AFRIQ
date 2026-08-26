import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/reward_claim.dart';

/// Reads and writes a student's streak reward claims. Row-level security keeps
/// each student to their own claims; admins fulfil them from the dashboard.
class RewardRepository {
  RewardRepository(this._client);

  final SupabaseClient _client;

  /// The student's most recent claim, or null if they have never claimed.
  Future<RewardClaim?> myLatestClaim() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await _client
        .from('reward_claims')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : RewardClaim.fromRow(row);
  }

  /// Files a claim for the signed-in student.
  Future<void> submitClaim({
    required String phone,
    required MobileNetwork network,
    required int streakDays,
    String? displayName,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      throw StateError('You must be signed in to claim a reward.');
    }
    await _client.from('reward_claims').insert({
      'user_id': uid,
      'display_name': displayName,
      'phone': phone,
      'network': network.wire,
      'streak_days': streakDays,
    });
  }
}
