import 'dart:math' as math;

import 'package:flutter/painting.dart';

final class DocumentPageSpread {
  DocumentPageSpread._(this.slot, this.pages, this._slotStarts);

  factory DocumentPageSpread.fit({
    required List<Size> pageSizes,
    required Size viewport,
    double padding = 8,
  }) {
    final paired = _pairs(pageSizes, viewport);
    final columns = paired ? 2 : 1;
    final aspect = viewport.width / viewport.height;
    final content = pageSizes.fold(
      1.0,
      (tallest, size) => math.max(
        tallest,
        math.max(size.height, size.width * columns / aspect),
      ),
    );
    final room = math.max(1.0, viewport.height - padding * 2);
    final slotHeight = content * viewport.height / room;
    final slot = Size(slotHeight * aspect, slotHeight);
    final inset = padding * slotHeight / viewport.height;
    final starts = paired
        ? [0, for (var page = 1; page < pageSizes.length; page += 2) page]
        : [for (var page = 0; page < pageSizes.length; page++) page];
    final cell = Size(
      (slot.width - inset * 2) / columns,
      slot.height - inset * 2,
    );
    final pages = List<Rect>.filled(pageSizes.length, Rect.zero);
    for (final (index, first) in starts.indexed) {
      final origin = Offset(index * slot.width + inset, inset);
      for (final (page, column) in _placements(
        first,
        pageSizes.length,
        paired,
      )) {
        final size = pageSizes[page];
        final scale = math.min(
          cell.width / size.width,
          cell.height / size.height,
        );
        final alignment = !paired
            ? Alignment.center
            : column == 0
            ? Alignment.centerRight
            : Alignment.centerLeft;
        pages[page] = alignment.inscribe(
          size * scale,
          origin + Offset(column * cell.width, 0) & cell,
        );
      }
    }
    return DocumentPageSpread._(slot, pages, starts);
  }

  static const _pairedScaleFloor = 0.75;

  static bool _pairs(List<Size> pageSizes, Size viewport) {
    if (viewport.width <= viewport.height || pageSizes.length < 2) {
      return false;
    }
    final aspects = [for (final size in pageSizes) size.width / size.height]
      ..sort();
    final aspect = aspects[aspects.length ~/ 2];
    double heightIn(double width) => math.min(width / aspect, viewport.height);
    return heightIn(viewport.width / 2) >=
        heightIn(viewport.width) * _pairedScaleFloor;
  }

  static List<(int, int)> _placements(int first, int count, bool paired) {
    if (!paired) return [(first, 0)];
    if (first == 0) return [(0, 1)];
    if (first + 1 < count) return [(first, 0), (first + 1, 1)];
    return [(first, 0)];
  }

  final Size slot;
  final List<Rect> pages;
  final List<int> _slotStarts;

  int get pageCount => pages.length;

  int get slotCount => _slotStarts.length;

  int get lastSlot => math.max(0, slotCount - 1);

  Size get size => Size(slot.width * slotCount, slot.height);

  DocumentPageSpread scaled(double factor) =>
      DocumentPageSpread._(slot * factor, [
        for (final page in pages)
          Rect.fromLTRB(
            page.left * factor,
            page.top * factor,
            page.right * factor,
            page.bottom * factor,
          ),
      ], _slotStarts);

  int slotOf(int page) {
    var index = 0;
    while (index < lastSlot && _slotStarts[index + 1] <= page) {
      index++;
    }
    return index;
  }

  int firstPageOf(int slotIndex) => _slotStarts[slotIndex.clamp(0, lastSlot)];

  int lastPageOf(int slotIndex) {
    final index = slotIndex.clamp(0, lastSlot);
    return index == lastSlot ? pageCount - 1 : _slotStarts[index + 1] - 1;
  }

  double offsetOf(int index) => index * slot.width;

  Offset centerOf(int index) =>
      Offset(offsetOf(index) + slot.width / 2, slot.height / 2);

  int slotAt(double x) => (x / slot.width).floor().clamp(0, lastSlot);

  int pageAt(double x) {
    final index = slotAt(x);
    final last = lastPageOf(index);
    for (var page = firstPageOf(index); page < last; page++) {
      if (x < pages[page].right) return page;
    }
    return last;
  }

  int settle({
    required double translation,
    required double zoom,
    required double velocity,
  }) => PageSwipe.target(
    position: -translation,
    extent: slot.width * zoom,
    velocity: velocity,
    pageCount: slotCount,
  );
}

enum PageTapZone {
  previous(-1),
  middle(0),
  next(1);

  const PageTapZone(this.step);

  final int step;
}

abstract final class PageSwipe {
  static const flingVelocity = 300.0;
  static const flingDistance = 48.0;
  static const edgeShare = 0.25;
  static const fitTolerance = 1.02;
  static const duration = Duration(milliseconds: 220);
  static const _pagedFriction = 1e-300;
  static const _scrollFriction = 0.0000135;

  static double friction({required bool paged}) =>
      paged ? _pagedFriction : _scrollFriction;

  static bool atFit(double zoom, double fitZoom) =>
      zoom <= fitZoom * fitTolerance;

  static int target({
    required double position,
    required double extent,
    required double velocity,
    required int pageCount,
  }) {
    final current = position / extent;
    final nearest = current.round();
    final flung = (position - nearest * extent).abs() >= flingDistance;
    final index = !flung
        ? nearest
        : velocity < -flingVelocity
        ? current.floor() + 1
        : velocity > flingVelocity
        ? current.ceil() - 1
        : nearest;
    return index.clamp(0, math.max(0, pageCount - 1));
  }

  static PageTapZone zoneAt(double x, double width) {
    if (x < width * edgeShare) return PageTapZone.previous;
    if (x > width * (1 - edgeShare)) return PageTapZone.next;
    return PageTapZone.middle;
  }
}
