import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import 'document_selection_area.dart';
import 'document_text_scrollbars.dart';
import 'text_section_anchors.dart';
import '../contract/document_viewer.dart';
import '../contract/document_viewer_controller.dart';

class TextDocumentViewer<T> extends StatefulWidget {
  const TextDocumentViewer({
    required this.file,
    required this.buildContent,
    required this.readContent,
    this.sectionsOf,
    this.contentWidth = 720,
    required this.initialReadingFraction,
    required this.onReadingFractionChanged,
    required this.onReady,
    required this.onBackgroundTap,
    required this.buildContextMenu,
    required this.buildErrorBanner,
    required this.buildLoadingBanner,
    super.key,
  });

  final DocumentFile file;
  final Widget Function(BuildContext, T) buildContent;
  final Future<T> Function(String path) readContent;
  final TextSectionAnchors? Function(T content)? sectionsOf;
  final double contentWidth;
  final double initialReadingFraction;
  final ValueChanged<double> onReadingFractionChanged;
  final ValueChanged<DocumentViewerController> onReady;
  final DocumentBackgroundTapHandler onBackgroundTap;
  final DocumentContextMenuBuilder buildContextMenu;
  final DocumentErrorBannerBuilder buildErrorBanner;
  final DocumentLoadingBannerBuilder buildLoadingBanner;

  @override
  State<TextDocumentViewer<T>> createState() => _TextDocumentViewerState<T>();
}

class _TextDocumentViewerState<T> extends State<TextDocumentViewer<T>> {
  final _scroll = ScrollController(keepScrollOffset: false);
  late final _controller = _TextViewerController(_scroll);
  late final Future<T> _content = widget.readContent(widget.file.path);
  bool _restoreScheduled = false;

  void _scheduleRestore(T content) {
    if (_restoreScheduled) return;
    _restoreScheduled = true;
    _controller.anchors = widget.sectionsOf?.call(content);
    final initialFraction = widget.initialReadingFraction;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _controller.seekToReadingProgress(initialFraction);
      _controller.updatePosition();
      _scroll.addListener(_onScroll);
      widget.onReady(_controller);
    });
  }

  void _onScroll() {
    final previous = _controller.readProgress;
    _controller.updatePosition();
    if (_controller.canSeekReadingProgress &&
        _controller.readProgress != previous) {
      widget.onReadingFractionChanged(_controller.readProgress);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _content,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return widget.buildErrorBanner(
          context,
          isPasswordProtected: false,
          onBack: () => Navigator.of(context).maybePop(),
        );
      }
      final content = snapshot.data;
      if (content == null) return widget.buildLoadingBanner(context);

      _scheduleRestore(content);
      final palette = context.tokens.palette;

      return DocumentTextScrollbars(
        child: ColoredBox(
          color: palette.paper,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onBackgroundTap,
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (notification) {
                if (_restoreScheduled && notification.depth == 0) {
                  _controller.updatePosition();
                }
                return false;
              },
              child: Scrollbar(
                controller: _scroll,
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppHeader.height + MediaQuery.paddingOf(context).top,
                    AppSpacing.xl,
                    AppSpacing.xl4 +
                        AppSpacing.xl2 +
                        MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Center(
                    child: SizedBox(
                      width: widget.contentWidth,
                      child: DocumentSelectionArea(
                        buildContextMenu: widget.buildContextMenu,
                        onBackgroundTap: widget.onBackgroundTap,
                        child: widget.buildContent(context, content),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _TextViewerController extends DocumentViewerController
    implements DocumentScrollNavigation, DocumentSectionNavigation {
  _TextViewerController(this._scroll);

  static const _revealDuration = Duration(milliseconds: 280);

  final ScrollController _scroll;
  TextSectionAnchors? anchors;

  @override
  DocumentSectionNavigation? get sectionNavigation =>
      anchors == null || anchors!.sections.isEmpty ? null : this;

  @override
  List<DocumentSection> get sections => anchors?.sections ?? const [];

  double get _topInset {
    if (!_scroll.hasClients) return AppHeader.height;
    final context = _scroll.position.context.notificationContext;
    final top = context == null ? 0.0 : MediaQuery.paddingOf(context).top;
    return AppHeader.height + top;
  }

  @override
  int? get currentSection => anchors?.sectionAbove(_topInset + AppSpacing.xl);

  @override
  Future<void> goToSection(int index) async {
    final box = anchors?.contextOf(index)?.findRenderObject();
    if (box is! RenderBox || !_scroll.hasClients) return;
    final viewport = RenderAbstractViewport.of(box);
    final target = viewport.getOffsetToReveal(box, 0).offset - _topInset;
    final position = _scroll.position;
    await _scroll.animateTo(
      target.clamp(position.minScrollExtent, position.maxScrollExtent),
      duration: _revealDuration,
      curve: Curves.easeOutCubic,
    );
  }

  double _progress = 0;
  bool _canSeek = false;

  double get _scrollExtent {
    if (!_scroll.hasClients || !_scroll.position.hasContentDimensions) {
      return 0;
    }
    final extent = _scroll.position.maxScrollExtent;
    return extent.isFinite && extent > 0 ? extent : 0;
  }

  void updatePosition() {
    final extent = _scrollExtent;
    final canSeek = extent > 0;
    final progress = canSeek ? (_scroll.offset / extent).clamp(0.0, 1.0) : 0.0;
    if (_progress == progress && _canSeek == canSeek) return;
    _progress = progress;
    _canSeek = canSeek;
    notifyListeners();
  }

  @override
  double get readProgress => _progress;

  @override
  bool get canSeekReadingProgress => _canSeek;

  @override
  void seekToReadingProgress(double fraction) {
    final extent = _scrollExtent;
    if (extent <= 0 || !fraction.isFinite) return;
    _scroll.jumpTo(extent * fraction.clamp(0.0, 1.0));
  }

  @override
  DocumentScrollNavigation get scrollNavigation => this;
}
