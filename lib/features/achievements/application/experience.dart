final class ExperienceCurve {
  const ExperienceCurve({this.step = 25});

  final int step;

  int floorOf(int level) => step * (level - 1) * level ~/ 2;

  ExperienceLevel levelOf(int xp) {
    var level = 1;
    while (xp >= floorOf(level + 1)) {
      level++;
    }
    return ExperienceLevel(
      level: level,
      xp: xp,
      floor: floorOf(level),
      ceiling: floorOf(level + 1),
    );
  }
}

final class ExperienceLevel {
  const ExperienceLevel({
    required this.level,
    required this.xp,
    required this.floor,
    required this.ceiling,
  });

  final int level;
  final int xp;
  final int floor;
  final int ceiling;

  int get next => level + 1;

  int get remaining => ceiling - xp;

  double get fraction => (xp - floor) / (ceiling - floor);
}

final class ExperienceGain {
  const ExperienceGain({required this.before, required this.after});

  final ExperienceLevel before;
  final ExperienceLevel after;

  int get xp => after.xp - before.xp;

  bool get leveledUp => after.level > before.level;
}
