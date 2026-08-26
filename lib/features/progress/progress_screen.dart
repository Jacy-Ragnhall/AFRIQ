import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/quiz.dart';
import '../../domain/models/study_progress.dart';
import '../common/afriq_surfaces.dart';
import '../exam/exam_countdown.dart';
import '../review/weak_review_screen.dart';
import '../rewards/streak_reward.dart';

/// The student's study progress: streak, totals, and recent activity.
///
/// Reads entirely from the on-device record, so it works offline. Opening it
/// also kicks off a best-effort push of the summary to the server.
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  @override
  void initState() {
    super.initState();
    // Fire-and-forget: sync the summary when the screen opens. The view does
    // not depend on it — it reads local data — so a failure is invisible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(progressSyncProvider)?.sync();
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(progressProvider);
    final quizzes = ref.watch(recentQuizAttemptsProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: AfriqCanvas(
        child: Column(
          children: [
            // The exam countdown sits above the stats, shown even before any
            // study activity — setting a date is itself a first step.
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: ExamCountdownCard(),
            ),
            const WeakSpotsCard(),
            const StreakRewardCard(),
            Expanded(
              child: switch (async) {
                AsyncData(:final value) => value.hasActivity
                    ? _ProgressBody(progress: value, recentQuizzes: quizzes)
                    : const _NoActivityYet(),
                AsyncError() => const _NoActivityYet(),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressBody extends StatelessWidget {
  const _ProgressBody({required this.progress, required this.recentQuizzes});

  final StudyProgress progress;
  final List<QuizAttemptSummary> recentQuizzes;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
      children: [
        _StreakCard(progress: progress),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.style_rounded,
                value: '${progress.totalCards}',
                label: progress.totalCards == 1 ? 'card reviewed' : 'cards reviewed',
                tone: TileTone.purple,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                icon: Icons.quiz_rounded,
                value: '${progress.totalQuizzes}',
                label: progress.totalQuizzes == 1 ? 'quiz taken' : 'quizzes taken',
                tone: TileTone.purple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.emoji_events_rounded,
                value: progress.bestQuizPercent != null
                    ? '${progress.bestQuizPercent}%'
                    : '—',
                label: 'best quiz score',
                tone: TileTone.gold,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                icon: Icons.local_fire_department_rounded,
                value: '${progress.longestStreak}',
                label: progress.longestStreak == 1
                    ? 'day best streak'
                    : 'day best streak',
                tone: TileTone.gold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Last 14 days',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 12),
        _ActivityChart(progress: progress),

        // Individual quiz results, so progress is not just "how many" but which
        // quiz and what score — the detail a student (and a parent) wants.
        if (recentQuizzes.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            'Your quizzes',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          for (final attempt in recentQuizzes) ...[
            _QuizResultRow(attempt: attempt),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

/// One past quiz attempt: which quiz, the score, and when.
class _QuizResultRow extends StatelessWidget {
  const _QuizResultRow({required this.attempt});

  final QuizAttemptSummary attempt;

  @override
  Widget build(BuildContext context) {
    final pass = attempt.isPass;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AfriqColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: pass ? AfriqColors.successSoft : AfriqColors.goldSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              '${attempt.scorePercent}%',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: pass ? AfriqColors.successInk : AfriqColors.goldInk,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attempt.quizTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.inkColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${attempt.correctCount}/${attempt.totalCount} correct'
                  '${attempt.subject != null ? ' · ${attempt.subject}' : ''}'
                  ' · ${_ago(attempt.takenAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.inkMutedColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// A short "how long ago" label, day-granular.
  String _ago(DateTime when) {
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day)
        .difference(DateTime(when.year, when.month, when.day))
        .inDays;
    return switch (days) {
      0 => 'today',
      1 => 'yesterday',
      < 7 => '$days days ago',
      < 14 => 'last week',
      _ => '${(days / 7).floor()} weeks ago',
    };
  }
}

/// The hero: current streak, in a purple field with a gold flame.
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.progress});

  final StudyProgress progress;

  @override
  Widget build(BuildContext context) {
    final streak = progress.currentStreak;
    final studiedToday = progress.today.studied;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AfriqColors.purpleField,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AfriqColors.liftedShadow,
      ),
      child: Row(
        children: [
          Container(
            height: 64,
            width: 64,
            decoration: BoxDecoration(
              gradient: AfriqColors.goldSweep,
              shape: BoxShape.circle,
              boxShadow: AfriqColors.goldShadow,
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  streak == 0
                      ? 'No streak yet'
                      : '$streak-day streak',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  streak == 0
                      ? 'Study today to start one.'
                      : studiedToday
                          ? 'Kept up today — nice work.'
                          : 'Study today to keep it going.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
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

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.tone,
  });

  final IconData icon;
  final String value;
  final String label;
  final TileTone tone;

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
          AfriqIconTile(icon: icon, tone: tone, size: 38),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: context.inkColor,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: context.inkMutedColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// A simple bar chart of the last 14 days' activity.
class _ActivityChart extends StatelessWidget {
  const _ActivityChart({required this.progress});

  final StudyProgress progress;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Build a fixed 14-day window ending today, filling gaps with empty days,
    // so the chart shape is stable regardless of which days have data.
    final byDate = <DateTime, StudyDay>{
      for (final d in progress.days)
        DateTime(d.day.year, d.day.month, d.day.day): d,
    };
    final window = [
      for (var i = 13; i >= 0; i--)
        byDate[today.subtract(Duration(days: i))] ??
            StudyDay(day: today.subtract(Duration(days: i))),
    ];

    final maxCards = window
        .map((d) => d.cardsReviewed)
        .fold(0, (a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AfriqColors.softShadow,
      ),
      child: Column(
        children: [
          SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in window)
                  Expanded(
                    child: _Bar(
                      day: day,
                      maxCards: maxCards,
                      isToday: day.day == today,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '2 weeks ago',
                style: TextStyle(fontSize: 11, color: context.inkMutedColor),
              ),
              Text(
                'Today',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.inkMutedColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.day,
    required this.maxCards,
    required this.isToday,
  });

  final StudyDay day;
  final int maxCards;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    // Height as a fraction of the tallest bar, with a small floor so a studied
    // day is always visible even next to a much bigger one.
    final fraction = maxCards == 0 ? 0.0 : day.cardsReviewed / maxCards;
    final heightFactor = day.studied ? (0.12 + fraction * 0.88) : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2.5),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: FractionallySizedBox(
              alignment: Alignment.bottomCenter,
              heightFactor: heightFactor.clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: isToday ? AfriqColors.gold : AfriqColors.purple,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
          if (!day.studied)
            Container(
              height: 3,
              decoration: BoxDecoration(
                color: AfriqColors.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}

class _NoActivityYet extends StatelessWidget {
  const _NoActivityYet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 84,
              width: 84,
              decoration: const BoxDecoration(
                color: AfriqColors.purpleSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.insights_rounded,
                size: 40,
                color: AfriqColors.purple,
              ),
            ),
            const SizedBox(height: 20),
            Text('No progress yet', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Review some flashcards or take a quiz, and your streak and stats '
              'will start building here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
