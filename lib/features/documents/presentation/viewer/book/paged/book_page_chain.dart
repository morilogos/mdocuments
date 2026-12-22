import '../book_reading_position.dart';

typedef BookPageSpan = ({BookReadingPosition? start, BookReadingPosition? end});

final class BookPageChain {
  BookPageChain(this.itemCount);

  final int itemCount;
  final Map<int, BookReadingPosition> _breaks = {};
  int? _firstPage;
  int? _lastPage;

  int? get firstPage => _firstPage;
  int? get lastPage => _lastPage;

  BookReadingPosition get bookEnd =>
      BookReadingPosition(item: itemCount, within: 0);

  BookReadingPosition? startOf(int page) => _breaks[page];

  bool contains(int page) =>
      (_firstPage == null || page >= _firstPage!) &&
      (_lastPage == null || page <= _lastPage!);

  BookPageSpan? spanOf(int page) {
    if (!contains(page)) return null;
    final start = _breaks[page];
    final end = _breaks[page + 1];
    if (start == null && end == null) return null;
    if (start != null && start.item >= itemCount) return null;
    return (start: start, end: end);
  }

  void reset(int page, BookReadingPosition start) {
    _breaks
      ..clear()
      ..[page] = start;
    _firstPage = null;
    _lastPage = null;
  }

  void resetToEnd(int page) {
    _breaks
      ..clear()
      ..[page + 1] = bookEnd;
    _firstPage = null;
    _lastPage = page;
  }

  bool resolve(int page, BookReadingPosition start, BookReadingPosition end) {
    final changed = _breaks[page] != start || _breaks[page + 1] != end;
    if (_breaks.containsKey(page) && _breaks[page] != start) {
      _forgetBefore(page);
    }
    if (_breaks.containsKey(page + 1) && _breaks[page + 1] != end) {
      _forgetAfter(page + 1);
    }
    _breaks[page] = start;
    _breaks[page + 1] = end;
    if (start == BookReadingPosition.start) {
      _firstPage = page;
    } else if (_firstPage == page) {
      _firstPage = null;
    }
    if (end.item >= itemCount) {
      _lastPage = page;
    } else if (_lastPage == page) {
      _lastPage = null;
    }
    return changed;
  }

  void _forgetBefore(int page) {
    _breaks.removeWhere((key, _) => key < page);
    if (_firstPage != null && _firstPage! < page) _firstPage = null;
  }

  void _forgetAfter(int page) {
    _breaks.removeWhere((key, _) => key > page);
    if (_lastPage != null && _lastPage! >= page) _lastPage = null;
  }
}
