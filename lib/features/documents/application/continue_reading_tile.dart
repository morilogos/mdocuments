import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

enum ContinueReadingTileAddResult { added, alreadyAdded, notAdded, error }

abstract final class ContinueReadingTile {
  static const _channel = MethodChannel(
    'uz.freyzan.mdocumentsmanager/continue_reading_tile',
  );

  static bool supported = Platform.isAndroid;
  static final StreamController<String> _opens =
      StreamController<String>.broadcast(sync: true);

  static bool _initialized = false;
  static String? _pendingPath;

  static Stream<String> get opened => _opens.stream;

  static void initialize() {
    if (_initialized || !supported) return;
    _initialized = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'opened') await claim();
    });
  }

  static Future<void> claim() async {
    final path = await takeLaunch();
    if (path != null) handleOpen(path);
  }

  static Future<String?> takeLaunch() async {
    if (!supported) return null;
    try {
      final path = await _channel.invokeMethod<String>('takeOpen');
      return path == null || path.isEmpty ? null : path;
    } catch (_) {
      return null;
    }
  }

  static void handleOpen(String path) {
    if (!_opens.hasListener) _pendingPath = path;
    _opens.add(path);
  }

  static String? takePending() {
    final path = _pendingPath;
    _pendingPath = null;
    return path;
  }

  static Future<void> update(String? path, String? title) async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('update', {
        'path': path,
        'title': title,
      });
    } catch (_) {}
  }

  static Future<bool> canRequest() async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('canRequest') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<ContinueReadingTileAddResult> requestAdd(String label) async {
    if (!supported) return ContinueReadingTileAddResult.error;
    try {
      final result = await _channel.invokeMethod<String>('requestAdd', {
        'label': label,
      });
      return switch (result) {
        'added' => ContinueReadingTileAddResult.added,
        'already_added' => ContinueReadingTileAddResult.alreadyAdded,
        'not_added' => ContinueReadingTileAddResult.notAdded,
        _ => ContinueReadingTileAddResult.error,
      };
    } catch (_) {
      return ContinueReadingTileAddResult.error;
    }
  }
}
