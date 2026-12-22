import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/achievements/application/achievement_catalog.dart';
import 'package:reader_documents/features/achievements/application/achievement_progress.dart';
import 'package:reader_documents/features/achievements/application/achievements_notifier.dart';
import 'package:reader_documents/features/achievements/data/achievement.dart';
import 'package:reader_documents/features/achievements/data/achievement_ledger.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('reconciling achievements', () {
    late ProviderContainer container;
    late AchievementsNotifier notifier;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      container = ProviderContainer();
      addTearDown(container.dispose);
      notifier = container.read(achievementsProvider.notifier);
    });

    test('unlocks earned before the first run silently', () async {
      final unlocks = await notifier.reconcile({AchievementId.reader: 30});

      expect(unlocks, isEmpty);
      final ledger = await container.read(achievementsProvider.future);
      expect(ledger.ranksOf(AchievementId.reader).keys, [
        AchievementRank.bronze,
        AchievementRank.silver,
      ]);
    });

    test('announces every rank reached since the last check', () async {
      await notifier.reconcile({AchievementId.reader: 3});

      final unlocks = await notifier.reconcile({
        AchievementId.reader: 30,
        AchievementId.firstBook: 30,
      });

      expect(
        unlocks.map((unlock) => (unlock.id, unlock.rank)),
        unorderedEquals([
          (AchievementId.firstBook, AchievementRank.bronze),
          (AchievementId.reader, AchievementRank.bronze),
          (AchievementId.reader, AchievementRank.silver),
        ]),
      );
      expect(await notifier.reconcile({AchievementId.reader: 30}), isEmpty);
    });

    test('keeps a rank when the count drops later', () async {
      await notifier.reconcile({});
      await notifier.reconcile({AchievementId.collector: 12});
      await notifier.reconcile({AchievementId.collector: 2});

      final reloaded = ProviderContainer();
      addTearDown(reloaded.dispose);
      final ledger = await reloaded.read(achievementsProvider.future);
      expect(
        ledger.has(AchievementId.collector, AchievementRank.bronze),
        isTrue,
      );
    });
  });

  group('the catalog', () {
    test('lists every achievement exactly once', () {
      expect(
        AchievementCatalog.all.map((achievement) => achievement.id),
        unorderedEquals(AchievementId.values),
      );
    });

    for (final achievement in AchievementCatalog.all) {
      test('${achievement.id.name} climbs its ranks in order', () {
        final goals = achievement.goals;
        expect(goals, isNotEmpty);
        for (final (previous, next) in [
          for (var index = 1; index < goals.length; index++)
            (goals[index - 1], goals[index]),
        ]) {
          expect(next.threshold, greaterThan(previous.threshold));
          expect(next.rank.index, greaterThan(previous.rank.index));
        }
        expect(goals.first.threshold, greaterThan(0));
      });
    }
  });

  test('a stored ledger skips achievements and ranks it does not know', () {
    final ledger = AchievementLedger.fromJson({
      'seeded': true,
      'unlocks': {
        'reader': {'bronze': 1000, 'platinum': 2000},
        'retired': {'bronze': 3000},
      },
    });

    expect(ledger.seeded, isTrue);
    expect(ledger.unlocks.keys, [AchievementId.reader]);
    expect(ledger.ranksOf(AchievementId.reader).keys, [AchievementRank.bronze]);
    expect(
      AchievementLedger.fromJson(ledger.toJson()).toJson(),
      ledger.toJson(),
    );
  });

  test('progress aims at the first rank not yet unlocked', () {
    final progress = AchievementProgress(
      achievement: AchievementCatalog.of(AchievementId.reader),
      value: 12,
      unlocked: {AchievementRank.bronze: DateTime(2026)},
    );

    expect(progress.reached?.rank, AchievementRank.bronze);
    expect(progress.next?.threshold, 25);
    expect(progress.fraction, closeTo(0.48, 1e-9));
    expect(progress.isComplete, isFalse);
  });
}
