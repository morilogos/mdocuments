import 'package:reader_documents/features/documents/data/audio/audio_preview_store.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import 'audio_track.dart';

final class AudioTrackLoader {
  const AudioTrackLoader(this._previews);

  static final instance = AudioTrackLoader(AudioPreviewStore.instance);

  final AudioPreviewStore _previews;

  Future<AudioTrack> load(DocumentFile file) async {
    final (info, cover) = await (
      _previews.info(file.path),
      _previews.coverFile(file.path),
    ).wait;
    return AudioTrack(file: file, info: info, coverPath: cover?.path);
  }
}
