// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get add => 'Add';

  @override
  String get navLibrary => 'Library';

  @override
  String get navProgress => 'Progress';

  @override
  String get navPastPapers => 'Past papers';

  @override
  String get navProfile => 'Profile';

  @override
  String get signInTitle => 'Welcome back';

  @override
  String get signInSubtitle => 'Sign in to keep studying.';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get passwordLabel => 'Password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get signIn => 'Sign in';

  @override
  String get newToAfriq => 'New to AFRIQ?';

  @override
  String get createAnAccount => 'Create an account';

  @override
  String get enterEmailAndPassword => 'Enter your email and password.';

  @override
  String get serverUnavailable => 'The server is unavailable right now.';

  @override
  String get emailConfirmedBanner =>
      'Your email is confirmed. Sign in to start studying.';

  @override
  String get enterEmailFirst => 'Enter your email first, then tap this again.';

  @override
  String resetLinkSentTo(String email) {
    return 'Password reset link sent to $email.';
  }

  @override
  String get signUpTitle => 'Create your account';

  @override
  String get signUpSubtitle => 'Everything you study stays on your phone.';

  @override
  String get iAmA => 'I am a';

  @override
  String get roleStudent => 'Student';

  @override
  String get roleStudentTagline => 'Study and revise';

  @override
  String get roleParent => 'Parent';

  @override
  String get roleParentTagline => 'Follow a child\'s progress';

  @override
  String get yourName => 'Your name';

  @override
  String get yourNameHint => 'First name is fine';

  @override
  String get passwordHint6 => 'At least 6 characters';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get confirmPasswordHint => 'Type it again';

  @override
  String get createAccount => 'Create account';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get askName => 'What should we call you?';

  @override
  String get enterValidEmail => 'Enter a valid email address.';

  @override
  String get passwordTooShort => 'Use a password of at least 6 characters.';

  @override
  String get passwordsDontMatch => 'Those passwords do not match.';

  @override
  String get accountCreatedNotice =>
      'Account created. Check your email and tap the link to confirm — it opens the app back here so you can sign in.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get yourNameDialogHint => 'First name is fine';

  @override
  String get managePastPapers => 'Manage past papers';

  @override
  String get managePastPapersSub => 'Publish and edit the question bank';

  @override
  String get manageUsers => 'Manage users';

  @override
  String get manageUsersSub => 'Change roles and rename accounts';

  @override
  String get manageExams => 'Manage exams';

  @override
  String get manageExamsSub => 'Add or hide examination types';

  @override
  String get family => 'Family';

  @override
  String get familySub => 'Follow a child, or approve a request';

  @override
  String get studyReminders => 'Notifications';

  @override
  String get studyRemindersSub =>
      'Streaks, exam countdown, and study reminders';

  @override
  String get accountType => 'Account type';

  @override
  String get language => 'Language';

  @override
  String get contactSupport => 'Contact support';

  @override
  String get helpAndSupport => 'Help & support';

  @override
  String get helpAndSupportSub => 'Support bot, chat and subject tutors';

  @override
  String get contactSupportSub => 'Chat with us on WhatsApp';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutQuestion => 'Sign out?';

  @override
  String get signOutBody =>
      'Your notebooks and study material stay on this device. You can sign back in any time.';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountQuestion => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'This permanently deletes your account and your synced data. It cannot be undone. Study material saved only on this device stays until you uninstall the app.';

  @override
  String get deletingAccount => 'Deleting your account…';

  @override
  String couldNotOpenWhatsApp(String number) {
    return 'Could not open WhatsApp. Reach us at +$number.';
  }

  @override
  String get notSignedIn => 'Not signed in';

  @override
  String get chooseLanguage => 'Choose language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get libraryTitle => 'Your library';

  @override
  String notebookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notebooks',
      one: '1 notebook',
    );
    return '$_temp0';
  }

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches',
      one: '1 match',
    );
    return '$_temp0';
  }

  @override
  String get noNotebooksMatch => 'No notebooks match';

  @override
  String nothingFoundFor(String query) {
    return 'Nothing found for \"$query\". Try the subject or the exam name.';
  }

  @override
  String get searchNotebooks => 'Search notebooks';

  @override
  String get closeSearch => 'Close search';

  @override
  String get searchAction => 'Search';

  @override
  String get newNotebook => 'New notebook';

  @override
  String get startFirstNotebook => 'Start your first notebook';

  @override
  String get firstNotebookMessage =>
      'A notebook holds your notes, past papers and links for one subject. AFRIQ turns them into flashcards, quizzes and audio.';

  @override
  String get couldNotOpenLibrary => 'Could not open your library';

  @override
  String get audioSheetTitle => 'Make an audio overview';

  @override
  String get audioSheetDescription =>
      'AFRIQ writes a spoken explainer and reads it to you. It works offline and costs no data to replay.';

  @override
  String get audioOfflineNotice =>
      'This build has no AI key, so the script is assembled offline straight from your sources. It is readable but much flatter than an AI-written explainer.';

  @override
  String get audioHowLong => 'Roughly how long?';

  @override
  String audioMinutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String get audioWritingScript => 'Writing your script…';

  @override
  String get audioGenerateOverview => 'Generate overview';

  @override
  String get audioGenerateHint =>
      'This can take up to a minute. Keep the app open.';

  @override
  String get audioGenerateError =>
      'Something went wrong generating this overview.';

  @override
  String get audioOptions => 'Options';

  @override
  String audioParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parts',
      one: '1 part',
    );
    return '$_temp0';
  }

  @override
  String get audioOffline => 'offline';

  @override
  String get audioDeleteOverview => 'Delete overview';

  @override
  String get audioChangeVoice => 'Change voice';

  @override
  String get audioNarrationVoice => 'Narration voice';

  @override
  String get audioVoicesInfo =>
      'All American English. Voices differ by device.';

  @override
  String audioSegmentPosition(int current, int total) {
    return '$current of $total';
  }

  @override
  String get audioStartOver => 'Start over';

  @override
  String get audioPrevious => 'Previous';

  @override
  String get audioNext => 'Next';

  @override
  String audioSpeed(String speed) {
    return '${speed}x speed';
  }

  @override
  String get audioEmptyTitle => 'This overview is empty';

  @override
  String get audioEmptyMessage => 'Generate it again from the notebook.';

  @override
  String deckCountProgress(int current, int total) {
    return '$current of $total';
  }

  @override
  String get deckForgot => 'Forgot';

  @override
  String get deckGotIt => 'Got it';

  @override
  String get deckQuestion => 'QUESTION';

  @override
  String get deckAnswer => 'ANSWER';

  @override
  String deckFromSource(String source) {
    return 'From $source';
  }

  @override
  String get deckTricky => 'TRICKY';

  @override
  String get deckTapToReveal => 'Tap the card to see the answer';

  @override
  String get deckHowWell => 'How well did you know it?';

  @override
  String get deckNothingDue => 'Nothing due right now';

  @override
  String get deckNothingDueMessage =>
      'Spaced repetition works by spreading reviews out. Come back when these cards are due and you will remember more for less work.';

  @override
  String get deckSessionComplete => 'Session complete';

  @override
  String deckSessionSummary(int count, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards',
      one: '1 card',
    );
    return 'You reviewed $_temp0 and knew $percent% of them.';
  }

  @override
  String get deckDone => 'Done';

  @override
  String get deckStudyAgain => 'Study again';

  @override
  String get deckOptions => 'Options';

  @override
  String deckCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards',
      one: '1 card',
    );
    return '$_temp0';
  }

  @override
  String deckDueCount(int count) {
    return '$count due';
  }

  @override
  String deckNewCount(int count) {
    return '$count new';
  }

  @override
  String get deckAllCaughtUp => 'all caught up';

  @override
  String get deckOffline => 'offline';

  @override
  String get deckDeleteDeck => 'Delete deck';

  @override
  String get deckDeleteDeckSubtitle => 'Removes its cards and your progress';

  @override
  String get deckgGenericError => 'Something went wrong generating this deck.';

  @override
  String get deckgTitle => 'Make flashcards';

  @override
  String get deckgSubtitle =>
      'Generated from every readable source in this notebook.';

  @override
  String get deckgOfflineNotice =>
      'This build has no AI key, so cards are made offline by simple text rules. They work, but they are much weaker than AI-written cards.';

  @override
  String get deckgHowMany => 'How many cards?';

  @override
  String get deckgWriting => 'Writing your cards…';

  @override
  String deckgGenerate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Generate $count cards',
      one: 'Generate 1 card',
    );
    return '$_temp0';
  }

  @override
  String get deckgTakesTime =>
      'This can take up to a minute. Keep the app open.';

  @override
  String get nbNotebook => 'Notebook';

  @override
  String get nbRename => 'Rename';

  @override
  String get nbDeleteNotebook => 'Delete notebook';

  @override
  String get nbAddSource => 'Add source';

  @override
  String get nbNoSourcesTitle => 'No sources yet';

  @override
  String get nbNoSourcesMessage =>
      'Add your notes, a past paper or a link. Everything you add stays on this phone.';

  @override
  String get nbSources => 'Sources';

  @override
  String get nbRenameNotebook => 'Rename notebook';

  @override
  String get nbDeleteConfirmTitle => 'Delete this notebook?';

  @override
  String nbDeleteConfirmMessage(String title, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sources',
      one: '1 source',
    );
    return 'This removes \"$title\" and its $_temp0 from this device. This cannot be undone.';
  }

  @override
  String get nbFlashcards => 'Flashcards';

  @override
  String get nbAskTutor => 'Ask AFRIQ';

  @override
  String get nbAskTutorSub => 'Your AI tutor, answering from this notebook';

  @override
  String get nbQuiz => 'Quiz';

  @override
  String get nbAudio => 'Audio';

  @override
  String get nbUnlockHint => 'Add a source to unlock these.';

  @override
  String get nbWaitingHint => 'Waiting for a source to finish reading.';

  @override
  String get nbFlashcardDecks => 'Flashcard decks';

  @override
  String get nbAudioOverviews => 'Audio overviews';

  @override
  String get nbQuizzes => 'Quizzes';

  @override
  String get nbcOneNotebookPerSubject => 'One notebook per subject works best.';

  @override
  String get nbcTitleLabel => 'Title';

  @override
  String get nbcTitleHint => 'e.g. Pure Maths with Mechanics';

  @override
  String get nbcSubjectLabel => 'Subject (optional)';

  @override
  String get nbcSubjectHint => 'e.g. Mathematics';

  @override
  String get nbcExam => 'Exam';

  @override
  String get nbcCreateNotebook => 'Create notebook';

  @override
  String get nbcNoSourcesYet => 'No sources yet';

  @override
  String nbcSourceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sources',
      one: '1 source',
    );
    return '$_temp0';
  }

  @override
  String nbcPendingCount(int count) {
    return '$count pending';
  }

  @override
  String get ppOfflineBanner =>
      'Showing saved papers. Pull down to refresh when you are back online.';

  @override
  String get ppTitle => 'Past questions';

  @override
  String get ppSubtitle => 'Real exam questions with worked answers';

  @override
  String get ppAll => 'All';

  @override
  String ppQuestionsWithAnswers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions · with answers',
      one: '1 question · with answers',
    );
    return '$_temp0';
  }

  @override
  String get ppFullPaper => 'Full paper';

  @override
  String get ppNoConnection => 'No connection';

  @override
  String get ppNoPapersYet => 'No papers for this exam yet';

  @override
  String get ppNoConnectionMessage =>
      'Past papers need to be downloaded once. Connect to the internet and pull down to try again — after that they work offline.';

  @override
  String get ppqQuestionsLoadError =>
      'These questions could not be loaded. Connect to the internet and open this paper once — after that it works offline.';

  @override
  String get ppqViewOriginalPaper => 'View the original paper';

  @override
  String ppqQuestionNumber(int number) {
    return 'Q$number';
  }

  @override
  String ppqQuestionIndex(int current, int total) {
    return '$current of $total';
  }

  @override
  String get ppqEndOfPaper => 'End of paper';

  @override
  String get ppqNextQuestion => 'Next question';

  @override
  String get ppqCheckAnswer => 'Check answer';

  @override
  String get ppqWhyThisAnswer => 'WHY THIS ANSWER';

  @override
  String get ppqPractiseQuestions => 'Practise the questions';

  @override
  String get ppqTimedMock => 'Timed mock';

  @override
  String get ppqLoadingPaper => 'Loading the paper…';

  @override
  String get ppqCouldNotOpenPaper => 'Could not open the paper';

  @override
  String get ppqPaperNeedsDownload =>
      'This paper needs to be downloaded once while you are online. After that it opens offline.';

  @override
  String get ppqTryAgain => 'Try again';

  @override
  String get quizFinishAndSeeResults => 'Finish and see results';

  @override
  String get quizNextQuestion => 'Next question';

  @override
  String get quizNoUsableQuestions => 'No usable questions';

  @override
  String get quizNoQuestionsMessage =>
      'The questions in this quiz could not be read. Generate it again.';

  @override
  String quizScoreSummary(int correct, int total) {
    return '$correct of $total correct';
  }

  @override
  String get quizResultIntro =>
      'Here is the whole paper with the answers. Read the ones you got wrong — that is where the marks are.';

  @override
  String get quizEveryQuestion => 'Every question';

  @override
  String get quizTryAgain => 'Try this quiz again';

  @override
  String get quizDone => 'Done';

  @override
  String quizQuestionBadge(int number) {
    return 'Q$number';
  }

  @override
  String get quizCorrect => 'Correct';

  @override
  String get quizWrong => 'Wrong';

  @override
  String get quizYourAnswer => 'your answer';

  @override
  String get quizgGenerateError => 'Something went wrong generating this quiz.';

  @override
  String get quizgMakeQuiz => 'Make a quiz';

  @override
  String get quizgSubtitle => 'Multiple choice, like the concours papers.';

  @override
  String get quizgOfflineNotice =>
      'This build has no AI key, so questions are built offline by simple text rules. They are fill-in-the-blank only and much weaker than AI-written questions.';

  @override
  String get quizgHowMany => 'How many questions?';

  @override
  String get quizgHowHard => 'How hard?';

  @override
  String get quizgWriting => 'Writing your questions…';

  @override
  String quizgGenerateButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Generate $count questions',
      one: 'Generate 1 question',
    );
    return '$_temp0';
  }

  @override
  String get quizgTakesTime =>
      'This can take up to a minute. Keep the app open.';

  @override
  String get quizgOptions => 'Options';

  @override
  String quizgQuestionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
    );
    return '$_temp0';
  }

  @override
  String quizgAttemptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attempts',
      one: '1 attempt',
    );
    return '$_temp0';
  }

  @override
  String get quizgNotTried => 'not tried yet';

  @override
  String get quizgOffline => 'offline';

  @override
  String get quizgDeleteQuiz => 'Delete quiz';

  @override
  String get quizgDeleteSubtitle => 'Removes its questions and your scores';

  @override
  String srcAddedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count files',
      one: 'Added 1 file',
    );
    return '$_temp0';
  }

  @override
  String get srcReadingLink => 'Reading link… it will appear below.';

  @override
  String get srcAddLinkTitle => 'Add a link';

  @override
  String get srcLinkHint => 'example.com/article';

  @override
  String get srcPaste => 'Paste';

  @override
  String get srcLinkHelp =>
      'AFRIQ reads the page text. Pages that need to log in, and most PDFs and videos, will not work — upload those as a file instead.';

  @override
  String get srcPasteNotesTitle => 'Paste your notes';

  @override
  String get srcTitleLabel => 'Title';

  @override
  String get srcNotesHint => 'Paste or type your notes here…';

  @override
  String get srcAddSourceTitle => 'Add a source';

  @override
  String get srcAddSourceSubtitle =>
      'AFRIQ reads it once and keeps it on this device.';

  @override
  String get srcUploadFilesTitle => 'Upload files';

  @override
  String get srcUploadFilesSubtitle => 'PDF, Word, text or markdown';

  @override
  String get srcPasteLinkTitle => 'Paste a link';

  @override
  String get srcPasteLinkSubtitle => 'A web page or article';

  @override
  String get srcTypeTextTitle => 'Type or paste text';

  @override
  String get srcTypeTextSubtitle => 'Your own notes';

  @override
  String srcSupportedFiles(String extensions) {
    return 'Supported files: $extensions';
  }

  @override
  String get srcTryAgain => 'Try again';

  @override
  String get srcOptions => 'Options';

  @override
  String get srcRemoveSource => 'Remove source';

  @override
  String get srcRemoveSourceSubtitle => 'Deletes the copy stored in AFRIQ';

  @override
  String get srcWaiting => 'Waiting…';

  @override
  String get srcReadingText => 'Reading the text…';

  @override
  String get srcCouldNotRead => 'Could not be read';

  @override
  String srcWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
    );
    return '$_temp0';
  }

  @override
  String srcKiloWords(String value) {
    return '${value}k words';
  }

  @override
  String get srcNoText => 'No text was extracted.';

  @override
  String get srcExtractHelp =>
      'This is what AFRIQ read from your source. Flashcards, quizzes and audio are generated from this text.';
}
