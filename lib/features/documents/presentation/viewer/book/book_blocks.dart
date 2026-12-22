import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/book/book.dart';

import 'book_page_atom.dart';
import 'book_text_styles.dart';

typedef BookNoteOpener = void Function(String label, String noteId);

class BookBlocks extends StatelessWidget {
  const BookBlocks({
    required this.book,
    required this.blocks,
    this.onOpenNote,
    super.key,
  });

  final Book book;
  final List<BookBlock> blocks;
  final BookNoteOpener? onOpenNote;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final block in blocks)
        BookBlockView(book: book, block: block, onOpenNote: onOpenNote),
    ],
  );
}

class BookBlockView extends StatelessWidget {
  const BookBlockView({
    required this.book,
    required this.block,
    this.quote,
    this.onOpenNote,
    super.key,
  });

  final Book book;
  final BookBlock block;
  final BookQuoteKind? quote;
  final BookNoteOpener? onOpenNote;

  @override
  Widget build(BuildContext context) => switch (block) {
    final BookParagraph paragraph => _ParagraphView(
      book: book,
      paragraph: paragraph,
      quote: quote,
      onOpenNote: onOpenNote,
    ),
    final BookTitle title => _TitleView(
      book: book,
      title: title,
      onOpenNote: onOpenNote,
    ),
    final BookQuote quote => _QuoteView(
      book: book,
      quote: quote,
      onOpenNote: onOpenNote,
    ),
    BookImage(:final id) => _ImageBlock(bytes: book.images[id]),
    BookGap() => const SizedBox(height: AppSpacing.md),
  };
}

final class _ParagraphLayout {
  const _ParagraphLayout({
    this.align = TextAlign.start,
    this.indented = false,
    this.padding = EdgeInsets.zero,
  });

  factory _ParagraphLayout.of(BookParagraphRole role, {required bool quoted}) =>
      switch (role) {
        BookParagraphRole.body => _ParagraphLayout(indented: !quoted),
        BookParagraphRole.subtitle => const _ParagraphLayout(
          align: TextAlign.center,
          padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
        ),
        BookParagraphRole.verse => const _ParagraphLayout(
          padding: EdgeInsets.only(left: AppSpacing.lg),
        ),
        BookParagraphRole.author => const _ParagraphLayout(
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

class _RichLines extends StatefulWidget {
  const _RichLines({
    required this.book,
    required this.lines,
    required this.style,
    required this.onOpenNote,
    this.indented = false,
    this.align = TextAlign.start,
  });

  final Book book;
  final List<BookParagraph> lines;
  final TextStyle Function(BookTextStyles styles) style;
  final BookNoteOpener? onOpenNote;
  final bool indented;
  final TextAlign align;

  @override
  State<_RichLines> createState() => _RichLinesState();
}

class _RichLinesState extends State<_RichLines> {
  final _recognizers = <TapGestureRecognizer>[];
  BookTextStyles? _styles;
  late InlineSpan _span;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final styles = BookTextStyles.of(context);
    if (identical(styles, _styles)) return;
    _styles = styles;
    _rebuildSpan();
  }

  @override
  void didUpdateWidget(_RichLines oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.lines, widget.lines) ||
        oldWidget.indented != widget.indented ||
        (oldWidget.onOpenNote == null) != (widget.onOpenNote == null)) {
      _rebuildSpan();
    }
  }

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

  void _rebuildSpan() {
    _disposeRecognizers();
    final styles = _styles!;
    final base = widget.style(styles);
    _span = TextSpan(
      style: base,
      children: [
        if (widget.indented) const TextSpan(text: _ParagraphLayout.indent),
        for (final (index, line) in widget.lines.indexed) ...[
          if (index > 0) const TextSpan(text: '\n'),
          for (final inline in line.inlines) _inline(inline, base, styles),
        ],
      ],
    );
  }

  InlineSpan _inline(
    BookInline inline,
    TextStyle base,
    BookTextStyles styles,
  ) => switch (inline) {
    BookText(:final text, :final style) => TextSpan(
      text: text,
      style: styles.styled(base, style),
    ),
    BookNoteRef(:final text, :final noteId) => _noteRef(text, noteId, styles),
  };

  InlineSpan _noteRef(String label, String noteId, BookTextStyles styles) {
    if (widget.onOpenNote == null || !widget.book.notes.containsKey(noteId)) {
      return TextSpan(text: label);
    }
    final recognizer = TapGestureRecognizer()
      ..onTap = () => widget.onOpenNote?.call(label, noteId);
    _recognizers.add(recognizer);
    return TextSpan(
      text: '\u2009$label\u2009',
      style: styles.noteRef,
      recognizer: recognizer,
      semanticsLabel: label,
    );
  }

  @override
  Widget build(BuildContext context) =>
      Text.rich(_span, textAlign: widget.align);
}

class _ParagraphView extends StatelessWidget {
  const _ParagraphView({
    required this.book,
    required this.paragraph,
    required this.quote,
    required this.onOpenNote,
  });

  final Book book;
  final BookParagraph paragraph;
  final BookQuoteKind? quote;
  final BookNoteOpener? onOpenNote;

  @override
  Widget build(BuildContext context) {
    final layout = _ParagraphLayout.of(paragraph.role, quoted: quote != null);
    return Padding(
      padding: layout.padding.copyWith(
        bottom: layout.padding.bottom + _ParagraphLayout.gap,
      ),
      child: _RichLines(
        book: book,
        lines: [paragraph],
        style: (styles) => styles.forParagraph(paragraph.role, quote: quote),
        onOpenNote: onOpenNote,
        indented: layout.indented,
        align: layout.align,
      ),
    );
  }
}

class _TitleView extends StatelessWidget {
  const _TitleView({
    required this.book,
    required this.title,
    required this.onOpenNote,
  });

  final Book book;
  final BookTitle title;
  final BookNoteOpener? onOpenNote;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      top: title.depth <= 1 ? AppSpacing.xl3 : AppSpacing.xl,
      bottom: AppSpacing.md,
    ),
    child: Semantics(
      header: true,
      child: _RichLines(
        book: book,
        lines: title.lines,
        style: (styles) => styles.heading(title.depth),
        onOpenNote: onOpenNote,
      ),
    ),
  );
}

class _QuoteView extends StatelessWidget {
  const _QuoteView({
    required this.book,
    required this.quote,
    required this.onOpenNote,
  });

  static const _epigraphShare = 0.78;

  final Book book;
  final BookQuote quote;
  final BookNoteOpener? onOpenNote;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final block in quote.blocks)
          BookBlockView(
            book: book,
            block: block,
            quote: quote.kind,
            onOpenNote: onOpenNote,
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: switch (quote.kind) {
        BookQuoteKind.epigraph => Align(
          alignment: Alignment.centerRight,
          child: FractionallySizedBox(
            widthFactor: _epigraphShare,
            child: content,
          ),
        ),
        BookQuoteKind.cite || BookQuoteKind.poem => Padding(
          padding: const EdgeInsets.only(left: AppSpacing.lg),
          child: content,
        ),
      },
    );
  }
}

class _ImageBlock extends StatelessWidget {
  const _ImageBlock({required this.bytes});

  static const _screenShare = 0.6;

  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    final bytes = this.bytes;
    if (bytes == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * _screenShare,
        ),
        child: BookPageAtom(child: AppMemoryImage(bytes)),
      ),
    );
  }
}
