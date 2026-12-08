// The app's Riverpod provider graph — the single wiring point where services,
// repositories and derived state are assembled and handed their dependencies.
//
// Two conventions run through the whole file and are worth knowing up front:
//  - Repositories are exposed as their domain *interfaces*, so the concrete
//    Drift/Supabase class stays an implementation detail that lives only here.
//  - Anything that needs Supabase returns a *nullable* provider and degrades to
//    null when the backend never started, rather than throwing. Callers treat
//    that null the same as being offline. See [pastPaperRepositoryProvider].
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/afriq_config.dart';
import '../data/local/database.dart';
import '../data/local/storage_paths.dart';
import '../data/repositories/drift_audio_repository.dart';
import '../data/repositories/drift_deck_repository.dart';
import '../data/repositories/drift_notebook_repository.dart';
import '../data/repositories/admin_paper_repository.dart';
import '../data/repositories/admin_user_repository.dart';
import '../data/repositories/drift_quiz_repository.dart';
import '../data/repositories/drift_source_repository.dart';
import '../data/repositories/exam_type_repository.dart';
import '../data/repositories/parent_link_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/reward_repository.dart';
import '../data/repositories/progress_repository.dart';
import '../data/repositories/supabase_past_paper_repository.dart';
import '../data/services/audio_generation_service.dart';
import '../data/services/auth_service.dart';
import '../data/services/deck_generation_service.dart';
import '../data/services/fake_ai_service.dart';
import '../data/services/gemini_ai_service.dart';
import '../data/services/notification_coordinator.dart';
import '../data/services/notification_service.dart';
import '../data/services/paper_pdf_service.dart';
import '../data/services/progress_sync_service.dart';
import '../data/services/quiz_generation_service.dart';
import '../data/services/reminder_service.dart';
import '../data/services/source_ingestion_service.dart';
import '../data/services/text_extraction_service.dart';
import '../data/services/tts_service.dart';
import '../domain/models/audio_overview.dart';
import '../domain/models/deck.dart';
import '../domain/models/exam_type.dart';
import '../domain/models/flashcard.dart';
import '../domain/models/managed_user.dart';
import '../domain/models/notebook.dart';
import '../domain/models/parent_link.dart';
import '../domain/models/past_paper.dart';
import '../domain/models/quiz.dart';
import '../domain/models/quiz_question.dart';
import '../domain/models/reward_claim.dart';
import '../domain/models/source.dart';
import '../domain/models/study_progress.dart';
import '../domain/models/user_profile.dart';
import '../domain/models/user_role.dart';
import '../domain/repositories/audio_repository.dart';
import '../domain/repositories/deck_repository.dart';
import '../domain/repositories/notebook_repository.dart';
import '../domain/repositories/past_paper_repository.dart';
import '../domain/repositories/quiz_repository.dart';
import '../domain/repositories/source_repository.dart';
import '../domain/services/ai_service.dart';

/// Overridden in `main()` once the async startup work has completed, so that
/// the rest of the app can depend on them synchronously.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

final storagePathsProvider = Provider<StoragePaths>(
  (ref) => throw UnimplementedError('storagePathsProvider must be overridden'),
);

final textExtractionServiceProvider = Provider<TextExtractionService>(
  (ref) => const TextExtractionService(),
);

/// Repositories are exposed as the *interfaces*, never the Drift classes, so
/// swapping in a Supabase implementation later touches only this file.
final notebookRepositoryProvider = Provider<NotebookRepository>((ref) {
  return DriftNotebookRepository(
    ref.watch(databaseProvider),
    ref.watch(storagePathsProvider),
  );
});

final sourceRepositoryProvider = Provider<SourceRepository>((ref) {
  return DriftSourceRepository(
    ref.watch(databaseProvider),
    ref.watch(storagePathsProvider),
  );
});

final sourceIngestionServiceProvider = Provider<SourceIngestionService>((ref) {
  return SourceIngestionService(
    sources: ref.watch(sourceRepositoryProvider),
    paths: ref.watch(storagePathsProvider),
    extractor: ref.watch(textExtractionServiceProvider),
  );
});

/// Live list of notebooks for the library screen.
final notebooksProvider = StreamProvider<List<Notebook>>((ref) {
  return ref.watch(notebookRepositoryProvider).watchNotebooks();
});

/// Live single notebook. The family argument is the notebook id.
final notebookProvider =
    StreamProvider.family<Notebook?, String>((ref, notebookId) {
  return ref.watch(notebookRepositoryProvider).watchNotebook(notebookId);
});

/// Live source list for one notebook.
final sourcesProvider =
    StreamProvider.family<List<Source>, String>((ref, notebookId) {
  return ref.watch(sourceRepositoryProvider).watchSources(notebookId);
});

// --- Flashcards ------------------------------------------------------------

/// The active generator.
///
/// Gemini when a key was supplied at build time, the offline generator
/// otherwise. This single line is where the AI provider is chosen — swapping
/// to a server-side proxy later replaces it and nothing else.
final aiServiceProvider = Provider<AiService>((ref) {
  if (AfriqConfig.hasGeminiKey) {
    final service = GeminiAiService();
    ref.onDispose(service.dispose);
    return service;
  }
  return const FakeAiService();
});

final deckRepositoryProvider = Provider<DeckRepository>((ref) {
  return DriftDeckRepository(ref.watch(databaseProvider));
});

final deckGenerationServiceProvider = Provider<DeckGenerationService>((ref) {
  return DeckGenerationService(
    sources: ref.watch(sourceRepositoryProvider),
    decks: ref.watch(deckRepositoryProvider),
    ai: ref.watch(aiServiceProvider),
  );
});

/// Live deck list for one notebook.
final decksProvider =
    StreamProvider.family<List<Deck>, String>((ref, notebookId) {
  return ref.watch(deckRepositoryProvider).watchDecks(notebookId);
});

final deckProvider = StreamProvider.family<Deck?, String>((ref, deckId) {
  return ref.watch(deckRepositoryProvider).watchDeck(deckId);
});

/// Live card list for one deck.
final cardsProvider =
    StreamProvider.family<List<Flashcard>, String>((ref, deckId) {
  return ref.watch(deckRepositoryProvider).watchCards(deckId);
});

// --- Quizzes ---------------------------------------------------------------

final quizRepositoryProvider = Provider<QuizRepository>((ref) {
  return DriftQuizRepository(ref.watch(databaseProvider));
});

final quizGenerationServiceProvider = Provider<QuizGenerationService>((ref) {
  return QuizGenerationService(
    sources: ref.watch(sourceRepositoryProvider),
    quizzes: ref.watch(quizRepositoryProvider),
    ai: ref.watch(aiServiceProvider),
  );
});

/// Live quiz list for one notebook.
final quizzesProvider =
    StreamProvider.family<List<Quiz>, String>((ref, notebookId) {
  return ref.watch(quizRepositoryProvider).watchQuizzes(notebookId);
});

/// Recent completed quiz attempts across all quizzes, for the progress screen's
/// per-quiz list. Invalidated when a quiz is finished.
final recentQuizAttemptsProvider =
    FutureProvider<List<QuizAttemptSummary>>((ref) async {
  return ref.watch(quizRepositoryProvider).recentAttempts(limit: 25);
});

/// Questions the student has missed, weakest first — the "review your mistakes"
/// set. Invalidated after a review round so mastered questions drop out.
final weakQuestionsProvider = FutureProvider<List<QuizQuestion>>((ref) async {
  return ref.watch(quizRepositoryProvider).weakQuestions();
});

// --- Audio overviews -------------------------------------------------------

final audioRepositoryProvider = Provider<AudioRepository>((ref) {
  return DriftAudioRepository(ref.watch(databaseProvider));
});

/// The platform speech engine.
///
/// Created once and disposed with the provider, because holding several TTS
/// instances on Android causes utterances to talk over each other.
final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = PlatformTtsService();
  ref.onDispose(service.dispose);
  return service;
});

final audioGenerationServiceProvider =
    Provider<AudioGenerationService>((ref) {
  return AudioGenerationService(
    sources: ref.watch(sourceRepositoryProvider),
    audio: ref.watch(audioRepositoryProvider),
    ai: ref.watch(aiServiceProvider),
  );
});

/// Live audio overview list for one notebook.
final audioOverviewsProvider =
    StreamProvider.family<List<AudioOverview>, String>((ref, notebookId) {
  return ref.watch(audioRepositoryProvider).watchOverviews(notebookId);
});

// --- Past papers -----------------------------------------------------------

/// The past-paper bank, served from Supabase and cached on device.
///
/// Null when Supabase failed to start, which the UI treats the same as being
/// offline — the point at which a student cares is identical.
final pastPaperRepositoryProvider = Provider<PastPaperRepository?>((ref) {
  if (!AfriqConfig.hasSupabase) return null;
  final SupabaseClient client;
  try {
    client = Supabase.instance.client;
  } catch (_) {
    return null;
  }
  return SupabasePastPaperRepository(client, ref.watch(databaseProvider));
});

/// Published papers, newest first, with their freshness.
final pastPapersProvider =
    FutureProvider<PaperResult<PastPaper>>((ref) async {
  final repo = ref.watch(pastPaperRepositoryProvider);
  if (repo == null) {
    return const PaperResult(items: [], source: PaperSource.unavailable);
  }
  return repo.listPapers();
});

/// Questions for one paper.
final paperQuestionsProvider =
    FutureProvider.family<PaperResult<PastPaperQuestion>, String>(
        (ref, paperId) async {
  final repo = ref.watch(pastPaperRepositoryProvider);
  if (repo == null) {
    return const PaperResult(items: [], source: PaperSource.unavailable);
  }
  return repo.questionsFor(paperId);
});

// --- Authentication --------------------------------------------------------

/// Null when Supabase never started — the same degraded state the past-paper
/// screen already handles, so the auth gate can treat it as "cannot enforce".
final authServiceProvider = Provider<AuthService?>((ref) {
  if (!AfriqConfig.hasSupabase) return null;
  try {
    return AuthService(Supabase.instance.client);
  } catch (_) {
    return null;
  }
});

/// Emits on every sign-in, sign-out and token refresh. The router listens to
/// this to re-evaluate whether the login wall applies.
final authStateProvider = StreamProvider<AuthState>((ref) {
  final auth = ref.watch(authServiceProvider);
  if (auth == null) return const Stream.empty();
  return auth.onAuthStateChange;
});

/// The signed-in user's profile and role, loaded from the profiles table.
///
/// Rebuilds whenever auth state changes. Null when signed out, or when the
/// profile row cannot be read (offline just after a fresh sign-up).
final currentProfileProvider = FutureProvider<UserProfile?>((ref) async {
  // Re-run on any auth change so the role is never stale after a sign-out.
  ref.watch(authStateProvider);

  final auth = ref.watch(authServiceProvider);
  final user = auth?.currentUser;
  if (auth == null || user == null) return null;

  try {
    final row = await Supabase.instance.client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle()
        .timeout(const Duration(seconds: 10));

    if (row == null) {
      // The row may not exist yet if the create-profile trigger has not caught
      // up. Treat a signed-in user as a student until it does, never as an
      // error that blocks the app.
      return UserProfile(
        id: user.id,
        role: UserRole.student,
        email: user.email,
      );
    }
    return UserProfile.fromRow(row, email: user.email);
  } catch (_) {
    // Offline with a cached session: we know who they are, not their live
    // role. Assume the least privilege rather than failing the whole app.
    return UserProfile(id: user.id, role: UserRole.student, email: user.email);
  }
});

// --- Notifications ---------------------------------------------------------

/// Sends streak and exam-countdown notifications (see [NotificationService]).
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

/// Turns study progress and the target exam into notifications.
final notificationCoordinatorProvider =
    Provider<NotificationCoordinator>((ref) {
  return NotificationCoordinator(ref.watch(notificationServiceProvider));
});

// --- Study reminders -------------------------------------------------------

final reminderServiceProvider = Provider<ReminderService>((ref) {
  return ReminderService();
});

/// Recomputes and re-schedules the reminder from the current deck state.
///
/// Called after anything that changes when cards are next due — a study
/// session, a new deck, or the app opening.
final rescheduleRemindersProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    final decks = ref.read(deckRepositoryProvider);
    final reminders = ref.read(reminderServiceProvider);
    final summary = await decks.dueSummary();
    await reminders.reschedule(
      dueNow: summary.dueNow,
      nextDueDate: summary.nextDue,
    );
  };
});

// --- Parent links ----------------------------------------------------------

final parentLinkRepositoryProvider = Provider<ParentLinkRepository?>((ref) {
  if (!AfriqConfig.hasSupabase) return null;
  try {
    return ParentLinkRepository(Supabase.instance.client);
  } catch (_) {
    return null;
  }
});

/// Children this account follows (approved or still pending).
final myChildrenProvider = FutureProvider<List<ParentLink>>((ref) async {
  ref.watch(authStateProvider);
  final repo = ref.watch(parentLinkRepositoryProvider);
  if (repo == null) return const [];
  return repo.myChildren();
});

/// Link requests waiting on this student's answer.
final parentRequestsProvider = FutureProvider<List<ParentLink>>((ref) async {
  ref.watch(authStateProvider);
  final repo = ref.watch(parentLinkRepositoryProvider);
  if (repo == null) return const [];
  return repo.requestsForMe();
});

/// One child's study summary.
final childProgressProvider =
    FutureProvider.family<ChildProgress?, String>((ref, studentId) async {
  final repo = ref.watch(parentLinkRepositoryProvider);
  if (repo == null) return null;
  final children = await ref.watch(myChildrenProvider.future);
  final link = children.where((c) => c.studentId == studentId).firstOrNull;
  if (link == null) return null;
  return repo.progressFor(link);
});

/// Writes to the signed-in user's own profile.
final profileRepositoryProvider = Provider<ProfileRepository?>((ref) {
  if (!AfriqConfig.hasSupabase) return null;
  try {
    return ProfileRepository(Supabase.instance.client);
  } catch (_) {
    return null;
  }
});

/// The current role, defaulting to student. Convenient for widgets that only
/// need to gate on permissions.
final currentRoleProvider = Provider<UserRole>((ref) {
  return ref.watch(currentProfileProvider).value?.role ?? UserRole.student;
});

// --- Exam types -------------------------------------------------------------

final examTypeRepositoryProvider = Provider<ExamTypeRepository?>((ref) {
  if (!AfriqConfig.hasSupabase) return null;
  try {
    return ExamTypeRepository(Supabase.instance.client);
  } catch (_) {
    return null;
  }
});

/// The examination types for pickers and the admin console. Falls back to the
/// built-ins when there is no backend or the fetch fails.
final examTypesProvider = FutureProvider<List<ExamType>>((ref) async {
  final repo = ref.watch(examTypeRepositoryProvider);
  if (repo == null) return ExamType.builtIns;
  return repo.fetch();
});

// --- Streak rewards ---------------------------------------------------------

final rewardRepositoryProvider = Provider<RewardRepository?>((ref) {
  if (!AfriqConfig.hasSupabase) return null;
  try {
    return RewardRepository(Supabase.instance.client);
  } catch (_) {
    return null;
  }
});

/// The signed-in student's most recent reward claim, or null. Re-read after a
/// claim is filed so the reward card reflects it.
final myRewardClaimProvider = FutureProvider<RewardClaim?>((ref) async {
  ref.watch(authStateProvider);
  final repo = ref.watch(rewardRepositoryProvider);
  if (repo == null) return null;
  try {
    return await repo.myLatestClaim();
  } catch (_) {
    return null;
  }
});

/// The signed-in user's id, or the local sentinel when signed out. Progress is
/// keyed on this so two accounts on one device never mix.
final currentUserIdProvider = Provider<String>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(authServiceProvider)?.currentUser?.id ??
      ProgressRepository.localUser;
});

// --- Super-admin user management --------------------------------------------

final adminUserRepositoryProvider = Provider<AdminUserRepository?>((ref) {
  if (!AfriqConfig.hasSupabase) return null;
  try {
    return AdminUserRepository(Supabase.instance.client);
  } catch (_) {
    return null;
  }
});

/// Every account, for the super-admin console.
final managedUsersProvider = FutureProvider<List<ManagedUser>>((ref) async {
  final repo = ref.watch(adminUserRepositoryProvider);
  if (repo == null) return const [];
  return repo.listUsers();
});

// --- Admin content management ----------------------------------------------

/// Write access to the paper bank. Null when Supabase is unavailable; the UI
/// only exposes it to admins in the first place, and the database rejects any
/// write from a non-admin regardless.
final adminPaperRepositoryProvider = Provider<AdminPaperRepository?>((ref) {
  if (!AfriqConfig.hasSupabase) return null;
  try {
    return AdminPaperRepository(Supabase.instance.client);
  } catch (_) {
    return null;
  }
});

/// All papers including drafts, for the admin list.
final adminPapersProvider = FutureProvider<List<PastPaper>>((ref) async {
  final repo = ref.watch(adminPaperRepositoryProvider);
  if (repo == null) return const [];
  return repo.listAll();
});

/// Questions for one paper, for the admin editor.
final adminPaperQuestionsProvider =
    FutureProvider.family<List<PastPaperQuestion>, String>((ref, paperId) async {
  final repo = ref.watch(adminPaperRepositoryProvider);
  if (repo == null) return const [];
  return repo.questionsFor(paperId);
});

/// Downloads, caches and uploads paper PDFs. Null when Supabase is
/// unavailable — a PDF cannot be reached without it (unless already cached,
/// which callers check directly).
final paperPdfServiceProvider = Provider<PaperPdfService?>((ref) {
  if (!AfriqConfig.hasSupabase) return null;
  try {
    return PaperPdfService(Supabase.instance.client);
  } catch (_) {
    return null;
  }
});

// --- Study progress --------------------------------------------------------

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepository(ref.watch(databaseProvider));
});

/// Live progress rollup for the signed-in user.
final progressProvider = StreamProvider<StudyProgress>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  return ref.watch(progressRepositoryProvider).watchProgress(userId);
});

/// Pushes the local summary to Supabase. Null when Supabase is unavailable.
final progressSyncProvider = Provider<ProgressSyncService?>((ref) {
  if (!AfriqConfig.hasSupabase) return null;
  final SupabaseClient client;
  try {
    client = Supabase.instance.client;
  } catch (_) {
    return null;
  }
  return ProgressSyncService(client, ref.watch(progressRepositoryProvider));
});
