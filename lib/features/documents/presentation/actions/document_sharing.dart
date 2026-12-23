import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:share_plus/share_plus.dart';

import '../../application/document_export_name.dart';
import '../../application/documents_providers.dart';
import '../../data/models/file_names.dart';

abstract final class DocumentSharing {
  static Future<void> share(BuildContext context, DocumentFile file) =>
      shareMany(context, [file]);

  static Future<void> shareMany(
    BuildContext context,
    List<DocumentFile> files,
  ) async {
    if (files.isEmpty) return;
    final providers = ProviderScope.containerOf(context, listen: false);
    final names = UniqueFileNames();
    final named = {
      for (final file in files)
        file: names.claim(
          DocumentExportName.of(
            file,
            providers.read(documentTitleProvider(file.path)),
          ),
        ),
    };
    final renamed = named.entries.any((entry) => entry.value != entry.key.name);
    final staging = renamed
        ? await (await getTemporaryDirectory()).createTemp('share-')
        : null;
    try {
      final shared = [
        for (final MapEntry(key: file, value: name) in named.entries)
          await _named(staging, file, name),
      ];
      await SharePlus.instance.share(ShareParams(files: shared));
    } finally {
      await staging?.delete(recursive: true);
    }
  }

  static Future<XFile> _named(
    Directory? staging,
    DocumentFile file,
    String name,
  ) async {
    if (staging == null || name == file.name) {
      return XFile(file.path, mimeType: file.shareMimeType);
    }
    final link = await Link(p.join(staging.path, name)).create(file.path);
    return XFile(link.path, mimeType: file.shareMimeType);
  }
}
