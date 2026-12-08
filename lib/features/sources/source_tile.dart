import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';
import '../../domain/models/source.dart';
import '../../l10n/app_localizations.dart';

/// One source row inside a notebook.
///
/// Doubles as a status line. While a source is still being read it shows a
/// spinner and is not tappable; a failed one shows the error inline with a
/// retry; a ready one opens on tap.
class SourceTile extends StatelessWidget {
  const SourceTile({
    super.key,
    required this.source,
    required this.onTap,
    required this.onDelete,
    required this.onRetry,
  });

  final Source source;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final failed = source.status == SourceStatus.failed;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: source.status == SourceStatus.ready ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatusIcon(source: source),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      source.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _Subtitle(source: source),
                    if (failed && source.errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.errorContainer
                              .withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          source.errorMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: onRetry,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(l10n.srcTryAgain),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded, size: 20),
                tooltip: l10n.srcOptions,
                onPressed: () => _showOptions(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The overflow menu; today it only offers removing the source.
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
              title: Text(l10n.srcRemoveSource),
              subtitle: Text(l10n.srcRemoveSourceSubtitle),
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

/// The leading glyph, which encodes the source's state: a spinner while it is
/// being read, an error mark if it failed, otherwise an icon for its kind.
class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.source});

  final Source source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (source.status == SourceStatus.extracting ||
        source.status == SourceStatus.pending) {
      return const SizedBox(
        height: 38,
        width: 38,
        child: Center(
          child: SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
        ),
      );
    }

    final failed = source.status == SourceStatus.failed;
    final (IconData icon, Color background, Color foreground) = failed
        ? (
            Icons.error_outline_rounded,
            theme.colorScheme.errorContainer,
            theme.colorScheme.onErrorContainer,
          )
        : switch (source.kind) {
            SourceKind.link => (
                Icons.link_rounded,
                AfriqColors.goldSoft,
                AfriqColors.goldInk,
              ),
            SourceKind.text => (
                Icons.notes_rounded,
                theme.colorScheme.primaryContainer,
                theme.colorScheme.onPrimaryContainer,
              ),
            SourceKind.file => (
                Icons.description_rounded,
                theme.colorScheme.primaryContainer,
                theme.colorScheme.onPrimaryContainer,
              ),
          };

    return Container(
      height: 38,
      width: 38,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 19, color: foreground),
    );
  }
}

/// The one-line status/summary under the title: a progress word while the
/// source is being read, or its size details once it is ready.
class _Subtitle extends StatelessWidget {
  const _Subtitle({required this.source});

  final Source source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final text = switch (source.status) {
      SourceStatus.pending => l10n.srcWaiting,
      SourceStatus.extracting => l10n.srcReadingText,
      SourceStatus.failed => l10n.srcCouldNotRead,
      SourceStatus.ready => _readySubtitle(l10n),
    };

    return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
  }

  /// Builds the "host · N words · size" summary shown once a source is ready.
  /// Each piece is optional, so only what applies to this source is joined in.
  String _readySubtitle(AppLocalizations l10n) {
    final parts = <String>[];

    if (source.kind == SourceKind.link && source.url != null) {
      final host = Uri.tryParse(source.url!)?.host;
      if (host != null && host.isNotEmpty) parts.add(host);
    }

    // Words read more naturally than a character count for a student
    // judging whether a source is substantial.
    final words = (source.charCount / 5.5).round();
    parts.add(words > 1200
        ? l10n.srcKiloWords((words / 1000).toStringAsFixed(1))
        : l10n.srcWords(words));

    if (source.sizeBytes != null && source.kind == SourceKind.file) {
      parts.add(_formatBytes(source.sizeBytes!));
    }

    return parts.join(' · ');
  }

  /// Human-readable file size (B / KB / MB).
  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
