import 'package:flutter/material.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

import '../common/document_selection_area.dart';
import '../common/document_text_scrollbars.dart';
import '../contract/document_viewer.dart';
import '../contract/document_viewer_controller.dart';
import 'book_blocks.dart';
import 'book_document.dart';
import 'book_extent_estimator.dart';
import 'book_item_view.dart';
import 'book_reading_controller.dart';
import 'book_reading_insets.dart';
import 'book_text_styles.dart';

class BookScrollView extends StatefulWidget {
  const BookScrollView({
    required this.document,
    required this.initialReadingFraction,
    required this.onReadingFractionChanged,
    required this.onReady,
    required this.onBackgroundTap,
    required this.onOpenNote,
    required this.buildContextMenu,
    super.key,
  });

  final BookDocument document;
  final double initialReadingFraction;
  final ValueChanged<double> onReadingFractionChanged;
  final ValueChanged<DocumentViewerController> onReady;
  final DocumentBackgroundTapHandler onBackgroundTap;
  final BookNoteOpener onOpenNote;
  final DocumentContextMenuBuilder buildContextMenu;

  @override
  State<BookScrollView> createState() => _BookScrollViewState();
}

class _BookScrollViewState extends State<BookScrollView> {
  final _scroll = ScrollController(keepScrollOffset: false);
  final _list = ListController();
  final _selection = GlobalKey<DocumentSelectionAreaState>();
  late final _controller = BookReadingController(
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
    await _controller.restore(widget.initialReadingFraction);
    if (!mounted) return;
    _scroll.addListener(_onScroll);
    widget.onReady(_controller);
  }

  void _onScroll() {
    final previous = (_controller.readProgress, _controller.showsEnd);
    _controller.updatePosition();
    if (_controller.canSeekReadingProgress &&
        (_controller.readProgress, _controller.showsEnd) != previous) {
      widget.onReadingFractionChanged(_controller.readProgress);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _list.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onBackgroundTap() {
    _selection.currentState?.clearSelection();
    widget.onBackgroundTap();
  }

  bool _onScrollMetrics(ScrollMetricsNotification notification) {
    if (notification.depth == 0) _controller.updatePosition();
    return false;
  }

  @override
  Widget build(BuildContext context) => DocumentTextScrollbars(
    child: ColoredBox(
      color: context.tokens.palette.paper,
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: _onScrollMetrics,
        child: DocumentSelectionArea(
          key: _selection,
          buildContextMenu: widget.buildContextMenu,
          child: LayoutBuilder(
            builder: (context, constraints) => _book(
              context,
              BookReadingInsets.of(context, constraints.maxWidth),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _book(BuildContext context, BookReadingInsets insets) {
    _controller.topInset = insets.top;
    final estimator = BookExtentEstimator(
      widget.document,
      BookTextStyles.of(context),
    );
    return Scrollbar(
      controller: _scroll,
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: insets.top, bottom: insets.bottom),
            sliver: SuperSliverList(
              listController: _list,
              extentEstimation: (item, width) =>
                  estimator.extentOf(item, width - insets.side * 2),
              delegate: SliverChildBuilderDelegate(
                (context, item) => _BookItem(
                  side: insets.side,
                  onBackgroundTap: _onBackgroundTap,
                  child: BookItemView(
                    document: widget.document,
                    item: item,
                    onOpenNote: widget.onOpenNote,
                  ),
                ),
                childCount: widget.document.itemCount,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookItem extends StatelessWidget {
  const _BookItem({
    required this.side,
    required this.onBackgroundTap,
    required this.child,
  });

  final double side;
  final VoidCallback onBackgroundTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTap: onBackgroundTap,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: child,
    ),
  );
}
