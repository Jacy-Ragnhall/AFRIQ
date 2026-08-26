import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The kinds of notification the app sends, beyond the due-cards reminder that
/// [ReminderService] owns. Each maps to its own Android channel so the student
/// can silence one kind in system settings without losing the others, and each
/// has its own in-app on/off switch.
enum NotifCategory {
  streak(
    channelId: 'afriq_streaks',
    channelName: 'Streaks',
    channelDescription: 'Milestones and nudges to keep your study streak alive',
    headsUp: true,
  ),
  exam(
    channelId: 'afriq_exam_countdown',
    channelName: 'Exam countdown',
    channelDescription: 'Milestones on the way to your exam date',
    headsUp: true,
  );

  const NotifCategory({
    required this.channelId,
    required this.channelName,
    required this.channelDescription,
    required this.headsUp,
  });

  final String channelId;
  final String channelName;
  final String channelDescription;

  /// Whether this category pops as a heads-up banner (high importance) rather
  /// than landing quietly in the shade.
  final bool headsUp;

  String get _prefsKey => 'afriq.notif.$name';
}

/// Sends the app's event-driven and scheduled notifications.
///
/// Deliberately separate from [ReminderService], which owns the single
/// spaced-repetition "cards are due" reminder. Both talk to the same underlying
/// plugin (it is a singleton), so channels and OS permission are shared, but
/// keeping this class additive means the proven reminder path is untouched.
class NotificationService {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  bool _ready = false;

  Future<bool> initialize() async {
    if (_ready) return true;
    try {
      tzdata.initializeTimeZones();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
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

  /// Whether the OS currently allows notifications — checked *without* showing
  /// a dialog. Deliveries that fire on app open use this, so simply opening the
  /// app never triggers a permission prompt out of the blue.
  Future<bool> hasPermission() async {
    if (!await initialize()) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.areNotificationsEnabled() ?? false;
      }
      // iOS/other: best effort — a blocked notification simply does not show.
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Requests OS permission, showing the system dialog only the first time.
  /// Later calls just report the current grant without prompting again, so it
  /// is safe to call before every delivery.
  Future<bool> ensurePermission() async {
    if (!await initialize()) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  // --- Category on/off ---------------------------------------------------

  /// Categories default on: a student who never opens settings still gets the
  /// streak and exam nudges that make the app worth keeping. Nothing is
  /// actually delivered until the OS permission is granted, so "on" here is a
  /// preference, not a promise to buzz.
  Future<bool> isCategoryEnabled(NotifCategory category) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(category._prefsKey) ?? true;
    } catch (_) {
      return false;
    }
  }

  Future<void> setCategoryEnabled(NotifCategory category, bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(category._prefsKey, enabled);
    } catch (_) {
      // A failed save just means the choice is not remembered.
    }
  }

  // --- Delivery ----------------------------------------------------------

  /// Shows a notification now. No-ops silently if the category is off or the OS
  /// permission is not granted — a nudge is never worth an error.
  ///
  /// [prompt] governs permission: pass true only when the call is the direct
  /// result of a foreground user action (so the OS dialog has obvious context);
  /// leave it false for anything that can fire on app open.
  Future<void> showNow({
    required int id,
    required NotifCategory category,
    required String title,
    required String body,
    String? payload,
    bool prompt = false,
  }) async {
    if (!await isCategoryEnabled(category)) return;
    if (!(prompt ? await ensurePermission() : await hasPermission())) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        payload: payload,
        notificationDetails: _detailsFor(category),
      );
    } catch (_) {
      // Delivery can fail if permission was revoked between the check and here.
    }
  }

  /// Schedules a notification for [when]. A time in the past is dropped rather
  /// than fired immediately, so a stale milestone never surprises the student.
  Future<void> scheduleAt({
    required int id,
    required NotifCategory category,
    required DateTime when,
    required String title,
    required String body,
    String? payload,
    bool prompt = false,
  }) async {
    if (!when.isAfter(DateTime.now())) return;
    if (!await isCategoryEnabled(category)) return;
    if (!(prompt ? await ensurePermission() : await hasPermission())) return;
    try {
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(when, tz.local),
        title: title,
        body: body,
        payload: payload,
        notificationDetails: _detailsFor(category),
        // Inexact on purpose: a study nudge does not need to land to the second,
        // and exact alarms need a restricted permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Scheduling can fail if permission was revoked. The settings toggle is
      // where the student fixes that, so there is nothing to do here.
    }
  }

  Future<void> cancel(int id) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: id);
    } catch (_) {
      // Cancelling something not scheduled is not an error.
    }
  }

  NotificationDetails _detailsFor(NotifCategory category) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        category.channelId,
        category.channelName,
        channelDescription: category.channelDescription,
        importance:
            category.headsUp ? Importance.high : Importance.defaultImportance,
        priority: category.headsUp ? Priority.high : Priority.defaultPriority,
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  @visibleForTesting
  bool get isReady => _ready;
}
