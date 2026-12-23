import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/video/video_preview_store.dart';

import '../../viewer/video/video_style.dart';
import 'document_thumbnail_engine.dart';
import 'thumbnail_memory_cache.dart';

final _frames = ThumbnailMemoryCache<Uint8List?>(
  VideoPreviewStore.instance.frame,
);

final class VideoThumbnailEngine implements DocumentThumbnailEngine {
  const VideoThumbnailEngine();

  @override
  Widget build(
    BuildContext context,
    DocumentFile file, {
    bool preview = true,
  }) => _VideoFrame(file: file);
}

class _VideoFrame extends StatefulWidget {
  const _VideoFrame({required this.file});

  final DocumentFile file;

  @override
  State<_VideoFrame> createState() => _VideoFrameState();
}

class _VideoFrameState extends State<_VideoFrame> {
  static const _glyphFactor = 0.32;
  static const _glyphMax = 36.0;

  late final Future<Uint8List?> _frame = _frames.of(widget.file);

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ColoredBox(
      color: VideoStyle.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FutureBuilder<Uint8List?>(
            future: _frame,
            builder: (context, snapshot) {
              final frame = snapshot.data;
              if (frame == null) return const SizedBox.shrink();
              return AppMemoryImage(
                frame,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              );
            },
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final size = (constraints.biggest.shortestSide * _glyphFactor)
                  .clamp(0.0, _glyphMax);
              return Center(
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: VideoStyle.scrim,
                    borderRadius: context.tokens.radii.pill,
                  ),
                  child: Icon(
                    AppIcons.play,
                    size: size * 0.5,
                    color: VideoStyle.ink,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}
