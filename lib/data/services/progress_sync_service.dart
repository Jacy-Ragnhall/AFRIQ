import 'package:supabase_flutter/supabase_flutter.dart';

import '../repositories/progress_repository.dart';

/// Pushes the local study summary to Supabase, best-effort.
///
/// Sync is one-directional and disposable: the device is the source of truth
/// for the student's own view, and the server copy exists only so a parent can
/// read it and so progress survives a reinstall. A failed push is never
/// surfaced — it just stays marked unsynced and is retried next time.
class ProgressSyncService {
  ProgressSyncService(this._client, this._progress);

  final SupabaseClient _client;
  final ProgressRepository _progress;

  /// Pushes any unsynced days for the signed-in user. Does nothing when
  /// signed out — there is nowhere to attribute the rows.
  Future<void> sync() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    // Only rows recorded under this user id are pushed. Rows tagged 'local'
    // (studied before sign-in) are left alone rather than mis-attributed.
    final pending = await _progress.unsyncedDays(user.id);
    if (pending.isEmpty) return;

    try {
      await _client.from('study_days').upsert(
        [
          for (final row in pending)
            {
              'user_id': user.id,
              'day': _dateString(row.day),
              'cards_reviewed': row.cardsReviewed,
              'quizzes_completed': row.quizzesCompleted,
              'quiz_best_percent': row.quizBestPercent,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            },
        ],
        onConflict: 'user_id,day',
      );
      await _progress.markSynced(user.id, pending.map((r) => r.day).toList());
    } catch (_) {
      // Offline or the server rejected it. The rows stay unsynced and are
      // retried on the next attempt; the student's own view is unaffected.
    }
  }

  /// Postgres `date` wants YYYY-MM-DD, not a full timestamp.
  String _dateString(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }
}
