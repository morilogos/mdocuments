import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_page_spread.dart';

void main() {
  test('every page gets a viewport-shaped slot side by side', () {
    final spread = DocumentPageSpread.fit(
      pageSizes: const [Size(600, 800), Size(800, 600)],
      viewport: const Size(400, 800),
      padding: 0,
    );

    expect(spread.slot.width / spread.slot.height, closeTo(0.5, 1e-9));
    expect(spread.size.width, closeTo(spread.slot.width * 2, 1e-9));
    for (final (index, page) in spread.pages.indexed) {
      final slot = Offset(spread.offsetOf(index), 0) & spread.slot;
      expect(slot.contains(page.topLeft), isTrue);
      expect(slot.inflate(1e-6).contains(page.bottomRight), isTrue);
    }
    expect(spread.pages[1].width, closeTo(spread.slot.width, 1e-9));
  });

  test('a landscape viewport pairs pages after a single cover', () {
    final spread = DocumentPageSpread.fit(
      pageSizes: List.filled(6, const Size(600, 800)),
      viewport: const Size(800, 400),
      padding: 0,
    );

    expect(spread.slotCount, 4);
    expect([for (var s = 0; s < 4; s++) spread.firstPageOf(s)], [0, 1, 3, 5]);
    expect(spread.slotOf(4), 2);
    final middle = spread.slot.width / 2;
    expect(spread.pages[0].left, closeTo(middle, 1e-9));
    expect(spread.pages[1].right, closeTo(spread.offsetOf(1) + middle, 1e-9));
    expect(spread.pages[2].left, closeTo(spread.offsetOf(1) + middle, 1e-9));
    expect(spread.pageAt(spread.offsetOf(1) + middle + 1), 2);
    expect(spread.pages[5].right, closeTo(spread.offsetOf(3) + middle, 1e-9));
  });

  test('wide pages stay one per screen even on a landscape viewport', () {
    final spread = DocumentPageSpread.fit(
      pageSizes: List.filled(6, const Size(1600, 900)),
      viewport: const Size(800, 400),
      padding: 0,
    );

    expect(spread.slotCount, 6);
    expect(spread.firstPageOf(1), 1);
  });

  test('a swipe settles on the page the reader aimed for', () {
    int settle(double position, double velocity) => PageSwipe.target(
      position: position,
      extent: 1000,
      velocity: velocity,
      pageCount: 5,
    );

    expect(settle(1300, 0), 1);
    expect(settle(1600, 0), 2);
    expect(settle(1100, -800), 2);
    expect(settle(1900, 800), 1);
    expect(settle(0, 800), 0);
    expect(settle(4000, -800), 4);
  });

  test('a finger that wobbles during a tap does not turn the page', () {
    int settle(double position, double velocity) => PageSwipe.target(
      position: position,
      extent: 1000,
      velocity: velocity,
      pageCount: 5,
    );

    expect(settle(1012, -900), 1);
    expect(settle(988, 900), 1);
  });

  test('edge taps turn pages and the middle toggles the bars', () {
    expect(PageSwipe.zoneAt(10, 400), PageTapZone.previous);
    expect(PageSwipe.zoneAt(200, 400), PageTapZone.middle);
    expect(PageSwipe.zoneAt(390, 400), PageTapZone.next);
  });
}
