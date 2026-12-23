import 'package:flutter/services.dart';

import 'audio_channel.dart';
import 'audio_info.dart';

typedef AudioProbeResult = ({AudioInfo info, Uint8List? cover});

class AudioProbe {
  const AudioProbe();

  static const _coverSize = 512;

  Future<AudioProbeResult?> read(String path) async {
    try {
      final result = await AudioChannel.instance
          .invokeMapMethod<String, Object?>('probe', {
            'path': path,
            'maxSize': _coverSize,
          });
      if (result == null) return null;
      return (
        info: AudioInfo.fromJson(result),
        cover: result['cover'] as Uint8List?,
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
