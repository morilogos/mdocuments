import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/presentation/actions/continue_reading_tile_hint.dart';
import 'package:reader_documents/features/documents/presentation/actions/continue_reading_widget_commands.dart';
import 'package:reader_documents/features/documents/presentation/actions/library_export.dart';
import 'package:reader_documents/features/monitoring/presentation/monitoring_screen.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/hint_commands.dart';
import '../application/history_commands.dart';
import '../application/settings_providers.dart';
import '../data/app_settings.dart';
import 'about_developer_screen.dart';
import 'about_screen.dart';
import 'appearance_screen.dart';
import 'language_picker.dart';
import 'palette_settings_section.dart';
import 'recent_shortcuts_hint.dart';
import 'theme_mode_picker.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return AppScrollArea(
      child: Padding(
        padding: EdgeInsets.only(
          top: AppHeader.topInset(context),
          bottom: AppBottomNav.bottomInset(context) + AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppLargeTitle(title: l10n.settingsTitle),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: ref
                  .watch(settingsProvider)
                  .when(
                    data: (settings) => _SettingsGroups(settings: settings),
                    loading: () => const _SettingsSkeleton(),
                    error: (error, _) => _SettingsError(
                      onRetry: () => ref.invalidate(settingsProvider),
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsGroups extends ConsumerWidget {
  const _SettingsGroups({required this.settings});

  final AppSettings settings;

  Future<void> _pickThemeMode(BuildContext context, WidgetRef ref) async {
    final mode = await ThemeModePicker.show(
      context,
      selected: settings.themeMode,
    );
    if (mode != null) {
      await ref.read(settingsProvider.notifier).setThemeMode(mode);
    }
  }

  Future<void> _pickLanguage(BuildContext context, WidgetRef ref) async {
    final language = await LanguagePicker.show(
      context,
      selected: settings.language,
    );
    if (language != null) {
      await ref.read(settingsProvider.notifier).setLanguage(language);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(settingsProvider.notifier);
    final tileHintVisible = ContinueReadingTileHint.visible(ref);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xl,
      children: [
        if (RecentShortcutsHint.visible(ref)) const RecentShortcutsHint(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: tileHintVisible ? AppSpacing.sm : AppSpacing.xl,
          children: [
            AppListGroup(
              label: l10n.generalSectionTitle,
              children: [
                AppListRow(
                  title: l10n.languageSectionTitle,
                  leading: AppIcons.languages,
                  value: LanguagePicker(l10n).label(settings.language),
                  chevron: true,
                  onTap: () => _pickLanguage(context, ref),
                ),
                if (ref.watch(continueReadingWidgetPinnableProvider).value ==
                    true)
                  AppListRow(
                    title: l10n.continueReadingWidgetTitle,
                    subtitle: l10n.continueReadingWidgetSubtitle,
                    leading: AppIcons.house,
                    action: true,
                    onTap: () => ContinueReadingWidgetCommands.pin(context),
                  ),
              ],
            ),
            if (tileHintVisible) const ContinueReadingTileHint(),
            AppListGroup(
              label: l10n.appearanceTitle,
              children: [
                AppListRow(
                  title: l10n.themeTitle,
                  leading: AppIcons.palette,
                  value: PaletteSettingsSection.label(l10n, settings.palette),
                  chevron: true,
                  onTap: () => Navigator.of(context).push(
                    AppPageRoute<void>(
                      builder: (_) => const AppearanceScreen(),
                    ),
                  ),
                ),
                AppListRow(
                  title: l10n.darkModeTitle,
                  subtitle: ThemeModePicker(l10n).label(settings.themeMode),
                  leading: AppIcons.moon,
                  chevron: true,
                  onTap: () => _pickThemeMode(context, ref),
                ),
                AppListRow(
                  title: l10n.warmFilterTitle,
                  subtitle: l10n.warmFilterHint,
                  leading: AppIcons.lamp,
                  onTap: notifier.toggleWarmReadingFilter,
                  trailing: AppSwitch(
                    value: settings.warmReadingFilter,
                    onChanged: (_) => notifier.toggleWarmReadingFilter(),
                  ),
                ),
              ],
            ),
          ],
        ),
        AppListGroup(
          label: l10n.accessibilitySectionTitle,
          children: [
            AppListRow(
              title: l10n.monitoringTitle,
              subtitle: l10n.monitoringSubtitle,
              leading: AppIcons.chartPie,
              chevron: true,
              onTap: () => Navigator.of(context).push(
                AppPageRoute<void>(builder: (_) => const MonitoringScreen()),
              ),
            ),
            AppListRow(
              title: l10n.exportAllTitle,
              action: true,
              subtitle: l10n.exportAllHint,
              leading: AppIcons.hardDrive,
              onTap: () => LibraryExport.exportAll(context, ref),
            ),
            AppListRow(
              title: l10n.resetHintsTitle,
              action: true,
              subtitle: l10n.resetHintsHint,
              leading: AppIcons.rotateCw,
              onTap: () => HintCommands.resetAll(context, ref),
            ),
            AppListRow(
              title: l10n.clearDocumentHistoryTitle,
              action: true,
              subtitle: l10n.clearDocumentHistoryHint,
              leading: AppIcons.history,
              value: ref
                  .watch(recentlyOpenedProvider)
                  .whenData(
                    (opened) => opened.isEmpty ? null : '${opened.length}',
                  )
                  .value,
              onTap: () => HistoryCommands.clearDocumentHistory(context, ref),
            ),
          ],
        ),
        AppListGroup(
          label: l10n.additionalInfoSectionTitle,
          children: [
            AppListRow(
              title: l10n.aboutSectionTitle,
              leading: AppIcons.info,
              value: AboutScreen.version(),
              chevron: true,
              onTap: () => Navigator.of(
                context,
              ).push(AppPageRoute<void>(builder: (_) => const AboutScreen())),
            ),
            AppListRow(
              title: l10n.aboutDeveloperTitle,
              leading: AppIcons.user,
              value: AboutDeveloperScreen.nickname,
              chevron: true,
              onTap: () => Navigator.of(context).push(
                AppPageRoute<void>(
                  builder: (_) => const AboutDeveloperScreen(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SettingsSkeleton extends StatelessWidget {
  const _SettingsSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.xl,
    children: const [
      AppSkeletonText(lines: 3, lineHeight: 16),
      AppSkeletonText(lines: 3, lineHeight: 16),
      AppSkeletonText(lines: 3, lineHeight: 16),
      AppSkeletonText(lines: 3, lineHeight: 16),
      AppSkeletonText(lines: 2, lineHeight: 16),
    ],
  );
}

class _SettingsError extends StatelessWidget {
  const _SettingsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        AppAlert(
          title: Text(l10n.settingsLoadError),
          variant: AppAlertVariant.destructive,
        ),
        AppButton(
          mainAxisSize: MainAxisSize.min,
          onPressed: onRetry,
          child: Text(l10n.retry),
        ),
      ],
    );
  }
}
