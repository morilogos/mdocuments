import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

abstract final class ZipCompression {
  static const _compressedExtensions = {
    'zip',
    'docx',
    'pptx',
    'djvu',
    'png',
    'jpg',
    'jpeg',
    'webp',
    'mp4',
    'm4v',
    'webm',
    'mkv',
    'mov',
    '3gp',
    'mp3',
    'm4a',
    'm4b',
    'aac',
    'ogg',
    'opus',
    'flac',
  };

  static const deflateLimit = 64 * 1024 * 1024;

  static CompressionType of(String name, int size) {
    final extension = p.extension(name).toLowerCase().replaceFirst('.', '');
    final packed =
        _compressedExtensions.contains(extension) ||
        name.toLowerCase().endsWith('.fb2.zip');
    return packed || size > deflateLimit
        ? CompressionType.none
        : CompressionType.deflate;
  }
}

class ZipEntryNames {
  final _taken = <String>{};

  String claim(String name) {
    final base = p.basenameWithoutExtension(name);
    final extension = p.extension(name);
    var candidate = name;
    for (var n = 2; !_taken.add(candidate.toLowerCase()); n++) {
      candidate = '$base ($n)$extension';
    }
    return candidate;
  }
}

sealed class ZipPackEntry {
  const ZipPackEntry(this.name);

  final String name;

  int get size;

  ArchiveFile toArchiveFile();
}

class ZipFileEntry extends ZipPackEntry {
  const ZipFileEntry({
    required String name,
    required this.sourcePath,
    required this.size,
    required this.modifiedAt,
  }) : super(name);

  final String sourcePath;
  final DateTime modifiedAt;

  @override
  final int size;

  @override
  ArchiveFile toArchiveFile() =>
      ArchiveFile.stream(name, InputFileStream(sourcePath))
        ..compression = ZipCompression.of(name, size)
        ..lastModTime = modifiedAt.millisecondsSinceEpoch ~/ 1000;
}

class ZipTextEntry extends ZipPackEntry {
  const ZipTextEntry({required String name, required this.text}) : super(name);

  final String text;

  @override
  int get size => text.length;

  @override
  ArchiveFile toArchiveFile() =>
      ArchiveFile.string(name, text)..compression = CompressionType.deflate;
}

class ZipPackPlan {
  const ZipPackPlan(this.entries);

  final List<ZipPackEntry> entries;

  int get totalBytes => entries.fold(0, (sum, entry) => sum + entry.size);
}

class ZipPackProgress {
  const ZipPackProgress({
    required this.entryIndex,
    required this.entryCount,
    required this.entryName,
    required this.doneBytes,
    required this.totalBytes,
  });

  final int entryIndex;
  final int entryCount;
  final String entryName;
  final int doneBytes;
  final int totalBytes;

  double get fraction => totalBytes == 0 ? 0 : doneBytes / totalBytes;
}
