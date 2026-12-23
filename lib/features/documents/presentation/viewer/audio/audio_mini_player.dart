import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/audio/audio_playback.dart';
import 'package:reader_documents/features/documents/application/audio/audio_track.dart';
import 'package:reader_documents/features/documents/application/audio_providers.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../actions/document_commands.dart';
import '../common/media_clock.dart';
import 'audio_cover.dart';

class AudioMiniPlayer extends ConsumerWidget {
  const AudioMiniPlayer({super.key});

  static const height = 64.0;
  static const gap = AppSpacing.sm;
  static const _maxWidth = 480.0;

  static bool showsFor(AudioPlayback playback) =>
      playback.track != null && !playback.failed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(audioPlaybackProvider);
    return ListenableBuilder(
      listenable: playback,
      builder: (context, _) {
        final track = playback.track;
        if (track == null || !showsFor(playback)) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            gap,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: _MiniCard(playback: playback, track: track),
            ),
          ),
        );
      },
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.playback, required this.track});

  static const _coverSize = 48.0;

  final AudioPlayback playback;
  final AudioTrack track;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final palette = tokens.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.sheet,
        borderRadius: tokens.radii.lg,
        border: Border.all(color: palette.rule),
        boxShadow: tokens.elevation.pop,
      ),
      child: ClipRRect(
        borderRadius: tokens.radii.lg,
        child: SizedBox(
          height: AudioMiniPlayer.height,
          child: Stack(
            children: [
              AppTappable(
                semanticsLabel: l10n.audioOpenPlayer,
                onPressed: () => DocumentCommands.open(context, track.file),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: Row(
                    spacing: AppSpacing.md,
                    children: [
                      SizedBox.square(
                        dimension: _coverSize,
                        child: AudioCover(
                          file: track.file,
                          borderRadius: tokens.radii.md,
                        ),
                      ),
                      Expanded(
                        child: _MiniTitle(playback: playback, track: track),
                      ),
                      const SizedBox(width: _MiniActions.width),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: AppSpacing.sm,
                top: 0,
                bottom: 0,
                child: _MiniActions(playback: playback),
              ),
              Positioned(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                bottom: AppSpacing.xs,
                child: _MiniProgress(fraction: playback.fraction),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniTitle extends StatelessWidget {
  const _MiniTitle({required this.playback, required this.track});

  final AudioPlayback playback;
  final AudioTrack track;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(
        track.title,
        variant: AppTextVariant.item,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      AppText(
        playback.ready
            ? '${playback.position.clock} / ${playback.duration.clock}'
            : track.file.formatLabel,
        variant: AppTextVariant.meta,
        color: context.tokens.palette.ink2,
      ),
    ],
  );
}

class _MiniActions extends StatelessWidget {
  const _MiniActions({required this.playback});

  static const _playSize = 44.0;
  static const _iconSize = 20.0;
  static const width = _playSize + AppIconButton.size;

  final AudioPlayback playback;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final palette = tokens.palette;
    final playing = playback.playing;
    return Row(
      children: [
        AppTappable(
          semanticsLabel: playing ? l10n.videoPause : l10n.videoPlay,
          onPressed: playback.ready ? playback.togglePlay : null,
          child: Container(
            width: _playSize,
            height: _playSize,
            decoration: BoxDecoration(
              color: palette.ink,
              borderRadius: tokens.radii.pill,
            ),
            child: Icon(
              playing ? AppIcons.pause : AppIcons.play,
              size: _iconSize,
              color: palette.onInk,
            ),
          ),
        ),
        AppIconButton(
          icon: AppIcons.x,
          semanticsLabel: l10n.audioStop,
          color: palette.ink2,
          onPressed: playback.stop,
        ),
      ],
    );
  }
}

class _MiniProgress extends StatelessWidget {
  const _MiniProgress({required this.fraction});

  static const _height = 3.0;

  final double fraction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ClipRRect(
      borderRadius: tokens.radii.pill,
      child: Container(
        height: _height,
        color: tokens.palette.shade,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: fraction,
          heightFactor: 1,
          child: ColoredBox(color: tokens.palette.ink),
        ),
      ),
    );
  }
}

class AudioMiniPlayerInset extends ConsumerWidget {
  const AudioMiniPlayerInset({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(audioPlaybackProvider);
    return ListenableBuilder(
      listenable: playback,
      child: child,
      builder: (context, child) {
        if (!AudioMiniPlayer.showsFor(playback)) return child!;
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            padding: media.padding.copyWith(
              bottom:
                  media.padding.bottom +
                  AudioMiniPlayer.height +
                  AudioMiniPlayer.gap,
            ),
          ),
          child: child!,
        );
      },
    );
  }
}
