import 'package:flutter/services.dart';

abstract final class AudioChannel {
  static const instance = MethodChannel('uz.freyzan.mdocumentsmanager/audio');
}
