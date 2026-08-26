// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get cancel => 'Annuler';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

  @override
  String get add => 'Ajouter';

  @override
  String get navLibrary => 'Bibliothèque';

  @override
  String get navProgress => 'Progrès';

  @override
  String get navPastPapers => 'Épreuves';

  @override
  String get navProfile => 'Profil';

  @override
  String get signInTitle => 'Bon retour';

  @override
  String get signInSubtitle => 'Connectez-vous pour continuer à étudier.';

  @override
  String get emailLabel => 'E-mail';

  @override
  String get emailHint => 'vous@exemple.com';

  @override
  String get passwordLabel => 'Mot de passe';

  @override
  String get forgotPassword => 'Mot de passe oublié ?';

  @override
  String get signIn => 'Se connecter';

  @override
  String get newToAfriq => 'Nouveau sur AFRIQ ?';

  @override
  String get createAnAccount => 'Créer un compte';

  @override
  String get enterEmailAndPassword =>
      'Entrez votre e-mail et votre mot de passe.';

  @override
  String get serverUnavailable => 'Le serveur est indisponible pour le moment.';

  @override
  String get emailConfirmedBanner =>
      'Votre e-mail est confirmé. Connectez-vous pour commencer à étudier.';

  @override
  String get enterEmailFirst =>
      'Entrez d\'abord votre e-mail, puis appuyez à nouveau ici.';

  @override
  String resetLinkSentTo(String email) {
    return 'Lien de réinitialisation envoyé à $email.';
  }

  @override
  String get signUpTitle => 'Créez votre compte';

  @override
  String get signUpSubtitle =>
      'Tout ce que vous étudiez reste sur votre téléphone.';

  @override
  String get iAmA => 'Je suis';

  @override
  String get roleStudent => 'Élève';

  @override
  String get roleStudentTagline => 'Étudier et réviser';

  @override
  String get roleParent => 'Parent';

  @override
  String get roleParentTagline => 'Suivre les progrès d\'un enfant';

  @override
  String get yourName => 'Votre nom';

  @override
  String get yourNameHint => 'Le prénom suffit';

  @override
  String get passwordHint6 => 'Au moins 6 caractères';

  @override
  String get confirmPassword => 'Confirmez le mot de passe';

  @override
  String get confirmPasswordHint => 'Saisissez-le à nouveau';

  @override
  String get createAccount => 'Créer le compte';

  @override
  String get alreadyHaveAccount => 'Vous avez déjà un compte ?';

  @override
  String get askName => 'Comment devons-nous vous appeler ?';

  @override
  String get enterValidEmail => 'Entrez une adresse e-mail valide.';

  @override
  String get passwordTooShort =>
      'Utilisez un mot de passe d\'au moins 6 caractères.';

  @override
  String get passwordsDontMatch => 'Les mots de passe ne correspondent pas.';

  @override
  String get accountCreatedNotice =>
      'Compte créé. Consultez vos e-mails et appuyez sur le lien pour confirmer — il rouvre l\'application ici pour vous connecter.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get yourNameDialogHint => 'Le prénom suffit';

  @override
  String get managePastPapers => 'Gérer les épreuves';

  @override
  String get managePastPapersSub =>
      'Publier et modifier la banque de questions';

  @override
  String get manageUsers => 'Gérer les utilisateurs';

  @override
  String get manageUsersSub => 'Modifier les rôles et renommer les comptes';

  @override
  String get manageExams => 'Gérer les examens';

  @override
  String get manageExamsSub => 'Ajouter ou masquer des types d\'examen';

  @override
  String get family => 'Famille';

  @override
  String get familySub => 'Suivre un enfant ou approuver une demande';

  @override
  String get studyReminders => 'Notifications';

  @override
  String get studyRemindersSub =>
      'Séries, compte à rebours d\'examen et rappels d\'étude';

  @override
  String get accountType => 'Type de compte';

  @override
  String get language => 'Langue';

  @override
  String get contactSupport => 'Contacter le support';

  @override
  String get helpAndSupport => 'Aide et support';

  @override
  String get helpAndSupportSub => 'Assistant, chat et tuteurs par matière';

  @override
  String get contactSupportSub => 'Discutez avec nous sur WhatsApp';

  @override
  String get privacyPolicy => 'Politique de confidentialité';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get signOutQuestion => 'Se déconnecter ?';

  @override
  String get signOutBody =>
      'Vos carnets et votre matériel d\'étude restent sur cet appareil. Vous pouvez vous reconnecter à tout moment.';

  @override
  String get deleteAccount => 'Supprimer le compte';

  @override
  String get deleteAccountQuestion => 'Supprimer votre compte ?';

  @override
  String get deleteAccountBody =>
      'Cela supprime définitivement votre compte et vos données synchronisées. C\'est irréversible. Le matériel d\'étude enregistré uniquement sur cet appareil reste jusqu\'à la désinstallation de l\'application.';

  @override
  String get deletingAccount => 'Suppression de votre compte…';

  @override
  String couldNotOpenWhatsApp(String number) {
    return 'Impossible d\'ouvrir WhatsApp. Contactez-nous au +$number.';
  }

  @override
  String get notSignedIn => 'Non connecté';

  @override
  String get chooseLanguage => 'Choisir la langue';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'Français';

  @override
  String get libraryTitle => 'Votre bibliothèque';

  @override
  String notebookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count carnets',
      one: '1 carnet',
    );
    return '$_temp0';
  }

  @override
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count résultats',
      one: '1 résultat',
    );
    return '$_temp0';
  }

  @override
  String get noNotebooksMatch => 'Aucun carnet ne correspond';

  @override
  String nothingFoundFor(String query) {
    return 'Aucun résultat pour « $query ». Essayez la matière ou le nom de l\'examen.';
  }

  @override
  String get searchNotebooks => 'Rechercher des carnets';

  @override
  String get closeSearch => 'Fermer la recherche';

  @override
  String get searchAction => 'Rechercher';

  @override
  String get newNotebook => 'Nouveau carnet';

  @override
  String get startFirstNotebook => 'Créez votre premier carnet';

  @override
  String get firstNotebookMessage =>
      'Un carnet regroupe vos notes, épreuves et liens pour une matière. AFRIQ les transforme en cartes, quiz et audio.';

  @override
  String get couldNotOpenLibrary => 'Impossible d\'ouvrir votre bibliothèque';

  @override
  String get audioSheetTitle => 'Créer un aperçu audio';

  @override
  String get audioSheetDescription =>
      'AFRIQ rédige un exposé parlé et vous le lit. Il fonctionne hors ligne et ne consomme aucune donnée à la réécoute.';

  @override
  String get audioOfflineNotice =>
      'Cette version n\'a pas de clé IA : le script est donc assemblé hors ligne directement à partir de vos sources. Il reste lisible, mais bien plus plat qu\'un exposé rédigé par l\'IA.';

  @override
  String get audioHowLong => 'Quelle durée environ ?';

  @override
  String audioMinutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String get audioWritingScript => 'Rédaction de votre script…';

  @override
  String get audioGenerateOverview => 'Générer l\'aperçu';

  @override
  String get audioGenerateHint =>
      'Cela peut prendre jusqu\'à une minute. Gardez l\'application ouverte.';

  @override
  String get audioGenerateError =>
      'Une erreur s\'est produite lors de la génération de cet aperçu.';

  @override
  String get audioOptions => 'Options';

  @override
  String audioParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parties',
      one: '1 partie',
    );
    return '$_temp0';
  }

  @override
  String get audioOffline => 'hors ligne';

  @override
  String get audioDeleteOverview => 'Supprimer l\'aperçu';

  @override
  String get audioChangeVoice => 'Changer de voix';

  @override
  String get audioNarrationVoice => 'Voix de narration';

  @override
  String get audioVoicesInfo =>
      'Toutes en anglais américain. Les voix varient selon l\'appareil.';

  @override
  String audioSegmentPosition(int current, int total) {
    return '$current sur $total';
  }

  @override
  String get audioStartOver => 'Recommencer';

  @override
  String get audioPrevious => 'Précédent';

  @override
  String get audioNext => 'Suivant';

  @override
  String audioSpeed(String speed) {
    return 'vitesse ${speed}x';
  }

  @override
  String get audioEmptyTitle => 'Cet aperçu est vide';

  @override
  String get audioEmptyMessage => 'Générez-le à nouveau depuis le carnet.';

  @override
  String deckCountProgress(int current, int total) {
    return '$current sur $total';
  }

  @override
  String get deckForgot => 'Oublié';

  @override
  String get deckGotIt => 'Su';

  @override
  String get deckQuestion => 'QUESTION';

  @override
  String get deckAnswer => 'RÉPONSE';

  @override
  String deckFromSource(String source) {
    return 'Extrait de $source';
  }

  @override
  String get deckTricky => 'DIFFICILE';

  @override
  String get deckTapToReveal => 'Appuyez sur la carte pour voir la réponse';

  @override
  String get deckHowWell => 'À quel point la connaissiez-vous ?';

  @override
  String get deckNothingDue => 'Rien à réviser pour le moment';

  @override
  String get deckNothingDueMessage =>
      'La répétition espacée fonctionne en étalant les révisions dans le temps. Revenez quand ces cartes seront à réviser et vous retiendrez davantage avec moins d\'efforts.';

  @override
  String get deckSessionComplete => 'Session terminée';

  @override
  String deckSessionSummary(int count, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartes',
      one: '1 carte',
    );
    return 'Vous avez révisé $_temp0 et vous en connaissiez $percent %.';
  }

  @override
  String get deckDone => 'Terminé';

  @override
  String get deckStudyAgain => 'Réviser à nouveau';

  @override
  String get deckOptions => 'Options';

  @override
  String deckCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartes',
      one: '1 carte',
    );
    return '$_temp0';
  }

  @override
  String deckDueCount(int count) {
    return '$count à réviser';
  }

  @override
  String deckNewCount(int count) {
    return '$count nouvelles';
  }

  @override
  String get deckAllCaughtUp => 'tout est à jour';

  @override
  String get deckOffline => 'hors ligne';

  @override
  String get deckDeleteDeck => 'Supprimer le paquet';

  @override
  String get deckDeleteDeckSubtitle =>
      'Supprime ses cartes et votre progression';

  @override
  String get deckgGenericError =>
      'Une erreur est survenue lors de la génération de ce paquet de cartes.';

  @override
  String get deckgTitle => 'Créer des cartes mémo';

  @override
  String get deckgSubtitle =>
      'Générées à partir de toutes les sources lisibles de ce carnet.';

  @override
  String get deckgOfflineNotice =>
      'Cette version n\'a pas de clé IA : les cartes sont donc créées hors ligne selon de simples règles de texte. Elles fonctionnent, mais sont bien plus faibles que des cartes rédigées par l\'IA.';

  @override
  String get deckgHowMany => 'Combien de cartes ?';

  @override
  String get deckgWriting => 'Rédaction de vos cartes…';

  @override
  String deckgGenerate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Générer $count cartes',
      one: 'Générer 1 carte',
    );
    return '$_temp0';
  }

  @override
  String get deckgTakesTime =>
      'Cela peut prendre jusqu\'à une minute. Gardez l\'application ouverte.';

  @override
  String get nbNotebook => 'Carnet';

  @override
  String get nbRename => 'Renommer';

  @override
  String get nbDeleteNotebook => 'Supprimer le carnet';

  @override
  String get nbAddSource => 'Ajouter une source';

  @override
  String get nbNoSourcesTitle => 'Aucune source pour le moment';

  @override
  String get nbNoSourcesMessage =>
      'Ajoutez vos notes, une ancienne épreuve ou un lien. Tout ce que vous ajoutez reste sur ce téléphone.';

  @override
  String get nbSources => 'Sources';

  @override
  String get nbRenameNotebook => 'Renommer le carnet';

  @override
  String get nbDeleteConfirmTitle => 'Supprimer ce carnet ?';

  @override
  String nbDeleteConfirmMessage(String title, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sources',
      one: '1 source',
    );
    return 'Cette action supprime « $title » et ses $_temp0 de cet appareil. Cette action est irréversible.';
  }

  @override
  String get nbFlashcards => 'Cartes mémo';

  @override
  String get nbAskTutor => 'Demander à AFRIQ';

  @override
  String get nbAskTutorSub =>
      'Votre tuteur IA, qui répond à partir de ce carnet';

  @override
  String get nbQuiz => 'Quiz';

  @override
  String get nbAudio => 'Audio';

  @override
  String get nbUnlockHint => 'Ajoutez une source pour débloquer ces options.';

  @override
  String get nbWaitingHint => 'En attente de la fin de lecture d\'une source.';

  @override
  String get nbFlashcardDecks => 'Paquets de cartes mémo';

  @override
  String get nbAudioOverviews => 'Aperçus audio';

  @override
  String get nbQuizzes => 'Quiz';

  @override
  String get nbcOneNotebookPerSubject =>
      'Un carnet par matière, c\'est l\'idéal.';

  @override
  String get nbcTitleLabel => 'Titre';

  @override
  String get nbcTitleHint => 'ex. Maths pures avec mécanique';

  @override
  String get nbcSubjectLabel => 'Matière (facultatif)';

  @override
  String get nbcSubjectHint => 'ex. Mathématiques';

  @override
  String get nbcExam => 'Examen';

  @override
  String get nbcCreateNotebook => 'Créer le carnet';

  @override
  String get nbcNoSourcesYet => 'Aucune source pour l\'instant';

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
    return '$count en attente';
  }

  @override
  String get ppOfflineBanner =>
      'Affichage des sujets enregistrés. Tirez vers le bas pour actualiser une fois de retour en ligne.';

  @override
  String get ppTitle => 'Anciens sujets';

  @override
  String get ppSubtitle => 'De vraies épreuves d\'examen avec corrigés';

  @override
  String get ppAll => 'Tous';

  @override
  String ppQuestionsWithAnswers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions · avec corrigés',
      one: '1 question · avec corrigé',
    );
    return '$_temp0';
  }

  @override
  String get ppFullPaper => 'Épreuve complète';

  @override
  String get ppNoConnection => 'Aucune connexion';

  @override
  String get ppNoPapersYet => 'Aucun sujet pour cet examen pour l\'instant';

  @override
  String get ppNoConnectionMessage =>
      'Les anciens sujets doivent être téléchargés une première fois. Connectez-vous à Internet et tirez vers le bas pour réessayer — ensuite, ils fonctionnent hors ligne.';

  @override
  String get ppqQuestionsLoadError =>
      'Impossible de charger ces questions. Connectez-vous à Internet et ouvrez cette épreuve une fois — après cela, elle fonctionne hors ligne.';

  @override
  String get ppqViewOriginalPaper => 'Voir l\'épreuve originale';

  @override
  String ppqQuestionNumber(int number) {
    return 'Q$number';
  }

  @override
  String ppqQuestionIndex(int current, int total) {
    return '$current sur $total';
  }

  @override
  String get ppqEndOfPaper => 'Fin de l\'épreuve';

  @override
  String get ppqNextQuestion => 'Question suivante';

  @override
  String get ppqCheckAnswer => 'Vérifier la réponse';

  @override
  String get ppqWhyThisAnswer => 'POURQUOI CETTE RÉPONSE';

  @override
  String get ppqPractiseQuestions => 'S\'entraîner aux questions';

  @override
  String get ppqTimedMock => 'Épreuve chronométrée';

  @override
  String get ppqLoadingPaper => 'Chargement de l\'épreuve…';

  @override
  String get ppqCouldNotOpenPaper => 'Impossible d\'ouvrir l\'épreuve';

  @override
  String get ppqPaperNeedsDownload =>
      'Cette épreuve doit être téléchargée une fois pendant que vous êtes en ligne. Après cela, elle s\'ouvre hors ligne.';

  @override
  String get ppqTryAgain => 'Réessayer';

  @override
  String get quizFinishAndSeeResults => 'Terminer et voir les résultats';

  @override
  String get quizNextQuestion => 'Question suivante';

  @override
  String get quizNoUsableQuestions => 'Aucune question exploitable';

  @override
  String get quizNoQuestionsMessage =>
      'Les questions de ce quiz n\'ont pas pu être lues. Générez-le à nouveau.';

  @override
  String quizScoreSummary(int correct, int total) {
    return '$correct sur $total correctes';
  }

  @override
  String get quizResultIntro =>
      'Voici toute l\'épreuve avec les réponses. Relisez celles que vous avez ratées — c\'est là que se trouvent les points.';

  @override
  String get quizEveryQuestion => 'Chaque question';

  @override
  String get quizTryAgain => 'Reprendre ce quiz';

  @override
  String get quizDone => 'Terminé';

  @override
  String quizQuestionBadge(int number) {
    return 'Q$number';
  }

  @override
  String get quizCorrect => 'Correct';

  @override
  String get quizWrong => 'Incorrect';

  @override
  String get quizYourAnswer => 'votre réponse';

  @override
  String get quizgGenerateError =>
      'Une erreur est survenue lors de la génération de ce quiz.';

  @override
  String get quizgMakeQuiz => 'Créer un quiz';

  @override
  String get quizgSubtitle =>
      'Questions à choix multiple, comme aux épreuves de concours.';

  @override
  String get quizgOfflineNotice =>
      'Cette version n\'a pas de clé IA : les questions sont donc générées hors ligne par de simples règles de texte. Ce sont uniquement des textes à trous, bien moins bonnes que des questions rédigées par l\'IA.';

  @override
  String get quizgHowMany => 'Combien de questions ?';

  @override
  String get quizgHowHard => 'Quel niveau de difficulté ?';

  @override
  String get quizgWriting => 'Rédaction de vos questions…';

  @override
  String quizgGenerateButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Générer $count questions',
      one: 'Générer 1 question',
    );
    return '$_temp0';
  }

  @override
  String get quizgTakesTime =>
      'Cela peut prendre jusqu\'à une minute. Gardez l\'application ouverte.';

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
      other: '$count essais',
      one: '1 essai',
    );
    return '$_temp0';
  }

  @override
  String get quizgNotTried => 'pas encore essayé';

  @override
  String get quizgOffline => 'hors ligne';

  @override
  String get quizgDeleteQuiz => 'Supprimer le quiz';

  @override
  String get quizgDeleteSubtitle => 'Supprime ses questions et vos scores';

  @override
  String srcAddedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers ajoutés',
      one: '1 fichier ajouté',
    );
    return '$_temp0';
  }

  @override
  String get srcReadingLink => 'Lecture du lien… il apparaîtra ci-dessous.';

  @override
  String get srcAddLinkTitle => 'Ajouter un lien';

  @override
  String get srcLinkHint => 'exemple.com/article';

  @override
  String get srcPaste => 'Coller';

  @override
  String get srcLinkHelp =>
      'AFRIQ lit le texte de la page. Les pages qui nécessitent une connexion, ainsi que la plupart des PDF et des vidéos, ne fonctionneront pas — importez-les plutôt en tant que fichier.';

  @override
  String get srcPasteNotesTitle => 'Collez vos notes';

  @override
  String get srcTitleLabel => 'Titre';

  @override
  String get srcNotesHint => 'Collez ou saisissez vos notes ici…';

  @override
  String get srcAddSourceTitle => 'Ajouter une source';

  @override
  String get srcAddSourceSubtitle =>
      'AFRIQ la lit une fois et la conserve sur cet appareil.';

  @override
  String get srcUploadFilesTitle => 'Importer des fichiers';

  @override
  String get srcUploadFilesSubtitle => 'PDF, Word, texte ou markdown';

  @override
  String get srcPasteLinkTitle => 'Coller un lien';

  @override
  String get srcPasteLinkSubtitle => 'Une page web ou un article';

  @override
  String get srcTypeTextTitle => 'Saisir ou coller du texte';

  @override
  String get srcTypeTextSubtitle => 'Vos propres notes';

  @override
  String srcSupportedFiles(String extensions) {
    return 'Fichiers pris en charge : $extensions';
  }

  @override
  String get srcTryAgain => 'Réessayer';

  @override
  String get srcOptions => 'Options';

  @override
  String get srcRemoveSource => 'Supprimer la source';

  @override
  String get srcRemoveSourceSubtitle =>
      'Supprime la copie enregistrée dans AFRIQ';

  @override
  String get srcWaiting => 'En attente…';

  @override
  String get srcReadingText => 'Lecture du texte…';

  @override
  String get srcCouldNotRead => 'Lecture impossible';

  @override
  String srcWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mots',
      one: '1 mot',
    );
    return '$_temp0';
  }

  @override
  String srcKiloWords(String value) {
    return '${value}k mots';
  }

  @override
  String get srcNoText => 'Aucun texte n\'a été extrait.';

  @override
  String get srcExtractHelp =>
      'Voici ce qu\'AFRIQ a lu de votre source. Les cartes mémoire, les quiz et l\'audio sont générés à partir de ce texte.';
}
