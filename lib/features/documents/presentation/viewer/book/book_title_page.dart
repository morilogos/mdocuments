import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/book/book.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'book_blocks.dart';
import 'book_page_atom.dart';
import 'book_text_styles.dart';

class BookTitlePage extends StatelessWidget {
  const BookTitlePage({required this.book, super.key});

  static const _coverWidth = 168.0;
  static const _coverAspectRatio = 2 / 3;

  final Book book;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final styles = BookTextStyles.of(context);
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
              child: BookPageAtom(
                child: AspectRatio(
                  aspectRatio: _coverAspectRatio,
                  child: AppMemoryImage(cover, fit: BoxFit.cover),
                ),
              ),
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
              l10n.bookChapters(book.chapters.length),
              variant: AppTextVariant.meta,
            ),
          if (info.annotation.isNotEmpty)
            BookBlocks(book: book, blocks: info.annotation),
        ],
      ),
    );
  }
}
