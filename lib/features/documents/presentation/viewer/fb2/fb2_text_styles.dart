import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/fb2/fb2_book.dart';

final class Fb2TextStyles {
  Fb2TextStyles._(this.palette);

  factory Fb2TextStyles.of(BuildContext context) =>
      Fb2TextStyles._(context.tokens.palette);

  static const _size = 17.0;
  static const _smallScale = 0.72;

  final AppPalette palette;

  TextStyle get body => TextStyle(
    fontFamily: AppFonts.serif,
    fontSize: _size,
    height: 1.6,
    color: palette.ink,
  );

  TextStyle get quote => body.copyWith(
    fontSize: 15,
    fontStyle: FontStyle.italic,
    color: palette.ink2,
  );

  TextStyle get author => body.copyWith(
    fontFamily: AppFonts.sans,
    fontSize: 13,
    color: palette.ink3,
  );

  TextStyle get subtitle => body.copyWith(fontWeight: FontWeight.w600);

  TextStyle heading(int depth) => body.copyWith(
    fontSize: depth <= 1 ? 24 : 20,
    height: 1.25,
    fontWeight: FontWeight.w600,
  );

  TextStyle get noteRef => body.copyWith(
    fontFamily: AppFonts.mono,
    fontSize: _size * _smallScale,
    fontWeight: FontWeight.w600,
    color: palette.ink,
    backgroundColor: palette.shadeStrong,
  );

  TextStyle forParagraph(Fb2ParagraphRole role, {Fb2QuoteKind? quote}) =>
      switch ((role, quote)) {
        (Fb2ParagraphRole.subtitle, _) => subtitle,
        (Fb2ParagraphRole.author, _) => author,
        (Fb2ParagraphRole.body, Fb2QuoteKind.epigraph || Fb2QuoteKind.cite) =>
          this.quote,
        _ => body,
      };

  TextStyle styled(TextStyle base, Fb2Style style) {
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
