import 'package:flutter/widgets.dart';

class AppStableInsets extends StatefulWidget {
  const AppStableInsets({required this.child, super.key});

  final Widget child;

  @override
  State<AppStableInsets> createState() => _AppStableInsetsState();
}

class _AppStableInsetsState extends State<AppStableInsets> {
  _SeenInsets? _seen;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final seen = _seen = _SeenInsets.of(media, _seen);
    return MediaQuery(
      data: media.copyWith(padding: seen.padding, viewPadding: seen.padding),
      child: widget.child,
    );
  }
}

@immutable
final class _SeenInsets {
  const _SeenInsets(this.size, this.padding);

  factory _SeenInsets.of(MediaQueryData media, _SeenInsets? previous) {
    final padding = _widest(media.padding, media.viewPadding);
    if (previous == null || previous.size != media.size) {
      return _SeenInsets(media.size, padding);
    }
    return _SeenInsets(media.size, _widest(previous.padding, padding));
  }

  final Size size;
  final EdgeInsets padding;

  static EdgeInsets _widest(EdgeInsets a, EdgeInsets b) => EdgeInsets.fromLTRB(
    a.left > b.left ? a.left : b.left,
    a.top > b.top ? a.top : b.top,
    a.right > b.right ? a.right : b.right,
    a.bottom > b.bottom ? a.bottom : b.bottom,
  );
}
