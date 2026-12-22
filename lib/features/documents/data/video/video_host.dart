import 'package:flutter/services.dart';

import 'video_channel.dart';

class VideoHost {
  const VideoHost();

  Future<void> keepScreenOn({required bool on}) async {
    try {
      await VideoChannel.instance.invokeMethod<void>('keepScreenOn', {
        'on': on,
      });
    } on MissingPluginException {
      return;
    }
  }

  Future<bool> openExternally(String path, String? mimeType) async {
    try {
      return await VideoChannel.instance.invokeMethod<bool>('openExternally', {
            'path': path,
            'mimeType': mimeType,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    }
  }
}
