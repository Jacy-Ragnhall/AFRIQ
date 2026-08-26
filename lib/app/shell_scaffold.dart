import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/models/exam_target.dart';
import '../features/exam/exam_countdown.dart';
import '../l10n/app_localizations.dart';
import 'providers.dart';

/// Hosts the bottom navigation bar around whichever branch is active.
///
/// Also the app's notification driver: it is mounted for the whole signed-in
/// session, so it is the one place that reliably sees both the app opening and
/// every later change to progress and the exam target. The heavy lifting is in
/// [NotificationCoordinator]; this just feeds it.
class ShellScaffold extends ConsumerStatefulWidget {
  const ShellScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<ShellScaffold> createState() => _ShellScaffoldState();
}

class _ShellScaffoldState extends ConsumerState<ShellScaffold> {
  @override
  void initState() {
    super.initState();
    // Fire once for the state as it already stands when the app opens — a
    // streak that broke while the app was closed, or an exam whose milestones
    // need (re)scheduling. Done after the first frame so it never delays the
    // UI. Ongoing changes are picked up by the ref.listen calls in build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final coordinator = ref.read(notificationCoordinatorProvider);
      final progress = ref.read(progressProvider).value;
      if (progress != null) coordinator.onProgress(progress);
      coordinator.syncExam(ref.read(examCountdownProvider).value);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Streak notifications: a study session (or any progress change) is fed to
    // the coordinator, which decides what to celebrate or warn about.
    ref.listen(progressProvider, (_, next) {
      final progress = next.value;
      if (progress != null) {
        ref.read(notificationCoordinatorProvider).onProgress(progress);
      }
    });
    // Exam countdown: rebuild the scheduled milestones whenever the target
    // changes.
    ref.listen(examCountdownProvider, (_, next) {
      if (next is AsyncData<ExamTarget?>) {
        ref.read(notificationCoordinatorProvider).syncExam(next.value);
      }
    });

    final l10n = AppLocalizations.of(context);
    final navigationShell = widget.navigationShell;
    return Scaffold(
      // The shell IS the body — do not wrap it in an IndexedStack; the
      // .indexedStack constructor already does that internally.
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          // Tapping the active tab returns it to its root, which is what
          // users expect from a bottom bar.
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.auto_stories_outlined),
            selectedIcon: const Icon(Icons.auto_stories_rounded),
            label: l10n.navLibrary,
          ),
          NavigationDestination(
            icon: const Icon(Icons.insights_outlined),
            selectedIcon: const Icon(Icons.insights_rounded),
            label: l10n.navProgress,
          ),
          NavigationDestination(
            icon: const Icon(Icons.history_edu_outlined),
            selectedIcon: const Icon(Icons.history_edu_rounded),
            label: l10n.navPastPapers,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
