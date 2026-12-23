import 'audio_track.dart';

final class AudioSnapshot {
  const AudioSnapshot({
    required this.track,
    required this.duration,
    required this.position,
    required this.playing,
    required this.speed,
  });

  final AudioTrack track;
  final Duration duration;
  final Duration position;
  final bool playing;
  final double speed;
}
