import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/achievement.dart';
import '../data/achievement_ledger.dart';
import '../data/achievement_ledger_repository.dart';
import 'achievement_catalog.dart';
import 'achievement_progress.dart';
import 'experience.dart';

final achievementLedgerRepositoryProvider =
    Provider<AchievementLedgerRepository>(
      (ref) => const AchievementLedgerRepository(),
    );

class AchievementsNotifier extends AsyncNotifier<AchievementLedger> {
  AchievementsNotifier({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  Future<void> _queue = Future.value();

  @override
  Future<AchievementLedger> build() =>
      ref.read(achievementLedgerRepositoryProvider).load();

  Future<AchievementGain?> reconcile(Map<AchievementId, int> values) {
    final result = _queue.then((_) => _reconcile(values));
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<AchievementGain?> _reconcile(Map<AchievementId, int> values) async {
    final ledger = await future;
    final at = _clock();
    final fresh = [
      for (final achievement in AchievementCatalog.all)
        for (final goal in achievement.goalsReachedBy(
          values[achievement.id] ?? 0,
        ))
          if (!ledger.has(achievement.id, goal.rank))
            AchievementUnlock(id: achievement.id, rank: goal.rank, at: at),
    ];
    if (fresh.isEmpty && ledger.seeded) return null;
    final next = ledger.record(fresh);
    await ref.read(achievementLedgerRepositoryProvider).save(next);
    state = AsyncData(next);
    if (!ledger.seeded) return null;
    final curve = ref.read(experienceCurveProvider);
    return AchievementGain(
      unlocks: fresh,
      experience: ExperienceGain(
        before: curve.levelOf(ledger.experience),
        after: curve.levelOf(next.experience),
      ),
    );
  }
}

final class AchievementGain {
  const AchievementGain({required this.unlocks, required this.experience});

  final List<AchievementUnlock> unlocks;
  final ExperienceGain experience;
}

extension on AchievementLedger {
  int get experience => AchievementCatalog.experienceOf(all);
}

final achievementsProvider =
    AsyncNotifierProvider<AchievementsNotifier, AchievementLedger>(
      AchievementsNotifier.new,
    );

final achievementValuesProvider = FutureProvider<Map<AchievementId, int>>((
  ref,
) async {
  final values = await Future.wait([
    for (final achievement in AchievementCatalog.all)
      ref.watch(achievement.metric.future),
  ]);
  return {
    for (final (index, achievement) in AchievementCatalog.all.indexed)
      achievement.id: values[index],
  };
});

final achievementProgressProvider = FutureProvider<List<AchievementProgress>>((
  ref,
) async {
  final values = await ref.watch(achievementValuesProvider.future);
  final ledger = await ref.watch(achievementsProvider.future);
  return [
    for (final achievement in AchievementCatalog.all)
      AchievementProgress(
        achievement: achievement,
        value: values[achievement.id] ?? 0,
        unlocked: ledger.ranksOf(achievement.id),
      ),
  ];
});

final achievementSummaryProvider = Provider<AchievementSummary?>((ref) {
  final progress = ref.watch(achievementProgressProvider).value;
  return progress == null ? null : AchievementSummary(progress);
});

final experienceCurveProvider = Provider<ExperienceCurve>(
  (ref) => const ExperienceCurve(),
);

final experienceProvider = Provider<ExperienceLevel?>((ref) {
  final ledger = ref.watch(achievementsProvider).value;
  if (ledger == null) return null;
  return ref.watch(experienceCurveProvider).levelOf(ledger.experience);
});
