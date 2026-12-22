import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../data/release_notes.dart';
import 'release_change_row.dart';
import 'release_history_screen.dart';
import 'release_notes_texts.dart';
import 'release_version_label.dart';

class WhatsNewSheet extends StatelessWidget {
  const WhatsNewSheet({required this.releases, super.key});

  static const _maxWidth = 520.0;
  static const _shownPerRelease = 3;

  final List<ReleaseNotes> releases;

  static Future<void> show(
    BuildContext context,
    List<ReleaseNotes> releases,
  ) async {
    if (releases.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    final openHistory = await AppSheet.showContent<bool>(
      context: context,
      dismissLabel: l10n.cancel,
      builder: (context, scrollController) => SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: WhatsNewSheet(releases: releases),
          ),
        ),
      ),
    );
    if (openHistory == true && context.mounted) {
      await ReleaseHistoryScreen.open(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final single = releases.length == 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            AppText(
              single
                  ? releases.single.headline(l10n)
                  : l10n.whatsNewUpdates(releases.length),
              variant: AppTextVariant.overline,
            ),
            Semantics(
              header: true,
              child: AppText(l10n.whatsNewTitle, variant: AppTextVariant.title),
            ),
          ],
        ),
        if (single)
          for (final change in releases.single.changes)
            ReleaseChangeRow(change: change)
        else
          for (final release in releases) _ReleaseDigest(release),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            AppButton(
              size: AppButtonSize.lg,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.whatsNewDone),
            ),
            AppButton(
              variant: AppButtonVariant.ghost,
              prefix: const Icon(AppIcons.history),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.releaseHistoryTitle),
            ),
          ],
        ),
      ],
    );
  }
}

class _ReleaseDigest extends StatelessWidget {
  const _ReleaseDigest(this.release);

  final ReleaseNotes release;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hidden = release.changes.length - WhatsNewSheet._shownPerRelease;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        ReleaseVersionLabel(release),
        for (final change in release.changes.take(
          WhatsNewSheet._shownPerRelease,
        ))
          ReleaseChangeRow(change: change, compact: true),
        if (hidden > 0)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: ReleaseChangeRow.compactTextInset,
            ),
            child: AppText(
              l10n.whatsNewMore(hidden),
              variant: AppTextVariant.caption,
            ),
          ),
      ],
    );
  }
}
