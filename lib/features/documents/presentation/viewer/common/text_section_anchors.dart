import 'package:flutter/widgets.dart';

import '../contract/document_viewer_controller.dart';

final class TextSectionAnchors {
  TextSectionAnchors(this.sections)
    : _keys = [for (final _ in sections) GlobalKey()];

  final List<DocumentSection> sections;
  final List<GlobalKey> _keys;

  GlobalKey keyFor(int index) => _keys[index];

  BuildContext? contextOf(int index) =>
      index >= 0 && index < _keys.length ? _keys[index].currentContext : null;

  int? sectionAbove(double line) {
    int? current;
    for (final (index, key) in _keys.indexed) {
      final box = key.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy > line) break;
      current = index;
    }
    return current;
  }
}
