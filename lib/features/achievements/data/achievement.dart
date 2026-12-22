enum AchievementRank {
  bronze(xp: 10),
  silver(xp: 25),
  gold(xp: 50),
  titan(xp: 100);

  const AchievementRank({required this.xp});

  final int xp;
}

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
  const AchievementGoal(this.rank, this.threshold, {this._xp});

  final AchievementRank rank;
  final int threshold;
  final int? _xp;

  int get xp => _xp ?? rank.xp;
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
