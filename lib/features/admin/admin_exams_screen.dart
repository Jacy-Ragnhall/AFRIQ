import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/exam_type.dart';
import '../common/afriq_surfaces.dart';

/// Super-admin console for the examination list.
///
/// Every action is re-checked as super-admin by the database (row-level
/// security on `exam_types`), so this UI only decides what to show.
class AdminExamsScreen extends ConsumerWidget {
  const AdminExamsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(examTypesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Manage exams')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, ref, null, async.value ?? const []),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New exam'),
      ),
      body: AfriqCanvas(
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(examTypesProvider),
          child: switch (async) {
            AsyncData(:final value) => ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: value.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _ExamRow(
                  type: value[i],
                  onEdit: () => _edit(context, ref, value[i], value),
                  onToggle: (active) => _toggle(context, ref, value[i], active),
                ),
              ),
            AsyncError(:final error) => _Error(message: '$error'),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }

  /// Opens the add/edit sheet and upserts the result. A null [existing] means
  /// a new exam; [all] is passed through so the sheet can enforce a unique id
  /// and pick the next sort position.
  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    ExamType? existing,
    List<ExamType> all,
  ) async {
    final result = await showModalBottomSheet<ExamType>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ExamEditSheet(existing: existing, all: all),
    );
    if (result == null) return;

    final repo = ref.read(examTypeRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.upsert(result);
      ref.invalidate(examTypesProvider);
    } catch (e) {
      if (context.mounted) _snack(context, 'Could not save: $e');
    }
  }

  /// Flips an exam's visibility to students. Hiding is preferred over deleting
  /// so past papers already tagged to the exam keep their reference.
  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    ExamType type,
    bool active,
  ) async {
    final repo = ref.read(examTypeRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.setActive(type.wire, active: active);
      ref.invalidate(examTypesProvider);
    } catch (e) {
      if (context.mounted) _snack(context, 'Could not update: $e');
    }
  }

  void _snack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _ExamRow extends StatelessWidget {
  const _ExamRow({
    required this.type,
    required this.onEdit,
    required this.onToggle,
  });

  final ExamType type;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(
          type.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: type.active ? context.inkColor : context.inkMutedColor,
          ),
        ),
        subtitle: Text('${type.shortLabel} · ${type.wire}'),
        onTap: onEdit,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(value: type.active, onChanged: onToggle),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet for creating or editing one exam type.
///
/// The wire id is derived from the name only when creating: an existing exam
/// keeps its id so past papers already keyed to it are not orphaned. The
/// full list is needed to reject a duplicate id and to place a new exam last.
class _ExamEditSheet extends StatefulWidget {
  const _ExamEditSheet({required this.existing, required this.all});

  final ExamType? existing;
  final List<ExamType> all;

  @override
  State<_ExamEditSheet> createState() => _ExamEditSheetState();
}

class _ExamEditSheetState extends State<_ExamEditSheet> {
  late final _label = TextEditingController(text: widget.existing?.label ?? '');
  late final _short =
      TextEditingController(text: widget.existing?.shortLabel ?? '');
  late bool _active = widget.existing?.active ?? true;
  String? _error;

  bool get _editing => widget.existing != null;

  @override
  void dispose() {
    _label.dispose();
    _short.dispose();
    super.dispose();
  }

  /// A stable id from a label: lower-case, non-alphanumerics to underscores.
  String _slug(String label) => label
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');

  void _save() {
    final label = _label.text.trim();
    final short = _short.text.trim();
    if (label.isEmpty || short.isEmpty) {
      setState(() => _error = 'Enter a name and a short name.');
      return;
    }

    final String wire;
    if (_editing) {
      wire = widget.existing!.wire;
    } else {
      wire = _slug(label);
      if (wire.isEmpty) {
        setState(() => _error = 'That name has no usable letters.');
        return;
      }
      if (widget.all.any((t) => t.wire == wire)) {
        setState(() => _error = 'An exam with a similar name already exists.');
        return;
      }
    }

    // New exams sort after the current highest, so they land at the end.
    final maxOrder = widget.all.fold<int>(
      0,
      (m, t) => t.sortOrder > m ? t.sortOrder : m,
    );

    Navigator.of(context).pop(
      ExamType(
        wire: wire,
        label: label,
        shortLabel: short,
        sortOrder: widget.existing?.sortOrder ?? maxOrder + 10,
        active: _active,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + viewInsets),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _editing ? 'Edit exam' : 'New exam',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _label,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                hintText: 'e.g. ENS — École Normale Supérieure',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _short,
              decoration: const InputDecoration(
                labelText: 'Short name',
                hintText: 'e.g. ENS',
              ),
            ),
            if (_editing) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Shown to students'),
                subtitle: const Text('Turn off to hide without deleting'),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: Text(_editing ? 'Save changes' : 'Add exam'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 100),
        Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Could not load exams.\n$message',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.inkMutedColor),
          ),
        ),
      ],
    );
  }
}
