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

class AfriqApp extends StatelessWidget {
  const AfriqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'AFRIQ',
      debugShowCheckedModeBanner: false,
      theme: AfriqTheme.light,
      darkTheme: AfriqTheme.dark,
      // Locked to light on purpose. The dark theme exists and is wired up, but
      // several feature screens still hardcode light-mode colours, which leaves
      // unreadable text on a phone set to dark. Shipping a half-built dark mode
      // is worse than shipping light only — switch back to ThemeMode.system
      // once those screens are audited.
      themeMode: ThemeMode.light,
      routerConfig: appRouter,
    );
  }
}
