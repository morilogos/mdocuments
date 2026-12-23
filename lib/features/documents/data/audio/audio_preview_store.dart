import 'dart:io';
import 'dart:typed_data';

import '../preview_cache.dart';
import 'audio_info.dart';
import 'audio_probe.dart';

final class AudioPreviewStore {
  AudioPreviewStore({PreviewCache? cache, this.probe = const AudioProbe()})
    : cache = cache ?? PreviewCache.temporary(_folder);

  static final instance = AudioPreviewStore();

  static const _folder = 'audio_previews';
  static const _infoKind = 'audio';
  static const _coverKind = 'cover';

  final PreviewCache cache;
  final AudioProbe probe;

  Future<AudioInfo?> info(String path) async {
    final bytes = await cache.read(path, _infoKind, () => _probe(path));
    return bytes.isEmpty ? null : AudioInfo.decode(bytes);
  }

  Future<Uint8List?> cover(String path) async {
    await info(path);
    final bytes = await cache.read(path, _coverKind, () async => Uint8List(0));
    return bytes.isEmpty ? null : bytes;
  }

  Future<File?> coverFile(String path) async {
    if (await cover(path) == null) return null;
    return cache.fileOf(path, _coverKind);
  }

  Future<Uint8List> _probe(String path) async {
    final result = await probe.read(path);
    if (result == null) return Uint8List(0);
    await cache.write(path, _coverKind, result.cover ?? Uint8List(0));
    return result.info.encode();
  }
}
