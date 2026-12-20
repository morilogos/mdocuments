import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_bookmark.dart';
import 'package:reader_documents/features/documents/data/models/document_chapters.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../contract/document_viewer_controller.dart';

abstract final class DocumentPageJumpSheet {
  static Future<void> show({
    required BuildContext context,
    required DocumentPageNavigation pages,
    required List<DocumentBookmark> bookmarks,
    int? returnPage,
    VoidCallback? onReturn,
    VoidCallback? onBrowsePages,
  }) async {
    final action = await AppSheet.showContent<VoidCallback>(
      context: context,
      builder: (context, scrollController) => _PageJumpSheet(
        pages: pages,
        bookmarks: bookmarks,
        returnPage: onReturn == null ? null : returnPage,
        onReturn: onReturn,
        onBrowsePages: onBrowsePages,
        scrollController: scrollController,
      ),
    );
    action?.call();
  }
}

class _PageJumpSheet extends StatefulWidget {
  const _PageJumpSheet({
    required this.pages,
    required this.bookmarks,
    required this.returnPage,
    required this.onReturn,
    required this.onBrowsePages,
    required this.scrollController,
  });

  static const _nearbyBookmarks = 3;
  static const _step = 10;

  final DocumentPageNavigation pages;
  final List<DocumentBookmark> bookmarks;
  final int? returnPage;
  final VoidCallback? onReturn;
  final VoidCallback? onBrowsePages;
  final ScrollController scrollController;

  @override
  State<_PageJumpSheet> createState() => _PageJumpSheetState();
}

class _PageJumpSheetState extends State<_PageJumpSheet> {
  final _input = TextEditingController();
  late final _chapters = DocumentChapters(widget.pages.outline);

  int get _count => widget.pages.pageCount;
  int get _current => widget.pages.currentPage ?? 1;

  int? get _typed {
    final value = int.tryParse(_input.text);
    if (value == null || value < 1 || value > _count) return null;
    return value;
  }

  List<DocumentBookmark> get _nearby {
    final others = [
      for (final bookmark in widget.bookmarks)
        if (bookmark.pageNumber != _current) bookmark,
    ];
    others.sort(
      (a, b) => (a.pageNumber - _current).abs().compareTo(
        (b.pageNumber - _current).abs(),
      ),
    );
    return others.take(_PageJumpSheet._nearbyBookmarks).toList()
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _jump(int page) {
    final pages = widget.pages;
    Navigator.of(context).pop<VoidCallback>(() => pages.goToPage(page));
  }

  void _submit() {
    final page = _typed;
    if (page != null) _jump(page);
  }

  VoidCallback? _shift(int delta) {
    final target = (_current + delta).clamp(1, _count);
    return target == _current ? null : () => _jump(target);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final typed = _typed;
    final chapter = _chapters.at(typed ?? _current)?.title;
    final returnPage = widget.returnPage;
    final onReturn = widget.onReturn;
    final nearby = _nearby;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.minimapJumpToPageHint,
                    style: AppTextStyles.title.copyWith(color: palette.ink),
                  ),
                ),
              ),
              if (widget.onBrowsePages case final browse?)
                AppButton(
                  variant: AppButtonVariant.ghost,
                  size: AppButtonSize.sm,
                  mainAxisSize: MainAxisSize.min,
                  prefix: const Icon(AppIcons.layoutGrid),
                  onPressed: () =>
                      Navigator.of(context).pop<VoidCallback>(browse),
                  child: Text(l10n.pageJumpBrowse),
                ),
            ],
          ),
          Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: AppInput(
                  controller: _input,
                  hint: '$_current',
                  suffix: Text(
                    l10n.pageJumpOf(_count),
                    style: AppTextStyles.meta.copyWith(color: palette.ink3),
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.go,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              AppButton(
                mainAxisSize: MainAxisSize.min,
                onPressed: typed == null ? null : _submit,
                child: Text(l10n.pageJumpAction),
              ),
            ],
          ),
          if (chapter != null)
            Text(
              chapter,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: palette.ink3),
            ),
          Row(
            spacing: AppSpacing.sm,
            children: [
              _QuickJump(
                label: l10n.pageJumpStart,
                onPressed: _current == 1 ? null : () => _jump(1),
              ),
              _QuickJump(
                label: '−${_PageJumpSheet._step}',
                onPressed: _shift(-_PageJumpSheet._step),
              ),
              _QuickJump(
                label: '+${_PageJumpSheet._step}',
                onPressed: _shift(_PageJumpSheet._step),
              ),
              _QuickJump(
                label: l10n.pageJumpEnd,
                onPressed: _current == _count ? null : () => _jump(_count),
              ),
            ],
          ),
          if ((returnPage != null && onReturn != null) || nearby.isNotEmpty)
            Flexible(
              child: SingleChildScrollView(
                controller: widget.scrollController,
                child: AppListGroup(
                  children: [
                    if (returnPage != null && onReturn != null)
                      AppListRow(
                        title: l10n.pageJumpReturn,
                        leading: AppIcons.undo,
                        value: '$returnPage',
                        onTap: () =>
                            Navigator.of(context).pop<VoidCallback>(onReturn),
                      ),
                    for (final bookmark in nearby)
                      AppListRow(
                        title: bookmark.note.isEmpty
                            ? l10n.bookmarkPageLabel(bookmark.pageNumber)
                            : bookmark.note,
                        subtitleMaxLines: 1,
                        leading: AppIcons.bookmark,
                        value: '${bookmark.pageNumber}',
                        onTap: () => _jump(bookmark.pageNumber),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickJump extends StatelessWidget {
  const _QuickJump({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Expanded(
    child: AppButton(
      variant: AppButtonVariant.secondary,
      size: AppButtonSize.sm,
      flexibleChild: true,
      onPressed: onPressed,
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)),
    ),
  );
}
