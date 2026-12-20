import 'package:flutter/services.dart';

class PlayUpdateChannel {
  const PlayUpdateChannel();

  static const _channel = MethodChannel(
    'uz.freyzan.mdocumentsmanager/play_updates',
  );

  Future<bool> check() => _call('check');

  Future<bool> install() => _call('install');

  void onDownloaded(void Function()? handler) => _channel.setMethodCallHandler(
    handler == null
        ? null
        : (call) async {
            if (call.method == 'downloaded') handler();
          },
  );

  Future<bool> _call(String method) async {
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
