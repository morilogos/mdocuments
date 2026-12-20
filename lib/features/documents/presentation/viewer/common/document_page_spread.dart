import 'dart:math' as math;

import 'package:flutter/painting.dart';

final class DocumentPageSpread {
  DocumentPageSpread._(this.slot, this.pages);

  factory DocumentPageSpread.fit({
    required List<Size> pageSizes,
    required Size viewport,
    double padding = 8,
  }) {
    final aspect = viewport.width / viewport.height;
    final content = pageSizes.fold(
      1.0,
      (tallest, size) =>
          math.max(tallest, math.max(size.height, size.width / aspect)),
    );
    final room = math.max(1.0, viewport.height - padding * 2);
    final slotHeight = content * viewport.height / room;
    final slot = Size(slotHeight * aspect, slotHeight);
    final inset = padding * slotHeight / viewport.height * 2;
    final inner = Size(slot.width - inset, slot.height - inset);
    return DocumentPageSpread._(slot, [
      for (final (index, size) in pageSizes.indexed)
        Alignment.center.inscribe(
          size * math.min(inner.width / size.width, inner.height / size.height),
          Offset(index * slot.width, 0) & slot,
        ),
    ]);
  }

  final Size slot;
  final List<Rect> pages;

  int get pageCount => pages.length;

  int get lastIndex => math.max(0, pages.length - 1);

  Size get size => Size(slot.width * pages.length, slot.height);

  DocumentPageSpread scaled(double factor) =>
      DocumentPageSpread._(slot * factor, [
        for (final page in pages)
          Rect.fromLTRB(
            page.left * factor,
            page.top * factor,
            page.right * factor,
            page.bottom * factor,
          ),
      ]);

  double offsetOf(int index) => index * slot.width;

  int indexAt(double x) => (x / slot.width).floor().clamp(0, lastIndex);

  int settle({
    required double translation,
    required double zoom,
    required double velocity,
  }) => PageSwipe.target(
    position: -translation,
    extent: slot.width * zoom,
    velocity: velocity,
    pageCount: pageCount,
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
  static const edgeShare = 0.25;
  static const fitTolerance = 1.02;
  static const duration = Duration(milliseconds: 220);
  static const _pagedFriction = 1e-9;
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
    final index = velocity < -flingVelocity
        ? current.floor() + 1
        : velocity > flingVelocity
        ? current.ceil() - 1
        : current.round();
    return index.clamp(0, math.max(0, pageCount - 1));
  }

  static PageTapZone zoneAt(double x, double width) {
    if (x < width * edgeShare) return PageTapZone.previous;
    if (x > width * (1 - edgeShare)) return PageTapZone.next;
    return PageTapZone.middle;
  }
}
