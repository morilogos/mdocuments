import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'package:reader_documents/features/achievements/application/achievement_catalog.dart';
import 'package:reader_documents/features/achievements/presentation/achievement_texts.dart';

import '../data/notification_event.dart';

extension NotificationEventTexts on NotificationEvent {
  IconData get icon => switch (this) {
    LibraryDocumentDownloaded() => AppIcons.download,
    DocumentImported() => AppIcons.files,
    DocumentConverted() => AppIcons.arrowLeftRight,
    DocumentImportFailed() => AppIcons.fileWarning,
    AchievementUnlocked() => AppIcons.trophy,
    AppUpdateReady() => AppIcons.rotateCw,
    AppUpdated() => AppIcons.sparkles,
  };

  String title(AppLocalizations l10n) => switch (this) {
    LibraryDocumentDownloaded() => l10n.notificationLibraryDownloadedTitle,
    DocumentImported() => l10n.notificationImportedTitle,
    DocumentConverted() => l10n.notificationConvertedTitle,
    DocumentImportFailed() => l10n.notificationImportFailedTitle,
    AchievementUnlocked() => l10n.notificationAchievementTitle,
    AppUpdateReady() => l10n.playUpdateReady,
    AppUpdated(:final version) => l10n.notificationAppUpdatedTitle(version),
  };

  String body(AppLocalizations l10n) => switch (this) {
    LibraryDocumentDownloaded(:final name) =>
      l10n.notificationLibraryDownloadedBody(name),
    DocumentImportFailed(:final name, :final failure) =>
      '$name — ${failure.message(l10n)}',
    AchievementUnlocked(:final achievement, :final rank) =>
      AchievementCatalog.of(achievement).nameAt(l10n, rank),
    AppUpdateReady() => l10n.notificationUpdateReadyBody,
    AppUpdated() => l10n.notificationAppUpdatedBody,
    DocumentImported(:final name) || DocumentConverted(:final name) => name,
  };

  String? actionLabel(AppLocalizations l10n) => switch (this) {
    LibraryDocumentDownloaded() => l10n.libraryOpen,
    AppUpdateReady() => l10n.playUpdateInstall,
    AchievementUnlocked() => l10n.achievementsOpen,
    _ => null,
  };
}

extension DocumentImportFailureTexts on DocumentImportFailure {
  String message(AppLocalizations l10n) => switch (this) {
    DocumentImportFailure.unsupportedFormat => l10n.unsupportedDocumentFormat,
    DocumentImportFailure.invalidText => l10n.invalidUtf8DocumentText,
    DocumentImportFailure.unreadableDoc => l10n.unreadableDocDocument,
    DocumentImportFailure.unreadableFb2 => l10n.unreadableFb2Document,
    DocumentImportFailure.unreadableMobi => l10n.unreadableMobiDocument,
    DocumentImportFailure.protectedMobi => l10n.protectedMobiDocument,
    DocumentImportFailure.unsupportedMobi => l10n.unsupportedMobiDocument,
    DocumentImportFailure.unreadableImage => l10n.unreadableImageDocument,
  };
}
