import 'dart:io';

import 'package:path/path.dart' as p;

import '../../data/archive/zip_pack_plan.dart';
import '../../data/archive/zip_packer.dart';
import '../../data/models/document_bookmark.dart';
import '../../data/models/document_file.dart';
import '../../data/models/document_highlight.dart';
import '../../data/models/file_names.dart';
import 'archive_notes.dart';

abstract final class ArchiveName {
  static String suggested(DateTime now) {
    String two(int value) => value.toString().padLeft(2, '0');
    return 'MDocuments ${now.year}-${two(now.month)}-${two(now.day)}';
  }

  static String fileName(String raw, {required String fallback}) {
    var name = SafeFileName.clean(raw);
    if (name.toLowerCase().endsWith('.zip')) {
      name = name.substring(0, name.length - 4).trim();
    }
    return '${name.isEmpty ? fallback : name}.zip';
  }
}

class ArchiveNotesSource {
  const ArchiveNotesSource({
    required this.highlights,
    required this.bookmarks,
    required this.titleOf,
  });

  final Future<List<DocumentHighlight>?> Function(String path) highlights;
  final Future<List<DocumentBookmark>?> Function(String path) bookmarks;
  final String Function(DocumentFile file) titleOf;

  Future<List<ArchiveDocumentNotes>> load(List<DocumentFile> files) =>
      Future.wait([
        for (final file in files)
          Future.wait([highlights(file.path), bookmarks(file.path)]).then(
            (stored) => ArchiveDocumentNotes(
              title: titleOf(file),
              highlights: (stored[0] as List<DocumentHighlight>?) ?? const [],
              bookmarks: (stored[1] as List<DocumentBookmark>?) ?? const [],
            ),
          ),
      ]);
}

class ArchiveRequest {
  const ArchiveRequest({
    required this.files,
    required this.fileName,
    this.notes,
  });

  final List<DocumentFile> files;
  final String fileName;
  final ArchiveNotesDigest? notes;
}

class ArchiveExport {
  const ArchiveExport({
    required this.packer,
    required this.notes,
    required this.nameOf,
    required this.workDirectory,
  });

  final ZipPacker packer;
  final ArchiveNotesSource notes;
  final String Function(DocumentFile file) nameOf;
  final Future<Directory> Function() workDirectory;

  Future<ZipPackJob> start(ArchiveRequest request) async {
    final dir = await workDirectory();
    await clear();
    await dir.create(recursive: true);
    final names = UniqueFileNames();
    final entries = <ZipPackEntry>[
      for (final file in request.files)
        ZipFileEntry(
          name: names.claim(nameOf(file)),
          sourcePath: file.path,
          size: file.sizeBytes,
          modifiedAt: file.modifiedAt,
        ),
    ];
    if (request.notes case final digest?) {
      final text = digest.render(await notes.load(request.files));
      if (text != null) {
        entries.add(
          ZipTextEntry(name: names.claim(digest.labels.fileName), text: text),
        );
      }
    }
    return packer.start(
      ZipPackPlan(entries),
      p.join(dir.path, request.fileName),
    );
  }

  Future<bool> hasNotes(List<DocumentFile> files) async =>
      (await notes.load(files)).any((document) => !document.isEmpty);

  Future<void> clear() async {
    final dir = await workDirectory();
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
