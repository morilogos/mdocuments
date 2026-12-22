import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../book_document.dart';
import '../book_page_atom.dart';
import '../book_reading_position.dart';

typedef BookPageResolved = void Function(
  BookReadingPosition start,
  BookReadingPosition end,
);

class BookPageWindow extends MultiChildRenderObjectWidget {
  const BookPageWindow({
    required this.document,
    required this.firstItem,
    required this.start,
    required this.end,
    required this.onResolved,
    required super.children,
    super.key,
  }) : assert(start != null || end != null);

  final BookDocument document;
  final int firstItem;
  final BookReadingPosition? start;
  final BookReadingPosition? end;
  final BookPageResolved onResolved;

  @override
  RenderBookPageWindow createRenderObject(BuildContext context) =>
      RenderBookPageWindow(
        document: document,
        firstItem: firstItem,
        start: start,
        end: end,
        onResolved: onResolved,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderBookPageWindow renderObject,
  ) => renderObject
    ..document = document
    ..firstItem = firstItem
    ..start = start
    ..end = end
    ..onResolved = onResolved;
}

class _PageParentData extends ContainerBoxParentData<RenderBox> {}

typedef _PageBounds = ({
  double top,
  double bottom,
  BookReadingPosition start,
  BookReadingPosition end,
});

final class _Lines {
  _Lines(RenderBox box) : _spans = _collect(box);

  static const _epsilon = 0.5;

  final List<(double, double)> _spans;

  static List<(double, double)> _collect(RenderBox box) {
    final spans = <(double, double)>[];
    void visit(RenderObject node) {
      if (node is RenderParagraph) {
        final origin = MatrixUtils.transformPoint(
          node.getTransformTo(box),
          Offset.zero,
        );
        final length = node.text.toPlainText().length;
        for (final line in node.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: length),
        )) {
          spans.add((origin.dy + line.top, origin.dy + line.bottom));
        }
        return;
      }
      if (node is RenderBookPageAtom) {
        final origin = MatrixUtils.transformPoint(
          node.getTransformTo(box),
          Offset.zero,
        );
        spans.add((origin.dy, origin.dy + node.extent));
        return;
      }
      node.visitChildren(visit);
    }

    visit(box);
    spans.sort((a, b) => a.$1.compareTo(b.$1));
    final merged = <(double, double)>[];
    for (final span in spans) {
      final last = merged.isEmpty ? null : merged.last;
      if (last != null && span.$1 < last.$2 - _epsilon) {
        merged.last = (last.$1, span.$2 > last.$2 ? span.$2 : last.$2);
      } else {
        merged.add(span);
      }
    }
    return merged;
  }

  (double, double)? _across(double y) {
    for (final span in _spans) {
      if (span.$1 < y - _epsilon && span.$2 > y + _epsilon) return span;
      if (span.$1 > y) return null;
    }
    return null;
  }

  double before(double y) => _across(y)?.$1 ?? y;

  double after(double y) => _across(y)?.$2 ?? y;
}

class RenderBookPageWindow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PageParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PageParentData> {
  RenderBookPageWindow({
    required this._document,
    required this._firstItem,
    required this._start,
    required this._end,
    required this.onResolved,
  });

  static const _minAdvance = 1.0;

  BookDocument _document;
  int _firstItem;
  BookReadingPosition? _start;
  BookReadingPosition? _end;
  BookPageResolved onResolved;

  double _visible = 0;
  (BookReadingPosition, BookReadingPosition)? _reported;
  final _clip = LayerHandle<ClipRectLayer>();

  set document(BookDocument value) {
    if (identical(value, _document)) return;
    _document = value;
    markNeedsLayout();
  }

  set firstItem(int value) {
    if (value == _firstItem) return;
    _firstItem = value;
    markNeedsLayout();
  }

  set start(BookReadingPosition? value) {
    if (value == _start) return;
    _start = value;
    markNeedsLayout();
  }

  set end(BookReadingPosition? value) {
    if (value == _end) return;
    _end = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _PageParentData) {
      child.parentData = _PageParentData();
    }
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    final children = <RenderBox>[];
    final tops = <double>[];
    var top = 0.0;
    var child = firstChild;
    while (child != null) {
      child.layout(
        BoxConstraints.tightFor(width: size.width),
        parentUsesSize: true,
      );
      children.add(child);
      tops.add(top);
      top += child.size.height;
      child = childAfter(child);
    }
    final layout = _PageLayout(
      document: _document,
      firstItem: _firstItem,
      children: children,
      tops: tops,
      total: top,
      height: size.height,
    );
    final bounds = switch ((_start, _end)) {
      (final BookReadingPosition start, final BookReadingPosition end) =>
        layout.fits(layout.fixed(start, end))
            ? layout.fixed(start, end)
            : layout.forward(start),
      (final BookReadingPosition start, null) => layout.forward(start),
      (null, final BookReadingPosition end) => layout.backward(end),
      (null, null) => throw StateError('A page needs a start or an end'),
    };
    for (final (index, child) in children.indexed) {
      (child.parentData! as _PageParentData).offset = Offset(
        0,
        tops[index] - bounds.top,
      );
    }
    _visible = bounds.bottom - bounds.top;
    _report(bounds.start, bounds.end);
  }

  void _report(BookReadingPosition start, BookReadingPosition end) {
    if (_reported == (start, end)) return;
    _reported = (start, end);
    final callback = onResolved;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) callback(start, end);
    });
  }

  Rect get _window =>
      Offset.zero & Size(size.width, math.min(_visible, size.height));

  @override
  void paint(PaintingContext context, Offset offset) {
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      _window,
      defaultPaint,
      oldLayer: _clip.layer,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      _window.contains(position) &&
      defaultHitTestChildren(result, position: position);

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}

final class _PageLayout {
  const _PageLayout({
    required this.document,
    required this.firstItem,
    required this.children,
    required this.tops,
    required this.total,
    required this.height,
  });

  final BookDocument document;
  final int firstItem;
  final List<RenderBox> children;
  final List<double> tops;
  final double total;
  final double height;

  int get _endItem => firstItem + children.length;

  bool fits(_PageBounds bounds) =>
      bounds.bottom - bounds.top <= height + _Lines._epsilon;

  double _extent(int index) => children[index].size.height;

  BookReadingPosition _at(int index, double local) {
    final extent = _extent(index);
    if (local <= 0 || extent <= 0) {
      return BookReadingPosition(item: firstItem + index, within: 0);
    }
    if (local >= extent) {
      return BookReadingPosition(item: firstItem + index + 1, within: 0);
    }
    return BookReadingPosition(item: firstItem + index, within: local / extent);
  }

  (double, BookReadingPosition) _place(BookReadingPosition position) {
    final index = position.item - firstItem;
    if (index < 0) return (0, BookReadingPosition(item: firstItem, within: 0));
    if (index >= children.length) {
      return (total, BookReadingPosition(item: _endItem, within: 0));
    }
    final local = _Lines(children[index])
        .before(position.within * _extent(index));
    return (tops[index] + local, _at(index, local));
  }

  _PageBounds fixed(BookReadingPosition start, BookReadingPosition end) {
    final (startY, from) = _place(start);
    final (endY, to) = _place(end);
    return (top: startY, bottom: endY, start: from, end: to);
  }

  _PageBounds forward(BookReadingPosition start) {
    final (startY, from) = _place(start);
    final limit = startY + height;
    for (var index = 0; index < children.length; index++) {
      final top = tops[index];
      final bottom = top + _extent(index);
      if (top >= limit) {
        return (top: startY, bottom: top, start: from, end: _at(index, 0));
      }
      if (top > startY && document.startsChapter(firstItem + index)) {
        return (top: startY, bottom: top, start: from, end: _at(index, 0));
      }
      if (bottom <= limit) continue;
      var cut = top + _Lines(children[index]).before(limit - top);
      if (cut <= startY + RenderBookPageWindow._minAdvance) cut = limit;
      return (
        top: startY,
        bottom: cut,
        start: from,
        end: _at(index, cut - top),
      );
    }
    return (
      top: startY,
      bottom: total,
      start: from,
      end: BookReadingPosition(item: _endItem, within: 0),
    );
  }

  _PageBounds backward(BookReadingPosition end) {
    final (endY, to) = _place(end);
    final limit = endY - height;
    for (var index = children.length - 1; index >= 0; index--) {
      final top = tops[index];
      if (top >= endY) continue;
      if (top >= limit) {
        if (document.startsChapter(firstItem + index)) {
          return (top: top, bottom: endY, start: _at(index, 0), end: to);
        }
        continue;
      }
      var cut = top + _Lines(children[index]).after(limit - top);
      if (cut >= endY - RenderBookPageWindow._minAdvance) cut = limit;
      return (top: cut, bottom: endY, start: _at(index, cut - top), end: to);
    }
    return (
      top: 0,
      bottom: endY,
      start: BookReadingPosition(item: firstItem, within: 0),
      end: to,
    );
  }
}
