import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/achievement_tally_repository.dart';

final achievementTallyRepositoryProvider = Provider<AchievementTallyRepository>(
  (ref) => const AchievementTallyRepository(),
);

class AchievementTallyNotifier
    extends AsyncNotifier<Map<AchievementEvent, int>> {
  @override
  Future<Map<AchievementEvent, int>> build() =>
      ref.read(achievementTallyRepositoryProvider).load();

  Future<void> record(AchievementEvent event) async {
    final current = await future;
    final count = (current[event] ?? 0) + 1;
    await ref.read(achievementTallyRepositoryProvider).save(event, count);
    state = AsyncData({...current, event: count});
  }
}

final achievementTallyProvider =
    AsyncNotifierProvider<AchievementTallyNotifier, Map<AchievementEvent, int>>(
      AchievementTallyNotifier.new,
    );
