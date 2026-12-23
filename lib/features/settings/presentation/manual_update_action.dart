import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

abstract final class ManualUpdateAction {
  static const _packageId = 'uz.freyzan.mdocumentsmanager';
  static final _store = Uri.parse('market://details?id=$_packageId');
  static final _web = Uri.https('play.google.com', '/store/apps/details', {
    'id': _packageId,
  });

  static Future<void> open(BuildContext context) async {
    if (await _launch(_store) || await _launch(_web) || !context.mounted) {
      return;
    }
    AppToast.show(
      context: context,
      title: Text(AppLocalizations.of(context)!.manualUpdateOpenFailed),
    );
  }

  static Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
