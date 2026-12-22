import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/settings/data/app_settings.dart';

import 'document_grid.dart';

class DocumentListSkeleton extends StatelessWidget {
  const DocumentListSkeleton({
    required this.count,
    this.layout = DocumentsLayout.auto,
    super.key,
  });

  final int count;
  final DocumentsLayout layout;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: layout.useCardRow(context.screenSize)
        ? DocumentGrid(
            itemCount: count,
            fillRows: true,
            itemBuilder: (context, index) =>
                AppDocumentCardSkeleton(index: index),
          )
        : AppDocumentRowSkeletonList(count: count),
  );
}
