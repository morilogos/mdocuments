import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../data/release_notes.dart';
import 'release_notes_texts.dart';

class ReleaseVersionLabel extends StatelessWidget {
  const ReleaseVersionLabel(this.release, {this.current = false, super.key});

  final ReleaseNotes release;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Row(
      spacing: AppSpacing.sm,
      children: [
        AppBadge(child: Text('${release.version}')),
        if (current)
          AppBadge(
            variant: AppBadgeVariant.outline,
            child: Text(l10n.releaseHistoryCurrent),
          ),
        AppText(release.dateLabel(l10n), variant: AppTextVariant.meta),
      ],
    );
  }
}
