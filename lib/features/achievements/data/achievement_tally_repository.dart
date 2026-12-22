import 'package:shared_preferences/shared_preferences.dart';

enum AchievementEvent { libraryDownload, conversion }

class AchievementTallyRepository {
  const AchievementTallyRepository();

  static const _prefix = 'achievements.tally.';

  Future<Map<AchievementEvent, int>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final event in AchievementEvent.values)
        event: ?prefs.getInt('$_prefix${event.name}'),
    };
  }

  Future<void> save(AchievementEvent event, int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_prefix${event.name}', count);
  }
}
