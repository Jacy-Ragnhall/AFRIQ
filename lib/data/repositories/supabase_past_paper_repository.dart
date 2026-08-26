import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/past_paper.dart';
import '../../domain/repositories/past_paper_repository.dart';
import '../local/database.dart';

/// Reads the past-paper bank from Supabase, caching every fetch on device.
///
/// Offline-first is a requirement here, not a nicety: the students this is for
/// have intermittent, expensive mobile data. Every successful fetch is written
/// to the local cache, and every failed one falls back to it. A network error
/// is never surfaced as an error — it is surfaced as slightly older content,
/// clearly labelled.
class SupabasePastPaperRepository implements PastPaperRepository {
  const SupabasePastPaperRepository(this._client, this._db);

  final SupabaseClient _client;
  final AppDatabase _db;

  /// Beyond this a fetch is treated as failed and the cache is used instead.
  /// Long enough for a poor connection, short enough not to feel broken.
  static const Duration _timeout = Duration(seconds: 12);

  @override
  Future<PaperResult<PastPaper>> listPapers() async {
    try {
      // Row-level security already restricts this to published papers, so the
      // client does not filter on `published` — the database is the authority.
      final rows = await _client
          .from('past_papers')
          .select('id, exam_track, subject, year, paper_number, language_code, '
              'pdf_path, past_paper_questions(count)')
          .order('year', ascending: false)
          .order('subject')
          .timeout(_timeout);

      final papers = <PastPaper>[];
      for (final row in rows) {
        final paper = PastPaper.fromRow(row, questionCount: _countFrom(row));
        if (paper != null) papers.add(paper);
      }

      await _cachePapers(papers);
      return PaperResult(items: papers, source: PaperSource.live);
    } catch (_) {
      // Offline, timed out, or the server errored. All three mean the same
      // thing to a student, so all three take the same path.
      return _cachedPapers();
    }
  }

  /// Reads the embedded `past_paper_questions(count)` aggregate.
  ///
  /// PostgREST returns it as a single-element list of maps, which is easy to
  /// mistake for a plain integer.
  int _countFrom(Map<String, dynamic> row) {
    final embedded = row['past_paper_questions'];
    if (embedded is List && embedded.isNotEmpty) {
      final first = embedded.first;
      if (first is Map && first['count'] is int) return first['count'] as int;
    }
    return 0;
  }

  @override
  Future<PaperResult<PastPaperQuestion>> questionsFor(String paperId) async {
    try {
      final rows = await _client
          .from('past_paper_questions')
          .select()
          .eq('paper_id', paperId)
          .order('position')
          .timeout(_timeout);

      final questions = <PastPaperQuestion>[];
      for (final row in rows) {
        final q = PastPaperQuestion.fromRow(row);
        // A malformed question is unanswerable; hiding it beats showing a
        // question with no correct option.
        if (q != null && q.isWellFormed) questions.add(q);
      }

      await _cacheQuestions(paperId, questions);
      return PaperResult(items: questions, source: PaperSource.live);
    } catch (_) {
      return _cachedQuestions(paperId);
    }
  }

  // --- Cache writes ----------------------------------------------------

  Future<void> _cachePapers(List<PastPaper> papers) async {
    if (papers.isEmpty) return;
    final now = DateTime.now();
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        _db.cachedPastPapers,
        papers.map(
          (p) => CachedPastPapersCompanion.insert(
            id: p.id,
            examTrack: p.examType,
            subject: p.subject,
            year: p.year,
            paperNumber: p.paperNumber,
            languageCode: Value(p.languageCode),
            questionCount: Value(p.questionCount),
            pdfPath: Value(p.pdfPath),
            cachedAt: now,
          ),
        ),
      );
    });
  }

  Future<void> _cacheQuestions(
    String paperId,
    List<PastPaperQuestion> questions,
  ) async {
    if (questions.isEmpty) return;
    await _db.transaction(() async {
      // Replace rather than merge: a question deleted upstream must disappear
      // from the cache too, or a student keeps practising a withdrawn item.
      await (_db.delete(_db.cachedPastPaperQuestions)
            ..where((t) => t.paperId.equals(paperId)))
          .go();
      await _db.batch((batch) {
        batch.insertAll(
          _db.cachedPastPaperQuestions,
          questions.map(
            (q) => CachedPastPaperQuestionsCompanion.insert(
              id: q.id,
              paperId: q.paperId,
              number: q.number,
              position: Value(q.number),
              prompt: q.prompt,
              optionsJson: Value(jsonEncode(q.options)),
              correctIndex: Value(q.correctIndex),
              explanation: Value(q.explanation),
              marks: Value(q.marks),
            ),
          ),
        );
      });
    });
  }

  // --- Cache reads -----------------------------------------------------

  Future<PaperResult<PastPaper>> _cachedPapers() async {
    final query = _db.select(_db.cachedPastPapers)
      ..orderBy([
        (t) => OrderingTerm.desc(t.year),
        (t) => OrderingTerm.asc(t.subject),
      ]);
    final rows = await query.get();

    if (rows.isEmpty) {
      return const PaperResult(items: [], source: PaperSource.unavailable);
    }

    return PaperResult(
      items: rows
          .map(
            (r) => PastPaper(
              id: r.id,
              examType: r.examTrack,
              subject: r.subject,
              year: r.year,
              paperNumber: r.paperNumber,
              questionCount: r.questionCount,
              languageCode: r.languageCode,
              pdfPath: r.pdfPath,
            ),
          )
          .toList(),
      source: PaperSource.cached,
      cachedAt: rows.first.cachedAt,
    );
  }

  Future<PaperResult<PastPaperQuestion>> _cachedQuestions(
    String paperId,
  ) async {
    final query = _db.select(_db.cachedPastPaperQuestions)
      ..where((t) => t.paperId.equals(paperId))
      ..orderBy([(t) => OrderingTerm.asc(t.position)]);
    final rows = await query.get();

    if (rows.isEmpty) {
      return const PaperResult(items: [], source: PaperSource.unavailable);
    }

    return PaperResult(
      items: rows.map((r) {
        List<String> options;
        // Options are cached as a JSON array. A corrupt or truncated value
        // decodes to no options, and isWellFormed then drops the question
        // below rather than showing an unanswerable one.
        try {
          final decoded = jsonDecode(r.optionsJson);
          options =
              decoded is List ? decoded.map((o) => '$o').toList() : const [];
        } on FormatException {
          options = const [];
        }
        return PastPaperQuestion(
          id: r.id,
          paperId: r.paperId,
          number: r.number,
          prompt: r.prompt,
          options: options,
          correctIndex: r.correctIndex,
          explanation: r.explanation,
          marks: r.marks,
        );
      }).where((q) => q.isWellFormed).toList(),
      source: PaperSource.cached,
    );
  }
}
