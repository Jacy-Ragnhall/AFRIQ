import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/exam_type.dart';
import '../../l10n/app_localizations.dart';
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
  String _examWire = 'gce_a';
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
          examType: _examWire,
        );

    if (mounted) Navigator.of(context).pop(notebook.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final examTypes = (ref.watch(examTypesProvider).value ?? ExamType.builtIns)
        .where((t) => t.active)
        .toList();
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
              Text(l10n.newNotebook, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                l10n.nbcOneNotebookPerSubject,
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
                decoration: InputDecoration(
                  labelText: l10n.nbcTitleLabel,
                  hintText: l10n.nbcTitleHint,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _subjectController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: l10n.nbcSubjectLabel,
                  hintText: l10n.nbcSubjectHint,
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 20),
              Text(l10n.nbcExam, style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in examTypes)
                    ChoiceChip(
                      label: Text(type.shortLabel),
                      selected: _examWire == type.wire,
                      onSelected: (_) => setState(() => _examWire = type.wire),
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
                      : Text(l10n.nbcCreateNotebook),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
