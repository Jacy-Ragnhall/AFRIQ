import 'package:flutter/foundation.dart';

/// Something worth telling the student about their streak.
///
/// These are produced by [StreakRules.diff] as a pure function of the old and
/// new streak length, with no side effects, so the decision of *what* to
/// celebrate is testable on its own and separate from *how* it is shown.
@immutable
sealed class StreakEvent {
  const StreakEvent();
}

/// The first day of a brand-new streak (a run that just went from 0 to 1).
class StreakStarted extends StreakEvent {
  const StreakStarted(this.day);
  final int day;

  @override
  bool operator ==(Object other) => other is StreakStarted && other.day == day;
  @override
  int get hashCode => day.hashCode;
  @override
  String toString() => 'StreakStarted($day)';
}

/// A round-number streak length worth a little fanfare.
class StreakMilestone extends StreakEvent {
  const StreakMilestone(this.day);
  final int day;

  @override
  bool operator ==(Object other) => other is StreakMilestone && other.day == day;
  @override
  int get hashCode => day.hashCode;
  @override
  String toString() => 'StreakMilestone($day)';
}

/// The specific milestone that unlocks the data reward.
class StreakRewardUnlocked extends StreakEvent {
  const StreakRewardUnlocked(this.day);
  final int day;

  @override
  bool operator ==(Object other) =>
      other is StreakRewardUnlocked && other.day == day;
  @override
  int get hashCode => day.hashCode;
  @override
  String toString() => 'StreakRewardUnlocked($day)';
}

/// A meaningful streak that just reset to zero.
class StreakBroken extends StreakEvent {
  const StreakBroken(this.lostDays);

  /// How long the streak was before it ended.
  final int lostDays;

  @override
  bool operator ==(Object other) =>
      other is StreakBroken && other.lostDays == lostDays;
  @override
  int get hashCode => lostDays.hashCode;
  @override
  String toString() => 'StreakBroken($lostDays)';
}

/// The rules that decide which streak notifications fire.
abstract final class StreakRules {
  /// Streak lengths that earn a celebration. Deliberately sparse past the first
  /// couple of weeks so a long streak is congratulated on real landmarks rather
  /// than nagged every single day.
  static const List<int> milestones = [
    3, 5, 7, 14, 21, 30, 50, 75, 100, 150, 200, 365,
  ];

  /// The streak length that unlocks the 1GB data reward. Kept in step with
  /// `kRewardStreakDays` in the rewards feature.
  static const int rewardDay = 10;

  /// A streak shorter than this is not mourned when it breaks — losing a
  /// two-day run is not worth a sad notification.
  static const int minStreakToMourn = 3;

  /// A streak this long or more, not yet extended today, is "at risk" and worth
  /// an evening nudge before midnight.
  static const int minStreakToWarn = 2;

  /// Works out which streak events to fire given the previously observed streak
  /// length and the current one.
  ///
  /// [previous] is null the very first time the app observes a streak (a fresh
  /// install, or the first run after this feature shipped): in that case no
  /// events fire and the caller simply records the current value as the new
  /// baseline, so an existing streak is never falsely celebrated or mourned.
  static List<StreakEvent> diff({
    required int? previous,
    required int current,
  }) {
    if (previous == null || current == previous) return const [];

    final events = <StreakEvent>[];

    if (current > previous) {
      // A run climbing away from zero is a brand-new streak.
      if (previous == 0) events.add(StreakStarted(current));

      // Any milestone in the half-open range (previous, current] was just
      // crossed. Normally that is a single day, but a clock change or an
      // imported history could jump several at once.
      for (final m in milestones) {
        if (m > previous && m <= current) {
          events.add(StreakMilestone(m));
        }
      }
      if (rewardDay > previous && rewardDay <= current) {
        // The reward replaces the plain milestone at the same length.
        events
          ..removeWhere((e) => e is StreakMilestone && e.day == rewardDay)
          ..add(StreakRewardUnlocked(rewardDay));
      }
    } else if (current == 0 && previous >= minStreakToMourn) {
      events.add(StreakBroken(previous));
    }

    return events;
  }

  /// Whether an active streak is in danger of ending tonight.
  static bool atRisk({required int streak, required bool studiedToday}) =>
      streak >= minStreakToWarn && !studiedToday;
}
