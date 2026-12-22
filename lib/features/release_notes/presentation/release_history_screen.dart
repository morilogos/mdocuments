import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/config/app_brand.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/whats_new.dart';
import '../data/app_version.dart';
import '../data/release_notes.dart';
import 'release_change_row.dart';
import 'release_notes_texts.dart';
import 'release_version_label.dart';

class ReleaseHistoryScreen extends ConsumerWidget {
  const ReleaseHistoryScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(AppPageRoute<void>(builder: (_) => const ReleaseHistoryScreen()));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final releases = ref.watch(releaseHistoryProvider).value?.releases;
    final current = AppVersion.tryParse(AppBrand.version);

    return AppScaffold(
      header: AppHeader(
        title: l10n.releaseHistoryTitle,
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
          child: releases == null
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.md,
                  children: [
                    AppText(
                      l10n.releaseHistoryVersions(releases.length),
                      variant: AppTextVariant.meta,
                    ),
                    for (final (index, release) in releases.indexed)
                      _ReleaseCard(
                        release: release,
                        current: release.version == current,
                        expanded: index == 0,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ReleaseCard extends StatefulWidget {
  const _ReleaseCard({
    required this.release,
    required this.current,
    required this.expanded,
  });

  final ReleaseNotes release;
  final bool current;
  final bool expanded;

  @override
  State<_ReleaseCard> createState() => _ReleaseCardState();
}

class _ReleaseCardState extends State<_ReleaseCard> {
  static const _chevronSize = 18.0;

  late bool _expanded = widget.expanded;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final release = widget.release;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          AppTappable(
            semanticsLabel: '${release.version}',
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ReleaseVersionLabel(
                        release,
                        current: widget.current,
                      ),
                    ),
                    Icon(
                      _expanded ? AppIcons.chevronUp : AppIcons.chevronDown,
                      size: _chevronSize,
                      color: palette.ink3,
                    ),
                  ],
                ),
                if (!_expanded) AppText(release.summary(context)),
              ],
            ),
          ),
          if (_expanded) ...[
            Container(height: 1, color: palette.rule),
            for (final change in release.changes)
              ReleaseChangeRow(change: change, compact: true),
          ],
        ],
      ),
    );
  }
}
