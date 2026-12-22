import 'package:flutter/material.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

import '../../common/document_page_spread.dart';
import '../../common/document_selection_area.dart';
import '../../contract/document_viewer.dart';
import '../../contract/document_viewer_controller.dart';
import '../book_blocks.dart';
import '../book_document.dart';
import '../book_extent_estimator.dart';
import '../book_item_view.dart';
import '../book_reading_insets.dart';
import '../book_reading_position.dart';
import '../book_text_styles.dart';
import 'book_page_chain.dart';
import 'book_page_physics.dart';
import 'book_page_window.dart';
import 'book_paged_controller.dart';

class BookPagedView extends StatefulWidget {
  const BookPagedView({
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
  State<BookPagedView> createState() => _BookPagedViewState();
}

class _BookPagedViewState extends State<BookPagedView> {
  static const _filledScreens = 2.5;

  late final _controller = BookPagedController(
    document: widget.document,
    start: BookReadingPosition.fromFraction(
      widget.initialReadingFraction,
      widget.document.itemCount,
    ),
  );
  final _selection = GlobalKey<DocumentSelectionAreaState>();
  Size? _size;
  double? _progress;
  bool? _showsEnd;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onReady(_controller);
    });
  }

  void _onChanged() {
    final progress = _controller.readProgress;
    final showsEnd = _controller.showsEnd;
    if (progress == _progress && showsEnd == _showsEnd) return;
    _progress = progress;
    _showsEnd = showsEnd;
    widget.onReadingFractionChanged(progress);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapUp(TapUpDetails details, double width) {
    final zone = PageSwipe.zoneAt(details.localPosition.dx, width);
    if (zone != PageTapZone.middle) {
      _controller.turn(zone.step);
      return;
    }
    _selection.currentState?.clearSelection();
    widget.onBackgroundTap();
  }

  void _resize(Size size) {
    if (_size == size) return;
    final resized = _size != null;
    _size = size;
    final start = _controller.chain.startOf(_controller.page);
    if (resized && start != null) {
      _controller.chain.reset(_controller.page, start);
    }
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.tokens.palette.paper,
    child: DocumentSelectionArea(
      key: _selection,
      buildContextMenu: widget.buildContextMenu,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          _resize(size);
          return PageView.builder(
            key: ValueKey(size),
            controller: _controller.pages,
            physics: BookPagePhysics(_controller.chain),
            itemBuilder: (context, page) => ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => _page(context, page, size),
            ),
          );
        },
      ),
    ),
  );

  Widget _page(BuildContext context, int page, Size size) {
    final span = _controller.chain.spanOf(page);
    final insets = BookReadingInsets.of(context, size.width);
    final height = size.height - insets.top - insets.bottom;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapUp: (details) => _onTapUp(details, size.width),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          insets.side,
          insets.top,
          insets.side,
          insets.bottom,
        ),
        child: span == null
            ? const SizedBox.expand()
            : _window(
                context,
                page,
                span,
                size.width - insets.side * 2,
                height,
              ),
      ),
    );
  }

  Widget _window(
    BuildContext context,
    int page,
    BookPageSpan span,
    double width,
    double height,
  ) {
    final items = _BookPageItems(
      document: widget.document,
      estimator: BookExtentEstimator(
        widget.document,
        BookTextStyles.of(context),
      ),
      width: width,
      reach: height * _filledScreens,
    ).of(span);
    return BookPageWindow(
      document: widget.document,
      firstItem: items.first,
      start: span.start,
      end: span.end,
      onResolved: (start, end) => _controller.resolve(page, start, end),
      children: [
        for (final item in items)
          BookItemView(
            key: ValueKey(item),
            document: widget.document,
            item: item,
            onOpenNote: widget.onOpenNote,
          ),
      ],
    );
  }
}

final class _BookPageItems {
  const _BookPageItems({
    required this.document,
    required this.estimator,
    required this.width,
    required this.reach,
  });

  final BookDocument document;
  final BookExtentEstimator estimator;
  final double width;
  final double reach;

  int get _lastItem => document.itemCount - 1;

  double _extent(int item) => estimator.extentOf(item, width);

  List<int> of(BookPageSpan span) {
    final start = span.start;
    final end = span.end;
    if (start != null && end != null) {
      return [for (var item = start.item; item <= _lastOf(end); item++) item];
    }
    if (start != null) return _forward(start);
    return _backward(end!);
  }

  int _lastOf(BookReadingPosition end) =>
      (end.within > 0 ? end.item : end.item - 1).clamp(0, _lastItem);

  List<int> _forward(BookReadingPosition start) {
    final items = [start.item];
    var filled = _extent(start.item) * (1 - start.within);
    while (filled < reach && items.last < _lastItem) {
      items.add(items.last + 1);
      filled += _extent(items.last);
    }
    return items;
  }

  List<int> _backward(BookReadingPosition end) {
    final last = _lastOf(end);
    final items = [last];
    var filled = end.item == last ? _extent(last) * end.within : _extent(last);
    while (filled < reach && items.first > 0) {
      items.insert(0, items.first - 1);
      filled += _extent(items.first);
    }
    return items;
  }
}
