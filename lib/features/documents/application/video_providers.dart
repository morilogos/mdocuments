import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/video_speed_repository.dart';
import '../data/video/video_info.dart';
import '../data/video/video_preview_store.dart';

final videoSpeedRepositoryProvider = Provider<VideoSpeedRepository>(
  (ref) => const VideoSpeedRepository(),
);

final videoInfoProvider = FutureProvider.family<VideoInfo?, String>(
  (ref, path) => VideoPreviewStore.instance.info(path),
);
