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
    final unlocks = await ref
        .read(achievementsProvider.notifier)
        .reconcile(values);
    if (unlocks.isEmpty) return;
    final notifications = ref.read(notificationsProvider.notifier);
    for (final unlock in unlocks) {
      await notifications.post(
        AchievementUnlocked(achievement: unlock.id, rank: unlock.rank),
      );
    }
    if (mounted) _announce(unlocks);
  }

  void _announce(List<AchievementUnlock> unlocks) {
    final l10n = AppLocalizations.of(context)!;
    final first = unlocks.first;
    final others = unlocks.length - 1;
    AppToast.show(
      context: context,
      icon: AppIcons.trophy,
      afterCurrent: true,
      title: Text(
        l10n.achievementUnlockedToast(
          AchievementCatalog.of(first.id).nameAt(l10n, first.rank),
        ),
      ),
      description: others > 0
          ? Text(l10n.achievementUnlockedMore(others))
          : null,
      action: AppToastAction(
        label: l10n.achievementsOpen,
        onPressed: () => AchievementsScreen.open(context),
      ),
    );
  }
}
