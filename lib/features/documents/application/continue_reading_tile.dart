import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

enum ContinueReadingTileAddResult { added, alreadyAdded, notAdded, error }

final class ContinueReadingSnapshot {
  const ContinueReadingSnapshot({
    required this.path,
    required this.title,
    required this.format,
    this.page,
    this.pageCount,
    this.fraction,
    this.coverPath,
  });

  final String path;
  final String title;
  final String format;
  final int? page;
  final int? pageCount;
  final double? fraction;
  final String? coverPath;

  ContinueReadingSnapshot withCover(String? coverPath) =>
      ContinueReadingSnapshot(
        path: path,
        title: title,
        format: format,
        page: page,
        pageCount: pageCount,
        fraction: fraction,
        coverPath: coverPath,
      );

  Map<String, Object?> toArguments() => {
    'path': path,
    'title': title,
    'format': format,
    'page': page,
    'pageCount': pageCount,
    'percent': fraction == null ? null : (fraction! * 100).round(),
    'coverPath': coverPath,
  };

  @override
  bool operator ==(Object other) =>
      other is ContinueReadingSnapshot &&
      other.path == path &&
      other.title == title &&
      other.format == format &&
      other.page == page &&
      other.pageCount == pageCount &&
      other.fraction == fraction &&
      other.coverPath == coverPath;

  @override
  int get hashCode =>
      Object.hash(path, title, format, page, pageCount, fraction, coverPath);
}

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

  static Future<void> update(ContinueReadingSnapshot? snapshot) async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>(
        'update',
        snapshot?.toArguments() ?? const <String, Object?>{},
      );
    } catch (_) {}
  }

  static Future<bool> canPinWidget() async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('canPinWidget') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> pinWidget() async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('pinWidget') ?? false;
    } catch (_) {
      return false;
    }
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
