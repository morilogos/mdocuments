import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import '../../data/archive/zip_archive_format.dart';
import '../archive/archive_import_sheet.dart';
import 'document_commands.dart';
import 'shared_document_files.dart';

abstract final class SharedDocumentIntake {
  static bool _handling = false;
  static final _files = SharedDocumentFiles.forPlatform();

  static Future<bool> checkInitial(
    BuildContext context,
    WidgetRef ref, {
    required VoidCallback onBeforeNavigate,
    ValueChanged<String>? onOpening,
  }) async {
    final media = await ReceiveSharingIntent.instance.getInitialMedia();
    unawaited(ReceiveSharingIntent.instance.reset());
    if (!context.mounted) return false;
    return _handleAll(
      context,
      ref,
      media,
      onBeforeNavigate: onBeforeNavigate,
      onOpening: onOpening,
    );
  }

  static StreamSubscription<List<SharedMediaFile>> listen(
    BuildContext context,
    WidgetRef ref,
  ) => ReceiveSharingIntent.instance.getMediaStream().listen((media) {
    if (!context.mounted) return;
    unawaited(_handleAll(context, ref, media, onBeforeNavigate: () {}));
  });

  static Future<bool> _handleAll(
    BuildContext context,
    WidgetRef ref,
    List<SharedMediaFile> media, {
    required VoidCallback onBeforeNavigate,
    ValueChanged<String>? onOpening,
  }) async {
    final resolved = await _files.resolve(media);
    if (!context.mounted) return false;
    for (final item in resolved) {
      if (!ImportableFormats.accepts(item.path) &&
          item.mimeType != 'text/plain') {
        continue;
      }
      if (_handling) continue;
      if (!context.mounted) return false;

      if (ZipArchiveFormat.matches(item.path)) {
        onBeforeNavigate();
        await WidgetsBinding.instance.endOfFrame;
        if (!context.mounted) return false;
        unawaited(ArchiveImportFlow.start(context, item.path));
        return true;
      }

      _handling = true;
      onOpening?.call(p.basename(item.path));
      try {
        final file = await DocumentCommands.importSelectedFile(
          context,
          ref,
          item.path,
        );
        if (file == null) continue;
        if (!context.mounted) return false;

        onBeforeNavigate();
        await WidgetsBinding.instance.endOfFrame;
        if (!context.mounted) return false;

        await DocumentCommands.open(context, file);
        return true;
      } finally {
        _handling = false;
      }
    }
    return false;
  }
}
