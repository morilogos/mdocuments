import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/notifications/application/notifications_notifier.dart';
import 'package:reader_documents/features/notifications/data/notification_event.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/achievement_catalog.dart';
import '../application/achievements_notifier.dart';
import '../data/achievement.dart';
import 'achievement_texts.dart';
import 'achievements_screen.dart';

class AchievementUnlockListener extends ConsumerStatefulWidget {
  const AchievementUnlockListener({super.key});

  @override
  ConsumerState<AchievementUnlockListener> createState() =>
      _AchievementUnlockListenerState();
}

class _AchievementUnlockListenerState
    extends ConsumerState<AchievementUnlockListener> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(achievementValuesProvider, (_, next) {
      if (next case AsyncData(:final value)) unawaited(_reconcile(value));
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();

  Future<void> _reconcile(Map<AchievementId, int> values) async {
    final gain = await ref
        .read(achievementsProvider.notifier)
        .reconcile(values);
    if (gain == null) return;
    final notifications = ref.read(notificationsProvider.notifier);
    for (final unlock in gain.unlocks) {
      await notifications.post(
        AchievementUnlocked(achievement: unlock.id, rank: unlock.rank),
      );
    }
    if (mounted) _announce(gain);
  }

  void _announce(AchievementGain gain) {
    final l10n = AppLocalizations.of(context)!;
    final first = gain.unlocks.first;
    final others = gain.unlocks.length - 1;
    final reward = l10n.achievementXpReward(gain.experience.xp);
    _toast(
      l10n.achievementUnlockedToast(
        AchievementCatalog.of(first.id).nameAt(l10n, first.rank),
      ),
      others > 0 ? '${l10n.achievementUnlockedMore(others)} · $reward' : reward,
    );
    final level = gain.experience.after;
    if (gain.experience.leveledUp) {
      _toast(
        l10n.achievementLevelUpToast(level.level),
        l10n.achievementsToNextLevel(level.next, level.remaining),
      );
    }
  }

  void _toast(String title, String description) => AppToast.show(
    context: context,
    icon: AppIcons.trophy,
    afterCurrent: true,
    title: Text(title),
    description: Text(description),
    action: AppToastAction(
      label: AppLocalizations.of(context)!.achievementsOpen,
      onPressed: () => AchievementsScreen.open(context),
    ),
  );
}
