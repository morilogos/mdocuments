import 'dart:typed_data';

import '../preview_cache.dart';
import 'video_info.dart';
import 'video_probe.dart';

final class VideoPreviewStore {
  VideoPreviewStore({PreviewCache? cache, this.probe = const VideoProbe()})
    : cache = cache ?? PreviewCache.temporary(_folder);

  static final instance = VideoPreviewStore();

  static const _folder = 'video_previews';
  static const _infoKind = 'video';
  static const _frameKind = 'frame';

  final PreviewCache cache;
  final VideoProbe probe;

  Future<VideoInfo?> info(String path) async {
    final bytes = await cache.read(path, _infoKind, () => _probe(path));
    return bytes.isEmpty ? null : VideoInfo.decode(bytes);
  }

  Future<Uint8List?> frame(String path) async {
    await info(path);
    final bytes = await cache.read(path, _frameKind, () async => Uint8List(0));
    return bytes.isEmpty ? null : bytes;
  }

  Future<Uint8List> _probe(String path) async {
    final result = await probe.read(path);
    if (result == null) return Uint8List(0);
    await cache.write(path, _frameKind, result.frame ?? Uint8List(0));
    return result.info.encode();
  }
}
