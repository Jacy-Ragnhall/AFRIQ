import '../models/past_paper.dart';

/// Where a set of past papers came from.
///
/// Surfaced to the student rather than hidden: someone revising on a cached
/// copy should know the bank may have grown since, and someone who sees an
/// empty list should know whether that means "no papers" or "no connection".
enum PaperSource {
  /// Fetched from the server just now.
  live,

  /// Read from the on-device cache because the server was unreachable.
  cached,

  /// Server unreachable and nothing cached yet.
  unavailable,
}

/// Papers plus where they came from.
class PaperResult<T> {
  const PaperResult({required this.items, required this.source, this.cachedAt});

  final List<T> items;
  final PaperSource source;

  /// When the cache was last refreshed. Null for live results.
  final DateTime? cachedAt;

  bool get isEmpty => items.isEmpty;
  bool get isStale => source == PaperSource.cached;
}

/// Read access to the admin-curated past-paper bank.
///
/// Deliberately read-only. Students never write here; publishing is an admin
/// action that will live behind authentication.
abstract interface class PastPaperRepository {
  /// Every published paper, newest first.
  Future<PaperResult<PastPaper>> listPapers();

  /// Questions for one paper, in printed order.
  Future<PaperResult<PastPaperQuestion>> questionsFor(String paperId);
}
