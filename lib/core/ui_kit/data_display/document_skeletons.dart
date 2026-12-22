import 'package:flutter/widgets.dart';

import '../feedback/skeleton.dart';
import '../layout/divider.dart';
import '../theme/app_tokens.dart';
import '../tokens/app_spacing.dart';
import 'document_tiles.dart';

final class _SkeletonPattern {
  const _SkeletonPattern._();

  static const _phaseStep = 0.07;
  static const _phaseSpan = 0.6;
  static const _titles = [0.72, 0.54, 0.8, 0.62, 0.46, 0.7, 0.58, 0.76];
  static const _metas = [0.74, 0.58, 0.82, 0.64, 0.5, 0.7, 0.6, 0.78];

  static double phase(int index) => (index * _phaseStep) % _phaseSpan;

  static double title(int index) => _titles[index % _titles.length];

  static double meta(int index) => _metas[index % _metas.length];
}

class _Bar extends StatelessWidget {
  const _Bar({required this.height, this.widthFactor = 1});

  final double height;
  final double widthFactor;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: widthFactor,
    child: Container(
      height: height,
      decoration: BoxDecoration(
        color: context.tokens.palette.shade,
        borderRadius: context.tokens.radii.xs,
      ),
    ),
  );
}

class _BadgeGhost extends StatelessWidget {
  const _BadgeGhost.filled() : filled = true, size = const Size(32, 18);

  const _BadgeGhost.outlined() : filled = false, size = const Size(30, 16);

  final bool filled;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final shade = tokens.palette.shade;
    return Container(
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        color: filled ? shade : null,
        border: filled ? null : Border.all(color: shade),
        borderRadius: tokens.radii.xs,
      ),
    );
  }
}

class AppDocumentRowSkeleton extends StatelessWidget {
  const AppDocumentRowSkeleton({this.index = 0, super.key});

  final int index;

  @override
  Widget build(BuildContext context) => AppPulse(
    phase: _SkeletonPattern.phase(index),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppDocumentRow.minHeight),
      child: Padding(
        padding: AppDocumentRow.padding,
        child: Row(
          spacing: AppSpacing.md,
          children: [
            SizedBox(
              width: AppDocumentRow.thumbWidth,
              child: AppPageThumbnail(borderRadius: context.tokens.radii.xs),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 9,
                children: [
                  _Bar(height: 12, widthFactor: _SkeletonPattern.title(index)),
                  Row(
                    spacing: 6,
                    children: [
                      const _BadgeGhost.outlined(),
                      Expanded(
                        child: _Bar(
                          height: 9,
                          widthFactor: _SkeletonPattern.meta(index),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class AppDocumentCardSkeleton extends StatelessWidget {
  const AppDocumentCardSkeleton({this.index = 0, super.key});

  final int index;

  @override
  Widget build(BuildContext context) => AppPulse(
    phase: _SkeletonPattern.phase(index),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        const Stack(
          children: [
            AppPageThumbnail(),
            PositionedDirectional(
              start: 6,
              top: 6,
              child: _BadgeGhost.filled(),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 7,
          children: [
            const _Bar(height: 12),
            _Bar(height: 12, widthFactor: _SkeletonPattern.title(index)),
            const SizedBox(height: 2),
            _Bar(height: 9, widthFactor: _SkeletonPattern.meta(index) / 2),
          ],
        ),
      ],
    ),
  );
}

class AppDocumentRowSkeletonList extends StatelessWidget {
  const AppDocumentRowSkeletonList({required this.count, super.key});

  final int count;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var index = 0; index < count; index++) ...[
        if (index > 0) const AppDivider(indent: AppDocumentRow.dividerIndent),
        AppDocumentRowSkeleton(index: index),
      ],
    ],
  );
}
