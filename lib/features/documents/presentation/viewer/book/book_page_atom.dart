import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class BookPageAtom extends SingleChildRenderObjectWidget {
  const BookPageAtom({required super.child, super.key});

  @override
  RenderBookPageAtom createRenderObject(BuildContext context) =>
      RenderBookPageAtom();
}

class RenderBookPageAtom extends RenderProxyBox {
  double _extent = 0;

  double get extent => _extent;

  @override
  void performLayout() {
    super.performLayout();
    _extent = size.height;
  }
}
