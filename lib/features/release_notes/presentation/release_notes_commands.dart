import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/config/app_brand.dart';

import '../application/whats_new.dart';
import '../data/app_version.dart';
import 'release_history_screen.dart';
import 'whats_new_sheet.dart';

abstract final class ReleaseNotesCommands {
  static Future<void> showPending(BuildContext context, WidgetRef ref) async {
    final releases = await ref
        .read(whatsNewProvider)
        .takePending(AppBrand.version);
    if (context.mounted) await WhatsNewSheet.show(context, releases);
  }

  static Future<void> showRelease(
    BuildContext context,
    WidgetRef ref,
    String version,
  ) async {
    final history = await ref.read(releaseHistoryProvider.future);
    if (!context.mounted) return;
    final release = switch (AppVersion.tryParse(version)) {
      final parsed? => history.of(parsed),
      null => null,
    };
    if (release == null) {
      await ReleaseHistoryScreen.open(context);
    } else {
      await WhatsNewSheet.show(context, [release]);
    }
  }
}
