import 'dart:io';

import 'package:flutter/services.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import '../../data/archive/zip_archive_format.dart';

typedef CopyIncomingDocuments = Future<List<String>> Function();
typedef FileExists = bool Function(String path);

class SharedDocumentFiles {
  const SharedDocumentFiles({
    required this.copyIncoming,
    this.exists = _fileExists,
  });

  factory SharedDocumentFiles.forPlatform() => SharedDocumentFiles(
    copyIncoming: Platform.isAndroid ? _copyFromIntent : _nothing,
  );

  static const _channel = MethodChannel(
    'uz.freyzan.mdocumentsmanager/device_documents',
  );

  final CopyIncomingDocuments copyIncoming;
  final FileExists exists;

  Future<List<SharedMediaFile>> resolve(List<SharedMediaFile> media) async {
    if (media.isEmpty || media.every(_isImportableFile)) return media;
    final copies = await copyIncoming();
    if (copies.isEmpty) return media;
    return [
      for (final path in copies)
        SharedMediaFile(path: path, type: SharedMediaType.file),
    ];
  }

  bool _isImportableFile(SharedMediaFile item) =>
      ImportableFormats.accepts(item.path) && exists(item.path);

  static bool _fileExists(String path) => File(path).existsSync();

  static Future<List<String>> _nothing() async => const [];

  static Future<List<String>> _copyFromIntent() async {
    try {
      return await _channel.invokeListMethod<String>('copyIncoming') ??
          const [];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }
}
