import '../data/achievement.dart';
import 'achievement_catalog.dart';

final class AchievementProgress {
  const AchievementProgress({
    required this.achievement,
    required this.value,
    required this.unlocked,
  });

  final Achievement achievement;
  final int value;
  final Map<AchievementRank, DateTime> unlocked;

  List<AchievementGoal> get goals => achievement.goals;

  Iterable<AchievementGoal> get reachedGoals =>
      goals.where((goal) => unlocked.containsKey(goal.rank));

  AchievementGoal? get reached => reachedGoals.lastOrNull;

  AchievementGoal? get next =>
      goals.where((goal) => !unlocked.containsKey(goal.rank)).firstOrNull;

  bool get isUnlocked => reached != null;

  bool get isComplete => next == null;

  DateTime? get reachedAt => switch (reached) {
    final goal? => unlocked[goal.rank],
    null => null,
  };

  double get fraction => switch (next) {
    final goal? => (value / goal.threshold).clamp(0.0, 1.0),
    null => 1,
  };
}

final class AchievementSummary {
  const AchievementSummary(this.progress);

  final List<AchievementProgress> progress;

  int get unlocked => progress.where((item) => item.isUnlocked).length;

  int get total => progress.length;

  int get ranksUnlocked =>
      progress.fold(0, (sum, item) => sum + item.reachedGoals.length);

  int get ranksTotal =>
      progress.fold(0, (sum, item) => sum + item.goals.length);

  double get fraction => total == 0 ? 0 : unlocked / total;

  AchievementProgress? get nextUp {
    final open = progress.where((item) => !item.isComplete).toList()
      ..sort((a, b) => b.fraction.compareTo(a.fraction));
    return open.firstOrNull;
  }
}
