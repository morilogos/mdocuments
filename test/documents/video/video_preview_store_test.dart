import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/preview_cache.dart';
import 'package:reader_documents/features/documents/data/video/video_info.dart';
import 'package:reader_documents/features/documents/data/video/video_preview_store.dart';
import 'package:reader_documents/features/documents/data/video/video_probe.dart';

class _CountingProbe implements VideoProbe {
  _CountingProbe(this.result);

  final VideoProbeResult? result;
  int calls = 0;

  @override
  Future<VideoProbeResult?> read(String path) async {
    calls++;
    return result;
  }
}

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('video');
  });

  tearDown(() => dir.delete(recursive: true));

  VideoPreviewStore storeWith(VideoProbe probe) => VideoPreviewStore(
    cache: PreviewCache(() async => Directory('${dir.path}/previews')),
    probe: probe,
  );

  File video(String name) => File('${dir.path}/$name')..writeAsBytesSync([1]);

  test('probes a video once and keeps its info and frame on disk', () async {
    final frame = Uint8List.fromList([7, 8, 9]);
    final probe = _CountingProbe((
      info: const VideoInfo(
        duration: Duration(seconds: 75),
        width: 1280,
        height: 720,
      ),
      frame: frame,
    ));
    final path = video('clip.mp4').path;

    final first = storeWith(probe);
    expect((await first.info(path))?.duration, const Duration(seconds: 75));
    expect(await first.frame(path), frame);

    final reopened = storeWith(probe);
    expect((await reopened.info(path))?.isLandscape, isTrue);
    expect(await reopened.frame(path), frame);
    expect(probe.calls, 1);
  });

  test('remembers a video the platform cannot read', () async {
    final probe = _CountingProbe(null);
    final store = storeWith(probe);
    final path = video('broken.mkv').path;

    expect(await store.info(path), isNull);
    expect(await store.frame(path), isNull);
    expect(probe.calls, 1);
  });
}
