import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/fb2/fb2_book.dart';

import '../common/text_section_anchors.dart';
import 'fb2_text_styles.dart';

typedef Fb2NoteOpener = void Function(String label, String noteId);

class Fb2Blocks extends StatefulWidget {
  const Fb2Blocks({
    required this.book,
    required this.blocks,
    this.anchors,
    this.onOpenNote,
    super.key,
  });

  final Fb2Book book;
  final List<Fb2Block> blocks;
  final TextSectionAnchors? anchors;
  final Fb2NoteOpener? onOpenNote;

  @override
  State<Fb2Blocks> createState() => _Fb2BlocksState();
}

final class _ParagraphLayout {
  const _ParagraphLayout({
    this.align = TextAlign.start,
    this.indented = false,
    this.padding = EdgeInsets.zero,
  });

  factory _ParagraphLayout.of(Fb2ParagraphRole role, {required bool quoted}) =>
      switch (role) {
        Fb2ParagraphRole.body => _ParagraphLayout(indented: !quoted),
        Fb2ParagraphRole.subtitle => const _ParagraphLayout(
          align: TextAlign.center,
          padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
        ),
        Fb2ParagraphRole.verse => const _ParagraphLayout(
          padding: EdgeInsets.only(left: AppSpacing.lg),
        ),
        Fb2ParagraphRole.author => const _ParagraphLayout(
          align: TextAlign.end,
          padding: EdgeInsets.only(top: AppSpacing.xs),
        ),
      };

  static const indent = '\u2003';
  static const gap = 6.0;

  final TextAlign align;
  final bool indented;
  final EdgeInsets padding;
}

class _Fb2BlocksState extends State<Fb2Blocks> {
  static const _quoteShare = 0.78;
  static const _imageShare = 0.6;

  final _recognizers = <TapGestureRecognizer>[];
  late Fb2TextStyles _styles;

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    _styles = Fb2TextStyles.of(context);
    return _column(widget.blocks);
  }

  Widget _column(List<Fb2Block> blocks, {Fb2QuoteKind? quote}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final block in blocks) _block(block, quote: quote)],
  );

  Widget _block(Fb2Block block, {Fb2QuoteKind? quote}) => switch (block) {
    Fb2Paragraph() => _paragraph(block, quote: quote),
    Fb2Title() => _title(block),
    Fb2Quote() => _quote(block),
    Fb2Image(:final id) => _image(id),
    Fb2Gap() => const SizedBox(height: AppSpacing.md),
  };

  Widget _paragraph(Fb2Paragraph paragraph, {Fb2QuoteKind? quote}) {
    final style = _styles.forParagraph(paragraph.role, quote: quote);
    final layout = _ParagraphLayout.of(paragraph.role, quoted: quote != null);
    return Padding(
      padding: layout.padding.copyWith(
        bottom: layout.padding.bottom + _ParagraphLayout.gap,
      ),
      child: Text.rich(
        TextSpan(
          style: style,
          children: [
            if (layout.indented) const TextSpan(text: _ParagraphLayout.indent),
            ..._inlines(paragraph, style),
          ],
        ),
        textAlign: layout.align,
      ),
    );
  }

  Iterable<InlineSpan> _inlines(Fb2Paragraph paragraph, TextStyle base) =>
      paragraph.inlines.map((inline) => _inline(inline, base));

  InlineSpan _inline(Fb2Inline inline, TextStyle base) => switch (inline) {
    Fb2Text(:final text, :final style) => TextSpan(
      text: text,
      style: _styles.styled(base, style),
    ),
    Fb2NoteRef(:final text, :final noteId) => _noteRef(text, noteId),
  };

  InlineSpan _noteRef(String label, String noteId) {
    final open = widget.onOpenNote;
    if (open == null || !widget.book.notes.containsKey(noteId)) {
      return TextSpan(text: label);
    }
    final recognizer = TapGestureRecognizer()
      ..onTap = () => open(label, noteId);
    _recognizers.add(recognizer);
    return TextSpan(
      text: '\u2009$label\u2009',
      style: _styles.noteRef,
      recognizer: recognizer,
      semanticsLabel: label,
    );
  }

  Widget _title(Fb2Title title) {
    final style = _styles.heading(title.depth);
    return Padding(
      key: widget.anchors?.keyFor(title.chapter),
      padding: EdgeInsets.only(
        top: title.depth <= 1 ? AppSpacing.xl3 : AppSpacing.xl,
        bottom: AppSpacing.md,
      ),
      child: Semantics(
        header: true,
        child: Text.rich(
          TextSpan(
            style: style,
            children: [
              for (final (index, line) in title.lines.indexed) ...[
                if (index > 0) const TextSpan(text: '\n'),
                ..._inlines(line, style),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _quote(Fb2Quote quote) {
    final content = _column(quote.blocks, quote: quote.kind);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: switch (quote.kind) {
        Fb2QuoteKind.epigraph => Align(
          alignment: Alignment.centerRight,
          child: FractionallySizedBox(widthFactor: _quoteShare, child: content),
        ),
        Fb2QuoteKind.cite || Fb2QuoteKind.poem => Padding(
          padding: const EdgeInsets.only(left: AppSpacing.lg),
          child: content,
        ),
      },
    );
  }

  Widget _image(String id) {
    final bytes = widget.book.images[id];
    if (bytes == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * _imageShare,
        ),
        child: Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true),
      ),
    );
  }
}
