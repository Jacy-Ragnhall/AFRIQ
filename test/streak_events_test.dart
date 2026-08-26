import 'package:afriq/domain/services/streak_events.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StreakRules.diff', () {
    test('says nothing on the first observation, whatever the streak', () {
      // A fresh install (or first run after this feature shipped) must not
      // celebrate or mourn a streak it never saw begin.
      expect(StreakRules.diff(previous: null, current: 0), isEmpty);
      expect(StreakRules.diff(previous: null, current: 12), isEmpty);
    });

    test('says nothing when the streak is unchanged', () {
      expect(StreakRules.diff(previous: 5, current: 5), isEmpty);
    });

    test('a run leaving zero is a started streak', () {
      expect(
        StreakRules.diff(previous: 0, current: 1),
        const [StreakStarted(1)],
      );
    });

    test('does not re-announce a start once the streak is going', () {
      // 1 -> 2 is not a milestone and not a start.
      expect(StreakRules.diff(previous: 1, current: 2), isEmpty);
    });

    test('celebrates a milestone the day it is crossed', () {
      expect(
        StreakRules.diff(previous: 2, current: 3),
        const [StreakMilestone(3)],
      );
      expect(
        StreakRules.diff(previous: 6, current: 7),
        const [StreakMilestone(7)],
      );
    });

    test('the reward day is its own event, not a plain milestone', () {
      final events = StreakRules.diff(previous: 9, current: 10);
      expect(events, const [StreakRewardUnlocked(10)]);
      // 10 must not also appear as a generic milestone.
      expect(events.whereType<StreakMilestone>(), isEmpty);
    });

    test('a jump across several landmarks reports each once', () {
      // 8 -> 14 crosses the reward (10) and the 14-day milestone.
      final events = StreakRules.diff(previous: 8, current: 14);
      expect(events, contains(const StreakRewardUnlocked(10)));
      expect(events, contains(const StreakMilestone(14)));
      expect(events.whereType<StreakStarted>(), isEmpty);
    });

    test('mourns a meaningful streak that resets to zero', () {
      expect(
        StreakRules.diff(previous: 7, current: 0),
        const [StreakBroken(7)],
      );
    });

    test('does not mourn a tiny streak', () {
      // Losing a two-day run is not worth a sad notification.
      expect(StreakRules.diff(previous: 2, current: 0), isEmpty);
    });
  });

  group('StreakRules.atRisk', () {
    test('an active streak not yet studied today is at risk', () {
      expect(StreakRules.atRisk(streak: 5, studiedToday: false), isTrue);
      expect(StreakRules.atRisk(streak: 2, studiedToday: false), isTrue);
    });

    test('a streak already extended today is safe', () {
      expect(StreakRules.atRisk(streak: 5, studiedToday: true), isFalse);
    });

    test('a single day is too small to warn about', () {
      expect(StreakRules.atRisk(streak: 1, studiedToday: false), isFalse);
      expect(StreakRules.atRisk(streak: 0, studiedToday: false), isFalse);
    });
  });
}
