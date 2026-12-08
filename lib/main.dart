import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/locale_controller.dart';
import 'app/providers.dart';
import 'app/router.dart';
import 'core/config/afriq_config.dart';
import 'core/theme/afriq_theme.dart';
import 'data/local/database.dart';
import 'data/local/storage_paths.dart';
import 'data/repositories/exam_type_repository.dart';
import 'l10n/app_localizations.dart';

/// Boots the app: resolve the handful of dependencies the widget tree needs
/// synchronously, then hand them to a [ProviderScope] and start rendering.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The repositories need both of these synchronously, so resolve them once
  // here and inject them rather than making every screen await a future.
  final paths = await StoragePaths.initialize();
  final database = AppDatabase();

  // Read the saved language before the first frame, so the app opens in it.
  final locale = await LocaleController.load();

  // Seed exam-type labels from the on-device cache, so custom exams resolve on
  // the first frame; the live list refreshes in the background.
  await ExamTypeRepository.initRegistry();

  // Starting Supabase must never stop the app starting. Everything except the
  // past-paper bank is local-first and works with no server at all, so a
  // failure here degrades one feature instead of blocking launch.
  await _initialiseSupabase();

  runApp(
    ProviderScope(
      overrides: [
        storagePathsProvider.overrideWithValue(paths),
        databaseProvider.overrideWithValue(database),
        initialLocaleProvider.overrideWithValue(locale),
      ],
      child: const AfriqApp(),
    ),
  );
}

/// Brings up the Supabase client when a backend is configured; best-effort,
/// so it never throws.
Future<void> _initialiseSupabase() async {
  if (!AfriqConfig.hasSupabase) return;
  try {
    await Supabase.initialize(
      url: AfriqConfig.supabaseUrl,
      publishableKey: AfriqConfig.supabasePublishableKey,
      // Do NOT let the SDK turn the email-verification deep link into a session.
      // By design a confirmed user lands on the sign-in screen and logs in with
      // their password; the address is already verified server-side, so the app
      // only needs the link as a navigation signal. Google sign-in here is
      // native (signInWithIdToken), so it does not rely on URL session
      // detection either.
      authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
    );
  } catch (_) {
    // Swallowed on purpose. The past-paper screen detects the missing client
    // and falls back to its on-device cache; nothing else depends on this.
  }
}

/// Root widget: builds the routed, localized [MaterialApp] and owns the
/// app-wide startup that has to run once the widget tree exists.
class AfriqApp extends ConsumerStatefulWidget {
  const AfriqApp({super.key});

  @override
  ConsumerState<AfriqApp> createState() => _AfriqAppState();
}

class _AfriqAppState extends ConsumerState<AfriqApp> {
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    // Rebuild the study reminder from the real deck state on every launch, so
    // it stays correct even if cards fell due while the app was closed. Done
    // after the first frame so it never delays showing the UI.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(rescheduleRemindersProvider)();
      _initDeepLinks();
    });
  }

  /// Listens for the email-verification deep link and, when it arrives, sends
  /// the user to the sign-in screen to log in. Handles both a cold start (the
  /// link launched the app) and a warm one (the app was already open).
  Future<void> _initDeepLinks() async {
    final appLinks = AppLinks();

    final initial = await appLinks.getInitialLink();
    if (initial != null) _onLink(initial);

    _linkSub = appLinks.uriLinkStream.listen(
      _onLink,
      onError: (_) {}, // a malformed inbound link is not worth crashing over
    );
  }

  void _onLink(Uri uri) {
    if (uri.scheme == 'afriq' && uri.host == 'verify-callback') {
      // Email confirmed server-side already; just greet them on the sign-in
      // screen. The query flag makes the "email confirmed" banner appear.
      appRouter.go('/sign-in?verified=1');
    }
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeControllerProvider);

    return MaterialApp.router(
      title: 'AFRIQ',
      debugShowCheckedModeBanner: false,
      // Light only, by request. No darkTheme is supplied and the mode is
      // pinned to light, so the app stays light even on a phone set to dark.
      theme: AfriqTheme.light,
      themeMode: ThemeMode.light,
      // English/French, chosen in Settings and remembered across launches.
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: appRouter,
    );
  }
}
