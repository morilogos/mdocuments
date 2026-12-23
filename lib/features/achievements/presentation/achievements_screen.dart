import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/achievement_progress.dart';
import '../application/achievements_notifier.dart';
import '../application/experience.dart';
import '../data/achievement.dart';
import 'achievement_row.dart';
import 'achievement_sheet.dart';
import 'achievement_texts.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context)
          .push(AppPageRoute<void>(builder: (_) => const AchievementsScreen()));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final summary = ref.watch(achievementSummaryProvider);
    final experience = ref.watch(experienceProvider);

    return AppScaffold(
      header: AppHeader(
        title: l10n.achievementsTitle,
        backLabel: l10n.goBack,
        onBackTap: () => Navigator.of(context).maybePop(),
      ),
      child: AppScrollArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppHeader.topInset(context) + AppSpacing.sm,
            AppSpacing.lg,
            MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
          ),
          child: summary == null || experience == null
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xl,
                  children: [
                    _SummaryCard(summary: summary, experience: experience),
                    for (final group in AchievementGroup.values)
                      if (summary.progress
                              .where((item) => item.achievement.group == group)
                              .toList()
                          case final items when items.isNotEmpty)
                        AppListGroup(
                          label: group.label(l10n),
                          children: [
                            for (final item in items)
                              AchievementRow(
                                progress: item,
                                onTap: () =>
                                    AchievementSheet.show(context, item),
                              ),
                          ],
                        ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary, required this.experience});

  static const _levelSize = 56.0;

  final AchievementSummary summary;
  final ExperienceLevel experience;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Row(
            spacing: AppSpacing.md,
            children: [
              Container(
                width: _levelSize,
                height: _levelSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: context.tokens.radii.pill,
                  color: palette.ink,
                ),
                child: AppText(
                  '${experience.level}',
                  variant: AppTextVariant.title,
                  color: palette.onInk,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xs,
                  children: [
                    AppText(
                      l10n.achievementsLevel(experience.level),
                      variant: AppTextVariant.title,
                    ),
                    AppText(
                      l10n.achievementsToNextLevel(
                        experience.next,
                        experience.remaining,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppProgress(value: experience.fraction),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              AppText(
                l10n.achievementsExperience(experience.xp, experience.ceiling),
                variant: AppTextVariant.meta,
              ),
              AppText(
                l10n.achievementsCounts(
                  summary.unlocked,
                  summary.total,
                  summary.ranksUnlocked,
                  summary.ranksTotal,
                ),
                variant: AppTextVariant.meta,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
