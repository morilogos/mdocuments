import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/controllers/video_playback_controller.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'video_style.dart';

class VideoGestureLayer extends StatefulWidget {
  const VideoGestureLayer({
    required this.playback,
    required this.onTap,
    required this.onSeekStart,
    super.key,
  });

  static const _fullSwipe = Duration(seconds: 90);
  static const _badgeFor = Duration(milliseconds: 650);

  final VideoPlaybackController playback;
  final VoidCallback onTap;
  final VoidCallback onSeekStart;

  @override
  State<VideoGestureLayer> createState() => _VideoGestureLayerState();
}

class _VideoGestureLayerState extends State<VideoGestureLayer> {
  Offset? _doubleTapAt;
  int _tapSide = 0;
  Timer? _badgeTimer;
  Duration? _swipeFrom;
  Duration _swipeOffset = Duration.zero;

  VideoPlaybackController get _playback => widget.playback;

  void _onDoubleTap(double width) {
    final at = _doubleTapAt;
    if (at == null) return;
    final side = at.dx < width / 2 ? -1 : 1;
    unawaited(_playback.seekBy(VideoPlaybackController.seekStep * side));
    _badgeTimer?.cancel();
    setState(() => _tapSide = side);
    _badgeTimer = Timer(VideoGestureLayer._badgeFor, () {
      if (mounted) setState(() => _tapSide = 0);
    });
  }

  void _onSwipeStart() {
    widget.onSeekStart();
    setState(() {
      _swipeFrom = _playback.position;
      _swipeOffset = Duration.zero;
    });
  }

  void _onSwipeUpdate(double dx, double width) {
    if (_swipeFrom == null || width <= 0) return;
    final span = _playback.duration < VideoGestureLayer._fullSwipe
        ? _playback.duration
        : VideoGestureLayer._fullSwipe;
    setState(() => _swipeOffset += span * (dx / width));
  }

  void _onSwipeEnd() {
    final target = _swipeTarget;
    setState(() => _swipeFrom = null);
    if (target != null) unawaited(_playback.seekTo(target));
  }

  Duration? get _swipeTarget {
    final from = _swipeFrom;
    if (from == null) return null;
    final target = from + _swipeOffset;
    if (target < Duration.zero) return Duration.zero;
    return target > _playback.duration ? _playback.duration : target;
  }

  @override
  void dispose() {
    _badgeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onDoubleTapDown: (details) => _doubleTapAt = details.localPosition,
        onDoubleTap: () => _onDoubleTap(width),
        onHorizontalDragStart: (_) => _onSwipeStart(),
        onHorizontalDragUpdate: (details) =>
            _onSwipeUpdate(details.delta.dx, width),
        onHorizontalDragEnd: (_) => _onSwipeEnd(),
        onHorizontalDragCancel: () => setState(() => _swipeFrom = null),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_tapSide != 0) _SeekRipple(side: _tapSide),
            if (_swipeTarget case final target?)
              Center(
                child: _SeekBubble(
                  target: target,
                  offset: target - _swipeFrom!,
                  total: _playback.duration,
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _SeekRipple extends StatelessWidget {
  const _SeekRipple({required this.side});

  static const _widthFactor = 0.42;

  final int side;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final seconds = VideoPlaybackController.seekStep.inSeconds;
    final left = side < 0;
    final radius = Radius.circular(MediaQuery.sizeOf(context).height);
    return Align(
      alignment: left ? Alignment.centerLeft : Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: _widthFactor,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: VideoStyle.ripple,
            borderRadius: left
                ? BorderRadius.horizontal(right: radius)
                : BorderRadius.horizontal(left: radius),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.xs,
              children: [
                Icon(
                  left ? AppIcons.rotateCcw : AppIcons.rotateCw,
                  color: VideoStyle.ink,
                ),
                AppText(
                  '${left ? '−' : '+'}${l10n.videoSeekBadge('$seconds')}',
                  variant: AppTextVariant.item,
                  color: VideoStyle.ink,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SeekBubble extends StatelessWidget {
  const _SeekBubble({
    required this.target,
    required this.offset,
    required this.total,
  });

  static const _radius = 20.0;

  final Duration target;
  final Duration offset;
  final Duration total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sign = offset.isNegative ? '−' : '+';
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      decoration: VideoStyle.glassDecoration(BorderRadius.circular(_radius)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppText(
            target.clock,
            variant: AppTextVariant.display,
            color: VideoStyle.ink,
          ),
          AppText(
            l10n.videoSeekOffset('$sign${offset.abs().clock}', total.clock),
            variant: AppTextVariant.meta,
            color: VideoStyle.inkMuted,
          ),
        ],
      ),
    );
  }
}
