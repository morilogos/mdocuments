import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/fb2/fb2_book.dart';

import 'fb2_document.dart';
import 'fb2_text_styles.dart';

final class Fb2ExtentEstimator {
  const Fb2ExtentEstimator(this.document, this.styles);

  static const _charWidthShare = 0.5;
  static const _paragraphGap = 6.0;
  static const _titlePage = 480.0;
  static const _image = 320.0;
  static const _titleSpacing = AppSpacing.xl3 + AppSpacing.md;
  static const _quoteSpacing = AppSpacing.md * 2;

  final Fb2Document document;
  final Fb2TextStyles styles;

  double extentOf(int? item, double width) {
    if (item == null) return styles.bodyLineExtent * 3;
    final block = document.blockAt(item);
    return block == null ? _titlePage : _block(block, width);
  }

  double _block(Fb2Block block, double width) => switch (block) {
    Fb2Paragraph() => _text(block.plainText, width) + _paragraphGap,
    Fb2Title(:final lines, :final depth) =>
      lines.length * styles.headingLineExtent(depth) + _titleSpacing,
    Fb2Quote(:final blocks) => blocks.fold(
      _quoteSpacing,
      (sum, inner) => sum + _block(inner, width),
    ),
    Fb2Image() => _image,
    Fb2Gap() => AppSpacing.md,
  };

  double _text(String text, double width) {
    final perLine = (width / (styles.body.fontSize! * _charWidthShare))
        .floor()
        .clamp(1, 1 << 20);
    final lines = (text.length / perLine).ceil().clamp(1, 1 << 20);
    return lines * styles.bodyLineExtent;
  }
}
