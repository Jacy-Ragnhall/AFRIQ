import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/text_extraction_service.dart';
import 'source_actions.dart';

/// What the student picked in the add-source sheet.
enum _AddSourceChoice { files, link, text }

/// Shows the "add source" chooser and carries out the choice.
///
/// The sheet only *reports* the choice; the work happens here, against the
/// caller's context. Acting on the sheet's own context after popping it
/// would use a deactivated element â€” dialogs would throw and snack bars
/// would silently never appear.
Future<void> showAddSourceSheet(
  BuildContext context,
  WidgetRef ref,
  String notebookId,
) async {
  final choice = await showModalBottomSheet<_AddSourceChoice>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _AddSourceSheet(),
  );

  if (choice == null || !context.mounted) return;

  switch (choice) {
    case _AddSourceChoice.files:
      await _addFiles(context, ref, notebookId);
    case _AddSourceChoice.link:
      await _promptForLink(context, ref, notebookId);
    case _AddSourceChoice.text:
      await _promptForText(context, ref, notebookId);
  }
}

Future<void> _addFiles(
  BuildContext context,
  WidgetRef ref,
  String notebookId,
) async {
  final count = await ref.read(sourceActionsProvider).addFiles(notebookId);

  if (count > 0 && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added $count ${count == 1 ? 'file' : 'files'}'),
      ),
    );
  }
}

Future<void> _promptForLink(
  BuildContext context,
  WidgetRef ref,
  String notebookId,
) async {
  final controller = TextEditingController();

  final url = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Add a link'),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.url,
        decoration: const InputDecoration(hintText: 'example.com/article'),
        onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          child: const Text('Add'),
        ),
      ],
    ),
  );
  controller.dispose();

  if (url == null || url.trim().isEmpty) return;

  // Fire and forget: the source row appears immediately in the extracting
  // state and updates itself when the fetch finishes.
  unawaited(ref.read(sourceActionsProvider).addLink(notebookId, url.trim()));
}

Future<void> _promptForText(
  BuildContext context,
  WidgetRef ref,
  String notebookId,
) async {
  final titleController = TextEditingController();
  final bodyController = TextEditingController();

  final saved = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Paste your notes'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bodyController,
              autofocus: true,
              maxLines: 8,
              minLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Paste or type your notes hereâ€¦',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Save'),
        ),
      ],
    ),
  );

  final title = titleController.text;
  final body = bodyController.text;
  titleController.dispose();
  bodyController.dispose();

  if (saved != true || body.trim().isEmpty) return;

  unawaited(
    ref.read(sourceActionsProvider).addText(
          notebookId,
          title: title,
          body: body,
        ),
  );
}

class _AddSourceSheet extends StatelessWidget {
  const _AddSourceSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add a source', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  'AFRIQ reads it once and keeps it on this device.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Option(
            icon: Icons.upload_file_rounded,
            title: 'Upload files',
            subtitle: 'PDF, Word, text or markdown',
            onTap: () => Navigator.of(context).pop(_AddSourceChoice.files),
          ),
          _Option(
            icon: Icons.link_rounded,
            title: 'Paste a link',
            subtitle: 'A web page or article',
            onTap: () => Navigator.of(context).pop(_AddSourceChoice.link),
          ),
          _Option(
            icon: Icons.edit_note_rounded,
            title: 'Type or paste text',
            subtitle: 'Your own notes',
            onTap: () => Navigator.of(context).pop(_AddSourceChoice.text),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Supported files: '
              '${TextExtractionService.supportedExtensions.map((e) => '.$e').join(', ')}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      leading: Container(
        height: 42,
        width: 42,
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          size: 21,
          color: theme.colorScheme.onPrimaryContainer,
        ),
      ),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
