import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'achievement_ledger.dart';

class AchievementLedgerRepository {
  const AchievementLedgerRepository();

  static const _key = 'achievements.ledger';

  Future<AchievementLedger> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const AchievementLedger();
    return AchievementLedger.fromJson(jsonDecode(raw));
  }

  Future<void> save(AchievementLedger ledger) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(ledger.toJson()));
  }
}
