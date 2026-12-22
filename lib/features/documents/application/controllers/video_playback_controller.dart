import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../../data/repositories/video_speed_repository.dart';
import '../../data/video/video_host.dart';
import 'reading_progress_controller.dart';

enum VideoSpeed {
  half(0.5),
  threeQuarters(0.75),
  normal(1.0),
  quarterFaster(1.25),
  halfFaster(1.5),
  twice(2.0);

  const VideoSpeed(this.rate);

  final double rate;

  static VideoSpeed of(double? rate) =>
      values.where((speed) => speed.rate == rate).firstOrNull ?? normal;
}

class VideoPlaybackController extends ChangeNotifier {
  VideoPlaybackController({
    required this.path,
    required this._progress,
    required this._speeds,
    required this.onFinished,
    this._host = const VideoHost(),
    VideoPlayerController Function(String path)? createPlayer,
  }) : player = (createPlayer ?? _filePlayer)(path);

  static const seekStep = Duration(seconds: 10);
  static const _finishedAt = 0.95;
  static const _restartFrom = 0.98;
  static const _saveEvery = Duration(seconds: 5);

  final String path;
  final VideoPlayerController player;
  final VoidCallback onFinished;
  final ReadingProgressController<double> _progress;
  final VideoSpeedRepository _speeds;
  final VideoHost _host;

  bool _ready = false;
  bool _failed = false;
  bool _finished = false;
  bool _playing = false;
  bool _disposed = false;
  VideoSpeed _speed = VideoSpeed.normal;
  Duration _lastSaved = Duration.zero;

  static VideoPlayerController _filePlayer(String path) =>
      VideoPlayerController.file(File(path));

  bool get ready => _ready;

  bool get started => _ready && player.value.position > Duration.zero;

  bool get failed => _failed;

  VideoSpeed get speed => _speed;

  VideoPlayerValue get value => player.value;

  Duration get duration => player.value.duration;

  Duration get position => player.value.position;

  double get fraction => _fractionOf(position);

  Future<void> load() async {
    try {
      await Future.wait([player.initialize(), _progress.load()]);
    } on Object {
      _fail();
      return;
    }
    if (_disposed) return;
    _speed = VideoSpeed.of(await _speeds.load(path));
    await player.setPlaybackSpeed(_speed.rate);
    final saved = _progress.initialPosition;
    if (saved > 0 && saved < _restartFrom) {
      await player.seekTo(duration * saved);
    }
    _lastSaved = player.value.position;
    player.addListener(_onTick);
    _ready = true;
    notifyListeners();
    await play();
  }

  Future<void> play() async {
    if (ended) await player.seekTo(Duration.zero);
    await player.play();
  }

  Future<void> pause() => player.pause();

  Future<void> togglePlay() => player.value.isPlaying ? pause() : play();

  Future<void> seekBy(Duration delta) => seekTo(position + delta);

  Future<void> seekTo(Duration target) async {
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > duration ? duration : target);
    await player.seekTo(clamped);
    _save(clamped);
  }

  Future<void> setSpeed(VideoSpeed speed) async {
    _speed = speed;
    notifyListeners();
    await player.setPlaybackSpeed(speed.rate);
    await _speeds.save(path, speed.rate);
  }

  bool get ended => duration > Duration.zero && position >= duration;

  double _fractionOf(Duration at) => duration.inMilliseconds <= 0
      ? 0
      : (at.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);

  void _onTick() {
    final value = player.value;
    if (value.hasError) {
      _fail();
      return;
    }
    if (value.isPlaying != _playing) {
      _playing = value.isPlaying;
      unawaited(_host.keepScreenOn(on: _playing));
      _save(value.position);
    }
    if ((value.position - _lastSaved).abs() >= _saveEvery) {
      _save(value.position);
    }
    if (!_finished && _fractionOf(value.position) >= _finishedAt) {
      _finished = true;
      onFinished();
    }
    notifyListeners();
  }

  void _save(Duration at) {
    _lastSaved = at;
    _progress.onPositionChanged(_fractionOf(at));
  }

  void _fail() {
    if (_failed || _disposed) return;
    _failed = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    player.removeListener(_onTick);
    if (_ready) _progress.onPositionChanged(fraction);
    _progress.dispose();
    unawaited(_host.keepScreenOn(on: false));
    unawaited(player.dispose());
    super.dispose();
  }
}
