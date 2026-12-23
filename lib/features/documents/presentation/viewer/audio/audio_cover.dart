import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/audio/audio_preview_store.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../../list/thumbnail/thumbnail_memory_cache.dart';

final _covers = ThumbnailMemoryCache<Uint8List?>(
  AudioPreviewStore.instance.cover,
);

class AudioCover extends StatefulWidget {
  const AudioCover({
    required this.file,
    this.borderRadius = BorderRadius.zero,
    super.key,
  });

  final DocumentFile file;
  final BorderRadius borderRadius;

  @override
  State<AudioCover> createState() => _AudioCoverState();
}

class _AudioCoverState extends State<AudioCover> {
  late Future<Uint8List?> _cover = _covers.of(widget.file);

  @override
  void didUpdateWidget(AudioCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.path != widget.file.path) {
      _cover = _covers.of(widget.file);
    }
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: widget.borderRadius,
      child: FutureBuilder<Uint8List?>(
        future: _cover,
        builder: (context, snapshot) {
          final cover = snapshot.data;
          if (cover != null) {
            return AppMemoryImage(
              cover,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  AudioCoverPlaceholder(file: widget.file),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return ColoredBox(color: context.tokens.palette.shade);
          }
          return AudioCoverPlaceholder(file: widget.file);
        },
      ),
    ),
  );
}

class AudioCoverPlaceholder extends StatelessWidget {
  const AudioCoverPlaceholder({required this.file, super.key});

  static const _glyphFactor = 0.3;
  static const _badgeFrom = 96.0;
  static const _badgeFactor = 0.05;

  final DocumentFile file;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return ColoredBox(
      color: palette.shade,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          final inset = (side * _badgeFactor).clamp(
            AppSpacing.xs,
            AppSpacing.lg,
          );
          return Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: Icon(
                  AppIcons.music,
                  size: side * _glyphFactor,
                  color: palette.ink3,
                ),
              ),
              if (side >= _badgeFrom)
                Positioned(
                  right: inset,
                  bottom: inset,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: palette.ink3),
                      borderRadius: context.tokens.radii.xs,
                    ),
                    child: AppText(
                      file.formatLabel,
                      variant: AppTextVariant.meta,
                      color: palette.ink2,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
