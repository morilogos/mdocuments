import 'achievement.dart';

final class AchievementLedger {
  const AchievementLedger({this.unlocks = const {}, this.seeded = false});

  factory AchievementLedger.fromJson(Object? json) {
    if (json is! Map) return const AchievementLedger();
    final ids = AchievementId.values.asNameMap();
    final ranks = AchievementRank.values.asNameMap();
    final stored = json['unlocks'];
    return AchievementLedger(
      seeded: json['seeded'] == true,
      unlocks: {
        if (stored is Map)
          for (final MapEntry(:key, :value) in stored.entries)
            if (ids[key] case final id? when value is Map)
              id: {
                for (final MapEntry(key: rank, value: at) in value.entries)
                  if (ranks[rank] case final rank? when at is int)
                    rank: DateTime.fromMillisecondsSinceEpoch(at),
              },
      },
    );
  }

  final Map<AchievementId, Map<AchievementRank, DateTime>> unlocks;
  final bool seeded;

  Map<AchievementRank, DateTime> ranksOf(AchievementId id) =>
      unlocks[id] ?? const {};

  bool has(AchievementId id, AchievementRank rank) =>
      ranksOf(id).containsKey(rank);

  Iterable<AchievementUnlock> get all => [
    for (final MapEntry(key: id, value: ranks) in unlocks.entries)
      for (final MapEntry(key: rank, value: at) in ranks.entries)
        AchievementUnlock(id: id, rank: rank, at: at),
  ];

  AchievementLedger record(Iterable<AchievementUnlock> fresh) {
    final next = {
      for (final MapEntry(:key, :value) in unlocks.entries) key: {...value},
    };
    for (final unlock in fresh) {
      (next[unlock.id] ??= {})[unlock.rank] = unlock.at;
    }
    return AchievementLedger(unlocks: next, seeded: true);
  }

  Map<String, Object?> toJson() => {
    'seeded': seeded,
    'unlocks': {
      for (final MapEntry(key: id, value: ranks) in unlocks.entries)
        id.name: {
          for (final MapEntry(key: rank, value: at) in ranks.entries)
            rank.name: at.millisecondsSinceEpoch,
        },
    },
  };
}
