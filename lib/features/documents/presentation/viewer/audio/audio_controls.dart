import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/audio/audio_playback.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../video/video_scrubber.dart';
import '../common/media_clock.dart';

class AudioRoundButton extends StatelessWidget {
  const AudioRoundButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  static const size = 52.0;

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return AppTappable(
      semanticsLabel: label,
      onPressed: onPressed,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: palette.sheet,
          borderRadius: context.tokens.radii.pill,
          border: Border.all(color: palette.rule),
        ),
        child: Icon(icon, size: 22, color: palette.ink),
      ),
    );
  }
}

class AudioHeader extends StatelessWidget {
  const AudioHeader({
    required this.file,
    required this.duration,
    required this.onBack,
    required this.onMore,
    super.key,
  });

  final DocumentFile file;
  final Duration? duration;
  final VoidCallback onBack;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final onMore = this.onMore;
    return Row(
      spacing: AppSpacing.sm,
      children: [
        AudioRoundButton(
          icon: AppIcons.arrowLeft,
          label: l10n.goBack,
          onPressed: onBack,
        ),
        Expanded(
          child: Container(
            height: AudioRoundButton.size,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: BoxDecoration(
              color: palette.sheet,
              borderRadius: context.tokens.radii.pill,
              border: Border.all(color: palette.rule),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  file.name,
                  variant: AppTextVariant.item,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                AppText(
                  [file.formatLabel, ?duration?.clock].join(' · '),
                  variant: AppTextVariant.meta,
                  color: palette.ink2,
                ),
              ],
            ),
          ),
        ),
        if (onMore != null)
          AudioRoundButton(
            icon: AppIcons.ellipsisVertical,
            label: l10n.videoMore,
            onPressed: onMore,
          )
        else
          const SizedBox.square(dimension: AudioRoundButton.size),
      ],
    );
  }
}

class AudioTimeline extends StatelessWidget {
  const AudioTimeline({required this.playback, super.key});

  final AudioPlayback playback;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final duration = playback.duration;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        VideoScrubber(
          fraction: playback.fraction,
          buffered: 0,
          color: palette.ink,
          trackColor: palette.shadeStrong,
          bufferedColor: palette.shadeStrong,
          semanticsLabel: l10n.videoTimeOf(
            playback.position.clock,
            duration.clock,
          ),
          onSeek: (fraction) => playback.seekTo(duration * fraction),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AppText(playback.position.clock, variant: AppTextVariant.meta),
            AppText(
              '−${playback.remaining.clock}',
              variant: AppTextVariant.meta,
              color: palette.ink2,
            ),
          ],
        ),
      ],
    );
  }
}

class AudioTransport extends StatelessWidget {
  const AudioTransport({
    required this.playing,
    required this.speed,
    required this.onToggle,
    required this.onSeekBack,
    required this.onSeekForward,
    required this.onSpeed,
    required this.onShare,
    super.key,
  });

  static const _playSize = 76.0;
  static const _sideWidth = 56.0;
  static const _chipHeight = 36.0;
  static const _fullWidth =
      _sideWidth * 2 + _SeekButton.size * 2 + _playSize + AppSpacing.lg * 2;
  static const _minScale = 0.7;

  final bool playing;
  final String speed;
  final VoidCallback? onToggle;
  final VoidCallback? onSeekBack;
  final VoidCallback? onSeekForward;
  final VoidCallback? onSpeed;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _buildRow(
      context,
      (constraints.maxWidth / _fullWidth).clamp(_minScale, 1.0),
    ),
  );

  Widget _buildRow(BuildContext context, double scale) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    return Row(
      children: [
        AppTappable(
          semanticsLabel: l10n.videoSpeed,
          onPressed: onSpeed,
          child: Container(
            width: _sideWidth * scale,
            height: _chipHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: context.tokens.radii.pill,
              border: Border.all(color: palette.rule),
            ),
            child: AppText(speed, variant: AppTextVariant.meta),
          ),
        ),
        const Spacer(),
        _SeekButton(
          icon: AppIcons.rotateCcw,
          label: l10n.videoSeekBack,
          scale: scale,
          onPressed: onSeekBack,
        ),
        SizedBox(width: AppSpacing.lg * scale),
        AppTappable(
          semanticsLabel: playing ? l10n.videoPause : l10n.videoPlay,
          onPressed: onToggle,
          child: Container(
            width: _playSize * scale,
            height: _playSize * scale,
            decoration: BoxDecoration(
              color: palette.ink,
              borderRadius: context.tokens.radii.pill,
            ),
            child: Icon(
              playing ? AppIcons.pause : AppIcons.play,
              size: 30 * scale,
              color: palette.onInk,
            ),
          ),
        ),
        SizedBox(width: AppSpacing.lg * scale),
        _SeekButton(
          icon: AppIcons.rotateCw,
          label: l10n.videoSeekForward,
          scale: scale,
          onPressed: onSeekForward,
        ),
        const Spacer(),
        SizedBox(
          width: _sideWidth * scale,
          child: AppIconButton(
            icon: AppIcons.share2,
            semanticsLabel: l10n.pdfMenuShare,
            color: palette.ink2,
            onPressed: onShare,
          ),
        ),
      ],
    );
  }
}

class _SeekButton extends StatelessWidget {
  const _SeekButton({
    required this.icon,
    required this.label,
    required this.scale,
    required this.onPressed,
  });

  static const size = 56.0;
  static const _iconSize = 34.0;
  static const _badge = 10.0;

  final IconData icon;
  final String label;
  final double scale;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return AppTappable(
      semanticsLabel: label,
      onPressed: onPressed,
      child: SizedBox.square(
        dimension: size * scale,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: _iconSize * scale, color: palette.ink),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${AudioPlayback.seekStep.inSeconds}',
                style: AppTextStyles.meta.copyWith(
                  fontSize: _badge,
                  fontWeight: FontWeight.w600,
                  color: palette.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
