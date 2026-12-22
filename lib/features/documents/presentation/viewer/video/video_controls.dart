import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/controllers/video_playback_controller.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'video_scrubber.dart';
import 'video_style.dart';

class VideoGlassButton extends StatelessWidget {
  const VideoGlassButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => AppTappable(
    semanticsLabel: label,
    onPressed: onPressed,
    child: Container(
      width: VideoStyle.controlSize,
      height: VideoStyle.controlSize,
      decoration: VideoStyle.glassDecoration(
        BorderRadius.circular(VideoStyle.controlSize),
      ),
      child: Icon(icon, size: VideoStyle.iconSize, color: VideoStyle.ink),
    ),
  );
}

class VideoTopBar extends StatelessWidget {
  const VideoTopBar({
    required this.file,
    required this.duration,
    required this.onBack,
    required this.onMore,
    super.key,
  });

  final DocumentFile file;
  final Duration? duration;
  final VoidCallback onBack;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      spacing: AppSpacing.sm,
      children: [
        VideoGlassButton(
          icon: AppIcons.arrowLeft,
          label: l10n.goBack,
          onPressed: onBack,
        ),
        Expanded(
          child: Container(
            height: VideoStyle.controlSize,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: VideoStyle.glassDecoration(
              BorderRadius.circular(VideoStyle.controlSize),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  file.name,
                  variant: AppTextVariant.item,
                  color: VideoStyle.ink,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                AppText(
                  [file.formatLabel, ?duration?.clock].join(' · '),
                  variant: AppTextVariant.meta,
                  color: VideoStyle.inkMuted,
                ),
              ],
            ),
          ),
        ),
        VideoGlassButton(
          icon: AppIcons.ellipsisVertical,
          label: l10n.videoMore,
          onPressed: onMore,
        ),
      ],
    );
  }
}

class VideoBottomBar extends StatelessWidget {
  const VideoBottomBar({
    required this.playback,
    required this.onRotate,
    required this.onSpeed,
    required this.onInteraction,
    super.key,
  });

  static const _radius = 28.0;
  static const _seekIcon = 30.0;
  static const _seekLabel = 9.0;

  final VideoPlaybackController playback;
  final VoidCallback onRotate;
  final VoidCallback onSpeed;
  final VoidCallback onInteraction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final value = playback.value;
    final duration = playback.duration;
    final buffered = value.buffered.isEmpty || duration <= Duration.zero
        ? 0.0
        : value.buffered.last.end.inMilliseconds / duration.inMilliseconds;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      decoration: VideoStyle.glassDecoration(BorderRadius.circular(_radius)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xs,
        children: [
          Row(
            spacing: AppSpacing.md,
            children: [
              AppText(
                playback.position.clock,
                variant: AppTextVariant.meta,
                color: VideoStyle.ink,
              ),
              Expanded(
                child: VideoScrubber(
                  fraction: playback.fraction,
                  buffered: buffered,
                  semanticsLabel: l10n.videoTimeOf(
                    playback.position.clock,
                    duration.clock,
                  ),
                  onPreview: (_) => onInteraction(),
                  onSeek: (fraction) => playback.seekTo(duration * fraction),
                ),
              ),
              AppText(
                duration.clock,
                variant: AppTextVariant.meta,
                color: VideoStyle.inkMuted,
              ),
            ],
          ),
          Row(
            children: [
              _PlainButton(
                label: l10n.videoRotate,
                onPressed: onRotate,
                child: const Icon(
                  AppIcons.rotateScreen,
                  size: VideoStyle.iconSize,
                  color: VideoStyle.ink,
                ),
              ),
              const Spacer(),
              _SeekButton(
                icon: AppIcons.rotateCcw,
                label: l10n.videoSeekBack,
                onPressed: () =>
                    playback.seekBy(-VideoPlaybackController.seekStep),
              ),
              const SizedBox(width: AppSpacing.lg),
              AppTappable(
                semanticsLabel: value.isPlaying
                    ? l10n.videoPause
                    : l10n.videoPlay,
                onPressed: playback.togglePlay,
                child: Container(
                  width: VideoStyle.playSize,
                  height: VideoStyle.playSize,
                  decoration: const BoxDecoration(
                    color: VideoStyle.ink,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    value.isPlaying ? AppIcons.pause : AppIcons.play,
                    color: VideoStyle.background,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              _SeekButton(
                icon: AppIcons.rotateCw,
                label: l10n.videoSeekForward,
                onPressed: () =>
                    playback.seekBy(VideoPlaybackController.seekStep),
              ),
              const Spacer(),
              _PlainButton(
                label: l10n.videoSpeed,
                onPressed: onSpeed,
                child: AppText(
                  playback.speed.label(Localizations.localeOf(context)),
                  variant: AppTextVariant.meta,
                  color: VideoStyle.ink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlainButton extends StatelessWidget {
  const _PlainButton({
    required this.label,
    required this.onPressed,
    required this.child,
  });

  final String label;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => AppTappable(
    semanticsLabel: label,
    onPressed: onPressed,
    child: SizedBox.square(
      dimension: VideoStyle.controlSize,
      child: Center(child: child),
    ),
  );
}

class _SeekButton extends StatelessWidget {
  const _SeekButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => _PlainButton(
    label: label,
    onPressed: onPressed,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Icon(icon, size: VideoBottomBar._seekIcon, color: VideoStyle.ink),
        Text(
          '${VideoPlaybackController.seekStep.inSeconds}',
          style: AppTextStyles.meta.copyWith(
            fontSize: VideoBottomBar._seekLabel,
            color: VideoStyle.ink,
          ),
        ),
      ],
    ),
  );
}
