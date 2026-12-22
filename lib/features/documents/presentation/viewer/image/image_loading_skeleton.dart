import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../../image/image_document_source.dart';
import '../common/document_loading_banner.dart';

class ImageLoadingSkeleton extends StatelessWidget {
  const ImageLoadingSkeleton({required this.file, this.heroTag, super.key});

  static const _blur = 6.0;
  static const _dim = 0.7;

  final DocumentFile file;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final quality = tokens.graphics == GraphicsMode.quality;
    return ColoredBox(
      color: tokens.palette.paper,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: ImageDocumentSource.thumbnail(
              file.path,
              tokens.graphics,
              preview: true,
            ),
            fit: BoxFit.contain,
            gaplessPlayback: true,
            frameBuilder: (context, child, frame, _) {
              if (frame == null) return const _PhotoPlaceholder();
              final preview = Opacity(opacity: _dim, child: child);
              return AppHero(
                tag: heroTag,
                child: AppShimmer(
                  child: quality
                      ? ImageFiltered(
                          imageFilter: ImageFilter.blur(
                            sigmaX: _blur,
                            sigmaY: _blur,
                          ),
                          child: preview,
                        )
                      : preview,
                ),
              );
            },
            errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
          ),
          const Center(child: DocumentLoadingPill()),
        ],
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  static const _ratio = 4 / 3;
  static const _widthFactor = 0.72;
  static const _iconSize = 40.0;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Center(
      child: FractionallySizedBox(
        widthFactor: _widthFactor,
        child: AspectRatio(
          aspectRatio: _ratio,
          child: AppShimmer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.palette.shade,
                borderRadius: tokens.radii.md,
              ),
              child: Icon(
                AppIcons.image,
                size: _iconSize,
                color: tokens.palette.ink3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
