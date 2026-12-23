import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

enum AudioEngineEvent { started, paused, completed, failed }

abstract interface class AudioEngine {
  Stream<Duration> get positions;

  Stream<AudioEngineEvent> get events;

  Duration get position;

  Future<Duration?> open(String path);

  void play();

  Future<void> pause();

  Future<void> seek(Duration position);

  Future<void> setSpeed(double rate);

  Future<void> stop();

  Future<void> dispose();
}

final class JustAudioEngine implements AudioEngine {
  JustAudioEngine() {
    _subscriptions = [
      _player.playerStateStream.listen(_onState, onError: (_) => _fail()),
      _player.errorStream.listen((_) => _fail()),
    ];
  }

  static const _tick = Duration(milliseconds: 250);

  final _player = AudioPlayer();
  final _events = StreamController<AudioEngineEvent>.broadcast();
  late final List<StreamSubscription<Object?>> _subscriptions;
  bool _sessionReady = false;
  bool _completed = false;
  bool? _playing;

  @override
  Stream<Duration> get positions =>
      _player.createPositionStream(minPeriod: _tick, maxPeriod: _tick);

  @override
  Stream<AudioEngineEvent> get events => _events.stream;

  @override
  Duration get position => _player.position;

  @override
  Future<Duration?> open(String path) async {
    await _prepareSession();
    return _player.setFilePath(path);
  }

  @override
  void play() => unawaited(_player.play());

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setSpeed(double rate) => _player.setSpeed(rate);

  @override
  Future<void> stop() async {
    _playing = null;
    await _player.stop();
  }

  @override
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _events.close();
    await _player.dispose();
  }

  Future<void> _prepareSession() async {
    if (_sessionReady) return;
    _sessionReady = true;
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());
  }

  void _onState(PlayerState state) {
    if (state.processingState == ProcessingState.completed) {
      if (_completed) return;
      _completed = true;
      _playing = false;
      unawaited(_player.pause());
      _events.add(AudioEngineEvent.completed);
      return;
    }
    _completed = false;
    if (state.playing == _playing) return;
    _playing = state.playing;
    _events.add(
      state.playing ? AudioEngineEvent.started : AudioEngineEvent.paused,
    );
  }

  void _fail() {
    if (!_events.isClosed) _events.add(AudioEngineEvent.failed);
  }
}
