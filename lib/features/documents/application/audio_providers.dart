import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/audio/audio_info.dart';
import '../data/audio/audio_preview_store.dart';
import '../data/repositories/audio_speed_repository.dart';
import 'audio/audio_engine.dart';
import 'audio/audio_playback.dart';
import 'audio/audio_track_loader.dart';
import 'controllers/reading_progress_controller.dart';
import 'documents_providers.dart';

final audioSpeedRepositoryProvider = Provider<AudioSpeedRepository>(
  (ref) => const AudioSpeedRepository(),
);

final audioInfoProvider = FutureProvider.family<AudioInfo?, String>(
  (ref, path) => AudioPreviewStore.instance.info(path),
);

final audioPlaybackProvider = Provider<AudioPlayback>((ref) {
  final playback = AudioPlayback(
    createEngine: JustAudioEngine.new,
    loadTrack: AudioTrackLoader.instance.load,
    speeds: ref.read(audioSpeedRepositoryProvider),
    markFinished: (path) => ref.read(readMarksProvider.notifier).finish(path),
    progressFor: (path) => ReadingProgressController(
      repository: ref.read(readingOffsetRepositoryProvider),
      defaultPosition: 0.0,
      documentPath: path,
      onSaved: () => ref.invalidate(lastReadingOffsetProvider(path)),
    ),
  );
  ref
    ..listen(documentsProvider, (_, _) => playback.stopIfMissing())
    ..onDispose(playback.dispose);
  return playback;
});
