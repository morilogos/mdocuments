import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

import '../contract/document_viewer_controller.dart';
import 'book_document.dart';
import 'book_reading_position.dart';

final class BookReadingController extends DocumentViewerController
    implements DocumentScrollNavigation, DocumentSectionNavigation {
  BookReadingController({
    required this.document,
    required this._scroll,
    required this._list,
  });

  static const _revealDuration = Duration(milliseconds: 280);
  static const _endTolerance = 1.0;

  final BookDocument document;
  final ScrollController _scroll;
  final ListController _list;
  double topInset = AppHeader.height;

  BookReadingPosition _position = BookReadingPosition.start;
  double _progress = 0;
  bool _showsEnd = false;
  bool _canSeek = false;

  bool get _ready => _scroll.hasClients && _list.isAttached;

  @override
  DocumentScrollNavigation get scrollNavigation => this;

  @override
  DocumentSectionNavigation? get sectionNavigation =>
      document.sections.isEmpty ? null : this;

  @override
  List<DocumentSection> get sections => document.sections;

  @override
  int? get currentSection =>
      document.chapterAt(_positionAt(_scroll.offset + AppSpacing.xl).item);

  @override
  double get readProgress => _progress;

  @override
  bool get showsEnd => _showsEnd;

  @override
  bool get canSeekReadingProgress => _canSeek;

  BookReadingPosition get position => _position;

  Future<void> restore(double fraction) async {
    if (!_ready) return;
    _jumpTo(BookReadingPosition.fromFraction(fraction, document.itemCount));
    await WidgetsBinding.instance.endOfFrame;
    if (!_ready) return;
    _jumpTo(BookReadingPosition.fromFraction(fraction, document.itemCount));
    updatePosition();
  }

  @override
  void seekToReadingProgress(double fraction) {
    if (!_ready) return;
    _jumpTo(BookReadingPosition.fromFraction(fraction, document.itemCount));
  }

  @override
  Future<void> goToSection(int index) async {
    if (!_ready || index < 0 || index >= document.sections.length) return;
    _list.animateToItem(
      index: document.itemOfChapter(index),
      scrollController: _scroll,
      alignment: 0,
      rect: Rect.fromLTWH(0, -topInset, 1, 1),
      duration: (_) => _revealDuration,
      curve: (_) => Curves.easeOutCubic,
    );
    await Future<void>.delayed(_revealDuration);
  }

  void updatePosition() {
    if (!_ready || !_scroll.position.hasContentDimensions) return;
    final metrics = _scroll.position;
    final canSeek = metrics.maxScrollExtent > 0;
    final atEnd = metrics.pixels >= metrics.maxScrollExtent - _endTolerance;
    final position = _positionAt(metrics.pixels);
    final showsEnd =
        atEnd ||
        document.showsEnd(
          _positionAt(metrics.pixels + metrics.viewportDimension),
        );
    final progress = !canSeek
        ? 0.0
        : atEnd
        ? 1.0
        : position.fractionOf(document.itemCount);
    if (position == _position &&
        progress == _progress &&
        canSeek == _canSeek &&
        showsEnd == _showsEnd) {
      return;
    }
    _position = position;
    _showsEnd = showsEnd;
    _progress = progress;
    _canSeek = canSeek;
    notifyListeners();
  }

  void _jumpTo(BookReadingPosition position) {
    final (extent, _) = _list.extentForIndex(position.item);
    _list.jumpToItem(
      index: position.item,
      scrollController: _scroll,
      alignment: 0,
      rect: Rect.fromLTWH(0, position.within * extent - topInset, 1, 1),
    );
  }

  BookReadingPosition _positionAt(double offset) {
    if (!_list.isAttached) return _position;
    final count = document.itemCount;
    var top = 0.0;
    for (var item = 0; item < count; item++) {
      final (extent, _) = _list.extentForIndex(item);
      if (offset < top + extent || item == count - 1) {
        final within = extent <= 0 ? 0.0 : (offset - top) / extent;
        return BookReadingPosition(item: item, within: within.clamp(0.0, 1.0));
      }
      top += extent;
    }
    return BookReadingPosition.start;
  }
}
