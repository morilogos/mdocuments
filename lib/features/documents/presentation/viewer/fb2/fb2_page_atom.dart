import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class Fb2PageAtom extends SingleChildRenderObjectWidget {
  const Fb2PageAtom({required super.child, super.key});

  @override
  RenderFb2PageAtom createRenderObject(BuildContext context) =>
      RenderFb2PageAtom();
}

class RenderFb2PageAtom extends RenderProxyBox {
  double _extent = 0;

  double get extent => _extent;

  @override
  void performLayout() {
    super.performLayout();
    _extent = size.height;
  }
}
