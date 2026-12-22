import 'package:flutter/widgets.dart';
import 'package:reader_documents/features/documents/application/controllers/document_page_trail.dart';
import 'package:reader_documents/features/documents/data/models/document_outline_node.dart';

import 'document_viewer_controller.dart';

class TrailedViewerController extends DocumentViewerController {
  TrailedViewerController(this._inner, this.trail, {this.onJump});

  final DocumentViewerController _inner;
  final DocumentPageTrail trail;
  final VoidCallback? onJump;
  _TrailedPageNavigation? _pages;

  @override
  DocumentPageNavigation? get pageNavigation {
    final inner = _inner.pageNavigation;
    if (inner == null) return null;
    final pages = _pages;
    if (pages != null && identical(pages.inner, inner)) return pages;
    return _pages = _TrailedPageNavigation(inner, trail, onJump);
  }

  @override
  DocumentScrollNavigation? get scrollNavigation {
    final inner = _inner.scrollNavigation;
    final onJump = this.onJump;
    if (inner == null || onJump == null) return inner;
    return _JumpingScrollNavigation(inner, onJump);
  }

  @override
  DocumentSectionNavigation? get sectionNavigation {
    final inner = _inner.sectionNavigation;
    final onJump = this.onJump;
    if (inner == null || onJump == null) return inner;
    return _JumpingSectionNavigation(inner, onJump);
  }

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
    if (target == null) return;
    onJump?.call();
    await pages.goToPage(target);
  }
}

class _TrailedPageNavigation implements DocumentPageNavigation {
  _TrailedPageNavigation(this.inner, this._trail, this._onJump);

  final DocumentPageNavigation inner;
  final DocumentPageTrail _trail;
  final VoidCallback? _onJump;

  @override
  int? get currentPage => inner.currentPage;

  @override
  int get pageCount => inner.pageCount;

  @override
  List<DocumentOutlineNode> get outline => inner.outline;

  @override
  Future<void> goToPage(int pageNumber) {
    _trail.recordJump(from: inner.currentPage, to: pageNumber);
    _onJump?.call();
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

class _JumpingScrollNavigation implements DocumentScrollNavigation {
  _JumpingScrollNavigation(this._inner, this._onJump);

  final DocumentScrollNavigation _inner;
  final VoidCallback _onJump;

  @override
  double get readProgress => _inner.readProgress;

  @override
  bool get showsEnd => _inner.showsEnd;

  @override
  bool get canSeekReadingProgress => _inner.canSeekReadingProgress;

  @override
  void seekToReadingProgress(double fraction) {
    _onJump();
    _inner.seekToReadingProgress(fraction);
  }
}

class _JumpingSectionNavigation implements DocumentSectionNavigation {
  _JumpingSectionNavigation(this._inner, this._onJump);

  final DocumentSectionNavigation _inner;
  final VoidCallback _onJump;

  @override
  List<DocumentSection> get sections => _inner.sections;

  @override
  int? get currentSection => _inner.currentSection;

  @override
  Future<void> goToSection(int index) {
    _onJump();
    return _inner.goToSection(index);
  }
}
