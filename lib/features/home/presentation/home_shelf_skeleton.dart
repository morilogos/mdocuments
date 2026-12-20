import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

class HomeShelfSkeleton extends StatelessWidget {
  const HomeShelfSkeleton({super.key});

  static const _count = 4;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          for (var i = 0; i < _count; i++) const _DocumentCardSkeleton(),
        ],
      ),
    ),
  );
}

class _DocumentCardSkeleton extends StatelessWidget {
  const _DocumentCardSkeleton();

  static const _width = 112.0;

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: _width,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        AppSkeleton(width: _width, height: _width / AppPageRatio.widthToHeight),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            AppSkeleton(width: _width, height: 12),
            AppSkeleton(width: 72, height: 12),
            AppSkeleton(width: 48, height: 10),
          ],
        ),
      ],
    ),
  );
}
