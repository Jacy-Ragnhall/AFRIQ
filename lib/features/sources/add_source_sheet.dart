import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/text_extraction_service.dart';
import '../../l10n/app_localizations.dart';
import 'source_actions.dart';

/// What the student picked in the add-source sheet.
enum _AddSourceChoice { files, link, text }

/// Shows the "add source" chooser and carries out the choice.
///
/// The sheet only *reports* the choice; the work happens here, against the
/// caller's context. Acting on the sheet's own context after popping it
/// would use a deactivated element — dialogs would throw and snack bars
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

/// Runs the file picker and confirms how many files were imported.
///
/// The snack bar is suppressed when nothing was picked (count 0), so a
/// cancelled picker stays silent rather than claiming success.
Future<void> _addFiles(
  BuildContext context,
  WidgetRef ref,
  String notebookId,
) async {
  final count = await ref.read(sourceActionsProvider).addFiles(notebookId);

  if (count > 0 && context.mounted) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.srcAddedFiles(count)),
      ),
    );
  }
}

Future<void> _promptForLink(
  BuildContext context,
  WidgetRef ref,
  String notebookId,
) async {
  // The dialog owns its TextEditingController and disposes it in its own
  // State.dispose(). Disposing a controller here, right after showDialog
  // returns, would free it while the dialog is still animating out — the
  // TextField rebuilds mid-dismiss and touches a dead controller, which throws
  // "used after being disposed" and takes the whole screen down.
  final url = await showDialog<String>(
    context: context,
    builder: (_) => const _LinkDialog(),
  );

  if (url == null || url.trim().isEmpty || !context.mounted) return;

  // Fire and forget: the source row appears immediately in the extracting
  // state and updates itself when the fetch finishes. Confirm to the student
  // that something happened, since the new row lands at the end of the list
  // and may be below the fold — the file path shows the same reassurance.
  final l10n = AppLocalizations.of(context);
  unawaited(ref.read(sourceActionsProvider).addLink(notebookId, url.trim()));
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(l10n.srcReadingLink)),
  );
}

/// The "Add a link" dialog. A [StatefulWidget] so its controller lives exactly
/// as long as the dialog and is disposed only once the dismiss animation has
/// removed it from the tree.
class _LinkDialog extends StatefulWidget {
  const _LinkDialog();

  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      _controller.text = text;
      _controller.selection = TextSelection.collapsed(offset: text.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.srcAddLinkTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: InputDecoration(
              hintText: l10n.srcLinkHint,
              // An explicit paste button: on many Android keyboards a long-press
              // paste is fiddly, and this is the whole point of the feature.
              suffixIcon: IconButton(
                icon: const Icon(Icons.content_paste_rounded),
                tooltip: l10n.srcPaste,
                onPressed: _pasteFromClipboard,
              ),
            ),
            onSubmitted: (value) => Navigator.of(context).pop(value),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.srcLinkHelp,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(l10n.add),
        ),
      ],
    );
  }
}

Future<void> _promptForText(
  BuildContext context,
  WidgetRef ref,
  String notebookId,
) async {
  // Same lifecycle rule as the link dialog: the dialog owns its controllers so
  // they are not freed while it animates out. It returns the entered values,
  // not a bare bool, because the controllers no longer outlive the dialog here.
  final result = await showDialog<({String title, String body})>(
    context: context,
    builder: (_) => const _TextDialog(),
  );

  if (result == null || result.body.trim().isEmpty || !context.mounted) return;

  unawaited(
    ref.read(sourceActionsProvider).addText(
          notebookId,
          title: result.title,
          body: result.body,
        ),
  );
}

/// The "Paste your notes" dialog. Owns its controllers and disposes them in
/// [State.dispose], returning the typed values on save.
class _TextDialog extends StatefulWidget {
  const _TextDialog();

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.srcPasteNotesTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.srcTitleLabel),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bodyController,
              autofocus: true,
              maxLines: 8,
              minLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: l10n.srcNotesHint,
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            (title: _titleController.text, body: _bodyController.text),
          ),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// The chooser body: a title, the three source options, and a footer listing
/// the accepted file types. Each option pops the sheet with its choice; the
/// caller in [showAddSourceSheet] does the actual work.
class _AddSourceSheet extends StatelessWidget {
  const _AddSourceSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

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
                Text(l10n.srcAddSourceTitle,
                    style: theme.textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  l10n.srcAddSourceSubtitle,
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
            title: l10n.srcUploadFilesTitle,
            subtitle: l10n.srcUploadFilesSubtitle,
            onTap: () => Navigator.of(context).pop(_AddSourceChoice.files),
          ),
          _Option(
            icon: Icons.link_rounded,
            title: l10n.srcPasteLinkTitle,
            subtitle: l10n.srcPasteLinkSubtitle,
            onTap: () => Navigator.of(context).pop(_AddSourceChoice.link),
          ),
          _Option(
            icon: Icons.edit_note_rounded,
            title: l10n.srcTypeTextTitle,
            subtitle: l10n.srcTypeTextSubtitle,
            onTap: () => Navigator.of(context).pop(_AddSourceChoice.text),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              l10n.srcSupportedFiles(
                TextExtractionService.supportedExtensions
                    .map((e) => '.$e')
                    .join(', '),
              ),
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

/// One tappable row in the chooser: a rounded icon tile, a bold title, a
/// subtitle, and a chevron.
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
