import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../data/release_notes.dart';

extension ReleaseIconTexts on ReleaseIcon {
  IconData get data => switch (this) {
    ReleaseIcon.video => AppIcons.video,
    ReleaseIcon.book => AppIcons.bookOpen,
    ReleaseIcon.image => AppIcons.image,
    ReleaseIcon.bookCheck => AppIcons.bookCheck,
    ReleaseIcon.trophy => AppIcons.trophy,
    ReleaseIcon.zap => AppIcons.zap,
    ReleaseIcon.wrench => AppIcons.wrench,
    ReleaseIcon.columns => AppIcons.columns,
    ReleaseIcon.menu => AppIcons.menu,
    ReleaseIcon.palette => AppIcons.palette,
    ReleaseIcon.sparkles => AppIcons.sparkles,
    ReleaseIcon.headphones => AppIcons.headphones,
    ReleaseIcon.archive => AppIcons.archive,
    ReleaseIcon.download => AppIcons.download,
  };
}

extension LocalizedTextResolve on LocalizedText {
  String resolve(BuildContext context) =>
      of(Localizations.localeOf(context).languageCode);
}

extension ReleaseNotesTexts on ReleaseNotes {
  String dateLabel(AppLocalizations l10n) =>
      DateFormat.MMMd(l10n.localeName).format(date);

  String headline(AppLocalizations l10n) =>
      l10n.whatsNewVersion('$version', dateLabel(l10n));

  String summary(BuildContext context, {String separator = ' · '}) =>
      changes.map((change) => change.title.resolve(context)).join(separator);
}
