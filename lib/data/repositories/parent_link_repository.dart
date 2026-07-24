import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/parent_link.dart';

/// Parent↔student links and the child progress a parent is allowed to see.
///
/// Every read here is gated by row-level security: a parent gets rows only for
/// children who approved them. The client asks plainly and the database
/// decides — so a parent cannot see a child by guessing an id.
class ParentLinkRepository {
  const ParentLinkRepository(this._client);

  final SupabaseClient _client;

  String? get _uid => _client.auth.currentUser?.id;

  /// Asks a student for permission to follow their progress.
  ///
  /// Succeeds silently whether or not the address has an account, so this
  /// cannot be used to discover which emails are registered.
  Future<void> requestLink(String studentEmail) async {
    await _client.rpc<void>(
      'request_parent_link',
      params: {'student_email': studentEmail.trim()},
    );
  }

  /// The student's answer to a request.
  Future<void> respondToRequest(String parentId, {required bool accept}) async {
    await _client.rpc<void>(
      'respond_to_parent_link',
      params: {'parent': parentId, 'accept': accept},
    );
  }

  Future<void> removeLink(String parentId, String studentId) async {
    await _client
        .from('parent_links')
        .delete()
        .eq('parent_id', parentId)
        .eq('student_id', studentId);
  }

  /// Children this account has asked to follow, approved or not.
  Future<List<ParentLink>> myChildren() async {
    final uid = _uid;
    if (uid == null) return const [];

    final rows = await _client
        .from('parent_links')
        .select('parent_id, student_id, status')
        .eq('parent_id', uid);

    return _withNames(rows, otherIdKey: 'student_id');
  }

  /// Parents who have asked to follow this student.
  Future<List<ParentLink>> requestsForMe() async {
    final uid = _uid;
    if (uid == null) return const [];

    final rows = await _client
        .from('parent_links')
        .select('parent_id, student_id, status')
        .eq('student_id', uid);

    return _withNames(rows, otherIdKey: 'parent_id');
  }

  /// Attaches display names by looking up the other side's profile.
  ///
  /// Done as a second query rather than a join: the policies that let a parent
  /// read a child's profile and a student read a requester's profile are
  /// separate from the link table's own policy, so an embedded select would be
  /// filtered inconsistently.
  Future<List<ParentLink>> _withNames(
    List<Map<String, dynamic>> rows, {
    required String otherIdKey,
  }) async {
    if (rows.isEmpty) return const [];

    final otherIds = rows
        .map((r) => r[otherIdKey]?.toString())
        .whereType<String>()
        .toSet()
        .toList();

    final names = <String, String?>{};
    try {
      final profiles = await _client
          .from('profiles')
          .select('id, display_name')
          .inFilter('id', otherIds);
      for (final p in profiles) {
        names[p['id'] as String] = p['display_name'] as String?;
      }
    } catch (_) {
      // A name is a nicety; the link still shows without it.
    }

    return rows.map((r) {
      final otherId = r[otherIdKey]?.toString() ?? '';
      return ParentLink(
        parentId: r['parent_id']?.toString() ?? '',
        studentId: r['student_id']?.toString() ?? '',
        status: LinkStatus.fromWire(r['status']?.toString() ?? 'pending'),
        displayName: names[otherId],
      );
    }).toList();
  }

  /// A child's study summary, computed from their synced progress rows.
  ///
  /// Returns null when the parent is not approved for that child — the
  /// database simply returns nothing, which is the correct answer.
  Future<ChildProgress?> progressFor(ParentLink link) async {
    if (!link.isApproved) return null;

    final rows = await _client
        .from('study_progress')
        .select('day, cards_reviewed, quizzes_taken, quiz_score_total, '
            'quiz_score_count')
        .eq('user_id', link.studentId)
        .order('day', ascending: false);

    var cards = 0;
    var quizzes = 0;
    var scoreTotal = 0;
    var scoreCount = 0;
    final days = <DateTime>[];

    for (final row in rows) {
      cards += (row['cards_reviewed'] as int?) ?? 0;
      quizzes += (row['quizzes_taken'] as int?) ?? 0;
      scoreTotal += (row['quiz_score_total'] as int?) ?? 0;
      scoreCount += (row['quiz_score_count'] as int?) ?? 0;

      final day = DateTime.tryParse(row['day']?.toString() ?? '');
      if (day != null &&
          (((row['cards_reviewed'] as int?) ?? 0) > 0 ||
              ((row['quizzes_taken'] as int?) ?? 0) > 0)) {
        days.add(day);
      }
    }

    return ChildProgress(
      studentId: link.studentId,
      name: link.label,
      cardsReviewed: cards,
      quizzesTaken: quizzes,
      averageScore: scoreCount == 0 ? 0 : (scoreTotal / scoreCount).round(),
      currentStreak: _streak(days),
      activeDays: days.length,
      lastActive: days.isEmpty ? null : days.first,
    );
  }

  /// Consecutive active days ending today or yesterday.
  ///
  /// Yesterday still counts: a student who has not studied *yet today* has not
  /// broken their streak, and telling a parent otherwise would be misleading.
  int _streak(List<DateTime> activeDays) {
    if (activeDays.isEmpty) return 0;

    final set = activeDays
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet();
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);

    if (!set.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!set.contains(cursor)) return 0;
    }

    var streak = 0;
    while (set.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}
