import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../common/afriq_surfaces.dart';

/// Turn study reminders on, and pick when they arrive.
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = ref.read(reminderServiceProvider);
    final enabled = await service.isEnabled();
    final time = await service.reminderTime();
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _time = time;
      _loading = false;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Study reminders')),
      body: AfriqCanvas(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: _enabled,
                          onChanged: _setEnabled,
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
