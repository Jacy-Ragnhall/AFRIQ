import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Schedules the "your cards are due" reminder.
///
/// The reminder is tied to real due dates rather than nagging daily: spaced
/// repetition already knows when the next card comes up, so a reminder is only
/// scheduled for a day that actually has work. A student who is caught up gets
/// nothing, which is the whole point of spacing reviews out.
class ReminderService {
  ReminderService([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  bool _ready = false;

  static const int _reminderId = 1001;
  static const String _enabledKey = 'afriq.reminders.enabled';
  static const String _hourKey = 'afriq.reminders.hour';
  static const String _minuteKey = 'afriq.reminders.minute';

  /// Default reminder time: early evening, after school and before the night
  /// is gone.
  static const TimeOfDay defaultTime = TimeOfDay(hour: 18, minute: 30);

  Future<bool> initialize() async {
    if (_ready) return true;
    try {
      tzdata.initializeTimeZones();

      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          // Permission is requested explicitly when the student turns
          // reminders on, not silently at startup.
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );

      await _plugin.initialize(settings: settings);
      _ready = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Asks the OS for permission. Returns false if the student declines, which
  /// the UI reflects rather than silently pretending reminders are on.
  Future<bool> requestPermission() async {
    await initialize();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, badge: true, sound: true) ??
            false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  // --- Settings ---------------------------------------------------------

  Future<bool> isEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_enabledKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<TimeOfDay> reminderTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final h = prefs.getInt(_hourKey);
      final m = prefs.getInt(_minuteKey);
      if (h == null || m == null) return defaultTime;
      return TimeOfDay(hour: h, minute: m);
    } catch (_) {
      return defaultTime;
    }
  }

  Future<void> saveSettings({
    required bool enabled,
    required TimeOfDay time,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, enabled);
      await prefs.setInt(_hourKey, time.hour);
      await prefs.setInt(_minuteKey, time.minute);
    } catch (_) {
      // A failed save just means the choice is not remembered.
    }
  }

  // --- Scheduling -------------------------------------------------------

  /// Rebuilds the pending reminder from the current state of the deck.
  ///
  /// [dueNow] is how many cards are due today; [nextDueDate] is the earliest
  /// day a card comes up after today. Called when the app opens and after a
  /// study session, so the reminder always reflects reality.
  Future<void> reschedule({
    required int dueNow,
    required DateTime? nextDueDate,
  }) async {
    await cancel();

    if (!await isEnabled()) return;
    if (!await initialize()) return;

    final time = await reminderTime();
    final now = DateTime.now();

    // Prefer today if cards are already waiting and the reminder time has not
    // passed; otherwise aim at the next day that actually has work.
    DateTime? target;
    final todayAt = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    if (dueNow > 0 && todayAt.isAfter(now)) {
      target = todayAt;
    } else if (nextDueDate != null) {
      final day = DateTime(
        nextDueDate.year,
        nextDueDate.month,
        nextDueDate.day,
        time.hour,
        time.minute,
      );
      target = day.isAfter(now) ? day : null;
    }

    // Nothing due ahead: stay quiet rather than inventing a reason to buzz.
    if (target == null) return;

    final count = target == todayAt ? dueNow : null;

    try {
      await _plugin.zonedSchedule(
        id: _reminderId,
        scheduledDate: tz.TZDateTime.from(target, tz.local),
        title: 'Time to revise',
        body: count == null
            ? 'Your flashcards are ready. A few minutes keeps it stuck.'
            : count == 1
                ? '1 card is due. A minute now saves an hour later.'
                : '$count cards are due. A few minutes keeps it stuck.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'afriq_study_reminders',
            'Study reminders',
            channelDescription: 'Reminds you when flashcards are due',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        // Inexact on purpose: a revision nudge does not need to land to the
        // second, and exact alarms need a restricted permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Scheduling can fail if permission was revoked. Not worth interrupting
      // the student over — the toggle in settings is where they fix it.
    }
  }

  Future<void> cancel() async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _reminderId);
    } catch (_) {
      // Cancelling something that is not scheduled is not an error.
    }
  }
}
