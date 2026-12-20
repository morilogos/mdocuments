import 'dart:ui';

abstract final class AppViewport {
  static const _shortHeight = 520.0;

  static bool isShortLandscape(Size size) =>
      size.width > size.height && size.height < _shortHeight;
}
