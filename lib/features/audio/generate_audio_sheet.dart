import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/notebook.dart';
import '../../domain/services/ai_service.dart';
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

class _GenerateAudioSheet extends ConsumerStatefulWidget {
  const _GenerateAudioSheet({required this.notebook});

  final Notebook notebook;

  @override
  ConsumerState<_GenerateAudioSheet> createState() =>
      _GenerateAudioSheetState();
}

class _GenerateAudioSheetState extends ConsumerState<_GenerateAudioSheet> {
  int _minutes = 5;
  bool _generating = false;
  String? _error;

  Future<void> _generate() async {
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
        _error = 'Something went wrong generating this overview.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ai = ref.watch(aiServiceProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Make an audio overview', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'AFRIQ writes a spoken explainer and reads it to you. It works '
              'offline and costs no data to replay.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),

            if (!ai.isReal) ...[
              const SizedBox(height: 16),
              const OfflineNotice(
                message:
                    'This build has no AI key, so the script is assembled '
                    'offline straight from your sources. It is readable but '
                    'much flatter than an AI-written explainer.',
              ),
            ],

            const SizedBox(height: 24),
            Text('Roughly how long?', style: theme.textTheme.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final m in [3, 5, 10])
                  ChoiceChip(
                    label: Text('$m min'),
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
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text('Writing your scriptâ€¦'),
                        ],
                      )
                    : const Text('Generate overview'),
              ),
            ),
            if (_generating) ...[
              const SizedBox(height: 10),
              Text(
                'This can take up to a minute. Keep the app open.',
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
