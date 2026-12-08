import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../data/services/tts_service.dart';
import '../../domain/models/audio_overview.dart';
import '../../l10n/app_localizations.dart';
import '../common/afriq_surfaces.dart';
import 'audio_player_controller.dart';

/// Plays an audio overview, with the script visible and tappable.
///
/// The script stays on screen rather than being hidden behind a waveform: a
/// student who misses a sentence can read it, and one with no speech engine
/// can still use the overview.
class AudioPlayerScreen extends ConsumerStatefulWidget {
  const AudioPlayerScreen({
    super.key,
    required this.overviewId,
    required this.title,
  });

  final String overviewId;
  final String title;

  @override
  ConsumerState<AudioPlayerScreen> createState() => _AudioPlayerScreenState();
}

class _AudioPlayerScreenState extends ConsumerState<AudioPlayerScreen>
    with WidgetsBindingObserver {
  /// Captured in initState: reading a provider during dispose() is unsafe once
  /// the element is being torn down.
  late final TtsService _tts;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tts = ref.read(ttsServiceProvider);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Belt and braces alongside the controller's own auto-dispose: leaving
    // this screen must always silence the engine, even if the provider is kept
    // alive by something else.
    _tts.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Speech does not survive the app being backgrounded in any useful way —
    // it keeps talking with no way to stop it from the notification shade — so
    // it is paused instead of left running.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      ref.read(audioPlayerProvider(widget.overviewId).notifier).pause();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(audioPlayerProvider(widget.overviewId));
    final controller =
        ref.read(audioPlayerProvider(widget.overviewId).notifier);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (state.voices.length > 1)
            IconButton(
              icon: const Icon(Icons.record_voice_over_rounded, size: 20),
              tooltip: l10n.audioChangeVoice,
              onPressed: () => _showVoicePicker(context, state, controller),
            ),
        ],
      ),
      body: AfriqCanvas(
        child: switch (state) {
        AudioPlayerState(loading: true) =>
          const Center(child: CircularProgressIndicator()),
        AudioPlayerState(isEmpty: true) => const _EmptyScript(),
        _ => Column(
            children: [
              if (state.error != null) _EngineWarning(message: state.error!),
              Expanded(
                child: _ScriptList(
                  state: state,
                  onTapSegment: controller.seekTo,
                ),
              ),
              _PlayerControls(
                state: state,
                controller: controller,
              ),
            ],
          ),
        },
      ),
    );
  }

  void _showVoicePicker(
    BuildContext context,
    AudioPlayerState state,
    AudioPlayerController controller,
  ) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Text(
                l10n.audioNarrationVoice,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                l10n.audioVoicesInfo,
                style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                      color:
                          Theme.of(sheetContext).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
            // RadioGroup owns the selection in current Flutter; the per-tile
            // groupValue/onChanged pair is deprecated.
            RadioGroup<String>(
              groupValue: state.voice?.name,
              onChanged: (name) {
                if (name == null) return;
                final voice =
                    state.voices.firstWhere((v) => v.name == name);
                Navigator.of(sheetContext).pop();
                controller.setVoice(voice);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final voice in state.voices)
                    RadioListTile<String>(
                      value: voice.name,
                      title: Text(voice.label),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// The scrolling transcript. Each segment is tappable to seek playback to it.
class _ScriptList extends StatelessWidget {
  const _ScriptList({required this.state, required this.onTapSegment});

  final AudioPlayerState state;
  final void Function(int) onTapSegment;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: state.segments.length,
      itemBuilder: (context, i) {
        return _SegmentTile(
          segment: state.segments[i],
          isCurrent: i == state.index,
          isSpoken: i < state.index,
          onTap: () => onTapSegment(i),
        );
      },
    );
  }
}

/// One line of the transcript, styled by where playback has reached: the
/// current segment is highlighted, already-spoken ones fade, upcoming ones sit
/// at full contrast.
class _SegmentTile extends StatelessWidget {
  const _SegmentTile({
    required this.segment,
    required this.isCurrent,
    required this.isSpoken,
    required this.onTap,
  });

  final AudioSegment segment;
  final bool isCurrent;
  final bool isSpoken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: isCurrent
            ? theme.colorScheme.primaryContainer
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (segment.label != null) ...[
                  Text(
                    segment.label!.toUpperCase(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 10.5,
                      letterSpacing: 0.8,
                      color: isCurrent
                          ? theme.colorScheme.onPrimaryContainer
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  segment.text,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    height: 1.55,
                    // Already-played segments fade so the eye lands on the
                    // current one without it jumping around.
                    color: isCurrent
                        ? theme.colorScheme.onPrimaryContainer
                        : isSpoken
                            ? theme.colorScheme.onSurfaceVariant
                            : theme.colorScheme.onSurface,
                    fontWeight:
                        isCurrent ? FontWeight.w500 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The pinned bottom transport bar: progress, position readout, speed, and the
/// skip/play buttons. All of it disables together when the engine has errored.
class _PlayerControls extends StatelessWidget {
  const _PlayerControls({required this.state, required this.controller});

  final AudioPlayerState state;
  final AudioPlayerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final disabled = state.error != null;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            children: [
              LinearProgressIndicator(
                value: state.progress,
                minHeight: 3,
                borderRadius: BorderRadius.circular(999),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.audioSegmentPosition(state.index + 1, state.total),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  _SpeedButton(
                    speed: state.speed,
                    onChanged: disabled ? null : controller.setSpeed,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    iconSize: 30,
                    icon: const Icon(Icons.replay_rounded),
                    tooltip: l10n.audioStartOver,
                    onPressed: disabled ? null : controller.restart,
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    iconSize: 34,
                    icon: const Icon(Icons.skip_previous_rounded),
                    tooltip: l10n.audioPrevious,
                    onPressed: disabled || !state.hasPrevious
                        ? null
                        : controller.previous,
                  ),
                  const SizedBox(width: 8),
                  _PlayButton(
                    playing: state.playing,
                    onPressed: disabled ? null : controller.togglePlay,
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    iconSize: 34,
                    icon: const Icon(Icons.skip_next_rounded),
                    tooltip: l10n.audioNext,
                    onPressed:
                        disabled || !state.hasNext ? null : controller.next,
                  ),
                  const SizedBox(width: 8),
                  const SizedBox(width: 46), // balances the replay button
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.playing, required this.onPressed});

  final bool playing;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: onPressed == null
          ? theme.colorScheme.surfaceContainerHighest
          : theme.colorScheme.primary,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          height: 62,
          width: 62,
          child: Icon(
            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            size: 34,
            color: onPressed == null
                ? theme.colorScheme.onSurfaceVariant
                : theme.colorScheme.onPrimary,
          ),
        ),
      ),
    );
  }
}

/// Cycles through reading speeds. A single tappable chip rather than a slider,
/// because it is used mid-listen with one hand.
class _SpeedButton extends StatelessWidget {
  const _SpeedButton({required this.speed, required this.onChanged});

  final double speed;
  final void Function(double)? onChanged;

  static const List<double> _speeds = [0.75, 1, 1.25, 1.5];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return TextButton(
      onPressed: onChanged == null
          ? null
          : () {
              final i = _speeds.indexOf(speed);
              onChanged!(_speeds[(i + 1) % _speeds.length]);
            },
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      child: Text(
        l10n.audioSpeed(
          '${speed == speed.roundToDouble() ? speed.toInt() : speed}',
        ),
        style: theme.textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Shown when the device has no speech engine — the script is still readable.
class _EngineWarning extends StatelessWidget {
  const _EngineWarning({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      color: AfriqColors.goldSoft,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.volume_off_rounded,
            size: 18,
            color: AfriqColors.goldInk,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AfriqColors.goldInk,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyScript extends StatelessWidget {
  const _EmptyScript();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.headphones_outlined,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 14),
            Text(l10n.audioEmptyTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              l10n.audioEmptyMessage,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
