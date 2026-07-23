import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/notebooks/library_screen.dart';
import '../features/notebooks/notebook_screen.dart';
import '../features/past_papers/past_papers_screen.dart';
import '../features/placeholders/profile_screen.dart';
import 'shell_scaffold.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _libraryNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'library');
final _pastQuestionsNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'past-questions');
final _profileNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'profile');

/// The app's routes.
///
/// A [StatefulShellRoute] gives each tab its own navigator, so switching tabs
/// preserves scroll position and any half-finished screen — which matters
/// when a student is mid-import and taps away.
final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/library',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          ShellScaffold(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          navigatorKey: _libraryNavigatorKey,
          routes: [
            GoRoute(
              path: '/library',
              builder: (context, state) => const LibraryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          navigatorKey: _pastQuestionsNavigatorKey,
          routes: [
            GoRoute(
              path: '/past-questions',
              builder: (context, state) => const PastPapersScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          navigatorKey: _profileNavigatorKey,
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
    // Opens over the shell, covering the bottom bar. A notebook is a focused
    // study context, so the tab bar would only invite drifting away from it.
    GoRoute(
      path: '/notebook/:id',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => NotebookScreen(
        notebookId: state.pathParameters['id']!,
      ),
    ),
  ],
);
