import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @navLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// No description provided for @navProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get navProgress;

  /// No description provided for @navPastPapers.
  ///
  /// In en, this message translates to:
  /// **'Past papers'**
  String get navPastPapers;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to keep studying.'**
  String get signInSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'you@example.com'**
  String get emailHint;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @newToAfriq.
  ///
  /// In en, this message translates to:
  /// **'New to AFRIQ?'**
  String get newToAfriq;

  /// No description provided for @createAnAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get createAnAccount;

  /// No description provided for @enterEmailAndPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and password.'**
  String get enterEmailAndPassword;

  /// No description provided for @serverUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The server is unavailable right now.'**
  String get serverUnavailable;

  /// No description provided for @emailConfirmedBanner.
  ///
  /// In en, this message translates to:
  /// **'Your email is confirmed. Sign in to start studying.'**
  String get emailConfirmedBanner;

  /// No description provided for @enterEmailFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter your email first, then tap this again.'**
  String get enterEmailFirst;

  /// No description provided for @resetLinkSentTo.
  ///
  /// In en, this message translates to:
  /// **'Password reset link sent to {email}.'**
  String resetLinkSentTo(String email);

  /// No description provided for @signUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get signUpTitle;

  /// No description provided for @signUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Everything you study stays on your phone.'**
  String get signUpSubtitle;

  /// No description provided for @iAmA.
  ///
  /// In en, this message translates to:
  /// **'I am a'**
  String get iAmA;

  /// No description provided for @roleStudent.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get roleStudent;

  /// No description provided for @roleStudentTagline.
  ///
  /// In en, this message translates to:
  /// **'Study and revise'**
  String get roleStudentTagline;

  /// No description provided for @roleParent.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get roleParent;

  /// No description provided for @roleParentTagline.
  ///
  /// In en, this message translates to:
  /// **'Follow a child\'s progress'**
  String get roleParentTagline;

  /// No description provided for @yourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get yourName;

  /// No description provided for @yourNameHint.
  ///
  /// In en, this message translates to:
  /// **'First name is fine'**
  String get yourNameHint;

  /// No description provided for @passwordHint6.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get passwordHint6;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @confirmPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Type it again'**
  String get confirmPasswordHint;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @askName.
  ///
  /// In en, this message translates to:
  /// **'What should we call you?'**
  String get askName;

  /// No description provided for @enterValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get enterValidEmail;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use a password of at least 6 characters.'**
  String get passwordTooShort;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'Those passwords do not match.'**
  String get passwordsDontMatch;

  /// No description provided for @accountCreatedNotice.
  ///
  /// In en, this message translates to:
  /// **'Account created. Check your email and tap the link to confirm — it opens the app back here so you can sign in.'**
  String get accountCreatedNotice;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @yourNameDialogHint.
  ///
  /// In en, this message translates to:
  /// **'First name is fine'**
  String get yourNameDialogHint;

  /// No description provided for @managePastPapers.
  ///
  /// In en, this message translates to:
  /// **'Manage past papers'**
  String get managePastPapers;

  /// No description provided for @managePastPapersSub.
  ///
  /// In en, this message translates to:
  /// **'Publish and edit the question bank'**
  String get managePastPapersSub;

  /// No description provided for @manageUsers.
  ///
  /// In en, this message translates to:
  /// **'Manage users'**
  String get manageUsers;

  /// No description provided for @manageUsersSub.
  ///
  /// In en, this message translates to:
  /// **'Change roles and rename accounts'**
  String get manageUsersSub;

  /// No description provided for @manageExams.
  ///
  /// In en, this message translates to:
  /// **'Manage exams'**
  String get manageExams;

  /// No description provided for @manageExamsSub.
  ///
  /// In en, this message translates to:
  /// **'Add or hide examination types'**
  String get manageExamsSub;

  /// No description provided for @family.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get family;

  /// No description provided for @familySub.
  ///
  /// In en, this message translates to:
  /// **'Follow a child, or approve a request'**
  String get familySub;

  /// No description provided for @studyReminders.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get studyReminders;

  /// No description provided for @studyRemindersSub.
  ///
  /// In en, this message translates to:
  /// **'Streaks, exam countdown, and study reminders'**
  String get studyRemindersSub;

  /// No description provided for @accountType.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get accountType;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get contactSupport;

  /// No description provided for @helpAndSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & support'**
  String get helpAndSupport;

  /// No description provided for @helpAndSupportSub.
  ///
  /// In en, this message translates to:
  /// **'Support bot, chat and subject tutors'**
  String get helpAndSupportSub;

  /// No description provided for @contactSupportSub.
  ///
  /// In en, this message translates to:
  /// **'Chat with us on WhatsApp'**
  String get contactSupportSub;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutQuestion;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your notebooks and study material stay on this device. You can sign back in any time.'**
  String get signOutBody;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountQuestion;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account and your synced data. It cannot be undone. Study material saved only on this device stays until you uninstall the app.'**
  String get deleteAccountBody;

  /// No description provided for @deletingAccount.
  ///
  /// In en, this message translates to:
  /// **'Deleting your account…'**
  String get deletingAccount;

  /// No description provided for @couldNotOpenWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Could not open WhatsApp. Reach us at +{number}.'**
  String couldNotOpenWhatsApp(String number);

  /// No description provided for @notSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get notSignedIn;

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get chooseLanguage;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageFrench.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your library'**
  String get libraryTitle;

  /// No description provided for @notebookCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 notebook} other{{count} notebooks}}'**
  String notebookCount(int count);

  /// No description provided for @matchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 match} other{{count} matches}}'**
  String matchCount(int count);

  /// No description provided for @noNotebooksMatch.
  ///
  /// In en, this message translates to:
  /// **'No notebooks match'**
  String get noNotebooksMatch;

  /// No description provided for @nothingFoundFor.
  ///
  /// In en, this message translates to:
  /// **'Nothing found for \"{query}\". Try the subject or the exam name.'**
  String nothingFoundFor(String query);

  /// No description provided for @searchNotebooks.
  ///
  /// In en, this message translates to:
  /// **'Search notebooks'**
  String get searchNotebooks;

  /// No description provided for @closeSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get closeSearch;

  /// No description provided for @searchAction.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchAction;

  /// No description provided for @newNotebook.
  ///
  /// In en, this message translates to:
  /// **'New notebook'**
  String get newNotebook;

  /// No description provided for @startFirstNotebook.
  ///
  /// In en, this message translates to:
  /// **'Start your first notebook'**
  String get startFirstNotebook;

  /// No description provided for @firstNotebookMessage.
  ///
  /// In en, this message translates to:
  /// **'A notebook holds your notes, past papers and links for one subject. AFRIQ turns them into flashcards, quizzes and audio.'**
  String get firstNotebookMessage;

  /// No description provided for @couldNotOpenLibrary.
  ///
  /// In en, this message translates to:
  /// **'Could not open your library'**
  String get couldNotOpenLibrary;

  /// No description provided for @audioSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Make an audio overview'**
  String get audioSheetTitle;

  /// No description provided for @audioSheetDescription.
  ///
  /// In en, this message translates to:
  /// **'AFRIQ writes a spoken explainer and reads it to you. It works offline and costs no data to replay.'**
  String get audioSheetDescription;

  /// No description provided for @audioOfflineNotice.
  ///
  /// In en, this message translates to:
  /// **'This build has no AI key, so the script is assembled offline straight from your sources. It is readable but much flatter than an AI-written explainer.'**
  String get audioOfflineNotice;

  /// No description provided for @audioHowLong.
  ///
  /// In en, this message translates to:
  /// **'Roughly how long?'**
  String get audioHowLong;

  /// No description provided for @audioMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String audioMinutesShort(int minutes);

  /// No description provided for @audioWritingScript.
  ///
  /// In en, this message translates to:
  /// **'Writing your script…'**
  String get audioWritingScript;

  /// No description provided for @audioGenerateOverview.
  ///
  /// In en, this message translates to:
  /// **'Generate overview'**
  String get audioGenerateOverview;

  /// No description provided for @audioGenerateHint.
  ///
  /// In en, this message translates to:
  /// **'This can take up to a minute. Keep the app open.'**
  String get audioGenerateHint;

  /// No description provided for @audioGenerateError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong generating this overview.'**
  String get audioGenerateError;

  /// No description provided for @audioOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get audioOptions;

  /// No description provided for @audioParts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 part} other{{count} parts}}'**
  String audioParts(int count);

  /// No description provided for @audioOffline.
  ///
  /// In en, this message translates to:
  /// **'offline'**
  String get audioOffline;

  /// No description provided for @audioDeleteOverview.
  ///
  /// In en, this message translates to:
  /// **'Delete overview'**
  String get audioDeleteOverview;

  /// No description provided for @audioChangeVoice.
  ///
  /// In en, this message translates to:
  /// **'Change voice'**
  String get audioChangeVoice;

  /// No description provided for @audioNarrationVoice.
  ///
  /// In en, this message translates to:
  /// **'Narration voice'**
  String get audioNarrationVoice;

  /// No description provided for @audioVoicesInfo.
  ///
  /// In en, this message translates to:
  /// **'All American English. Voices differ by device.'**
  String get audioVoicesInfo;

  /// No description provided for @audioSegmentPosition.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String audioSegmentPosition(int current, int total);

  /// No description provided for @audioStartOver.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get audioStartOver;

  /// No description provided for @audioPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get audioPrevious;

  /// No description provided for @audioNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get audioNext;

  /// No description provided for @audioSpeed.
  ///
  /// In en, this message translates to:
  /// **'{speed}x speed'**
  String audioSpeed(String speed);

  /// No description provided for @audioEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'This overview is empty'**
  String get audioEmptyTitle;

  /// No description provided for @audioEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Generate it again from the notebook.'**
  String get audioEmptyMessage;

  /// No description provided for @deckCountProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String deckCountProgress(int current, int total);

  /// No description provided for @deckForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot'**
  String get deckForgot;

  /// No description provided for @deckGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get deckGotIt;

  /// No description provided for @deckQuestion.
  ///
  /// In en, this message translates to:
  /// **'QUESTION'**
  String get deckQuestion;

  /// No description provided for @deckAnswer.
  ///
  /// In en, this message translates to:
  /// **'ANSWER'**
  String get deckAnswer;

  /// No description provided for @deckFromSource.
  ///
  /// In en, this message translates to:
  /// **'From {source}'**
  String deckFromSource(String source);

  /// No description provided for @deckTricky.
  ///
  /// In en, this message translates to:
  /// **'TRICKY'**
  String get deckTricky;

  /// No description provided for @deckTapToReveal.
  ///
  /// In en, this message translates to:
  /// **'Tap the card to see the answer'**
  String get deckTapToReveal;

  /// No description provided for @deckHowWell.
  ///
  /// In en, this message translates to:
  /// **'How well did you know it?'**
  String get deckHowWell;

  /// No description provided for @deckNothingDue.
  ///
  /// In en, this message translates to:
  /// **'Nothing due right now'**
  String get deckNothingDue;

  /// No description provided for @deckNothingDueMessage.
  ///
  /// In en, this message translates to:
  /// **'Spaced repetition works by spreading reviews out. Come back when these cards are due and you will remember more for less work.'**
  String get deckNothingDueMessage;

  /// No description provided for @deckSessionComplete.
  ///
  /// In en, this message translates to:
  /// **'Session complete'**
  String get deckSessionComplete;

  /// No description provided for @deckSessionSummary.
  ///
  /// In en, this message translates to:
  /// **'You reviewed {count, plural, =1{1 card} other{{count} cards}} and knew {percent}% of them.'**
  String deckSessionSummary(int count, int percent);

  /// No description provided for @deckDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get deckDone;

  /// No description provided for @deckStudyAgain.
  ///
  /// In en, this message translates to:
  /// **'Study again'**
  String get deckStudyAgain;

  /// No description provided for @deckOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get deckOptions;

  /// No description provided for @deckCards.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 card} other{{count} cards}}'**
  String deckCards(int count);

  /// No description provided for @deckDueCount.
  ///
  /// In en, this message translates to:
  /// **'{count} due'**
  String deckDueCount(int count);

  /// No description provided for @deckNewCount.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String deckNewCount(int count);

  /// No description provided for @deckAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'all caught up'**
  String get deckAllCaughtUp;

  /// No description provided for @deckOffline.
  ///
  /// In en, this message translates to:
  /// **'offline'**
  String get deckOffline;

  /// No description provided for @deckDeleteDeck.
  ///
  /// In en, this message translates to:
  /// **'Delete deck'**
  String get deckDeleteDeck;

  /// No description provided for @deckDeleteDeckSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Removes its cards and your progress'**
  String get deckDeleteDeckSubtitle;

  /// No description provided for @deckgGenericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong generating this deck.'**
  String get deckgGenericError;

  /// No description provided for @deckgTitle.
  ///
  /// In en, this message translates to:
  /// **'Make flashcards'**
  String get deckgTitle;

  /// No description provided for @deckgSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Generated from every readable source in this notebook.'**
  String get deckgSubtitle;

  /// No description provided for @deckgOfflineNotice.
  ///
  /// In en, this message translates to:
  /// **'This build has no AI key, so cards are made offline by simple text rules. They work, but they are much weaker than AI-written cards.'**
  String get deckgOfflineNotice;

  /// No description provided for @deckgHowMany.
  ///
  /// In en, this message translates to:
  /// **'How many cards?'**
  String get deckgHowMany;

  /// No description provided for @deckgWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing your cards…'**
  String get deckgWriting;

  /// No description provided for @deckgGenerate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Generate 1 card} other{Generate {count} cards}}'**
  String deckgGenerate(int count);

  /// No description provided for @deckgTakesTime.
  ///
  /// In en, this message translates to:
  /// **'This can take up to a minute. Keep the app open.'**
  String get deckgTakesTime;

  /// No description provided for @nbNotebook.
  ///
  /// In en, this message translates to:
  /// **'Notebook'**
  String get nbNotebook;

  /// No description provided for @nbRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get nbRename;

  /// No description provided for @nbDeleteNotebook.
  ///
  /// In en, this message translates to:
  /// **'Delete notebook'**
  String get nbDeleteNotebook;

  /// No description provided for @nbAddSource.
  ///
  /// In en, this message translates to:
  /// **'Add source'**
  String get nbAddSource;

  /// No description provided for @nbNoSourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'No sources yet'**
  String get nbNoSourcesTitle;

  /// No description provided for @nbNoSourcesMessage.
  ///
  /// In en, this message translates to:
  /// **'Add your notes, a past paper or a link. Everything you add stays on this phone.'**
  String get nbNoSourcesMessage;

  /// No description provided for @nbSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get nbSources;

  /// No description provided for @nbRenameNotebook.
  ///
  /// In en, this message translates to:
  /// **'Rename notebook'**
  String get nbRenameNotebook;

  /// No description provided for @nbDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this notebook?'**
  String get nbDeleteConfirmTitle;

  /// No description provided for @nbDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This removes \"{title}\" and its {count, plural, =1{1 source} other{{count} sources}} from this device. This cannot be undone.'**
  String nbDeleteConfirmMessage(String title, int count);

  /// No description provided for @nbFlashcards.
  ///
  /// In en, this message translates to:
  /// **'Flashcards'**
  String get nbFlashcards;

  /// No description provided for @nbAskTutor.
  ///
  /// In en, this message translates to:
  /// **'Ask AFRIQ'**
  String get nbAskTutor;

  /// No description provided for @nbAskTutorSub.
  ///
  /// In en, this message translates to:
  /// **'Your AI tutor, answering from this notebook'**
  String get nbAskTutorSub;

  /// No description provided for @nbQuiz.
  ///
  /// In en, this message translates to:
  /// **'Quiz'**
  String get nbQuiz;

  /// No description provided for @nbAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get nbAudio;

  /// No description provided for @nbUnlockHint.
  ///
  /// In en, this message translates to:
  /// **'Add a source to unlock these.'**
  String get nbUnlockHint;

  /// No description provided for @nbWaitingHint.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a source to finish reading.'**
  String get nbWaitingHint;

  /// No description provided for @nbFlashcardDecks.
  ///
  /// In en, this message translates to:
  /// **'Flashcard decks'**
  String get nbFlashcardDecks;

  /// No description provided for @nbAudioOverviews.
  ///
  /// In en, this message translates to:
  /// **'Audio overviews'**
  String get nbAudioOverviews;

  /// No description provided for @nbQuizzes.
  ///
  /// In en, this message translates to:
  /// **'Quizzes'**
  String get nbQuizzes;

  /// No description provided for @nbcOneNotebookPerSubject.
  ///
  /// In en, this message translates to:
  /// **'One notebook per subject works best.'**
  String get nbcOneNotebookPerSubject;

  /// No description provided for @nbcTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get nbcTitleLabel;

  /// No description provided for @nbcTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Pure Maths with Mechanics'**
  String get nbcTitleHint;

  /// No description provided for @nbcSubjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Subject (optional)'**
  String get nbcSubjectLabel;

  /// No description provided for @nbcSubjectHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Mathematics'**
  String get nbcSubjectHint;

  /// No description provided for @nbcExam.
  ///
  /// In en, this message translates to:
  /// **'Exam'**
  String get nbcExam;

  /// No description provided for @nbcCreateNotebook.
  ///
  /// In en, this message translates to:
  /// **'Create notebook'**
  String get nbcCreateNotebook;

  /// No description provided for @nbcNoSourcesYet.
  ///
  /// In en, this message translates to:
  /// **'No sources yet'**
  String get nbcNoSourcesYet;

  /// No description provided for @nbcSourceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 source} other{{count} sources}}'**
  String nbcSourceCount(int count);

  /// No description provided for @nbcPendingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String nbcPendingCount(int count);

  /// No description provided for @ppOfflineBanner.
  ///
  /// In en, this message translates to:
  /// **'Showing saved papers. Pull down to refresh when you are back online.'**
  String get ppOfflineBanner;

  /// No description provided for @ppTitle.
  ///
  /// In en, this message translates to:
  /// **'Past questions'**
  String get ppTitle;

  /// No description provided for @ppSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Real exam questions with worked answers'**
  String get ppSubtitle;

  /// No description provided for @ppAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get ppAll;

  /// No description provided for @ppQuestionsWithAnswers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 question · with answers} other{{count} questions · with answers}}'**
  String ppQuestionsWithAnswers(int count);

  /// No description provided for @ppFullPaper.
  ///
  /// In en, this message translates to:
  /// **'Full paper'**
  String get ppFullPaper;

  /// No description provided for @ppNoConnection.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get ppNoConnection;

  /// No description provided for @ppNoPapersYet.
  ///
  /// In en, this message translates to:
  /// **'No papers for this exam yet'**
  String get ppNoPapersYet;

  /// No description provided for @ppNoConnectionMessage.
  ///
  /// In en, this message translates to:
  /// **'Past papers need to be downloaded once. Connect to the internet and pull down to try again — after that they work offline.'**
  String get ppNoConnectionMessage;

  /// No description provided for @ppqQuestionsLoadError.
  ///
  /// In en, this message translates to:
  /// **'These questions could not be loaded. Connect to the internet and open this paper once — after that it works offline.'**
  String get ppqQuestionsLoadError;

  /// No description provided for @ppqViewOriginalPaper.
  ///
  /// In en, this message translates to:
  /// **'View the original paper'**
  String get ppqViewOriginalPaper;

  /// No description provided for @ppqQuestionNumber.
  ///
  /// In en, this message translates to:
  /// **'Q{number}'**
  String ppqQuestionNumber(int number);

  /// No description provided for @ppqQuestionIndex.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String ppqQuestionIndex(int current, int total);

  /// No description provided for @ppqEndOfPaper.
  ///
  /// In en, this message translates to:
  /// **'End of paper'**
  String get ppqEndOfPaper;

  /// No description provided for @ppqNextQuestion.
  ///
  /// In en, this message translates to:
  /// **'Next question'**
  String get ppqNextQuestion;

  /// No description provided for @ppqCheckAnswer.
  ///
  /// In en, this message translates to:
  /// **'Check answer'**
  String get ppqCheckAnswer;

  /// No description provided for @ppqWhyThisAnswer.
  ///
  /// In en, this message translates to:
  /// **'WHY THIS ANSWER'**
  String get ppqWhyThisAnswer;

  /// No description provided for @ppqPractiseQuestions.
  ///
  /// In en, this message translates to:
  /// **'Practise the questions'**
  String get ppqPractiseQuestions;

  /// No description provided for @ppqTimedMock.
  ///
  /// In en, this message translates to:
  /// **'Timed mock'**
  String get ppqTimedMock;

  /// No description provided for @ppqLoadingPaper.
  ///
  /// In en, this message translates to:
  /// **'Loading the paper…'**
  String get ppqLoadingPaper;

  /// No description provided for @ppqCouldNotOpenPaper.
  ///
  /// In en, this message translates to:
  /// **'Could not open the paper'**
  String get ppqCouldNotOpenPaper;

  /// No description provided for @ppqPaperNeedsDownload.
  ///
  /// In en, this message translates to:
  /// **'This paper needs to be downloaded once while you are online. After that it opens offline.'**
  String get ppqPaperNeedsDownload;

  /// No description provided for @ppqTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get ppqTryAgain;

  /// No description provided for @quizFinishAndSeeResults.
  ///
  /// In en, this message translates to:
  /// **'Finish and see results'**
  String get quizFinishAndSeeResults;

  /// No description provided for @quizNextQuestion.
  ///
  /// In en, this message translates to:
  /// **'Next question'**
  String get quizNextQuestion;

  /// No description provided for @quizNoUsableQuestions.
  ///
  /// In en, this message translates to:
  /// **'No usable questions'**
  String get quizNoUsableQuestions;

  /// No description provided for @quizNoQuestionsMessage.
  ///
  /// In en, this message translates to:
  /// **'The questions in this quiz could not be read. Generate it again.'**
  String get quizNoQuestionsMessage;

  /// No description provided for @quizScoreSummary.
  ///
  /// In en, this message translates to:
  /// **'{correct} of {total} correct'**
  String quizScoreSummary(int correct, int total);

  /// No description provided for @quizResultIntro.
  ///
  /// In en, this message translates to:
  /// **'Here is the whole paper with the answers. Read the ones you got wrong — that is where the marks are.'**
  String get quizResultIntro;

  /// No description provided for @quizEveryQuestion.
  ///
  /// In en, this message translates to:
  /// **'Every question'**
  String get quizEveryQuestion;

  /// No description provided for @quizTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try this quiz again'**
  String get quizTryAgain;

  /// No description provided for @quizDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get quizDone;

  /// No description provided for @quizQuestionBadge.
  ///
  /// In en, this message translates to:
  /// **'Q{number}'**
  String quizQuestionBadge(int number);

  /// No description provided for @quizCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get quizCorrect;

  /// No description provided for @quizWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong'**
  String get quizWrong;

  /// No description provided for @quizYourAnswer.
  ///
  /// In en, this message translates to:
  /// **'your answer'**
  String get quizYourAnswer;

  /// No description provided for @quizgGenerateError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong generating this quiz.'**
  String get quizgGenerateError;

  /// No description provided for @quizgMakeQuiz.
  ///
  /// In en, this message translates to:
  /// **'Make a quiz'**
  String get quizgMakeQuiz;

  /// No description provided for @quizgSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Multiple choice, like the concours papers.'**
  String get quizgSubtitle;

  /// No description provided for @quizgOfflineNotice.
  ///
  /// In en, this message translates to:
  /// **'This build has no AI key, so questions are built offline by simple text rules. They are fill-in-the-blank only and much weaker than AI-written questions.'**
  String get quizgOfflineNotice;

  /// No description provided for @quizgHowMany.
  ///
  /// In en, this message translates to:
  /// **'How many questions?'**
  String get quizgHowMany;

  /// No description provided for @quizgHowHard.
  ///
  /// In en, this message translates to:
  /// **'How hard?'**
  String get quizgHowHard;

  /// No description provided for @quizgWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing your questions…'**
  String get quizgWriting;

  /// No description provided for @quizgGenerateButton.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Generate 1 question} other{Generate {count} questions}}'**
  String quizgGenerateButton(int count);

  /// No description provided for @quizgTakesTime.
  ///
  /// In en, this message translates to:
  /// **'This can take up to a minute. Keep the app open.'**
  String get quizgTakesTime;

  /// No description provided for @quizgOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get quizgOptions;

  /// No description provided for @quizgQuestionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 question} other{{count} questions}}'**
  String quizgQuestionCount(int count);

  /// No description provided for @quizgAttemptCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 attempt} other{{count} attempts}}'**
  String quizgAttemptCount(int count);

  /// No description provided for @quizgNotTried.
  ///
  /// In en, this message translates to:
  /// **'not tried yet'**
  String get quizgNotTried;

  /// No description provided for @quizgOffline.
  ///
  /// In en, this message translates to:
  /// **'offline'**
  String get quizgOffline;

  /// No description provided for @quizgDeleteQuiz.
  ///
  /// In en, this message translates to:
  /// **'Delete quiz'**
  String get quizgDeleteQuiz;

  /// No description provided for @quizgDeleteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Removes its questions and your scores'**
  String get quizgDeleteSubtitle;

  /// No description provided for @srcAddedFiles.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 file} other{Added {count} files}}'**
  String srcAddedFiles(int count);

  /// No description provided for @srcReadingLink.
  ///
  /// In en, this message translates to:
  /// **'Reading link… it will appear below.'**
  String get srcReadingLink;

  /// No description provided for @srcAddLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a link'**
  String get srcAddLinkTitle;

  /// No description provided for @srcLinkHint.
  ///
  /// In en, this message translates to:
  /// **'example.com/article'**
  String get srcLinkHint;

  /// No description provided for @srcPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get srcPaste;

  /// No description provided for @srcLinkHelp.
  ///
  /// In en, this message translates to:
  /// **'AFRIQ reads the page text. Pages that need to log in, and most PDFs and videos, will not work — upload those as a file instead.'**
  String get srcLinkHelp;

  /// No description provided for @srcPasteNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Paste your notes'**
  String get srcPasteNotesTitle;

  /// No description provided for @srcTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get srcTitleLabel;

  /// No description provided for @srcNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Paste or type your notes here…'**
  String get srcNotesHint;

  /// No description provided for @srcAddSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a source'**
  String get srcAddSourceTitle;

  /// No description provided for @srcAddSourceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'AFRIQ reads it once and keeps it on this device.'**
  String get srcAddSourceSubtitle;

  /// No description provided for @srcUploadFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload files'**
  String get srcUploadFilesTitle;

  /// No description provided for @srcUploadFilesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'PDF, Word, text or markdown'**
  String get srcUploadFilesSubtitle;

  /// No description provided for @srcPasteLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Paste a link'**
  String get srcPasteLinkTitle;

  /// No description provided for @srcPasteLinkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A web page or article'**
  String get srcPasteLinkSubtitle;

  /// No description provided for @srcTypeTextTitle.
  ///
  /// In en, this message translates to:
  /// **'Type or paste text'**
  String get srcTypeTextTitle;

  /// No description provided for @srcTypeTextSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your own notes'**
  String get srcTypeTextSubtitle;

  /// No description provided for @srcSupportedFiles.
  ///
  /// In en, this message translates to:
  /// **'Supported files: {extensions}'**
  String srcSupportedFiles(String extensions);

  /// No description provided for @srcTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get srcTryAgain;

  /// No description provided for @srcOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get srcOptions;

  /// No description provided for @srcRemoveSource.
  ///
  /// In en, this message translates to:
  /// **'Remove source'**
  String get srcRemoveSource;

  /// No description provided for @srcRemoveSourceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Deletes the copy stored in AFRIQ'**
  String get srcRemoveSourceSubtitle;

  /// No description provided for @srcWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting…'**
  String get srcWaiting;

  /// No description provided for @srcReadingText.
  ///
  /// In en, this message translates to:
  /// **'Reading the text…'**
  String get srcReadingText;

  /// No description provided for @srcCouldNotRead.
  ///
  /// In en, this message translates to:
  /// **'Could not be read'**
  String get srcCouldNotRead;

  /// No description provided for @srcWords.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 word} other{{count} words}}'**
  String srcWords(int count);

  /// No description provided for @srcKiloWords.
  ///
  /// In en, this message translates to:
  /// **'{value}k words'**
  String srcKiloWords(String value);

  /// No description provided for @srcNoText.
  ///
  /// In en, this message translates to:
  /// **'No text was extracted.'**
  String get srcNoText;

  /// No description provided for @srcExtractHelp.
  ///
  /// In en, this message translates to:
  /// **'This is what AFRIQ read from your source. Flashcards, quizzes and audio are generated from this text.'**
  String get srcExtractHelp;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
