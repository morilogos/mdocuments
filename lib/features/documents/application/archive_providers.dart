import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/archive/zip_packer.dart';
import '../data/models/document_origin.dart';
import 'archive/archive_export.dart';
import 'archive/archive_import.dart';
import 'document_export_name.dart';
import 'documents_providers.dart';

Future<Directory> _cacheFolder(String name) async =>
    Directory(p.join((await getTemporaryDirectory()).path, name));

Future<void> _deleteIfTemporary(String path) async {
  final cache = await getTemporaryDirectory();
  final file = File(path);
  if (!p.isWithin(cache.path, path) || !await file.exists()) return;
  await file.delete();
  final folder = file.parent;
  if (p.isWithin(cache.path, folder.path) && await folder.list().isEmpty) {
    await folder.delete();
  }
}

final archiveExportProvider = Provider<ArchiveExport>(
  (ref) => ArchiveExport(
    packer: const ZipPacker(),
    notes: ArchiveNotesSource(
      highlights: ref.read(highlightsRepositoryProvider).load,
      bookmarks: ref.read(bookmarksRepositoryProvider).load,
      titleOf: (file) =>
          ref.read(documentTitleProvider(file.path)) ?? file.name,
    ),
    nameOf: (file) =>
        DocumentExportName.of(file, ref.read(documentTitleProvider(file.path))),
    workDirectory: () => _cacheFolder('archives'),
  ),
);

final archiveImportProvider = Provider<ArchiveImport>(
  (ref) => ArchiveImport(
    importFile: (path) => ref
        .read(documentsProvider.notifier)
        .import(
          path,
          origin: const DocumentOrigin.device(),
          consumeSource: true,
        ),
    workDirectory: () => _cacheFolder('archive-import'),
    discardSource: _deleteIfTemporary,
  ),
);
