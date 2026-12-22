import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

class DocumentGrid extends StatelessWidget {
  const DocumentGrid({
    required this.itemCount,
    required this.itemBuilder,
    this.fillRows = false,
    super.key,
  });

  static const _minTileWidth = 140.0;
  static const _minColumns = 2;
  static const _maxColumns = 6;

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final bool fillRows;

  static int columnsFor(double width) =>
      (width / _minTileWidth).floor().clamp(_minColumns, _maxColumns);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final columns = columnsFor(constraints.maxWidth);
        final count = fillRows
            ? (itemCount / columns).ceil() * columns
            : itemCount;
        return Column(
          spacing: AppSpacing.lg,
          children: [
            for (var start = 0; start < count; start += columns)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.md,
                children: [
                  for (var i = start; i < start + columns; i++)
                    Expanded(
                      child: i < count
                          ? itemBuilder(context, i)
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
          ],
        );
      },
    ),
  );
}
