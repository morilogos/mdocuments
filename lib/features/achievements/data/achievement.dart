enum AchievementRank { bronze, silver, gold, titan }

enum AchievementGroup { reading, collection, text }

enum AchievementId {
  firstBook,
  reader,
  bigDocument,
  formats,
  collector,
  fromCatalog,
  highlights,
  tags,
  conversion,
}

final class AchievementGoal {
  const AchievementGoal(this.rank, this.threshold);

  final AchievementRank rank;
  final int threshold;
}

final class AchievementUnlock {
  const AchievementUnlock({
    required this.id,
    required this.rank,
    required this.at,
  });

  final AchievementId id;
  final AchievementRank rank;
  final DateTime at;
}
