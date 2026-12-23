import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:reader_documents/features/documents/application/audio/audio_speed.dart';

extension AudioSpeedLabel on AudioSpeed {
  String label(Locale locale) =>
      '${NumberFormat('0.##', locale.toLanguageTag()).format(rate)}×';
}
