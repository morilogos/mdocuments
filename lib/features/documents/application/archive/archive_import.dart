import 'dart:io';

import 'package:path/path.dart' as p;

import '../../data/archive/zip_archive_format.dart';
import '../../data/archive/zip_contents.dart';
import '../../data/archive/zip_pack_plan.dart';
import '../../data/models/document_file.dart';

enum ArchiveEntryKind {
  document,
  unsupported,
  service,
  nestedArchive,
  unreadable,
}

class ArchiveImportEntry {
  const ArchiveImportEntry({required this.info, required this.kind});

  factory ArchiveImportEntry.classify(ZipEntryInfo info) =>
      ArchiveImportEntry(info: info, kind: _kindOf(info));

  static const _serviceNames = {'.ds_store', 'thumbs.db', 'desktop.ini'};

  final ZipEntryInfo info;
  final ArchiveEntryKind kind;

  bool get importable => kind == ArchiveEntryKind.document;

  DocumentType get type => DocumentType.fromPath(info.name);

  static ArchiveEntryKind _kindOf(ZipEntryInfo info) {
    final name = info.name.toLowerCase();
    final service =
        info.path.split('/').any((part) => part == '__MACOSX') ||
        name.startsWith('._') ||
        _serviceNames.contains(name);
    if (service) return ArchiveEntryKind.service;
    if (ZipArchiveFormat.matches(name)) return ArchiveEntryKind.nestedArchive;
    if (!DocumentType.fromPath(name).isSupported) {
      return ArchiveEntryKind.unsupported;
    }
    if (!info.readable) return ArchiveEntryKind.unreadable;
    return ArchiveEntryKind.document;
  }
}

class ArchiveImportPreview {
  const ArchiveImportPreview({
    required this.archivePath,
    required this.archiveName,
    required this.entries,
  });

  final String archivePath;
  final String archiveName;
  final List<ArchiveImportEntry> entries;

  List<ArchiveImportEntry> get importable =>
      entries.where((entry) => entry.importable).toList();

  int get totalBytes => entries.fold(0, (sum, entry) => sum + entry.info.size);
}

class ArchiveImportResult {
  const ArchiveImportResult({required this.added, required this.skipped});

  final List<DocumentFile> added;
  final int skipped;
}

class ArchiveImport {
  const ArchiveImport({
    required this.importFile,
    required this.workDirectory,
    required this.discardSource,
  });

  final Future<DocumentFile?> Function(String path) importFile;
  final Future<Directory> Function() workDirectory;
  final Future<void> Function(String path) discardSource;

  Future<ArchiveImportPreview> preview(
    String archivePath, {
    String? name,
  }) async {
    final entries = await ZipContents.list(archivePath);
    final classified = entries.map(ArchiveImportEntry.classify).toList()
      ..sort(_byKindThenPath);
    return ArchiveImportPreview(
      archivePath: archivePath,
      archiveName: name ?? p.basename(archivePath),
      entries: classified,
    );
  }

  Future<ArchiveImportResult> run(
    ArchiveImportPreview preview,
    Set<int> selected,
  ) async {
    final names = ZipEntryNames();
    final chosen = {
      for (final entry in preview.importable)
        if (selected.contains(entry.info.index))
          entry.info.index: names.claim(_safeName(entry.info.name)),
    };
    final root = await workDirectory();
    await root.create(recursive: true);
    final target = await root.createTemp('import-');
    final added = <DocumentFile>[];
    try {
      final extraction = await ZipContents.extract(
        preview.archivePath,
        chosen,
        target.path,
      );
      for (final path in extraction.files) {
        try {
          if (await importFile(path) case final file?) added.add(file);
        } on Exception {
          continue;
        }
      }
    } finally {
      if (await target.exists()) await target.delete(recursive: true);
    }
    return ArchiveImportResult(
      added: added,
      skipped: preview.entries.length - added.length,
    );
  }

  static String _safeName(String name) =>
      name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_');

  static int _byKindThenPath(ArchiveImportEntry a, ArchiveImportEntry b) {
    final kind = a.kind.index.compareTo(b.kind.index);
    return kind != 0 ? kind : a.info.path.compareTo(b.info.path);
  }
}
