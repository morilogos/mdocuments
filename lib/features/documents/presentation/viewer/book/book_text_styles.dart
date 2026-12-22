import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/book/book.dart';

final class BookTextStyles {
  BookTextStyles._(this.palette)
    : body = TextStyle(
        fontFamily: AppFonts.serif,
        fontSize: _size,
        height: _lineHeight,
        color: palette.ink,
      ) {
    quote = body.copyWith(
      fontSize: 15,
      fontStyle: FontStyle.italic,
      color: palette.ink2,
    );
    author = body.copyWith(
      fontFamily: AppFonts.sans,
      fontSize: 13,
      color: palette.ink3,
    );
    subtitle = body.copyWith(fontWeight: FontWeight.w600);
    noteRef = body.copyWith(
      fontFamily: AppFonts.mono,
      fontSize: _size * _smallScale,
      fontWeight: FontWeight.w600,
      color: palette.ink,
      backgroundColor: palette.shadeStrong,
    );
    _chapterHeading = _heading(24);
    _sectionHeading = _heading(20);
  }

  factory BookTextStyles.of(BuildContext context) {
    final palette = context.tokens.palette;
    final cached = _last;
    if (cached != null && identical(cached.palette, palette)) return cached;
    return _last = BookTextStyles._(palette);
  }

  static BookTextStyles? _last;

  static const _size = 17.0;
  static const _lineHeight = 1.6;
  static const _headingLineHeight = 1.25;
  static const _smallScale = 0.72;

  final AppPalette palette;
  final TextStyle body;
  late final TextStyle quote;
  late final TextStyle author;
  late final TextStyle subtitle;
  late final TextStyle noteRef;
  late final TextStyle _chapterHeading;
  late final TextStyle _sectionHeading;

  double get bodyLineExtent => _size * _lineHeight;

  double headingLineExtent(int depth) {
    final style = heading(depth);
    return style.fontSize! * style.height!;
  }

  TextStyle _heading(double size) => body.copyWith(
    fontSize: size,
    height: _headingLineHeight,
    fontWeight: FontWeight.w600,
  );

  TextStyle heading(int depth) =>
      depth <= 1 ? _chapterHeading : _sectionHeading;

  TextStyle forParagraph(BookParagraphRole role, {BookQuoteKind? quote}) =>
      switch ((role, quote)) {
        (BookParagraphRole.subtitle, _) => subtitle,
        (BookParagraphRole.author, _) => author,
        (
          BookParagraphRole.body,
          BookQuoteKind.epigraph || BookQuoteKind.cite,
        ) =>
          this.quote,
        _ => body,
      };

  TextStyle styled(TextStyle base, BookStyle style) {
    var result = base;
    if (style.emphasis) result = result.copyWith(fontStyle: FontStyle.italic);
    if (style.strong) result = result.copyWith(fontWeight: FontWeight.w600);
    if (style.strikethrough) {
      result = result.copyWith(decoration: TextDecoration.lineThrough);
    }
    if (style.code) result = result.copyWith(fontFamily: AppFonts.mono);
    if (style.superscript || style.subscript) {
      result = result.copyWith(
        fontSize: (result.fontSize ?? _size) * _smallScale,
        fontFeatures: [
          style.superscript
              ? const FontFeature.superscripts()
              : const FontFeature.subscripts(),
        ],
      );
    }
    return result;
  }
}
