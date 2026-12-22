import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_highlight.dart';

import '../list/thumbnail/document_thumbnail_engine.dart';
import '../viewer/contract/document_viewer.dart';
import '../viewer/contract/document_viewer_controller.dart';

typedef DocumentViewerOptions = ({
  DocumentFile file,
  int initialPageNumber,
  double initialReadingFraction,
  ValueChanged<double> onReadingFractionChanged,
  ValueListenable<List<DocumentHighlight>> highlights,
  ValueChanged<int?> onPageChanged,
  ValueChanged<DocumentViewerController> onReady,
  DocumentBackgroundTapHandler onBackgroundTap,
  DocumentPasswordProvider passwordProvider,
  DocumentContextMenuBuilder buildContextMenu,
  DocumentMagnifierBuilder buildMagnifier,
  DocumentErrorBannerBuilder buildErrorBanner,
  DocumentLoadingBannerBuilder buildLoadingBanner,
  bool paged,
});

typedef DocumentScreenBuilder = Widget Function(
  DocumentFile file, {
  VoidCallback? onReady,
  VoidCallback? onLoadFailed,
});

typedef DocumentLoadingBuilder = Widget Function(
  DocumentFile file, {
  Object? heroTag,
});

/// The capabilities every readable document format must provide.
final class DocumentFormat {
  const DocumentFormat({
    required this.buildViewer,
    required this.preview,
    this.buildLoading,
  }) : buildScreen = null;

  const DocumentFormat.screen({
    required DocumentScreenBuilder this.buildScreen,
    required this.preview,
  }) : buildViewer = _noViewer,
       buildLoading = null;

  final Widget Function(BuildContext context, DocumentViewerOptions options)
  buildViewer;
  final DocumentScreenBuilder? buildScreen;
  final DocumentLoadingBuilder? buildLoading;
  final DocumentThumbnailEngine preview;

  static Widget _noViewer(BuildContext context, DocumentViewerOptions _) =>
      const SizedBox.shrink();
}
