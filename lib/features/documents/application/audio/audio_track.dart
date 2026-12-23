import 'package:reader_documents/features/documents/data/audio/audio_info.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

final class AudioTrack {
  const AudioTrack({required this.file, this.info, this.coverPath});

  final DocumentFile file;
  final AudioInfo? info;
  final String? coverPath;

  String get path => file.path;

  String get title => info?.title ?? file.name;

  String? get credits => info?.credits;
}
