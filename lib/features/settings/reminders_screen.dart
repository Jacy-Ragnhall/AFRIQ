import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../data/services/notification_service.dart';
import '../common/afriq_surfaces.dart';

/// Turn the app's notifications on and off, and pick when the study reminder
/// arrives.
class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  bool _enabled = false;
  TimeOfDay _time = const TimeOfDay(hour: 18, minute: 30);
  bool _loading = true;
  bool _permissionDenied = false;

  // Event-notification categories, defaulting on.
  bool _streakOn = true;
  bool _examOn = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = ref.read(reminderServiceProvider);
    final notifs = ref.read(notificationServiceProvider);
    final enabled = await service.isEnabled();
    final time = await service.reminderTime();
    final streakOn = await notifs.isCategoryEnabled(NotifCategory.streak);
    final examOn = await notifs.isCategoryEnabled(NotifCategory.exam);
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _time = time;
      _streakOn = streakOn;
      _examOn = examOn;
      _loading = false;
    });
  }

  Future<void> _setCategory(NotifCategory category, bool value) async {
    final notifs = ref.read(notificationServiceProvider);
    if (value) {
      // Ask for OS permission the moment a category is switched on, so the
      // prompt has obvious context.
      final granted = await notifs.ensurePermission();
      if (!granted) {
        if (mounted) setState(() => _permissionDenied = true);
        return;
      }
    }
    await notifs.setCategoryEnabled(category, value);
    if (!mounted) return;
    setState(() {
      _permissionDenied = false;
      switch (category) {
        case NotifCategory.streak:
          _streakOn = value;
        case NotifCategory.exam:
          _examOn = value;
      }
    });
  }

  Future<void> _setEnabled(bool value) async {
    final service = ref.read(reminderServiceProvider);

    if (value) {
      // Ask only when they actually want reminders, so the OS prompt has
      // obvious context rather than appearing at startup.
      final granted = await service.requestPermission();
      if (!granted) {
        if (mounted) setState(() => _permissionDenied = true);
        return;
      }
    }

    setState(() {
      _enabled = value;
      _permissionDenied = false;
    });
    await service.saveSettings(enabled: value, time: _time);
    await ref.read(rescheduleRemindersProvider)();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked == null) return;
    setState(() => _time = picked);
    final service = ref.read(reminderServiceProvider);
    await service.saveSettings(enabled: _enabled, time: picked);
    await ref.read(rescheduleRemindersProvider)();
  }

  Widget _sectionLabel(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: context.inkMutedColor,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: AfriqCanvas(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  _sectionLabel(context, 'Motivation'),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: _streakOn,
                          onChanged: (v) =>
                              _setCategory(NotifCategory.streak, v),
                          secondary: const Icon(
                            Icons.local_fire_department_rounded,
                            color: AfriqColors.purple,
                          ),
                          title: const Text('Streak alerts'),
                          subtitle: const Text(
                            'Milestones, your reward, and a nudge before a '
                            'streak slips away',
                          ),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          value: _examOn,
                          onChanged: (v) => _setCategory(NotifCategory.exam, v),
                          secondary: const Icon(
                            Icons.event_available_rounded,
                            color: AfriqColors.purple,
                          ),
                          title: const Text('Exam countdown'),
                          subtitle: const Text(
                            'Reminders as your exam date approaches',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _sectionLabel(context, 'Study reminder'),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: _enabled,
                          onChanged: _setEnabled,
                          secondary: const Icon(
                            Icons.style_rounded,
                            color: AfriqColors.purple,
                          ),
                          title: const Text('Remind me when cards are due'),
                          subtitle: const Text(
                            'Only on days you actually have cards waiting',
                          ),
                        ),
                        if (_enabled) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.schedule_rounded),
                            title: const Text('Time'),
                            trailing: Text(
                              _time.format(context),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AfriqColors.purple,
                              ),
                            ),
                            onTap: _pickTime,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (_permissionDenied) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AfriqColors.goldSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.notifications_off_rounded,
                            size: 18,
                            color: AfriqColors.goldInk,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Your phone blocked notifications for AFRIQ. Turn '
                              'them on in your phone settings, then come back '
                              'here.',
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: AfriqColors.goldInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AfriqColors.purpleSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 18,
                          color: AfriqColors.purple,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Spaced repetition decides when a card comes back. '
                            'On days nothing is due you get no reminder — that '
                            'is the system working, not a fault.',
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
              ),
      ),
    );
  }
}
