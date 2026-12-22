import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/app/play_update_installer.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/achievements/presentation/achievements_screen.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/presentation/actions/document_commands.dart';
import 'package:reader_documents/features/release_notes/presentation/release_notes_commands.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../data/notification_event.dart';

abstract final class NotificationActions {
  static Future<void> run(
    BuildContext context,
    WidgetRef ref,
    NotificationEvent event,
  ) async {
    switch (event) {
      case DocumentNotificationEvent(:final path):
        await _openDocument(context, ref, path);
      case AppUpdateReady():
        await PlayUpdateInstaller.install(context);
      case AppUpdated(:final version):
        await ReleaseNotesCommands.showRelease(context, ref, version);
      case AchievementUnlocked():
        await AchievementsScreen.open(context);
      case DocumentImportFailed():
        return;
    }
  }

  static Future<void> _openDocument(
    BuildContext context,
    WidgetRef ref,
    String path,
  ) async {
    final documents = await ref.read(documentsProvider.future);
    if (!context.mounted) return;
    final file = documents.where((file) => file.path == path).firstOrNull;
    if (file == null) {
      AppToast.show(
        context: context,
        title: Text(AppLocalizations.of(context)!.documentUnavailable),
        variant: AppToastVariant.destructive,
      );
      return;
    }
    await DocumentCommands.open(context, file);
  }
}
