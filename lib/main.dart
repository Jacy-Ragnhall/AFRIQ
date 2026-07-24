import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/providers.dart';
import 'app/router.dart';
import 'core/config/afriq_config.dart';
import 'core/theme/afriq_theme.dart';
import 'data/local/database.dart';
import 'data/local/storage_paths.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The repositories need both of these synchronously, so resolve them once
  // here and inject them rather than making every screen await a future.
  final paths = await StoragePaths.initialize();
  final database = AppDatabase();

  // Starting Supabase must never stop the app starting. Everything except the
  // past-paper bank is local-first and works with no server at all, so a
  // failure here degrades one feature instead of blocking launch.
  await _initialiseSupabase();

  runApp(
    ProviderScope(
      overrides: [
        storagePathsProvider.overrideWithValue(paths),
        databaseProvider.overrideWithValue(database),
      ],
      child: const AfriqApp(),
    ),
  );
}

Future<void> _initialiseSupabase() async {
  if (!AfriqConfig.hasSupabase) return;
  try {
    await Supabase.initialize(
      url: AfriqConfig.supabaseUrl,
      publishableKey: AfriqConfig.supabasePublishableKey,
    );
  } catch (_) {
    // Swallowed on purpose. The past-paper screen detects the missing client
    // and falls back to its on-device cache; nothing else depends on this.
  }
}

class AfriqApp extends ConsumerStatefulWidget {
  const AfriqApp({super.key});

  @override
  ConsumerState<AfriqApp> createState() => _AfriqAppState();
}

class _AfriqAppState extends ConsumerState<AfriqApp> {
  @override
  void initState() {
    super.initState();
    // Rebuild the study reminder from the real deck state on every launch, so
    // it stays correct even if cards fell due while the app was closed. Done
    // after the first frame so it never delays showing the UI.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(rescheduleRemindersProvider)();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'AFRIQ',
      debugShowCheckedModeBanner: false,
      theme: AfriqTheme.light,
      darkTheme: AfriqTheme.dark,
      // Follows the phone. The screens that used to hardcode light-mode text
      // and card colours now resolve them from the active ColorScheme, so dark
      // mode is readable rather than dark-on-dark.
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
    );
  }
}
