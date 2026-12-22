import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/config/app_brand.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/release_notes/application/whats_new.dart';
import 'package:reader_documents/features/release_notes/presentation/release_history_screen.dart';
import 'package:reader_documents/features/release_notes/presentation/release_notes_texts.dart';
import 'package:reader_documents/features/settings/presentation/about_screen.dart';
import 'package:reader_documents/features/settings/presentation/appearance_screen.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class HomeLinkCard extends StatelessWidget {
  const HomeLinkCard({
    required this.icon,
    required this.title,
    required this.summary,
    required this.screen,
    this.semanticsLabel,
    this.badge,
    super.key,
  });

  static const _iconSize = 20.0;
  static const _chevronSize = 18.0;

  final IconData icon;
  final String title;
  final String summary;
  final Widget screen;
  final String? semanticsLabel;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;

    return AppTappable(
      semanticsLabel: semanticsLabel ?? title,
      onPressed: () =>
          Navigator.of(context)
              .push(AppPageRoute<void>(builder: (_) => screen)),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            Icon(icon, size: _iconSize, color: palette.ink2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      Flexible(
                        child: AppText(title, variant: AppTextVariant.item),
                      ),
                      if (badge case final badge?)
                        AppBadge(
                          variant: AppBadgeVariant.outline,
                          child: Text(badge),
                        ),
                    ],
                  ),
                  AppText(
                    summary,
                    variant: AppTextVariant.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              AppIcons.chevronRight,
              size: _chevronSize,
              color: palette.ink3,
            ),
          ],
        ),
      ),
    );
  }
}

class HomeAboutCard extends StatelessWidget {
  const HomeAboutCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return HomeLinkCard(
      icon: AppIcons.info,
      title: AppBrand.name,
      summary: l10n.homeAboutSummary,
      semanticsLabel: l10n.aboutSectionTitle,
      screen: const AboutScreen(),
    );
  }
}

class HomeAppearanceCard extends StatelessWidget {
  const HomeAppearanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return HomeLinkCard(
      icon: AppIcons.palette,
      title: l10n.appearanceTitle,
      summary: l10n.homeAppearanceSummary,
      screen: const AppearanceScreen(),
    );
  }
}

class HomeWhatsNewCard extends ConsumerWidget {
  const HomeWhatsNewCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(releaseHistoryProvider).value?.latest;
    if (latest == null) return const SizedBox.shrink();
    return HomeLinkCard(
      icon: AppIcons.sparkles,
      title: AppLocalizations.of(context)!.whatsNewTitle,
      summary: latest.summary(context, separator: ', '),
      badge: '${latest.version}',
      screen: const ReleaseHistoryScreen(),
    );
  }
}
