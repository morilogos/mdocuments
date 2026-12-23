import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:reader_documents/core/storage/primitive_document_store.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../controllers/reading_progress_controller.dart';
import 'audio_engine.dart';
import 'audio_notifications.dart';
import 'audio_remote.dart';
import 'audio_snapshot.dart';
import 'audio_speed.dart';
import 'audio_track.dart';

enum AudioStatus { idle, loading, ready, failed }

class AudioPlayback extends ChangeNotifier implements AudioRemote {
  AudioPlayback({
    required this._createEngine,
    required this._loadTrack,
    required this._progressFor,
    required this._speeds,
    required this._markFinished,
    AudioNotifications Function(AudioRemote remote)? notifications,
  }) {
    _notifications = (notifications ?? SystemAudioNotifications.new)(this);
  }

  static const seekStep = Duration(seconds: 10);
  static const _finishedAt = 0.95;
  static const _restartFrom = 0.98;
  static const _saveEvery = Duration(seconds: 5);

  final AudioEngine Function() _createEngine;
  final Future<AudioTrack> Function(DocumentFile file) _loadTrack;
  final ReadingProgressController<double> Function(String path) _progressFor;
  final PrimitiveDocumentStore<double> _speeds;
  final Future<bool> Function(String path) _markFinished;
  late final AudioNotifications _notifications;
  final _finishedTracks = StreamController<DocumentFile>.broadcast();

  AudioEngine? _engine;
  final _subscriptions = <StreamSubscription<Object?>>[];
  ReadingProgressController<double>? _progress;
  AudioTrack? _track;
  AudioStatus _status = AudioStatus.idle;
  AudioSpeed _speed = AudioSpeed.normal;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  Duration _lastSaved = Duration.zero;
  bool _playing = false;
  bool _ended = false;
  bool _finished = false;
  int _session = 0;

  AudioTrack? get track => _track;

  bool get ready => _status == AudioStatus.ready;

  bool get failed => _status == AudioStatus.failed;

  bool get playing => _playing;

  bool get ended => _ended;

  AudioSpeed get speed => _speed;

  Duration get duration => _duration;

  Duration get position => _position;

  Duration get remaining => _duration - _position;

  double get fraction => _fractionOf(_position);

  Stream<DocumentFile> get finishedTracks => _finishedTracks.stream;

  bool plays(DocumentFile file) => _track?.path == file.path;

  Future<void> open(DocumentFile file) async {
    if (plays(file) && !failed) return;
    await _release();
    final session = ++_session;
    _track = AudioTrack(file: file);
    _status = AudioStatus.loading;
    _duration = Duration.zero;
    _position = Duration.zero;
    _playing = false;
    _ended = false;
    _finished = false;
    notifyListeners();

    final engine = _engineInUse();
    final progress = _progress = _progressFor(file.path);
    final AudioTrack loaded;
    final Duration? opened;
    try {
      final results = await (
        _loadTrack(file),
        progress.load(),
        engine.open(file.path),
      ).wait;
      loaded = results.$1;
      opened = results.$3;
    } on Object {
      if (session == _session) _fail();
      return;
    }
    if (session != _session) return;

    _track = loaded;
    _duration = opened ?? loaded.info?.duration ?? Duration.zero;
    _speed = AudioSpeed.of(await _speeds.load(file.path));
    await engine.setSpeed(_speed.rate);
    final saved = progress.initialPosition;
    if (saved > 0 && saved < _restartFrom) {
      _position = _duration * saved;
      await engine.seek(_position);
    }
    if (session != _session) return;
    _lastSaved = _position;
    _status = AudioStatus.ready;
    notifyListeners();
    engine.play();
    _publish();
  }

  @override
  Future<void> play() async {
    final engine = _engine;
    if (!ready || engine == null) return;
    if (_ended) await seekTo(Duration.zero);
    engine.play();
  }

  @override
  Future<void> pause() async {
    if (ready) await _engine?.pause();
  }

  Future<void> togglePlay() => _playing ? pause() : play();

  @override
  Future<void> seekBy(Duration delta) => seekTo(_position + delta);

  @override
  Future<void> seekTo(Duration target) async {
    final engine = _engine;
    if (!ready || engine == null) return;
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > _duration ? _duration : target);
    _position = clamped;
    _ended = false;
    notifyListeners();
    await engine.seek(clamped);
    _save(clamped);
    _publish();
  }

  Future<void> setSpeed(AudioSpeed speed) async {
    final track = _track;
    if (track == null) return;
    _speed = speed;
    notifyListeners();
    await _engine?.setSpeed(speed.rate);
    await _speeds.save(track.path, speed.rate);
    _publish();
  }

  @override
  Future<void> stop() async {
    _session++;
    await _release();
    _track = null;
    _status = AudioStatus.idle;
    _playing = false;
    _notifications.clear();
    notifyListeners();
  }

  Future<void> stopIfMissing() async {
    final track = _track;
    if (track != null && !await File(track.path).exists()) await stop();
  }

  AudioEngine _engineInUse() {
    final existing = _engine;
    if (existing != null) return existing;
    final engine = _engine = _createEngine();
    _subscriptions
      ..add(engine.positions.listen(_onPosition))
      ..add(engine.events.listen(_onEvent));
    return engine;
  }

  void _onPosition(Duration position) {
    if (!ready || _ended) return;
    _position = position > _duration && _duration > Duration.zero
        ? _duration
        : position;
    if ((_position - _lastSaved).abs() >= _saveEvery) _save(_position);
    _checkFinished();
    notifyListeners();
  }

  void _onEvent(AudioEngineEvent event) {
    if (!ready) return;
    switch (event) {
      case AudioEngineEvent.started:
        _playing = true;
        _ended = false;
      case AudioEngineEvent.paused:
        _playing = false;
        _position = _engine?.position ?? _position;
        _save(_position);
      case AudioEngineEvent.completed:
        _playing = false;
        _ended = true;
        _position = _duration;
        _save(_position);
        _checkFinished();
      case AudioEngineEvent.failed:
        _fail();
        return;
    }
    notifyListeners();
    _publish();
  }

  void _checkFinished() {
    final track = _track;
    if (_finished || track == null || fraction < _finishedAt) return;
    _finished = true;
    unawaited(_reportFinished(track.file));
  }

  Future<void> _reportFinished(DocumentFile file) async {
    if (await _markFinished(file.path) && !_finishedTracks.isClosed) {
      _finishedTracks.add(file);
    }
  }

  void _save(Duration at) {
    _lastSaved = at;
    _progress?.onPositionChanged(_fractionOf(at));
  }

  double _fractionOf(Duration at) => _duration.inMilliseconds <= 0
      ? 0
      : (at.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);

  void _publish() {
    final track = _track;
    if (track == null || !ready) return;
    _notifications.publish(
      AudioSnapshot(
        track: track,
        duration: _duration,
        position: _position,
        playing: _playing,
        speed: _speed.rate,
      ),
    );
  }

  void _fail() {
    if (_status == AudioStatus.failed) return;
    _status = AudioStatus.failed;
    _playing = false;
    _notifications.clear();
    notifyListeners();
  }

  Future<void> _release() async {
    final progress = _progress;
    _progress = null;
    if (progress != null) {
      if (ready) progress.onPositionChanged(fraction);
      progress.dispose();
    }
    if (_track != null) await _engine?.stop();
  }

  @override
  void dispose() {
    _session++;
    unawaited(_release());
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_engine?.dispose());
    unawaited(_finishedTracks.close());
    super.dispose();
  }
}
