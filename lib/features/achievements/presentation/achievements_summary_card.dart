import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/achievement_progress.dart';
import '../application/achievements_notifier.dart';
import 'achievement_badge.dart';
import 'achievement_texts.dart';
import 'achievements_screen.dart';

class AchievementsSummaryCard extends ConsumerWidget {
  const AchievementsSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final summary = ref.watch(achievementSummaryProvider);
    final experience = ref.watch(experienceProvider);

    return AppTappable(
      onPressed: () => AchievementsScreen.open(context),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            Row(
              spacing: AppSpacing.md,
              children: [
                const AchievementBadge(icon: AppIcons.trophy, unlocked: true),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.xs,
                    children: [
                      AppText(
                        experience == null
                            ? l10n.achievementsTitle
                            : l10n.achievementsTitleLevel(experience.level),
                        variant: AppTextVariant.subtitle,
                      ),
                      if (summary != null)
                        AppText(
                          _nextUp(l10n, summary),
                          variant: AppTextVariant.caption,
                        ),
                    ],
                  ),
                ),
                Icon(
                  AppIcons.chevronRight,
                  size: 18,
                  color: context.tokens.palette.ink3,
                ),
              ],
            ),
            AppProgress(value: experience?.fraction ?? 0),
            Row(
              children: [
                Expanded(
                  child: AppText(
                    experience == null
                        ? ''
                        : l10n.achievementsExperience(
                            experience.xp,
                            experience.ceiling,
                          ),
                    variant: AppTextVariant.meta,
                  ),
                ),
                if (summary != null)
                  AppText(
                    '${summary.unlocked} / ${summary.total}',
                    variant: AppTextVariant.meta,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _nextUp(AppLocalizations l10n, AchievementSummary summary) {
    final next = summary.nextUp;
    final goal = next?.next;
    if (next == null || goal == null) return l10n.achievementsAllDone;
    return l10n.achievementsNextUp(
      next.achievement.nameAt(l10n, goal.rank),
      next.value,
      goal.threshold,
    );
  }
}
