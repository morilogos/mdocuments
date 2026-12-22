import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/achievement.dart';
import '../data/achievement_tally_repository.dart';
import 'achievement_metrics.dart';

final class Achievement {
  const Achievement({
    required this.id,
    required this.group,
    required this.metric,
    required this.goals,
  });

  final AchievementId id;
  final AchievementGroup group;
  final FutureProvider<int> metric;
  final List<AchievementGoal> goals;

  bool get isTiered => goals.length > 1;

  AchievementGoal? goalOf(AchievementRank rank) =>
      goals.where((goal) => goal.rank == rank).firstOrNull;

  Iterable<AchievementGoal> goalsReachedBy(int value) =>
      goals.where((goal) => value >= goal.threshold);
}

abstract final class AchievementCatalog {
  static final all = <Achievement>[
    Achievement(
      id: AchievementId.firstBook,
      group: AchievementGroup.reading,
      metric: AchievementMetrics.readDocuments,
      goals: const [AchievementGoal(AchievementRank.bronze, 1)],
    ),
    Achievement(
      id: AchievementId.reader,
      group: AchievementGroup.reading,
      metric: AchievementMetrics.readDocuments,
      goals: const [
        AchievementGoal(AchievementRank.bronze, 5),
        AchievementGoal(AchievementRank.silver, 25),
        AchievementGoal(AchievementRank.gold, 100),
        AchievementGoal(AchievementRank.titan, 500),
      ],
    ),
    Achievement(
      id: AchievementId.bigDocument,
      group: AchievementGroup.reading,
      metric: AchievementMetrics.largestReadDocument,
      goals: const [AchievementGoal(AchievementRank.bronze, 300, xp: 25)],
    ),
    Achievement(
      id: AchievementId.formats,
      group: AchievementGroup.reading,
      metric: AchievementMetrics.readFormats,
      goals: const [
        AchievementGoal(AchievementRank.bronze, 3),
        AchievementGoal(AchievementRank.silver, 5),
      ],
    ),
    Achievement(
      id: AchievementId.collector,
      group: AchievementGroup.collection,
      metric: AchievementMetrics.libraryDocuments,
      goals: const [
        AchievementGoal(AchievementRank.bronze, 10),
        AchievementGoal(AchievementRank.silver, 50),
        AchievementGoal(AchievementRank.gold, 200),
      ],
    ),
    Achievement(
      id: AchievementId.fromCatalog,
      group: AchievementGroup.collection,
      metric: AchievementMetrics.tally(AchievementEvent.libraryDownload),
      goals: const [AchievementGoal(AchievementRank.bronze, 1)],
    ),
    Achievement(
      id: AchievementId.highlights,
      group: AchievementGroup.text,
      metric: AchievementMetrics.highlights,
      goals: const [
        AchievementGoal(AchievementRank.bronze, 10),
        AchievementGoal(AchievementRank.silver, 100),
      ],
    ),
    Achievement(
      id: AchievementId.tags,
      group: AchievementGroup.text,
      metric: AchievementMetrics.tags,
      goals: const [AchievementGoal(AchievementRank.bronze, 5)],
    ),
    Achievement(
      id: AchievementId.conversion,
      group: AchievementGroup.text,
      metric: AchievementMetrics.tally(AchievementEvent.conversion),
      goals: const [AchievementGoal(AchievementRank.bronze, 1)],
    ),
  ];

  static Achievement of(AchievementId id) =>
      all.firstWhere((achievement) => achievement.id == id);

  static int experienceOf(Iterable<AchievementUnlock> unlocks) => unlocks.fold(
    0,
    (sum, unlock) => sum + (of(unlock.id).goalOf(unlock.rank)?.xp ?? 0),
  );

  static Iterable<Achievement> inGroup(AchievementGroup group) =>
      all.where((achievement) => achievement.group == group);
}
