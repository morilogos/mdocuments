import 'dart:convert';
import 'dart:typed_data';

final class AudioInfo {
  const AudioInfo({
    required this.duration,
    this.title,
    this.artist,
    this.album,
  });

  factory AudioInfo.fromJson(Map<String, Object?> json) => AudioInfo(
    duration: Duration(milliseconds: (json['durationMs']! as num).toInt()),
    title: json['title'] as String?,
    artist: json['artist'] as String?,
    album: json['album'] as String?,
  );

  factory AudioInfo.decode(Uint8List bytes) => AudioInfo.fromJson(
    jsonDecode(utf8.decode(bytes)) as Map<String, Object?>,
  );

  final Duration duration;
  final String? title;
  final String? artist;
  final String? album;

  String? get credits {
    final parts = [?artist, ?album];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  Map<String, Object?> toJson() => {
    'durationMs': duration.inMilliseconds,
    'title': title,
    'artist': artist,
    'album': album,
  };

  Uint8List encode() => utf8.encode(jsonEncode(toJson()));
}
