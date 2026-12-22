import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/achievement_progress.dart';
import '../application/achievements_notifier.dart';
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
          child: summary == null
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xl,
                  children: [
                    _SummaryCard(summary: summary),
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
  const _SummaryCard({required this.summary});

  final AchievementSummary summary;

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
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: '${summary.unlocked}',
                    style: AppTextStyles.display.copyWith(color: palette.ink),
                    children: [
                      TextSpan(
                        text: ' / ${summary.total}',
                        style: AppTextStyles.title.copyWith(
                          color: palette.ink3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              AppText(l10n.achievementsUnlocked),
            ],
          ),
          AppProgress(value: summary.fraction),
          AppText(
            l10n.achievementsRanks(summary.ranksUnlocked, summary.ranksTotal),
            variant: AppTextVariant.meta,
          ),
        ],
      ),
    );
  }
}
