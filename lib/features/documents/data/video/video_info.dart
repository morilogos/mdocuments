import 'dart:convert';
import 'dart:typed_data';

final class VideoInfo {
  const VideoInfo({
    required this.duration,
    required this.width,
    required this.height,
  });

  factory VideoInfo.fromJson(Map<String, Object?> json) => VideoInfo(
    duration: Duration(milliseconds: (json['durationMs']! as num).toInt()),
    width: (json['width']! as num).toInt(),
    height: (json['height']! as num).toInt(),
  );

  factory VideoInfo.decode(Uint8List bytes) => VideoInfo.fromJson(
    jsonDecode(utf8.decode(bytes)) as Map<String, Object?>,
  );

  final Duration duration;
  final int width;
  final int height;

  bool get isLandscape => width > height;

  Map<String, Object?> toJson() => {
    'durationMs': duration.inMilliseconds,
    'width': width,
    'height': height,
  };

  Uint8List encode() => utf8.encode(jsonEncode(toJson()));
}
