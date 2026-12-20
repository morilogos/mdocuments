import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'package:reader_documents/features/documents/data/models/document_chapters.dart';

import '../contract/document_viewer_controller.dart';
import 'document_page_bubble.dart';
import 'document_reading_progress.dart';

class DocumentViewerBottomBar extends StatelessWidget {
  const DocumentViewerBottomBar({
    required this.controller,
    required this.onOpenView,
    this.onOpenNavigator,
    this.onOpenSections,
    this.onOpenPageJump,
    this.pageReturn,
    this.bookmarkPages = const [],
    super.key,
  });

  final DocumentViewerController? controller;
  final VoidCallback onOpenView;
  final VoidCallback? onOpenNavigator;
  final VoidCallback? onOpenSections;
  final VoidCallback? onOpenPageJump;
  final Widget? pageReturn;
  final List<int> bookmarkPages;

  Widget _track(BuildContext context, AppLocalizations l10n) {
    final controller = this.controller;
    final pages = controller?.pageNavigation;
    if (pages != null && pages.pageCount > 1) {
      return DocumentPageScrubber(
        key: ValueKey(context.tokens.graphics),
        controller: pages,
        bookmarkPages: bookmarkPages,
        onThumbTap: onOpenPageJump,
      );
    }
    final scroll = controller?.scrollNavigation;
    final progress = controller == null
        ? null
        : DocumentReadingProgress.of(controller);
    if (scroll == null || progress == null) return const SizedBox.shrink();
    return AppSlider(
      value: progress.fraction,
      thumbLabel: progress.label,
      semanticsLabel: l10n.documentSeekProgressHint,
      onChanged: scroll.seekToReadingProgress,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pages = controller?.pageNavigation;
    final track = _track(context, l10n);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          ?pageReturn,
          AppCapsuleSurface(
            child: Row(
              children: [
                if (pages != null && onOpenNavigator != null)
                  AppIconButton(
                    icon: AppIcons.tableOfContents,
                    semanticsLabel: l10n.pdfMenuNavigator,
                    onPressed: onOpenNavigator,
                  ),
                if (pages == null &&
                    controller?.sectionNavigation != null &&
                    onOpenSections != null)
                  AppIconButton(
                    icon: AppIcons.tableOfContents,
                    semanticsLabel: l10n.fb2Contents,
                    onPressed: onOpenSections,
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    child: track,
                  ),
                ),
                AppIconButton(
                  icon: AppIcons.type,
                  semanticsLabel: l10n.viewSheetTitle,
                  onPressed: onOpenView,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DocumentPageScrubber extends StatefulWidget {
  const DocumentPageScrubber({
    required this.controller,
    this.bookmarkPages = const [],
    this.onThumbTap,
    super.key,
  });

  final DocumentPageNavigation controller;
  final List<int> bookmarkPages;
  final VoidCallback? onThumbTap;

  @override
  State<DocumentPageScrubber> createState() => _DocumentPageScrubberState();
}

class _DocumentPageScrubberState extends State<DocumentPageScrubber> {
  final _previewController = OverlayPortalController();
  final _previewLink = LayerLink();
  int? _dragPage;

  int get _lastIndex => widget.controller.pageCount - 1;

  double _fractionOf(int page) => (page - 1) / _lastIndex;

  int _pageOf(double fraction) => (fraction * _lastIndex).round() + 1;

  DocumentChapters get _chapters =>
      DocumentChapters.of(widget.controller.outline);

  List<double> get _breaks => [
    for (final chapter in _chapters.topLevel)
      if (chapter.pageNumber > 1) _fractionOf(chapter.pageNumber),
  ];

  List<AppSliderMark> get _marks => [
    for (final page in widget.bookmarkPages)
      AppSliderMark(_fractionOf(page), kind: AppSliderMarkKind.dot),
  ];

  void _onChanged(double fraction) {
    final page = _pageOf(fraction);
    if (page == _dragPage) return;
    setState(() => _dragPage = page);
    widget.controller.goToPage(page);
  }

  void _hidePreview() {
    if (_previewController.isShowing) _previewController.hide();
  }

  @override
  Widget build(BuildContext context) {
    final page = _dragPage ?? widget.controller.currentPage ?? 1;
    if (_dragPage != null && widget.controller.currentPage == _dragPage) {
      _dragPage = null;
    }
    final withThumbnail = context.tokens.graphics == GraphicsMode.quality;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final thumbWidth = AppSlider.thumbWidthFor(label: '$page');
        final thumbCenter =
            thumbWidth / 2 + (width - thumbWidth) * _fractionOf(page);
        final bubbleWidth = DocumentPageBubble.widthFor(width);
        final bubbleLeft = (thumbCenter - bubbleWidth / 2)
            .clamp(0.0, width - bubbleWidth)
            .toDouble();

        return CompositedTransformTarget(
          link: _previewLink,
          child: OverlayPortal(
            controller: _previewController,
            overlayChildBuilder: (context) => CompositedTransformFollower(
              link: _previewLink,
              targetAnchor: Alignment.topLeft,
              followerAnchor: Alignment.bottomLeft,
              offset: Offset(bubbleLeft, -AppSpacing.xs),
              showWhenUnlinked: false,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: DocumentPageBubble(
                  controller: widget.controller,
                  page: page,
                  chapter: _chapters.at(page)?.title,
                  width: bubbleWidth,
                  thumbnail: withThumbnail,
                ),
              ),
            ),
            child: Listener(
              onPointerDown: (_) => _previewController.show(),
              onPointerUp: (_) => _hidePreview(),
              onPointerCancel: (_) => _hidePreview(),
              child: AppSlider(
                value: _fractionOf(page),
                marks: _marks,
                breaks: _breaks,
                thumbLabel: '$page',
                onThumbTap: widget.onThumbTap,
                semanticsLabel: AppLocalizations.of(context)!
                    .minimapJumpToPageHint,
                onChanged: _onChanged,
              ),
            ),
          ),
        );
      },
    );
  }
}
