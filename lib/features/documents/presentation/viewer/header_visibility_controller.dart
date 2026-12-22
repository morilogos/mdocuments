import 'dart:async';

import 'package:flutter/foundation.dart';

class HeaderVisibilityController extends ChangeNotifier {
  HeaderVisibilityController({this.autoHideDelay = const Duration(seconds: 6)});

  final Duration autoHideDelay;

  bool _visible = true;
  Timer? _autoHideTimer;
  int _activeInteractions = 0;

  bool get visible => _visible;

  void scheduleAutoHide() {
    _autoHideTimer?.cancel();
    if (_activeInteractions > 0) return;
    _autoHideTimer = Timer(autoHideDelay, () {
      _visible = false;
      notifyListeners();
    });
  }

  void cancelAutoHide() => _autoHideTimer?.cancel();

  void beginInteraction() {
    _activeInteractions++;
    cancelAutoHide();
  }

  void endInteraction() {
    if (_activeInteractions == 0) return;
    _activeInteractions--;
    if (_activeInteractions == 0 && _visible) scheduleAutoHide();
  }

  void pin() {
    _autoHideTimer?.cancel();
    if (_visible) return;
    _visible = true;
    notifyListeners();
  }

  void toggle() {
    _visible = !_visible;
    notifyListeners();
    if (_visible) {
      scheduleAutoHide();
    } else {
      _autoHideTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _autoHideTimer?.cancel();
    super.dispose();
  }
}
