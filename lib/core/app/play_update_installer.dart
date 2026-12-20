import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'play_update_channel.dart';

abstract final class PlayUpdateInstaller {
  static Future<void> install(BuildContext context) async {
    if (await const PlayUpdateChannel().install() || !context.mounted) return;
    final l10n = AppLocalizations.of(context)!;
    AppToast.show(
      context: context,
      title: Text(l10n.playUpdateInstallFailed),
      variant: AppToastVariant.destructive,
      action: AppToastAction(
        label: l10n.retry,
        onPressed: () => unawaited(install(context)),
      ),
    );
  }
}
