import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/source.dart';
import '../../l10n/app_localizations.dart';
import 'source_actions.dart';

/// Shows the text AFRIQ extracted from a source.
///
/// Worth having early: when a generated quiz looks wrong, the first question
/// is always "what did it actually read?", and this answers it.
class SourceTextScreen extends ConsumerWidget {
  const SourceTextScreen({super.key, required this.source});

  final Source source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(source.title)),
      body: FutureBuilder<String?>(
        future: ref.read(sourceActionsProvider).readText(source.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          // A failed read (null) and a genuinely empty extraction look the
          // same to the student, so both land on the one fallback message.
          final text = snapshot.data;
          if (text == null || text.isEmpty) {
            return Center(child: Text(l10n.srcNoText));
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  l10n.srcExtractHelp,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SelectableText(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
              ),
            ],
          );
        },
      ),
    );
  }
}
