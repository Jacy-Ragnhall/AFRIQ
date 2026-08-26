import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/afriq_colors.dart';
import '../../domain/models/exam_target.dart';
import '../../app/providers.dart';
import '../../domain/models/exam_type.dart';

/// Loads and stores the student's target exam (one at a time), on the device.
class ExamCountdownController extends AsyncNotifier<ExamTarget?> {
  static const _trackKey = 'exam_target_track';
  static const _dateKey = 'exam_target_date';
  static const _labelKey = 'exam_target_label';

  @override
  Future<ExamTarget?> build() async {
    final prefs = await SharedPreferences.getInstance();
    final wire = prefs.getString(_trackKey);
    final dateStr = prefs.getString(_dateKey);
    if (wire == null || dateStr == null) return null;
    final date = DateTime.tryParse(dateStr);
    if (date == null) return null;
    return ExamTarget(
      examType: wire,
      date: date,
      label: prefs.getString(_labelKey),
    );
  }

  Future<void> setTarget(ExamTarget target) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_trackKey, target.examType);
    await prefs.setString(_dateKey, target.date.toIso8601String());
    final label = target.label?.trim();
    if (label != null && label.isNotEmpty) {
      await prefs.setString(_labelKey, label);
    } else {
      await prefs.remove(_labelKey);
    }
    state = AsyncData(target);
    await ref.read(notificationCoordinatorProvider).syncExam(target);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_trackKey);
    await prefs.remove(_dateKey);
    await prefs.remove(_labelKey);
    state = const AsyncData(null);
    await ref.read(notificationCoordinatorProvider).syncExam(null);
  }
}

final examCountdownProvider =
    AsyncNotifierProvider<ExamCountdownController, ExamTarget?>(
  ExamCountdownController.new,
);

/// The countdown hero on the Progress screen. Shows days-to-go once a target is
/// set, or a slim prompt to set one.
class ExamCountdownCard extends ConsumerWidget {
  const ExamCountdownCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = ref.watch(examCountdownProvider).value;

    if (target == null) {
      return _SetExamPrompt(onTap: () => showExamTargetSheet(context, ref));
    }
    return _CountdownView(
      target: target,
      onEdit: () => showExamTargetSheet(context, ref, existing: target),
    );
  }
}

class _SetExamPrompt extends StatelessWidget {
  const _SetExamPrompt({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AfriqColors.purpleSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.event_rounded, color: AfriqColors.purple),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Set your exam date',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AfriqColors.purple,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Count down to the big day and keep your prep on track.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: AfriqColors.purple.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AfriqColors.purple),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountdownView extends StatelessWidget {
  const _CountdownView({required this.target, required this.onEdit});

  final ExamTarget target;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final days = target.daysRemaining;
    final dateText = DateFormat('EEE d MMM yyyy').format(target.date);

    final (String big, String small) = switch (days) {
      _ when target.isPast => ('Done', 'Exam day has passed — set your next one.'),
      0 => ('Today', 'It\'s exam day. You\'ve got this.'),
      1 => ('1 day', 'to go · $dateText'),
      _ => ('$days days', 'to go · $dateText'),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AfriqColors.purpleField,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AfriqColors.liftedShadow,
      ),
      child: Row(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              gradient: AfriqColors.goldSweep,
              borderRadius: BorderRadius.circular(16),
              boxShadow: AfriqColors.goldShadow,
            ),
            child: const Icon(Icons.event_available_rounded,
                color: Colors.white, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  target.displayLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  big,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_rounded, size: 18, color: Colors.white),
            tooltip: 'Edit exam date',
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet to choose the exam and its date.
Future<void> showExamTargetSheet(
  BuildContext context,
  WidgetRef ref, {
  ExamTarget? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ExamTargetSheet(existing: existing),
  );
}

class _ExamTargetSheet extends ConsumerStatefulWidget {
  const _ExamTargetSheet({this.existing});

  final ExamTarget? existing;

  @override
  ConsumerState<_ExamTargetSheet> createState() => _ExamTargetSheetState();
}

class _ExamTargetSheetState extends ConsumerState<_ExamTargetSheet> {
  late String _examWire = widget.existing?.examType ?? 'gce_o';
  late DateTime? _date = widget.existing?.date;
  bool _saving = false;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 90)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3, now.month, now.day),
      helpText: 'Select your exam date',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final date = _date;
    if (date == null) return;
    setState(() => _saving = true);
    await ref.read(examCountdownProvider.notifier).setTarget(
          ExamTarget(examType: _examWire, date: date),
        );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _remove() async {
    await ref.read(examCountdownProvider.notifier).clear();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final dateText =
        _date == null ? 'Pick a date' : DateFormat('EEE d MMM yyyy').format(_date!);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + viewInsets),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your exam', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Pick the exam you are preparing for and its date.',
              style: TextStyle(fontSize: 13, color: context.inkMutedColor),
            ),
            const SizedBox(height: 18),
            Text('Exam', style: _labelStyle(context)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in (ref.watch(examTypesProvider).value ??
                        ExamType.builtIns)
                    .where((t) => t.active))
                  ChoiceChip(
                    label: Text(t.shortLabel),
                    selected: _examWire == t.wire,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _examWire = t.wire),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text('Date', style: _labelStyle(context)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _saving ? null : _pickDate,
              icon: const Icon(Icons.calendar_today_rounded, size: 18),
              label: Text(dateText),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: (_date == null || _saving) ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Save exam date'),
              ),
            ),
            if (widget.existing != null) ...[
              const SizedBox(height: 4),
              TextButton(
                onPressed: _saving ? null : _remove,
                child: Text(
                  'Remove exam date',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

TextStyle _labelStyle(BuildContext context) => TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: context.inkColor,
    );
