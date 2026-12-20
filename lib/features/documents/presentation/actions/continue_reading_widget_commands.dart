import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/continue_reading_tile.dart';

final continueReadingWidgetPinnableProvider = FutureProvider<bool>(
  (ref) => ContinueReadingTile.canPinWidget(),
);

abstract final class ContinueReadingWidgetCommands {
  static Future<void> pin(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    if (await ContinueReadingTile.pinWidget()) return;
    if (!context.mounted) return;
    AppToast.show(
      context: context,
      icon: AppIcons.info,
      variant: AppToastVariant.primary,
      title: Text(l10n.continueReadingWidgetUnsupportedToast),
    );
  }
}
