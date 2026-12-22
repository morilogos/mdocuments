import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/book/book.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'book_blocks.dart';

abstract final class BookNoteSheet {
  static void open(
    BuildContext context, {
    required Book book,
    required String label,
    required String noteId,
  }) => AppSheet.showContent<void>(
    context: context,
    builder: (context, scrollController) => _BookNoteSheet(
      book: book,
      label: label,
      blocks: book.notes[noteId] ?? const [],
      scrollController: scrollController,
    ),
  );
}

class _BookNoteSheet extends StatelessWidget {
  const _BookNoteSheet({
    required this.book,
    required this.label,
    required this.blocks,
    required this.scrollController,
  });

  final Book book;
  final String label;
  final List<BookBlock> blocks;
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
          AppLocalizations.of(context)!.bookNote(label),
          variant: AppTextVariant.overline,
        ),
        BookBlocks(book: book, blocks: blocks),
      ],
    ),
  );
}
