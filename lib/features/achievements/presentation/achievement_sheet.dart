import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/achievement_progress.dart';
import '../data/achievement.dart';
import 'achievement_badge.dart';
import 'achievement_texts.dart';

class AchievementSheet extends StatelessWidget {
  const AchievementSheet({required this.progress, super.key});

  static const _maxWidth = 520.0;
  static const _badgeSize = 72.0;

  final AchievementProgress progress;

  static Future<void> show(BuildContext context, AchievementProgress progress) {
    final l10n = AppLocalizations.of(context)!;
    return AppSheet.showContent<void>(
      context: context,
      dismissLabel: l10n.cancel,
      builder: (context, scrollController) => SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: AchievementSheet(progress: progress),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final achievement = progress.achievement;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        Column(
          spacing: AppSpacing.sm,
          children: [
            AchievementBadge(
              icon: achievement.icon,
              unlocked: progress.isUnlocked,
              size: _badgeSize,
            ),
            Semantics(
              header: true,
              child: AppText(
                achievement.title(l10n),
                variant: AppTextVariant.title,
                textAlign: TextAlign.center,
              ),
            ),
            AppText(
              '${achievement.description(l10n)}. ${l10n.achievementsKeepNote}',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        AppListGroup(
          children: [
            for (final goal in progress.goals) _GoalRow(progress, goal),
          ],
        ),
      ],
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow(this.progress, this.goal);

  static const _markSize = 36.0;

  final AchievementProgress progress;
  final AchievementGoal goal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final unlockedAt = progress.unlocked[goal.rank];
    final current = identical(goal, progress.next);
    final reached = unlockedAt != null;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          Container(
            width: _markSize,
            height: _markSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: context.tokens.radii.pill,
              color: reached
                  ? palette.ink
                  : current
                  ? palette.sheet
                  : palette.shade,
              border: current ? Border.all(color: palette.ink, width: 2) : null,
            ),
            child: AppText(
              goal.rank.numeral,
              variant: AppTextVariant.meta,
              color: reached
                  ? palette.onInk
                  : current
                  ? palette.ink
                  : palette.ink3,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                if (progress.achievement.isTiered)
                  AppText(
                    goal.rank.label(l10n),
                    variant: AppTextVariant.item,
                    color: reached || current ? null : palette.ink2,
                  ),
                AppText('${goal.threshold}', variant: AppTextVariant.meta),
                if (current) ...[
                  const SizedBox(height: AppSpacing.xs),
                  AppProgress(value: progress.fraction),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: AppSpacing.xs,
            children: [
              AppText(switch (unlockedAt) {
                final at? => at.dayLabel(l10n),
                null when current => '${progress.value} / ${goal.threshold}',
                null => '—',
              }, variant: AppTextVariant.meta),
              AppText(
                l10n.achievementXpReward(goal.xp),
                variant: AppTextVariant.meta,
                color: reached ? palette.ink : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
