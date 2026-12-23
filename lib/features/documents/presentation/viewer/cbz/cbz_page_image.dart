import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/cbz/cbz_pages.dart';

class CbzPageImage extends StatefulWidget {
  const CbzPageImage({
    required this.archivePath,
    required this.page,
    this.thumbnail = false,
    super.key,
  });

  final String archivePath;
  final CbzPage page;
  final bool thumbnail;

  @override
  State<CbzPageImage> createState() => _CbzPageImageState();
}

class _CbzPageImageState extends State<CbzPageImage> {
  late Future<Uint8List> _bytes = CbzPages.read(
    widget.archivePath,
    widget.page,
  );

  @override
  void didUpdateWidget(CbzPageImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.archivePath != widget.archivePath ||
        oldWidget.page.entry.index != widget.page.entry.index) {
      _bytes = CbzPages.read(widget.archivePath, widget.page);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: _bytes,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return Center(
          child: AppSkeleton(
            width: widget.thumbnail ? 48 : 240,
            height: widget.thumbnail ? 64 : 320,
          ),
        );
      }
      if (snapshot.hasError) return _error(context);
      final bytes = snapshot.data!;
      final maxPixels = widget.thumbnail
          ? 256
          : context.tokens.graphics == GraphicsMode.quality
          ? 3072
          : 2048;
      return Image(
        image: ResizeImage(
          MemoryImage(bytes),
          width: maxPixels,
          height: maxPixels,
          policy: ResizeImagePolicy.fit,
        ),
        fit: BoxFit.contain,
        semanticLabel: widget.page.name,
        errorBuilder: (_, _, _) => _error(context),
      );
    },
  );

  Widget _error(BuildContext context) => Center(
    child: Icon(AppIcons.fileWarning, color: context.tokens.palette.ink),
  );
}
