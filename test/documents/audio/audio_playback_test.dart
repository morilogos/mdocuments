import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/audio/audio_engine.dart';
import 'package:reader_documents/features/documents/application/audio/audio_notifications.dart';
import 'package:reader_documents/features/documents/application/audio/audio_playback.dart';
import 'package:reader_documents/features/documents/application/audio/audio_snapshot.dart';
import 'package:reader_documents/features/documents/application/audio/audio_track.dart';
import 'package:reader_documents/features/documents/application/controllers/reading_progress_controller.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/repositories/audio_speed_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/reading_offset_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeEngine implements AudioEngine {
  static const length = Duration(minutes: 10);

  final _positions = StreamController<Duration>.broadcast(sync: true);
  final _events = StreamController<AudioEngineEvent>.broadcast(sync: true);
  bool failing = false;
  bool playing = false;
  double rate = 1;
  String? opened;

  @override
  Duration position = Duration.zero;

  @override
  Stream<Duration> get positions => _positions.stream;

  @override
  Stream<AudioEngineEvent> get events => _events.stream;

  @override
  Future<Duration?> open(String path) async {
    if (failing) throw StateError('unsupported');
    opened = path;
    position = Duration.zero;
    return length;
  }

  @override
  void play() {
    playing = true;
    _events.add(AudioEngineEvent.started);
  }

  @override
  Future<void> pause() async {
    playing = false;
    _events.add(AudioEngineEvent.paused);
  }

  @override
  Future<void> seek(Duration position) async => this.position = position;

  @override
  Future<void> setSpeed(double rate) async => this.rate = rate;

  @override
  Future<void> stop() async => playing = false;

  @override
  Future<void> dispose() async {}

  void tick(Duration at) {
    position = at;
    _positions.add(at);
  }
}

class _SilentNotifications implements AudioNotifications {
  int cleared = 0;

  @override
  void publish(AudioSnapshot snapshot) {}

  @override
  void clear() => cleared++;
}

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

DocumentFile _audio(String name) => DocumentFile(
  path: '/library/$name',
  name: name,
  type: DocumentType.audio,
  sizeBytes: 1024,
  modifiedAt: DateTime(2026),
);

void main() {
  const offsets = ReadingOffsetRepository();
  const speeds = AudioSpeedRepository();
  late _FakeEngine engine;
  late _SilentNotifications notifications;
  late List<String> finished;
  late AudioPlayback playback;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    engine = _FakeEngine();
    notifications = _SilentNotifications();
    finished = [];
    playback = AudioPlayback(
      createEngine: () => engine,
      loadTrack: (file) async => AudioTrack(file: file),
      speeds: speeds,
      notifications: (_) => notifications,
      markFinished: (path) async {
        finished.add(path);
        return true;
      },
      progressFor: (path) => ReadingProgressController(
        repository: offsets,
        defaultPosition: 0.0,
        documentPath: path,
      ),
    );
  });

  tearDown(() => playback.dispose());

  test('resumes from the saved place at the remembered speed', () async {
    final book = _audio('book.m4b');
    await offsets.save(book.path, 0.5);
    await speeds.save(book.path, 1.5);

    await playback.open(book);

    expect(playback.ready, isTrue);
    expect(engine.position, const Duration(minutes: 5));
    expect(engine.rate, 1.5);
    expect(engine.playing, isTrue);
  });

  test('starts over when the file was left at its very end', () async {
    final book = _audio('book.mp3');
    await offsets.save(book.path, 0.99);

    await playback.open(book);

    expect(engine.position, Duration.zero);
  });

  test('marks the file listened once, at 95%', () async {
    final book = _audio('book.mp3');
    final announced = <DocumentFile>[];
    playback.finishedTracks.listen(announced.add);
    await playback.open(book);

    engine.tick(const Duration(minutes: 9));
    expect(finished, isEmpty);
    engine.tick(const Duration(minutes: 9, seconds: 30));
    engine.tick(const Duration(minutes: 9, seconds: 50));
    await _settle();

    expect(finished, [book.path]);
    expect(announced.map((file) => file.path), [book.path]);
  });

  test('keeps the place of the previous file when another opens', () async {
    final first = _audio('first.mp3');
    await playback.open(first);
    engine.tick(const Duration(minutes: 3));

    await playback.open(_audio('second.mp3'));
    await _settle();

    expect(await offsets.load(first.path), closeTo(0.3, 0.001));
    expect(engine.opened, '/library/second.mp3');
  });

  test('reports a file the phone cannot play', () async {
    engine.failing = true;

    await playback.open(_audio('broken.flac'));

    expect(playback.failed, isTrue);
    expect(playback.ready, isFalse);
  });

  test('stopping drops the track and the notification', () async {
    await playback.open(_audio('book.mp3'));

    await playback.stop();

    expect(playback.track, isNull);
    expect(engine.playing, isFalse);
    expect(notifications.cleared, 1);
  });
}
