import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/video/video_info.dart';

import 'video_style.dart';

class VideoPosterSkeleton extends StatelessWidget {
  const VideoPosterSkeleton({
    required this.info,
    required this.frame,
    super.key,
  });

  static const _dim = 0.35;
  static const _fallbackRatio = 16 / 9;

  final VideoInfo? info;
  final Uint8List? frame;

  @override
  Widget build(BuildContext context) {
    final info = this.info;
    final frame = this.frame;
    final ratio = info == null || info.height == 0
        ? _fallbackRatio
        : info.width / info.height;
    return Center(
      child: AspectRatio(
        aspectRatio: ratio,
        child: AppPulse(
          minOpacity: _dim,
          child: frame == null
              ? const ColoredBox(color: VideoStyle.track)
              : Opacity(
                  opacity: _dim,
                  child: AppMemoryImage(
                    frame,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
        ),
      ),
    );
  }
}

class VideoBottomBarSkeleton extends StatelessWidget {
  const VideoBottomBarSkeleton({super.key});

  static const _clockWidth = 40.0;
  static const _barHeight = 10.0;
  static const _trackHeight = 4.0;
  static const _scrubberHeight = 28.0;
  static const _sideControl = 24.0;
  static const _seekControl = 32.0;

  @override
  Widget build(BuildContext context) {
    final radii = context.tokens.radii;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      decoration: VideoStyle.glassDecoration(radii.lg),
      child: AppPulse(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.xs,
          children: [
            SizedBox(
              height: _scrubberHeight,
              child: Row(
                spacing: AppSpacing.md,
                children: [
                  _bar(radii, _clockWidth, _barHeight),
                  Expanded(child: _bar(radii, null, _trackHeight)),
                  _bar(radii, _clockWidth, _barHeight),
                ],
              ),
            ),
            Row(
              children: [
                _slot(_dot(radii, _sideControl)),
                const Spacer(),
                _slot(_dot(radii, _seekControl)),
                const SizedBox(width: AppSpacing.lg),
                _dot(radii, VideoStyle.playSize),
                const SizedBox(width: AppSpacing.lg),
                _slot(_dot(radii, _seekControl)),
                const Spacer(),
                _slot(_bar(radii, _sideControl, _barHeight)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _slot(Widget child) => SizedBox.square(
    dimension: VideoStyle.controlSize,
    child: Center(child: child),
  );

  Widget _bar(AppRadii radii, double? width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: VideoStyle.track,
      borderRadius: radii.pill,
    ),
  );

  Widget _dot(AppRadii radii, double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: VideoStyle.track,
      borderRadius: radii.pill,
    ),
  );
}
