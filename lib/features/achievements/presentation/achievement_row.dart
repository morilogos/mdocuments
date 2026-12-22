import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/achievement_progress.dart';
import 'achievement_badge.dart';
import 'achievement_texts.dart';

class AchievementRow extends StatelessWidget {
  const AchievementRow({required this.progress, this.onTap, super.key});

  final AchievementProgress progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final achievement = progress.achievement;
    final unlocked = progress.isUnlocked;
    final next = progress.next;
    final showsProgress = next != null && (achievement.isTiered || !unlocked);
    final date = progress.reachedDate(l10n);
    final reward = next ?? progress.reached;

    return AppTappable(
      onPressed: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            AchievementBadge(icon: achievement.icon, unlocked: unlocked),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.xs,
                children: [
                  AppText(
                    progress.name(l10n),
                    variant: AppTextVariant.item,
                    color: unlocked ? null : palette.ink2,
                  ),
                  AppText(
                    achievement.description(l10n),
                    variant: AppTextVariant.caption,
                    color: unlocked ? null : palette.ink3,
                  ),
                  if (showsProgress) ...[
                    const SizedBox(height: AppSpacing.xs),
                    AppProgress(value: progress.fraction),
                  ],
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: AppSpacing.sm,
              children: [
                AppText(
                  showsProgress
                      ? '${progress.value} / ${next.threshold}'
                      : date ?? '—',
                  variant: AppTextVariant.meta,
                ),
                if (reward != null)
                  AppText(
                    l10n.achievementXpReward(reward.xp),
                    variant: AppTextVariant.meta,
                    color: identical(reward, next) ? null : palette.ink,
                  ),
                if (achievement.isTiered)
                  AchievementRankPips(
                    reached: progress.reachedGoals.length,
                    total: progress.goals.length,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
