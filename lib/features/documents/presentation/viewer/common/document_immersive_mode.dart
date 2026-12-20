import 'package:flutter/services.dart';

final class DocumentImmersiveMode {
  static bool _hidden = false;

  void apply({required bool hideSystemBars}) {
    if (_hidden == hideSystemBars) return;
    _hidden = hideSystemBars;
    SystemChrome.setEnabledSystemUIMode(
      hideSystemBars ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  void restore() => apply(hideSystemBars: false);
}
