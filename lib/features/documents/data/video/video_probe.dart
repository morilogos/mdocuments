import 'package:flutter/services.dart';

import 'video_channel.dart';
import 'video_info.dart';

typedef VideoProbeResult = ({VideoInfo info, Uint8List? frame});

class VideoProbe {
  const VideoProbe();

  static const _frameWidth = 480;

  Future<VideoProbeResult?> read(String path) async {
    try {
      final result = await VideoChannel.instance
          .invokeMapMethod<String, Object?>('probe', {
            'path': path,
            'maxWidth': _frameWidth,
          });
      if (result == null) return null;
      return (
        info: VideoInfo.fromJson(result),
        frame: result['frame'] as Uint8List?,
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
