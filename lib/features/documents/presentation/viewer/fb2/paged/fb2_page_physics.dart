import 'package:flutter/widgets.dart';

import 'fb2_page_chain.dart';

final class Fb2PagePhysics extends ScrollPhysics {
  const Fb2PagePhysics(this.chain, {super.parent});

  final Fb2PageChain chain;

  @override
  Fb2PagePhysics applyTo(ScrollPhysics? ancestor) =>
      Fb2PagePhysics(chain, parent: buildParent(ancestor));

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
