import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/exam_target.dart';
import '../../domain/models/study_progress.dart';
import '../../domain/services/streak_events.dart';
import 'notification_service.dart';

/// Turns app state — study progress and the target exam — into notifications.
///
/// The pure decisions live in [StreakRules]; this class owns the copy, the
/// stable notification ids, and the small amount of persistence needed to tell
/// "the streak just changed" from "the app re-read the same streak again".
class NotificationCoordinator {
  NotificationCoordinator(this._notifs);

  final NotificationService _notifs;

  /// The last streak length recorded across launches, so a milestone or a break
  /// is detected once and not re-fired every time progress is re-read.
  static const _kBaseline = 'afriq.notif.streak_baseline';

  // Stable ids. Streak notifications are transient status updates, so each kind
  // reuses one id (a newer one replaces an older unread one).
  static const _idStart = 2001;
  static const _idMilestone = 2002;
  static const _idReward = 2003;
  static const _idBroken = 2004;
  static const _idAtRisk = 2005;

  // Exam countdown: one id per lead time.
  static const _examBaseId = 3001;
  static const _examOffsets = [30, 14, 7, 3, 1, 0];

  /// The evening hour at which the "your streak ends tonight" nudge fires.
  static const _atRiskHour = 20;

  // In-session guard so re-emissions of the same streak (every card in a study
  // session bumps the progress stream) do no repeated work.
  int? _seenStreak;
  bool? _seenStudiedToday;

  /// Reacts to a fresh study-progress rollup. Called on app open (with the
  /// current value) and after every study or quiz activity.
  Future<void> onProgress(StudyProgress progress) async {
    final current = progress.currentStreak;
    final studiedToday = progress.today.studied;
    if (_seenStreak == current && _seenStudiedToday == studiedToday) return;
    _seenStreak = current;
    _seenStudiedToday = studiedToday;

    final prefs = await SharedPreferences.getInstance();
    final previous =
        prefs.containsKey(_kBaseline) ? prefs.getInt(_kBaseline) : null;
    await prefs.setInt(_kBaseline, current);

    if (!await _notifs.isCategoryEnabled(NotifCategory.streak)) {
      await _notifs.cancel(_idAtRisk);
      return;
    }

    for (final event in StreakRules.diff(previous: previous, current: current)) {
      await _renderStreakEvent(event);
    }

    final riskTime = _atRiskTime();
    if (StreakRules.atRisk(streak: current, studiedToday: studiedToday) &&
        riskTime != null) {
      await _notifs.scheduleAt(
        id: _idAtRisk,
        category: NotifCategory.streak,
        when: riskTime,
        title: "⏳ Don't lose your streak",
        body: 'Your $current-day streak ends at midnight. '
            'A few minutes now keeps it alive.',
      );
    } else {
      await _notifs.cancel(_idAtRisk);
    }
  }

  Future<void> _renderStreakEvent(StreakEvent event) async {
    switch (event) {
      // Start / milestone / reward only ever fire mid-session (a streak grows
      // only when the student studies inside the app), so this is the right
      // moment to ask for notification permission if it has not been granted.
      case StreakStarted(:final day):
        await _notifs.showNow(
          id: _idStart,
          category: NotifCategory.streak,
          title: '🔥 Streak started!',
          body: 'Day $day done. Come back tomorrow to make it two.',
          prompt: true,
        );
      case StreakMilestone(:final day):
        await _notifs.showNow(
          id: _idMilestone,
          category: NotifCategory.streak,
          title: _milestoneTitle(day),
          body: _milestoneBody(day),
          prompt: true,
        );
      case StreakRewardUnlocked(:final day):
        await _notifs.showNow(
          id: _idReward,
          category: NotifCategory.streak,
          title: '🎁 Reward unlocked!',
          body: '$day-day streak! Your free 1GB of data is ready — '
              'open Progress to claim it.',
          payload: 'reward',
          prompt: true,
        );
      case StreakBroken(:final lostDays):
        await _notifs.showNow(
          id: _idBroken,
          category: NotifCategory.streak,
          title: '💔 Your $lostDays-day streak ended',
          body: 'It happens. Every streak starts at day one — '
              'study today to start again.',
        );
    }
  }

  /// Rebuilds the exam-countdown schedule from the current target. Called when
  /// the target is set or cleared, and on app launch.
  Future<void> syncExam(ExamTarget? target) async {
    for (var i = 0; i < _examOffsets.length; i++) {
      await _notifs.cancel(_examBaseId + i);
    }
    if (target == null || target.isPast) return;
    if (!await _notifs.isCategoryEnabled(NotifCategory.exam)) return;

    final label = target.displayLabel;
    final examDay =
        DateTime(target.date.year, target.date.month, target.date.day);

    for (var i = 0; i < _examOffsets.length; i++) {
      final offset = _examOffsets[i];
      final day = examDay.subtract(Duration(days: offset));
      // Morning delivery so the message frames the day ahead; exam-day itself a
      // little earlier so it lands before they leave.
      final when = DateTime(day.year, day.month, day.day, offset == 0 ? 7 : 8);
      final (title, body) = _examCopy(offset, label);
      await _notifs.scheduleAt(
        id: _examBaseId + i,
        category: NotifCategory.exam,
        when: when,
        title: title,
        body: body,
      );
    }
  }

  // --- Copy --------------------------------------------------------------

  String _milestoneTitle(int day) => switch (day) {
        7 => '🔥 One-week streak!',
        14 => '🔥 Two-week streak!',
        30 => '🔥 One-month streak!',
        100 => '💯 100-day streak!',
        _ => '🔥 $day-day streak!',
      };

  String _milestoneBody(int day) => switch (day) {
        3 => 'Three days straight — the habit is forming.',
        5 => 'Five in a row. You are building something real.',
        7 => 'A full week of showing up. Keep the fire going.',
        14 => 'Two weeks strong. This is who you are now.',
        21 => 'They say 21 days makes a habit. Look at you.',
        30 => 'A whole month of daily study. Remarkable.',
        50 => 'Fifty days. That is serious dedication.',
        75 => 'Seventy-five days and counting. Unstoppable.',
        100 => 'One hundred days. You are in rare company now.',
        _ => '$day days of showing up. Real respect.',
      };

  (String, String) _examCopy(int offset, String label) => switch (offset) {
        30 => (
            '📅 30 days to your $label exam',
            'A month to go. Steady daily prep beats last-minute cramming.',
          ),
        14 => (
            '📅 Two weeks until $label',
            '14 days left — time to firm up your weak spots.',
          ),
        7 => (
            '📅 One week to $label!',
            'Seven days. Review, do not overload. You have got this.',
          ),
        3 => (
            '📅 3 days to $label',
            'Final stretch. Trust the work you have put in.',
          ),
        1 => (
            '📅 $label is tomorrow',
            'Rest well tonight — a clear head beats a tired one.',
          ),
        _ => (
            '🎯 It\'s $label day!',
            'Your exam is today. Walk in calm and confident. Go get it.',
          ),
      };

  /// Tonight's nudge time, or null if it is already too late in the day to be
  /// worth scheduling one.
  DateTime? _atRiskTime() {
    final now = DateTime.now();
    final evening = DateTime(now.year, now.month, now.day, _atRiskHour);
    if (evening.isAfter(now)) return evening;
    final soon = now.add(const Duration(minutes: 30));
    final cutoff = DateTime(now.year, now.month, now.day, 23, 30);
    return soon.isBefore(cutoff) ? soon : null;
  }
}
