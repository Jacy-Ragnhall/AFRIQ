import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/exam_track.dart';
import 'notebook_actions.dart';

/// Shows the new-notebook sheet. Resolves to the new notebook's id, or null
/// if the student backed out.
Future<String?> showCreateNotebookSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _CreateNotebookSheet(),
  );
}

class _CreateNotebookSheet extends ConsumerStatefulWidget {
  const _CreateNotebookSheet();

  @override
  ConsumerState<_CreateNotebookSheet> createState() =>
      _CreateNotebookSheetState();
}

class _CreateNotebookSheetState extends ConsumerState<_CreateNotebookSheet> {
  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();
  ExamTrack _track = ExamTrack.gceAdvanced;
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_titleController.text.trim().isEmpty) return;
    setState(() => _saving = true);

    final notebook = await ref.read(notebookActionsProvider).create(
          title: _titleController.text,
          subject: _subjectController.text,
          examTrack: _track,
        );

    if (mounted) Navigator.of(context).pop(notebook.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Lift the sheet above the keyboard so the action button stays reachable.
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New notebook', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'One notebook per subject works best.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _titleController,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g. Pure Maths with Mechanics',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _subjectController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Subject (optional)',
                  hintText: 'e.g. Mathematics',
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 20),
              Text('Exam', style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final track in ExamTrack.values)
                    ChoiceChip(
                      label: Text(track.shortLabel),
                      selected: _track == track,
                      onSelected: (_) => setState(() => _track = track),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _titleController.text.trim().isEmpty || _saving
                      ? null
                      : _submit,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Create notebook'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
