import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../fb2_document.dart';
import '../fb2_page_atom.dart';
import '../fb2_reading_position.dart';

typedef Fb2PageResolved = void Function(
  Fb2ReadingPosition start,
  Fb2ReadingPosition end,
);

class Fb2PageWindow extends MultiChildRenderObjectWidget {
  const Fb2PageWindow({
    required this.document,
    required this.firstItem,
    required this.start,
    required this.end,
    required this.onResolved,
    required super.children,
    super.key,
  }) : assert(start != null || end != null);

  final Fb2Document document;
  final int firstItem;
  final Fb2ReadingPosition? start;
  final Fb2ReadingPosition? end;
  final Fb2PageResolved onResolved;

  @override
  RenderFb2PageWindow createRenderObject(BuildContext context) =>
      RenderFb2PageWindow(
        document: document,
        firstItem: firstItem,
        start: start,
        end: end,
        onResolved: onResolved,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderFb2PageWindow renderObject,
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
  Fb2ReadingPosition start,
  Fb2ReadingPosition end,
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
      if (node is RenderFb2PageAtom) {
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

class RenderFb2PageWindow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PageParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PageParentData> {
  RenderFb2PageWindow({
    required this._document,
    required this._firstItem,
    required this._start,
    required this._end,
    required this.onResolved,
  });

  static const _minAdvance = 1.0;

  Fb2Document _document;
  int _firstItem;
  Fb2ReadingPosition? _start;
  Fb2ReadingPosition? _end;
  Fb2PageResolved onResolved;

  double _visible = 0;
  (Fb2ReadingPosition, Fb2ReadingPosition)? _reported;
  final _clip = LayerHandle<ClipRectLayer>();

  set document(Fb2Document value) {
    if (identical(value, _document)) return;
    _document = value;
    markNeedsLayout();
  }

  set firstItem(int value) {
    if (value == _firstItem) return;
    _firstItem = value;
    markNeedsLayout();
  }

  set start(Fb2ReadingPosition? value) {
    if (value == _start) return;
    _start = value;
    markNeedsLayout();
  }

  set end(Fb2ReadingPosition? value) {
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
      (final Fb2ReadingPosition start, final Fb2ReadingPosition end) =>
        layout.fits(layout.fixed(start, end))
            ? layout.fixed(start, end)
            : layout.forward(start),
      (final Fb2ReadingPosition start, null) => layout.forward(start),
      (null, final Fb2ReadingPosition end) => layout.backward(end),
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

  void _report(Fb2ReadingPosition start, Fb2ReadingPosition end) {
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

  final Fb2Document document;
  final int firstItem;
  final List<RenderBox> children;
  final List<double> tops;
  final double total;
  final double height;

  int get _endItem => firstItem + children.length;

  bool fits(_PageBounds bounds) =>
      bounds.bottom - bounds.top <= height + _Lines._epsilon;

  double _extent(int index) => children[index].size.height;

  Fb2ReadingPosition _at(int index, double local) {
    final extent = _extent(index);
    if (local <= 0 || extent <= 0) {
      return Fb2ReadingPosition(item: firstItem + index, within: 0);
    }
    if (local >= extent) {
      return Fb2ReadingPosition(item: firstItem + index + 1, within: 0);
    }
    return Fb2ReadingPosition(item: firstItem + index, within: local / extent);
  }

  (double, Fb2ReadingPosition) _place(Fb2ReadingPosition position) {
    final index = position.item - firstItem;
    if (index < 0) return (0, Fb2ReadingPosition(item: firstItem, within: 0));
    if (index >= children.length) {
      return (total, Fb2ReadingPosition(item: _endItem, within: 0));
    }
    final local = _Lines(children[index])
        .before(position.within * _extent(index));
    return (tops[index] + local, _at(index, local));
  }

  _PageBounds fixed(Fb2ReadingPosition start, Fb2ReadingPosition end) {
    final (startY, from) = _place(start);
    final (endY, to) = _place(end);
    return (top: startY, bottom: endY, start: from, end: to);
  }

  _PageBounds forward(Fb2ReadingPosition start) {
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
      if (cut <= startY + RenderFb2PageWindow._minAdvance) cut = limit;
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
      end: Fb2ReadingPosition(item: _endItem, within: 0),
    );
  }

  _PageBounds backward(Fb2ReadingPosition end) {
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
      if (cut >= endY - RenderFb2PageWindow._minAdvance) cut = limit;
      return (top: cut, bottom: endY, start: _at(index, cut - top), end: to);
    }
    return (
      top: 0,
      bottom: endY,
      start: Fb2ReadingPosition(item: firstItem, within: 0),
      end: to,
    );
  }
}
