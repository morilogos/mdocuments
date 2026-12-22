import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

import '../common/document_selection_area.dart';
import '../common/document_text_scrollbars.dart';
import '../contract/document_viewer.dart';
import '../contract/document_viewer_controller.dart';
import 'fb2_blocks.dart';
import 'fb2_document.dart';
import 'fb2_extent_estimator.dart';
import 'fb2_note_sheet.dart';
import 'fb2_reading_controller.dart';
import 'fb2_text_styles.dart';
import 'fb2_title_page.dart';

class Fb2DocumentViewer extends StatefulWidget {
  const Fb2DocumentViewer({
    required this.file,
    required this.initialReadingFraction,
    required this.onReadingFractionChanged,
    required this.onReady,
    required this.onBackgroundTap,
    required this.buildContextMenu,
    required this.buildErrorBanner,
    required this.buildLoadingBanner,
    super.key,
  });

  final DocumentFile file;
  final double initialReadingFraction;
  final ValueChanged<double> onReadingFractionChanged;
  final ValueChanged<DocumentViewerController> onReady;
  final DocumentBackgroundTapHandler onBackgroundTap;
  final DocumentContextMenuBuilder buildContextMenu;
  final DocumentErrorBannerBuilder buildErrorBanner;
  final DocumentLoadingBannerBuilder buildLoadingBanner;

  @override
  State<Fb2DocumentViewer> createState() => _Fb2DocumentViewerState();
}

class _Fb2DocumentViewerState extends State<Fb2DocumentViewer> {
  late final Future<Fb2Document> _document = Fb2Document.read(widget.file.path);

  @override
  Widget build(BuildContext context) => FutureBuilder<Fb2Document>(
    future: _document,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return widget.buildErrorBanner(
          context,
          isPasswordProtected: false,
          onBack: () => Navigator.of(context).maybePop(),
        );
      }
      final document = snapshot.data;
      if (document == null) return widget.buildLoadingBanner(context);
      return _Fb2BookView(document: document, viewer: widget);
    },
  );
}

class _Fb2BookView extends StatefulWidget {
  const _Fb2BookView({required this.document, required this.viewer});

  final Fb2Document document;
  final Fb2DocumentViewer viewer;

  @override
  State<_Fb2BookView> createState() => _Fb2BookViewState();
}

class _Fb2BookViewState extends State<_Fb2BookView> {
  static const _contentWidth = 720.0;
  static const _bottomGap = AppSpacing.xl4 + AppSpacing.xl2;

  final _scroll = ScrollController(keepScrollOffset: false);
  final _list = ListController();
  late final _controller = Fb2ReadingController(
    document: widget.document,
    scroll: _scroll,
    list: _list,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
  }

  Future<void> _restore() async {
    if (!mounted) return;
    await _controller.restore(widget.viewer.initialReadingFraction);
    if (!mounted) return;
    _scroll.addListener(_onScroll);
    widget.viewer.onReady(_controller);
  }

  void _onScroll() {
    final previous = _controller.readProgress;
    _controller.updatePosition();
    if (_controller.canSeekReadingProgress &&
        _controller.readProgress != previous) {
      widget.viewer.onReadingFractionChanged(_controller.readProgress);
    }
  }

  void _openNote(String label, String noteId) => Fb2NoteSheet.open(
    context,
    book: widget.document.book,
    label: label,
    noteId: noteId,
  );

  @override
  void dispose() {
    _scroll.dispose();
    _list.dispose();
    _controller.dispose();
    super.dispose();
  }

  Widget _item(BuildContext context, int item) {
    final document = widget.document;
    final block = document.blockAt(item);
    return block == null
        ? Fb2TitlePage(book: document.book)
        : Fb2BlockView(
            book: document.book,
            block: block,
            onOpenNote: _openNote,
          );
  }

  bool _onScrollMetrics(ScrollMetricsNotification notification) {
    if (notification.depth == 0) _controller.updatePosition();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final viewer = widget.viewer;
    _controller.topInset = AppHeader.height + MediaQuery.paddingOf(context).top;

    return DocumentTextScrollbars(
      child: ColoredBox(
        color: context.tokens.palette.paper,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: viewer.onBackgroundTap,
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: _onScrollMetrics,
            child: DocumentSelectionArea(
              buildContextMenu: viewer.buildContextMenu,
              onBackgroundTap: viewer.onBackgroundTap,
              child: LayoutBuilder(
                builder: (context, constraints) =>
                    _pages(context, constraints.maxWidth),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pages(BuildContext context, double width) {
    final side = math.max(AppSpacing.xl, (width - _contentWidth) / 2);
    final bottom = _bottomGap + MediaQuery.paddingOf(context).bottom;
    final estimator = Fb2ExtentEstimator(
      widget.document,
      Fb2TextStyles.of(context),
    );
    return Scrollbar(
      controller: _scroll,
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              side,
              _controller.topInset,
              side,
              bottom,
            ),
            sliver: SuperSliverList(
              listController: _list,
              extentEstimation: estimator.extentOf,
              delegate: SliverChildBuilderDelegate(
                _item,
                childCount: widget.document.itemCount,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
