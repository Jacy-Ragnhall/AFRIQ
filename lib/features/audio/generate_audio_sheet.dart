import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/notebook.dart';
import '../../domain/services/ai_service.dart';
import '../../l10n/app_localizations.dart';
import '../common/offline_notice.dart';
import 'audio_actions.dart';
import 'audio_player_screen.dart';

/// Opens the generate-audio-overview flow.
Future<void> showGenerateAudioSheet(
  BuildContext context,
  Notebook notebook,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _GenerateAudioSheet(notebook: notebook),
  );
}

/// The bottom-sheet body: pick a length, then start generation.
class _GenerateAudioSheet extends ConsumerStatefulWidget {
  const _GenerateAudioSheet({required this.notebook});

  final Notebook notebook;

  @override
  ConsumerState<_GenerateAudioSheet> createState() =>
      _GenerateAudioSheetState();
}

class _GenerateAudioSheetState extends ConsumerState<_GenerateAudioSheet> {
  // Target length in minutes. Defaults to 5 — the middle of the three offered
  // choices.
  int _minutes = 5;
  bool _generating = false;
  // Last failure, shown inline under the length picker; null while clear.
  String? _error;

  /// Runs generation, then hands off to the player.
  ///
  /// On success the sheet closes and the audio player opens in its place, so
  /// the student never returns to this sheet for the run. An [AiException]
  /// already carries a student-readable message and is shown as-is; any other
  /// error falls back to a generic localized message.
  Future<void> _generate() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _generating = true;
      _error = null;
    });

    try {
      final overview = await ref
          .read(audioActionsProvider)
          .generate(widget.notebook, targetMinutes: _minutes);

      if (!mounted) return;
      Navigator.of(context).pop();
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AudioPlayerScreen(
            overviewId: overview.id,
            title: overview.title,
          ),
        ),
      );
    } on AiException catch (e) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _error = l10n.audioGenerateError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final ai = ref.watch(aiServiceProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.audioSheetTitle, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              l10n.audioSheetDescription,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),

            if (!ai.isReal) ...[
              const SizedBox(height: 16),
              OfflineNotice(
                message: l10n.audioOfflineNotice,
              ),
            ],

            const SizedBox(height: 24),
            Text(l10n.audioHowLong, style: theme.textTheme.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                // Three fixed lengths rather than a slider: the model only
                // hits the target word count roughly, so finer control would
                // promise a precision it can't keep.
                for (final m in [3, 5, 10])
                  ChoiceChip(
                    label: Text(l10n.audioMinutesShort(m)),
                    selected: _minutes == m,
                    onSelected: _generating
                        ? null
                        : (_) => setState(() => _minutes = m),
                  ),
              ],
            ),

            if (_error != null) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color:
                      theme.colorScheme.errorContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                    height: 1.4,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _generating ? null : _generate,
                child: _generating
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 12),
                          Text(l10n.audioWritingScript),
                        ],
                      )
                    : Text(l10n.audioGenerateOverview),
              ),
            ),
            if (_generating) ...[
              const SizedBox(height: 10),
              Text(
                l10n.audioGenerateHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
