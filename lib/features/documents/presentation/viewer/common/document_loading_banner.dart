import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import 'document_loading_layout.dart';

class DocumentLoadingBanner extends StatelessWidget {
  const DocumentLoadingBanner({
    this.type,
    this.heroTag,
    this.cover,
    this.paged = false,
    super.key,
  });

  final DocumentType? type;
  final Object? heroTag;
  final Widget? cover;
  final bool paged;

  @override
  Widget build(BuildContext context) {
    final sheet = DocumentLoadingSheet.of(type);
    final scanned = sheet == DocumentLoadingSheet.scan;
    return ColoredBox(
      color: context.tokens.palette.paper,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = DocumentLoadingLayout.of(
            sheet: sheet,
            area: constraints.biggest,
            top: paged ? 0 : AppHeader.topInset(context),
            paged: paged,
          );
          if (layout.isEmpty) return const _TextPlaceholder();
          return Stack(
            children: [
              for (final (index, rect) in layout.sheets.indexed)
                Positioned.fromRect(
                  rect: rect,
                  child: _Sheet(
                    scanned: scanned,
                    cover: index == 0 ? cover : null,
                    heroTag: index == 0 ? heroTag : null,
                  ),
                ),
              Positioned.fromRect(
                rect: layout.focus,
                child: const Center(child: DocumentLoadingPill()),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.scanned, this.cover, this.heroTag});

  final bool scanned;
  final Widget? cover;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final quality = tokens.graphics == GraphicsMode.quality;
    final cover = this.cover;
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: quality ? tokens.elevation.pop : null,
      ),
      child: AppShimmer(
        child: AppPageThumbnail(
          scanned: scanned,
          borderRadius: BorderRadius.zero,
          fill: true,
          heroTag: heroTag,
          image: cover == null || !quality ? cover : _SoftCover(child: cover),
        ),
      ),
    );
  }
}

class _SoftCover extends StatelessWidget {
  const _SoftCover({required this.child});

  static const _sigma = 1.6;

  final Widget child;

  @override
  Widget build(BuildContext context) => ImageFiltered(
    imageFilter: ImageFilter.blur(sigmaX: _sigma, sigmaY: _sigma),
    child: child,
  );
}

class DocumentLoadingPill extends StatelessWidget {
  const DocumentLoadingPill({super.key});

  static const _width = 96.0;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.palette.glass,
        borderRadius: tokens.radii.pill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: SizedBox(
          width: _width,
          child: ClipRRect(
            borderRadius: tokens.radii.pill,
            child: const AppProgress(height: 3),
          ),
        ),
      ),
    );
  }
}

class _TextPlaceholder extends StatelessWidget {
  const _TextPlaceholder();

  static const _widths = [1.0, 0.96, 1.0, 0.92, 1.0, 0.58, 0.0, 1.0, 0.94];
  static const _lineHeight = 10.0;
  static const _linePitch = _lineHeight + AppSpacing.sm;
  static const _maxWidth = 680.0;

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.palette.shade;
    final radius = context.tokens.radii.sm;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppHeader.topInset(context) + AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: AppShimmer(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final count = constraints.maxHeight ~/ _linePitch;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.sm,
                  children: [
                    for (var i = 0; i < count; i++)
                      Container(
                        width:
                            constraints.maxWidth * _widths[i % _widths.length],
                        height: _lineHeight,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: radius,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
