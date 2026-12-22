import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

class HomeShelfSkeleton extends StatelessWidget {
  const HomeShelfSkeleton({super.key});

  static const _count = 4;
  static const _cardWidth = 112.0;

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
          for (var index = 0; index < _count; index++)
            SizedBox(
              width: _cardWidth,
              child: AppDocumentCardSkeleton(index: index),
            ),
        ],
      ),
    ),
  );
}
