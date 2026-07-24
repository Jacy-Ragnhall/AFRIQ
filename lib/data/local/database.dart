import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

/// Study containers. See `domain/models/notebook.dart`.
///
/// Row classes are named `*Row` so they never collide with the domain models
/// of the same concept — the domain model is the name the app codes against,
/// and the Drift row is an implementation detail of the local cache.
@DataClassName('NotebookRow')
class Notebooks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get description => text().nullable()();
  TextColumn get subject => text().nullable()();
  TextColumn get examTrack => text().withDefault(const Constant('other'))();
  TextColumn get languageCode => text().withDefault(const Constant('en'))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Source metadata only — the extracted body lives in [SourceTexts] so that
/// listing a notebook never pulls megabytes of text into memory.
@DataClassName('SourceRow')
class Sources extends Table {
  TextColumn get id => text()();
  TextColumn get notebookId =>
      text().references(Notebooks, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get kind => text()();
  TextColumn get status => text()();
  TextColumn get storagePath => text().nullable()();
  TextColumn get url => text().nullable()();
  TextColumn get mimeType => text().nullable()();
  IntColumn get sizeBytes => integer().nullable()();
  IntColumn get charCount => integer().withDefault(const Constant(0))();
  TextColumn get errorMessage => text().nullable()();
  TextColumn get languageCode => text().withDefault(const Constant('en'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Extracted plain text, split out from [Sources] for read performance.
@DataClassName('SourceTextRow')
class SourceTexts extends Table {
  TextColumn get sourceId =>
      text().references(Sources, #id, onDelete: KeyAction.cascade)();
  TextColumn get content => text()();

  @override
  Set<Column> get primaryKey => {sourceId};
}

/// A generated set of flashcards. See `domain/models/deck.dart`.
@DataClassName('DeckRow')
class Decks extends Table {
  TextColumn get id => text()();
  TextColumn get notebookId =>
      text().references(Notebooks, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get generatedBy => text().nullable()();
  TextColumn get languageCode => text().withDefault(const Constant('en'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Cards, including their SM-2 scheduling state.
@DataClassName('FlashcardRow')
class Flashcards extends Table {
  TextColumn get id => text()();
  TextColumn get deckId =>
      text().references(Decks, #id, onDelete: KeyAction.cascade)();
  TextColumn get notebookId => text()();
  TextColumn get question => text()();
  TextColumn get answer => text()();
  TextColumn get hint => text().nullable()();
  TextColumn get sourceTitle => text().nullable()();

  IntColumn get repetitions => integer().withDefault(const Constant(0))();
  IntColumn get intervalDays => integer().withDefault(const Constant(0))();
  RealColumn get easeFactor => real().withDefault(const Constant(2.5))();
  DateTimeColumn get dueAt => dateTime().nullable()();
  DateTimeColumn get lastReviewedAt => dateTime().nullable()();
  IntColumn get lapses => integer().withDefault(const Constant(0))();
  BoolColumn get suspended => boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A generated quiz. See `domain/models/quiz.dart`.
@DataClassName('QuizRow')
class Quizzes extends Table {
  TextColumn get id => text()();
  TextColumn get notebookId =>
      text().references(Notebooks, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get generatedBy => text().nullable()();
  TextColumn get languageCode => text().withDefault(const Constant('en'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Quiz questions.
///
/// Options are stored as a JSON array in one column rather than a child
/// table: they are always read and written together with their question and
/// never queried individually, so a separate table would add a join for
/// nothing.
@DataClassName('QuizQuestionRow')
class QuizQuestions extends Table {
  TextColumn get id => text()();
  TextColumn get quizId =>
      text().references(Quizzes, #id, onDelete: KeyAction.cascade)();
  TextColumn get notebookId => text()();
  TextColumn get prompt => text()();
  TextColumn get type => text()();
  TextColumn get optionsJson => text().withDefault(const Constant('[]'))();
  IntColumn get correctIndex => integer().withDefault(const Constant(-1))();
  TextColumn get correctText => text().nullable()();
  TextColumn get explanation => text().nullable()();
  TextColumn get sourceTitle => text().nullable()();
  IntColumn get position => integer().withDefault(const Constant(0))();
  IntColumn get timesAsked => integer().withDefault(const Constant(0))();
  IntColumn get timesCorrect => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// One completed run through a quiz, kept so a student can see improvement.
@DataClassName('QuizAttemptRow')
class QuizAttempts extends Table {
  TextColumn get id => text()();
  TextColumn get quizId =>
      text().references(Quizzes, #id, onDelete: KeyAction.cascade)();
  IntColumn get correctCount => integer()();
  IntColumn get totalCount => integer()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A generated spoken explainer. See `domain/models/audio_overview.dart`.
///
/// Only the script is stored — no audio file. The phone's speech engine reads
/// it on demand, which keeps overviews free to replay and usable offline.
@DataClassName('AudioOverviewRow')
class AudioOverviews extends Table {
  TextColumn get id => text()();
  TextColumn get notebookId =>
      text().references(Notebooks, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get generatedBy => text().nullable()();
  TextColumn get languageCode => text().withDefault(const Constant('en'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Individual spoken chunks of an overview's script.
@DataClassName('AudioSegmentRow')
class AudioSegments extends Table {
  TextColumn get id => text()();
  TextColumn get overviewId =>
      text().references(AudioOverviews, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();

  /// Named `content`, not `text`: a column getter called `text` would shadow
  /// Drift's own `text()` builder and make the declaration self-referential,
  /// which crashes the generator rather than failing cleanly.
  TextColumn get content => text()();
  TextColumn get label => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local cache of admin-published past papers.
///
/// The papers live in Supabase, but they are cached here on first fetch so a
/// student who loses connection — which is the normal condition, not the
/// exception — keeps the papers they have already opened.
@DataClassName('CachedPastPaperRow')
class CachedPastPapers extends Table {
  TextColumn get id => text()();
  TextColumn get examTrack => text()();
  TextColumn get subject => text()();
  IntColumn get year => integer()();
  IntColumn get paperNumber => integer()();
  TextColumn get languageCode => text().withDefault(const Constant('en'))();
  IntColumn get questionCount => integer().withDefault(const Constant(0))();

  /// Storage path of the attached PDF, if any.
  TextColumn get pdfPath => text().nullable()();

  /// When this row was last refreshed from the server, so the UI can say how
  /// stale the offline copy is.
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CachedPastPaperQuestionRow')
class CachedPastPaperQuestions extends Table {
  TextColumn get id => text()();
  TextColumn get paperId =>
      text().references(CachedPastPapers, #id, onDelete: KeyAction.cascade)();
  IntColumn get number => integer()();
  IntColumn get position => integer().withDefault(const Constant(0))();
  TextColumn get prompt => text()();
  TextColumn get questionType => text().withDefault(const Constant('mcq'))();
  TextColumn get optionsJson => text().withDefault(const Constant('[]'))();
  IntColumn get correctIndex => integer().withDefault(const Constant(-1))();
  TextColumn get correctText => text().nullable()();
  TextColumn get explanation => text().nullable()();
  IntColumn get marks => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Per-day study summary, kept locally and synced to Supabase.
///
/// Keyed by user so two accounts on one device never mix, and carries a
/// [synced] flag so the sync service knows which days still need pushing to
/// the server. This is the only study data that leaves the device.
@DataClassName('StudyDayRow')
class StudyDays extends Table {
  /// The signed-in user at the time of study, or 'local' if none.
  TextColumn get userId => text()();

  /// Local calendar day, normalised to midnight.
  DateTimeColumn get day => dateTime()();

  IntColumn get cardsReviewed => integer().withDefault(const Constant(0))();
  IntColumn get quizzesCompleted => integer().withDefault(const Constant(0))();
  IntColumn get quizBestPercent => integer().nullable()();

  /// False when local counters have changed since the last successful push.
  BoolColumn get synced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {userId, day};
}

@DriftDatabase(
  tables: [
    Notebooks,
    Sources,
    SourceTexts,
    Decks,
    Flashcards,
    Quizzes,
    QuizQuestions,
    QuizAttempts,
    AudioOverviews,
    AudioSegments,
    CachedPastPapers,
    CachedPastPaperQuestions,
    StudyDays,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Visible for testing — lets tests pass an in-memory executor.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createIndexes();
        },
        onUpgrade: (m, from, to) async {
          // v2 added decks and flashcards. Created rather than recreated, so
          // a student's existing notebooks and sources survive the upgrade.
          if (from < 2) {
            await m.createTable(decks);
            await m.createTable(flashcards);
          }
          // v3 added quizzes.
          if (from < 3) {
            await m.createTable(quizzes);
            await m.createTable(quizQuestions);
            await m.createTable(quizAttempts);
          }
          // v4 added audio overviews.
          if (from < 4) {
            await m.createTable(audioOverviews);
            await m.createTable(audioSegments);
          }
          // v5 added the offline cache for admin-published past papers.
          if (from < 5) {
            await m.createTable(cachedPastPapers);
            await m.createTable(cachedPastPaperQuestions);
          }
          // v6 added local study-progress tracking.
          if (from < 6) {
            await m.createTable(studyDays);
          }
          // v7 added the cached PDF path on past papers.
          if (from < 7) {
            await m.addColumn(cachedPastPapers, cachedPastPapers.pdfPath);
          }
          await _createIndexes();
        },
        beforeOpen: (details) async {
          // Drift does not enable this by default, and the schema leans on
          // ON DELETE CASCADE to clean up sources and text with a notebook.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// Indexes for the queries the app actually runs on every screen.
  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sources_notebook '
      'ON sources (notebook_id, created_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_notebooks_updated '
      'ON notebooks (archived, updated_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_decks_notebook '
      'ON decks (notebook_id, updated_at)',
    );
    // The study queue filters by deck and due date on every session start.
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_flashcards_deck_due '
      'ON flashcards (deck_id, suspended, due_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_quizzes_notebook '
      'ON quizzes (notebook_id, updated_at)',
    );
    // Questions are always read in order for one quiz.
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_quiz_questions_quiz '
      'ON quiz_questions (quiz_id, position)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_quiz_attempts_quiz '
      'ON quiz_attempts (quiz_id, started_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_audio_overviews_notebook '
      'ON audio_overviews (notebook_id, updated_at)',
    );
    // Segments are always read in playback order for one overview.
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_audio_segments_overview '
      'ON audio_segments (overview_id, position)',
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'afriq.sqlite'));
    // createInBackground runs SQLite on its own isolate, which keeps the UI
    // thread responsive on the low-end Android devices AFRIQ targets.
    return NativeDatabase.createInBackground(file);
  });
}
