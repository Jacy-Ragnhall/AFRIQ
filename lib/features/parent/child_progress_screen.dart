import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/parent_link.dart';
import '../common/afriq_surfaces.dart';

/// What a parent sees about one child.
///
/// A summary of effort and results — never the child's material. Their
/// notebooks and sources stay on their own device and are not synced, so there
/// is nothing here to leak even if someone wanted it.
class ChildProgressScreen extends ConsumerWidget {
  const ChildProgressScreen({super.key, required this.link});

  final ParentLink link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(childProgressProvider(link.studentId));

    return Scaffold(
      appBar: AppBar(title: Text(link.label)),
      body: AfriqCanvas(
        child: RefreshIndicator(
          onRefresh: () async =>
              ref.invalidate(childProgressProvider(link.studentId)),
          child: switch (async) {
            AsyncData(:final value?) when value.hasActivity =>
              _Summary(progress: value),
            AsyncData() => const _NoActivity(),
            AsyncError() => const _LoadError(),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}

/// The populated view: streak card, the headline stats grid, and a plain-spoken
/// note about what a parent can and cannot see.
class _Summary extends StatelessWidget {
  const _Summary({required this.progress});

  final ChildProgress progress;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _StreakCard(progress: progress),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.style_rounded,
                value: '${progress.cardsReviewed}',
                label: progress.cardsReviewed == 1
                    ? 'card reviewed'
                    : 'cards reviewed',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                icon: Icons.quiz_rounded,
                value: '${progress.quizzesTaken}',
                label: progress.quizzesTaken == 1
                    ? 'quiz taken'
                    : 'quizzes taken',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.percent_rounded,
                value: progress.quizzesTaken == 0
                    ? '—'
                    : '${progress.averageScore}%',
                label: 'average score',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                icon: Icons.event_available_rounded,
                value: '${progress.activeDays}',
                label: progress.activeDays == 1 ? 'day studied' : 'days studied',
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        // Says plainly what a parent can and cannot see, so nobody assumes
        // this is a window into the child's private notes.
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AfriqColors.purpleSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline_rounded, size: 17,
                  color: AfriqColors.purple),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'You can see how much they study and how they score. Their '
                  'notes, sources and study material stay private on their own '
                  'phone.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: AfriqColors.purple,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The hero card: current streak and a one-line read on whether the child is
/// keeping up or has gone quiet for a few days.
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.progress});

  final ChildProgress progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AfriqColors.purpleField,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AfriqColors.liftedShadow,
      ),
      child: Row(
        children: [
          Container(
            height: 60,
            width: 60,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: AfriqColors.goldLight,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  progress.currentStreak == 1
                      ? '1 day streak'
                      : '${progress.currentStreak} day streak',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  progress.isActive
                      ? 'Studying regularly'
                      : 'Has not studied in a few days',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A single stat: icon, big number, and a label. Callers singularise the
/// label for a count of one ("1 quiz taken" vs "3 quizzes taken").
class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AfriqColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AfriqColors.purpleMid),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: context.inkColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: context.inkMutedColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when the child is linked but has no synced study activity yet.
class _NoActivity extends StatelessWidget {
  const _NoActivity();

  @override
  Widget build(BuildContext context) {
    // A scrollable ListView (not a Column) so the parent's pull-to-refresh
    // still has something to grab even when there is nothing to show.
    return ListView(
      children: [
        SizedBox(height: 100),
        Icon(Icons.hourglass_empty_rounded, size: 48,
            color: context.inkMutedColor),
        SizedBox(height: 14),
        Center(
          child: Text(
            'No study activity yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: context.inkColor,
            ),
          ),
        ),
        SizedBox(height: 6),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            'Progress appears here once they review flashcards or take a quiz '
            'while online.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: context.inkMutedColor,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shown when the progress fetch fails. Recoverable, so it invites a retry
/// (the surrounding RefreshIndicator re-runs the fetch on pull-down).
class _LoadError extends StatelessWidget {
  const _LoadError();

  @override
  Widget build(BuildContext context) {
    // ListView again, so pull-to-refresh works from the error state too.
    return ListView(
      children: [
        SizedBox(height: 100),
        Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Could not load their progress. Pull down to try again.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.inkMutedColor),
          ),
        ),
      ],
    );
  }
}
