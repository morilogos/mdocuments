import 'package:flutter/services.dart';

final class VideoOrientation {
  bool _landscape = false;

  bool get landscape => _landscape;

  Future<void> fit({required bool landscape}) {
    _landscape = landscape;
    return SystemChrome.setPreferredOrientations(
      landscape
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [DeviceOrientation.portraitUp],
    );
  }

  Future<void> rotate() => fit(landscape: !_landscape);

  Future<void> restore() => SystemChrome.setPreferredOrientations(const []);
}
