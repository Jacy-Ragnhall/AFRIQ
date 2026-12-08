import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/past_paper.dart';

/// Write access to the past-paper bank, for admins.
///
/// Separate from the read/cache repository students use: this always talks to
/// the server (an admin managing content is online), and every write is
/// allowed only if the database's row-level security confirms the caller is an
/// admin. The client never decides that — it just sends the request and the
/// database accepts or rejects it.
class AdminPaperRepository {
  AdminPaperRepository(this._client);

  final SupabaseClient _client;

  /// Every paper, drafts included, newest first. The admin RLS select policy
  /// is what makes drafts visible here but not to students.
  Future<List<PastPaper>> listAll() async {
    final rows = await _client
        .from('past_papers')
        .select('id, exam_track, subject, year, paper_number, language_code, '
            'published, pdf_path, past_paper_questions(count)')
        .order('year', ascending: false)
        .order('subject');

    final papers = <PastPaper>[];
    for (final row in rows) {
      final paper = PastPaper.fromRow(row, questionCount: _count(row));
      if (paper != null) papers.add(paper);
    }
    return papers;
  }

  /// Pulls the question count out of Supabase's aggregate embed.
  ///
  /// `past_paper_questions(count)` comes back as a one-element list wrapping a
  /// `{count: n}` map; anything unexpected falls back to zero rather than
  /// throwing, since a missing count should not break the paper list.
  int _count(Map<String, dynamic> row) {
    final embedded = row['past_paper_questions'];
    if (embedded is List && embedded.isNotEmpty) {
      final first = embedded.first;
      if (first is Map && first['count'] is int) return first['count'] as int;
    }
    return 0;
  }

  /// Creates a draft paper and returns its id. [examTypeWire] is the exam
  /// type's identifier — a built-in or a custom one an admin added.
  Future<String> createPaper({
    required String examTypeWire,
    required String subject,
    required int year,
    required int paperNumber,
  }) async {
    final row = await _client
        .from('past_papers')
        .insert({
          'exam_track': examTypeWire,
          'subject': subject.trim(),
          'year': year,
          'paper_number': paperNumber,
          'created_by': _client.auth.currentUser?.id,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  /// Edits a paper's metadata (exam, subject, year, paper number) after it was
  /// created — for fixing a wrong year or retitling a subject.
  Future<void> updateDetails({
    required String paperId,
    required String examTypeWire,
    required String subject,
    required int year,
    required int paperNumber,
  }) async {
    await _client.from('past_papers').update({
      'exam_track': examTypeWire,
      'subject': subject.trim(),
      'year': year,
      'paper_number': paperNumber,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', paperId);
  }

  /// Publishes or unpublishes a paper, stamping the publish time.
  Future<void> setPublished(String paperId, {required bool published}) async {
    await _client.from('past_papers').update({
      'published': published,
      'published_at': published ? DateTime.now().toUtc().toIso8601String() : null,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', paperId);
  }

  Future<void> deletePaper(String paperId) async {
    // Questions cascade via the foreign key.
    await _client.from('past_papers').delete().eq('id', paperId);
  }

  /// Records (or clears) the storage path of a paper's PDF after upload.
  Future<void> setPdfPath(String paperId, String? pdfPath) async {
    await _client.from('past_papers').update({
      'pdf_path': pdfPath,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', paperId);
  }

  /// Reads one paper's current state, so an editor can refresh after a change.
  Future<PastPaper?> getPaper(String paperId) async {
    final row = await _client
        .from('past_papers')
        .select('id, exam_track, subject, year, paper_number, language_code, '
            'published, pdf_path, past_paper_questions(count)')
        .eq('id', paperId)
        .maybeSingle();
    if (row == null) return null;
    return PastPaper.fromRow(row, questionCount: _count(row));
  }

  /// Questions for a paper, in printed order. Reads all of them (admins see
  /// drafts too).
  Future<List<PastPaperQuestion>> questionsFor(String paperId) async {
    final rows = await _client
        .from('past_paper_questions')
        .select()
        .eq('paper_id', paperId)
        .order('position');

    final questions = <PastPaperQuestion>[];
    for (final row in rows) {
      final q = PastPaperQuestion.fromRow(row);
      if (q != null) questions.add(q);
    }
    return questions;
  }

  /// Adds a question to a paper. Its number and position follow the current
  /// count, so questions stay in the order they were entered.
  Future<void> addQuestion({
    required String paperId,
    required String prompt,
    required List<String> options,
    required int correctIndex,
    String? explanation,
  }) async {
    final existing = await _client
        .from('past_paper_questions')
        .select('number')
        .eq('paper_id', paperId);
    final nextNumber = existing.length + 1;

    await _client.from('past_paper_questions').insert({
      'paper_id': paperId,
      'number': nextNumber,
      'position': nextNumber - 1,
      'prompt': prompt.trim(),
      'question_type': options.length == 2 ? 'true_false' : 'mcq',
      'options': options.map((o) => o.trim()).toList(),
      'correct_index': correctIndex,
      'explanation': explanation?.trim().isEmpty ?? true
          ? null
          : explanation!.trim(),
    });
  }

  /// Edits an existing question in place — to fix a typo, a wrong option, or a
  /// mis-marked correct answer. Keeps the question's number and position.
  Future<void> updateQuestion({
    required String questionId,
    required String prompt,
    required List<String> options,
    required int correctIndex,
    String? explanation,
  }) async {
    await _client.from('past_paper_questions').update({
      'prompt': prompt.trim(),
      'question_type': options.length == 2 ? 'true_false' : 'mcq',
      'options': options.map((o) => o.trim()).toList(),
      'correct_index': correctIndex,
      'explanation': explanation?.trim().isEmpty ?? true
          ? null
          : explanation!.trim(),
    }).eq('id', questionId);
  }

  Future<void> deleteQuestion(String questionId) async {
    await _client.from('past_paper_questions').delete().eq('id', questionId);
  }
}
