import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/continue_reading_tile.dart';

abstract final class ContinueReadingTileCommands {
  static Future<void> requestAdd(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await ContinueReadingTile.requestAdd(
      l10n.continueReadingTileShortLabel,
    );
    if (!context.mounted) return;

    final (message, icon, destructive) = switch (result) {
      ContinueReadingTileAddResult.added => (
        l10n.continueReadingTileAddedToast,
        AppIcons.check,
        false,
      ),
      ContinueReadingTileAddResult.alreadyAdded => (
        l10n.continueReadingTileAlreadyAddedToast,
        AppIcons.check,
        false,
      ),
      ContinueReadingTileAddResult.notAdded => (
        l10n.continueReadingTileNotAddedToast,
        AppIcons.info,
        false,
      ),
      ContinueReadingTileAddResult.error => (
        l10n.continueReadingTileErrorToast,
        AppIcons.info,
        true,
      ),
    };

    AppToast.show(
      context: context,
      icon: icon,
      variant: destructive
          ? AppToastVariant.destructive
          : AppToastVariant.primary,
      title: Text(message),
    );
  }
}
