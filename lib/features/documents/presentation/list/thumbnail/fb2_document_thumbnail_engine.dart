import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/fb2/fb2_preview_store.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import 'document_thumbnail_engine.dart';
import 'text_document_thumbnail_engine.dart';

final class Fb2DocumentThumbnailEngine implements DocumentThumbnailEngine {
  const Fb2DocumentThumbnailEngine({required this.text});

  final TextDocumentThumbnailEngine text;

  @override
  Widget build(
    BuildContext context,
    DocumentFile file, {
    bool preview = true,
  }) => _Fb2Cover(file: file, fallback: text);
}

abstract final class _Fb2CoverCache {
  static const _capacity = 48;
  static final _covers = <String, Future<Uint8List?>>{};

  static Future<Uint8List?> of(DocumentFile file) {
    final key = '${file.path}:${file.modifiedAt.millisecondsSinceEpoch}';
    final cached = _covers.remove(key);
    final cover = cached ?? Fb2PreviewStore.instance.cover(file.path);
    _covers[key] = cover;
    if (_covers.length > _capacity) _covers.remove(_covers.keys.first);
    return cover;
  }
}

class _Fb2Cover extends StatefulWidget {
  const _Fb2Cover({required this.file, required this.fallback});

  final DocumentFile file;
  final TextDocumentThumbnailEngine fallback;

  @override
  State<_Fb2Cover> createState() => _Fb2CoverState();
}

class _Fb2CoverState extends State<_Fb2Cover> {
  late final Future<Uint8List?> _cover = _Fb2CoverCache.of(widget.file);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _cover,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const SizedBox.shrink();
      }
      final cover = snapshot.data;
      if (cover == null) return widget.fallback.build(context, widget.file);
      return ExcludeSemantics(
        child: AppMemoryImage(
          cover,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (context, _, _) =>
              widget.fallback.build(context, widget.file),
        ),
      );
    },
  );
}
