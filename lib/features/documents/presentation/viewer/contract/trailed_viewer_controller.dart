import 'package:flutter/widgets.dart';
import 'package:reader_documents/features/documents/application/controllers/document_page_trail.dart';
import 'package:reader_documents/features/documents/data/models/document_outline_node.dart';

import 'document_viewer_controller.dart';

class TrailedViewerController extends DocumentViewerController {
  TrailedViewerController(this._inner, this.trail);

  final DocumentViewerController _inner;
  final DocumentPageTrail trail;
  _TrailedPageNavigation? _pages;

  @override
  DocumentPageNavigation? get pageNavigation {
    final inner = _inner.pageNavigation;
    if (inner == null) return null;
    final pages = _pages;
    if (pages != null && identical(pages.inner, inner)) return pages;
    return _pages = _TrailedPageNavigation(inner, trail);
  }

  @override
  DocumentScrollNavigation? get scrollNavigation => _inner.scrollNavigation;

  @override
  DocumentSectionNavigation? get sectionNavigation => _inner.sectionNavigation;

  @override
  DocumentZoomControls? get zoomControls => _inner.zoomControls;

  @override
  DocumentSearchSession? get search => _inner.search;

  @override
  void addListener(VoidCallback listener) => _inner.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _inner.removeListener(listener);

  Future<void> returnToPrevious() async {
    final pages = _inner.pageNavigation;
    if (pages == null) return;
    final target = trail.swapReturn(pages.currentPage);
    if (target != null) await pages.goToPage(target);
  }
}

class _TrailedPageNavigation implements DocumentPageNavigation {
  _TrailedPageNavigation(this.inner, this._trail);

  final DocumentPageNavigation inner;
  final DocumentPageTrail _trail;

  @override
  int? get currentPage => inner.currentPage;

  @override
  int get pageCount => inner.pageCount;

  @override
  List<DocumentOutlineNode> get outline => inner.outline;

  @override
  Future<void> goToPage(int pageNumber) {
    _trail.recordJump(from: inner.currentPage, to: pageNumber);
    return inner.goToPage(pageNumber);
  }

  @override
  Widget buildPageThumbnail(
    BuildContext context,
    int pageNumber, {
    required bool isCurrent,
  }) => inner.buildPageThumbnail(context, pageNumber, isCurrent: isCurrent);

  @override
  void addListener(VoidCallback listener) => inner.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => inner.removeListener(listener);
}
