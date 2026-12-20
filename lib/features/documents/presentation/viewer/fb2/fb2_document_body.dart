import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/fb2/fb2_book.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'fb2_blocks.dart';
import 'fb2_document.dart';
import 'fb2_text_styles.dart';

class Fb2DocumentBody extends StatelessWidget {
  const Fb2DocumentBody({required this.document, super.key});

  final Fb2Document document;

  void _openNote(BuildContext context, String label, String noteId) {
    final book = document.book;
    AppSheet.showContent<void>(
      context: context,
      builder: (context, scrollController) => _Fb2NoteSheet(
        book: book,
        label: label,
        blocks: book.notes[noteId] ?? const [],
        scrollController: scrollController,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Fb2TitlePage(book: document.book),
      Fb2Blocks(
        book: document.book,
        blocks: document.book.blocks,
        anchors: document.anchors,
        onOpenNote: (label, noteId) => _openNote(context, label, noteId),
      ),
    ],
  );
}

class Fb2TitlePage extends StatelessWidget {
  const Fb2TitlePage({required this.book, super.key});

  static const _coverWidth = 168.0;

  final Fb2Book book;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final styles = Fb2TextStyles.of(context);
    final tokens = context.tokens;
    final info = book.info;
    final cover = book.cover;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xl),
      child: Column(
        spacing: AppSpacing.md,
        children: [
          if (cover != null)
            Container(
              width: _coverWidth,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: tokens.radii.xs,
                boxShadow: tokens.elevation.pop,
              ),
              child: Image.memory(cover, fit: BoxFit.cover),
            ),
          if (info.title.isNotEmpty)
            Semantics(
              header: true,
              child: Text(
                info.title,
                textAlign: TextAlign.center,
                style: styles.heading(0),
              ),
            ),
          if (info.authors.isNotEmpty || info.sequence != null)
            AppText(
              [...info.authors, ?info.sequence].join(' · '),
              variant: AppTextVariant.caption,
              textAlign: TextAlign.center,
            ),
          if (book.chapters.isNotEmpty)
            AppText(
              l10n.fb2Chapters(book.chapters.length),
              variant: AppTextVariant.meta,
            ),
          if (info.annotation.isNotEmpty)
            Fb2Blocks(book: book, blocks: info.annotation),
        ],
      ),
    );
  }
}

class _Fb2NoteSheet extends StatelessWidget {
  const _Fb2NoteSheet({
    required this.book,
    required this.label,
    required this.blocks,
    required this.scrollController,
  });

  final Fb2Book book;
  final String label;
  final List<Fb2Block> blocks;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: scrollController,
    padding: EdgeInsets.fromLTRB(
      AppSpacing.lg,
      0,
      AppSpacing.lg,
      MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        AppText(
          AppLocalizations.of(context)!.fb2Note(label),
          variant: AppTextVariant.overline,
        ),
        Fb2Blocks(book: book, blocks: blocks),
      ],
    ),
  );
}
