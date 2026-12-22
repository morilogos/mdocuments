import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/fb2/fb2_book.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'fb2_blocks.dart';

abstract final class Fb2NoteSheet {
  static void open(
    BuildContext context, {
    required Fb2Book book,
    required String label,
    required String noteId,
  }) => AppSheet.showContent<void>(
    context: context,
    builder: (context, scrollController) => _Fb2NoteSheet(
      book: book,
      label: label,
      blocks: book.notes[noteId] ?? const [],
      scrollController: scrollController,
    ),
  );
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
