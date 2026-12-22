import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:reader_documents/features/documents/application/controllers/video_playback_controller.dart';

abstract final class VideoStyle {
  static const background = Color(0xFF000000);
  static const glass = Color(0xC718181A);
  static const glassBorder = Color(0x1AFFFFFF);
  static const ink = Color(0xFFFFFFFF);
  static const inkMuted = Color(0xFFC4C4C0);
  static const track = Color(0x38FFFFFF);
  static const buffered = Color(0x61FFFFFF);
  static const ripple = Color(0x1FFFFFFF);
  static const scrim = Color(0x8C000000);
  static const controlSize = 52.0;
  static const playSize = 60.0;
  static const iconSize = 22.0;

  static BoxDecoration glassDecoration(BorderRadius radius) => BoxDecoration(
    color: glass,
    borderRadius: radius,
    border: Border.all(color: glassBorder),
  );
}

extension VideoClock on Duration {
  String get clock {
    final hours = inHours;
    final minutes = inMinutes.remainder(60);
    final seconds = inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
    }
    return '$minutes:$seconds';
  }
}

extension VideoSpeedLabel on VideoSpeed {
  String label(Locale locale) =>
      '${NumberFormat('0.##', locale.toLanguageTag()).format(rate)}×';
}
