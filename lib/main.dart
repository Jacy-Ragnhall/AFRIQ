import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/providers.dart';
import 'app/router.dart';
import 'core/theme/afriq_theme.dart';
import 'data/local/database.dart';
import 'data/local/storage_paths.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The repositories need both of these synchronously, so resolve them once
  // here and inject them rather than making every screen await a future.
  final paths = await StoragePaths.initialize();
  final database = AppDatabase();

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

class AfriqApp extends StatelessWidget {
  const AfriqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'AFRIQ',
      debugShowCheckedModeBanner: false,
      theme: AfriqTheme.light,
      darkTheme: AfriqTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
    );
  }
}
