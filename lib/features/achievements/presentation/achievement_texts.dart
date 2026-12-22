import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/achievement_catalog.dart';
import '../application/achievement_progress.dart';
import '../data/achievement.dart';

extension AchievementTexts on Achievement {
  IconData get icon => switch (id) {
    AchievementId.firstBook => AppIcons.bookCheck,
    AchievementId.reader => AppIcons.bookOpen,
    AchievementId.bigDocument => AppIcons.files,
    AchievementId.formats => AppIcons.layers,
    AchievementId.collector => AppIcons.library,
    AchievementId.fromCatalog => AppIcons.download,
    AchievementId.highlights => AppIcons.highlighter,
    AchievementId.tags => AppIcons.tag,
    AchievementId.conversion => AppIcons.arrowLeftRight,
  };

  String title(AppLocalizations l10n) => switch (id) {
    AchievementId.firstBook => l10n.achievementFirstBookTitle,
    AchievementId.reader => l10n.achievementReaderTitle,
    AchievementId.bigDocument => l10n.achievementBigDocumentTitle,
    AchievementId.formats => l10n.achievementFormatsTitle,
    AchievementId.collector => l10n.achievementCollectorTitle,
    AchievementId.fromCatalog => l10n.achievementFromCatalogTitle,
    AchievementId.highlights => l10n.achievementHighlightsTitle,
    AchievementId.tags => l10n.achievementTagsTitle,
    AchievementId.conversion => l10n.achievementConversionTitle,
  };

  String description(AppLocalizations l10n) => switch (id) {
    AchievementId.firstBook => l10n.achievementFirstBookDescription,
    AchievementId.reader => l10n.achievementReaderDescription,
    AchievementId.bigDocument => l10n.achievementBigDocumentDescription(
      goals.first.threshold,
    ),
    AchievementId.formats => l10n.achievementFormatsDescription,
    AchievementId.collector => l10n.achievementCollectorDescription,
    AchievementId.fromCatalog => l10n.achievementFromCatalogDescription,
    AchievementId.highlights => l10n.achievementHighlightsDescription,
    AchievementId.tags => l10n.achievementTagsDescription(
      goals.first.threshold,
    ),
    AchievementId.conversion => l10n.achievementConversionDescription,
  };

  String nameAt(AppLocalizations l10n, AchievementRank? rank) =>
      isTiered && rank != null
      ? '${title(l10n)} · ${rank.label(l10n)}'
      : title(l10n);
}

extension AchievementRankTexts on AchievementRank {
  static const _numerals = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII'];

  String label(AppLocalizations l10n) => switch (this) {
    AchievementRank.bronze => l10n.achievementRankBronze,
    AchievementRank.silver => l10n.achievementRankSilver,
    AchievementRank.gold => l10n.achievementRankGold,
    AchievementRank.titan => l10n.achievementRankTitan,
  };

  String get numeral =>
      index < _numerals.length ? _numerals[index] : '${index + 1}';
}

extension AchievementGroupTexts on AchievementGroup {
  String label(AppLocalizations l10n) => switch (this) {
    AchievementGroup.reading => l10n.achievementGroupReading,
    AchievementGroup.collection => l10n.achievementGroupCollection,
    AchievementGroup.text => l10n.achievementGroupText,
  };
}

extension AchievementProgressTexts on AchievementProgress {
  String name(AppLocalizations l10n) =>
      achievement.nameAt(l10n, reached?.rank ?? next?.rank);

  String? reachedDate(AppLocalizations l10n) => reachedAt?.dayLabel(l10n);
}

extension AchievementDateTexts on DateTime {
  String dayLabel(AppLocalizations l10n) =>
      DateFormat.MMMd(l10n.localeName).format(this);
}
