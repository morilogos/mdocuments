import 'package:flutter/widgets.dart';

import 'book_page_chain.dart';

final class BookPagePhysics extends ScrollPhysics {
  const BookPagePhysics(this.chain, {super.parent});

  final BookPageChain chain;

  @override
  BookPagePhysics applyTo(ScrollPhysics? ancestor) =>
      BookPagePhysics(chain, parent: buildParent(ancestor));

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    final extent = position.viewportDimension;
    final first = chain.firstPage;
    final last = chain.lastPage;
    final min = first == null ? double.negativeInfinity : first * extent;
    final max = last == null ? double.infinity : last * extent;
    if (value < position.pixels && position.pixels <= min) {
      return value - position.pixels;
    }
    if (max <= position.pixels && position.pixels < value) {
      return value - position.pixels;
    }
    if (value < min && min < position.pixels) return value - min;
    if (position.pixels < max && max < value) return value - max;
    return super.applyBoundaryConditions(position, value);
  }
}
