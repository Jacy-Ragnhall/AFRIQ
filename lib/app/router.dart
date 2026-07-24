import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/afriq_config.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/auth/sign_up_screen.dart';
import '../features/notebooks/library_screen.dart';
import '../features/notebooks/notebook_screen.dart';
import '../features/past_papers/past_papers_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/placeholders/profile_screen.dart';
import 'shell_scaffold.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _libraryNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'library');
final _progressNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'progress');
final _pastQuestionsNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'past-questions');
final _profileNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'profile');

/// Locations that a signed-out user is allowed to see.
const _authLocations = {'/sign-in', '/sign-up'};

/// Whether the login wall can be enforced at all.
///
/// If Supabase never initialised there is no auth to require, so the gate
/// stands down rather than locking the user out of an app that cannot sign
/// them in.
bool get _authAvailable {
  if (!AfriqConfig.hasSupabase) return false;
  try {
    Supabase.instance.client;
    return true;
  } catch (_) {
    return false;
  }
}

Session? get _session {
  try {
    return Supabase.instance.client.auth.currentSession;
  } catch (_) {
    return null;
  }
}

/// The app's routes.
///
/// A [StatefulShellRoute] gives each tab its own navigator, so switching tabs
/// preserves scroll position and any half-finished screen — which matters when
/// a student is mid-import and taps away.
final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  // Every launch opens on the animated splash, which then routes onward.
  initialLocation: '/splash',
  // Re-run the redirect whenever the user signs in or out.
  refreshListenable: _authAvailable
      ? GoRouterRefreshStream(Supabase.instance.client.auth.onAuthStateChange)
      : null,
  redirect: (context, state) {
    // The splash shows for everyone, signed in or not; it navigates on itself.
    if (state.matchedLocation == '/splash') return null;

    // With no backend there is nothing to sign into; let everything through so
    // the local-first features still work.
    if (!_authAvailable) return null;

    final signedIn = _session != null;
    final atAuthScreen = _authLocations.contains(state.matchedLocation);

    // A signed-in student who has been persisted on device reaches here with
    // no network call, which is what keeps the app usable offline.
    if (!signedIn) return atAuthScreen ? null : '/sign-in';
    if (atAuthScreen) return '/library';
    return null;
  },
  routes: [
    GoRoute(
      path: '/splash',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/sign-in',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const SignInScreen(),
    ),
    GoRoute(
      path: '/sign-up',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const SignUpScreen(),
    ),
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
          navigatorKey: _progressNavigatorKey,
          routes: [
            GoRoute(
              path: '/progress',
              builder: (context, state) => const ProgressScreen(),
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

/// Adapts a stream into the [Listenable] go_router wants for [refreshListenable].
///
/// Fires once on creation so the first redirect runs against the restored
/// session, then on every later auth event.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
