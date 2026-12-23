import 'package:path/path.dart' as p;

import 'source_code_language.dart';

/// The supported formats and their import, share, and viewer capabilities.
/// Android's picker receives [supportedMimeTypes]; a test keeps the static
/// Android intent filters aligned with these MIME declarations.
enum DocumentType {
  pdf(
    'PDF',
    ['pdf'],
    preferredMimeType: 'application/pdf',
    supportsTextSelection: true,
    supportsPaging: true,
  ),
  docx(
    'DOCX',
    ['docx'],
    preferredMimeType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    supportsTextSelection: true,
    supportsPaging: true,
  ),
  powerpoint(
    'PowerPoint',
    ['ppt', 'pptx'],
    mimeTypeByExtension: {
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    },
    supportsTextSelection: true,
  ),
  doc(
    'DOC',
    ['doc'],
    preferredMimeType: 'application/msword',
    isContinuous: true,
    supportsTextSelection: true,
  ),
  djvu(
    'DjVu',
    ['djvu'],
    mimeAliases: ['image/vnd.djvu', 'image/x-djvu'],
    preferredMimeType: 'application/x-djvu',
    supportsTextSelection: true,
    supportsPaging: true,
  ),
  image(
    'Image',
    ['png', 'jpg', 'jpeg', 'webp'],
    mimeAliases: ['image/jpg'],
    mimeTypeByExtension: {
      'png': 'image/png',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'webp': 'image/webp',
    },
  ),
  cbz(
    'CBZ',
    ['cbz'],
    preferredMimeType: 'application/vnd.comicbook+zip',
    mimeAliases: ['application/x-cbz'],
    supportsPaging: true,
  ),
  video(
    'Video',
    ['mp4', 'm4v', 'webm', 'mkv', 'mov', '3gp'],
    mimeTypeByExtension: {
      'mp4': 'video/mp4',
      'm4v': 'video/x-m4v',
      'webm': 'video/webm',
      'mkv': 'video/x-matroska',
      'mov': 'video/quicktime',
      '3gp': 'video/3gpp',
    },
    isContinuous: true,
  ),
  audio(
    'Audio',
    ['mp3', 'm4a', 'm4b', 'aac', 'ogg', 'opus', 'flac', 'wav'],
    mimeAliases: [
      'audio/mp3',
      'audio/x-m4a',
      'audio/x-flac',
      'audio/x-wav',
      'audio/wave',
    ],
    mimeTypeByExtension: {
      'mp3': 'audio/mpeg',
      'm4a': 'audio/mp4',
      'm4b': 'audio/x-m4b',
      'aac': 'audio/aac',
      'ogg': 'audio/ogg',
      'opus': 'audio/opus',
      'flac': 'audio/flac',
      'wav': 'audio/wav',
    },
    isContinuous: true,
  ),
  plainText(
    'TXT',
    ['txt'],
    preferredMimeType: 'text/plain',
    acceptsSharedFiles: false,
    isContinuous: true,
    supportsTextSelection: true,
  ),
  markdown(
    'Markdown',
    ['md', 'markdown'],
    mimeAliases: ['text/x-markdown'],
    preferredMimeType: 'text/markdown',
    isContinuous: true,
    supportsTextSelection: true,
  ),
  fb2(
    'FB2',
    ['fb2'],
    mimeAliases: [
      'application/x-fictionbook',
      'application/x-zip-compressed-fb2',
    ],
    preferredMimeType: 'application/x-fictionbook+xml',
    isContinuous: true,
    supportsTextSelection: true,
    supportsPaging: true,
  ),
  mobi(
    'MOBI',
    ['mobi', 'prc', 'azw'],
    preferredMimeType: 'application/x-mobipocket-ebook',
    isContinuous: true,
    supportsTextSelection: true,
    supportsPaging: true,
  ),
  sourceCode(
    'Code',
    [],
    mimeAliases: [
      'text/javascript',
      'application/javascript',
      'text/typescript',
      'text/x-typescript',
      'text/x-rust',
      'text/x-python',
      'text/x-java-source',
      'text/x-shellscript',
      'application/x-shellscript',
      'application/json',
      'application/yaml',
      'text/yaml',
      'text/html',
      'text/css',
      'text/xml',
      'application/xml',
      'image/svg+xml',
    ],
    isContinuous: true,
    supportsTextSelection: true,
  ),
  other('Other', []);

  const DocumentType(
    this.label,
    this._extensions, {
    this.mimeAliases = const [],
    this.mimeTypeByExtension = const {},
    this.preferredMimeType,
    this.acceptsSharedFiles = true,
    this.isContinuous = false,
    this.supportsTextSelection = false,
    this.supportsPaging = false,
  });

  final String label;
  final List<String> _extensions;

  /// MIME aliases reported by file providers for this format.
  final List<String> mimeAliases;

  /// Preferred MIME for extensions whose format has more than one type.
  final Map<String, String> mimeTypeByExtension;
  final String? preferredMimeType;
  final bool acceptsSharedFiles;

  /// All MIME types accepted by the picker and Android open intents.
  List<String> get mimeTypes => List<String>.unmodifiable({
    ?preferredMimeType,
    ...mimeTypeByExtension.values,
    ...mimeAliases,
  });

  List<String> get extensions =>
      this == sourceCode ? SourceCodeLanguage.extensions : _extensions;
  final bool isContinuous;

  bool get isSupported => extensions.isNotEmpty;

  bool get canBeMarkedRead => this != image && this != sourceCode;

  bool get isMedia => this == video || this == audio;

  static final supported = List<DocumentType>.unmodifiable(
    values.where((type) => type.isSupported),
  );

  /// Whether users can select text from documents of this type.
  final bool supportsTextSelection;

  final bool supportsPaging;

  static final _byExtension = {
    for (final type in supported)
      for (final extension in type.extensions) extension: type,
  };

  static final supportedExtensions = List<String>.unmodifiable(
    _byExtension.keys,
  );

  static final supportedMimeTypes = List<String>.unmodifiable({
    for (final type in supported) ...type.mimeTypes,
  });

  static final sharedMimeTypes = List<String>.unmodifiable({
    for (final type in supported)
      if (type.acceptsSharedFiles) ...type.mimeTypes,
  });

  static const _zippedFb2 = '.fb2.zip';

  static DocumentType fromPath(String path) =>
      path.toLowerCase().endsWith(_zippedFb2)
      ? fb2
      : _byExtension[p.extension(path).toLowerCase().replaceFirst('.', '')] ??
            other;

  String? mimeTypeForPath(String path) {
    if (this == fb2 && path.toLowerCase().endsWith(_zippedFb2)) {
      return 'application/x-zip-compressed-fb2';
    }
    final extension = p.extension(path).toLowerCase().replaceFirst('.', '');
    if (!extensions.contains(extension)) return null;
    return mimeTypeByExtension[extension] ??
        preferredMimeType ??
        (mimeTypes.length == 1 ? mimeTypes.first : null);
  }
}

class DocumentFile {
  const DocumentFile({
    required this.path,
    required this.name,
    required this.type,
    required this.sizeBytes,
    required this.modifiedAt,
  });

  final String path;
  final String name;
  final DocumentType type;
  final int sizeBytes;
  final DateTime modifiedAt;

  DocumentFile copyWith({
    String? path,
    String? name,
    DocumentType? type,
    int? sizeBytes,
    DateTime? modifiedAt,
  }) => DocumentFile(
    path: path ?? this.path,
    name: name ?? this.name,
    type: type ?? this.type,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    modifiedAt: modifiedAt ?? this.modifiedAt,
  );

  String get formattedSize => formatBytes(sizeBytes);

  static int totalSize(Iterable<DocumentFile> files) =>
      files.fold(0, (sum, file) => sum + file.sizeBytes);

  String get _extension =>
      p.extension(name).replaceFirst('.', '').toLowerCase();

  String get formatLabel =>
      type.isMedia ? _extension.toUpperCase() : type.label;

  String? get mimeType =>
      type.mimeTypeByExtension[_extension] ?? type.preferredMimeType;

  String? get shareMimeType => type.mimeTypeForPath(name);

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
