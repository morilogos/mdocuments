import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

class AudioTitleSkeleton extends StatelessWidget {
  const AudioTitleSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const AppPulse(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.sm,
      children: [
        _Bar(widthFactor: 0.62, height: 18),
        _Bar(widthFactor: 0.4, height: 12),
      ],
    ),
  );
}

class AudioTimelineSkeleton extends StatelessWidget {
  const AudioTimelineSkeleton({super.key});

  static const _scrubberHeight = 28.0;
  static const _clockWidth = 48.0;

  @override
  Widget build(BuildContext context) => const AppPulse(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        SizedBox(
          height: _scrubberHeight,
          child: Center(child: _Bar(widthFactor: 1, height: 4)),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              width: _clockWidth,
              child: _Bar(widthFactor: 1, height: 12),
            ),
            SizedBox(
              width: _clockWidth,
              child: _Bar(widthFactor: 1, height: 12),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar({required this.widthFactor, required this.height});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: widthFactor,
    child: Container(
      height: height,
      decoration: BoxDecoration(
        color: context.tokens.palette.shade,
        borderRadius: context.tokens.radii.pill,
      ),
    ),
  );
}
