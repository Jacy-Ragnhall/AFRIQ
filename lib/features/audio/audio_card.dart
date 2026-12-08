import 'package:flutter/material.dart';

import '../../domain/models/audio_overview.dart';
import '../../l10n/app_localizations.dart';
import '../common/afriq_surfaces.dart';

/// One audio overview in a notebook's list.
class AudioCard extends StatelessWidget {
  const AudioCard({
    super.key,
    required this.overview,
    required this.onTap,
    required this.onDelete,
  });

  final AudioOverview overview;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const AfriqIconTile(
                icon: Icons.headphones_rounded,
                tone: TileTone.gold,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      overview.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _subtitle(l10n),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded, size: 20),
                tooltip: l10n.audioOptions,
                onPressed: () => _showOptions(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The "duration · parts" summary line, tagged as offline when the audio was
  /// generated on-device rather than from the cloud voice.
  String _subtitle(AppLocalizations l10n) {
    final parts = <String>[
      overview.durationLabel,
      l10n.audioParts(overview.segmentCount),
    ];
    if (overview.isOfflineGenerated) parts.add(l10n.audioOffline);
    return parts.join(' Â· ');
  }

  /// The overflow menu; today it only offers deleting the overview.
  void _showOptions(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: Text(l10n.audioDeleteOverview),
              onTap: () {
                Navigator.of(sheetContext).pop();
                onDelete();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
