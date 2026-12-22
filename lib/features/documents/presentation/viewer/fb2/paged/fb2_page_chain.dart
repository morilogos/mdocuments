import '../fb2_reading_position.dart';

typedef Fb2PageSpan = ({Fb2ReadingPosition? start, Fb2ReadingPosition? end});

final class Fb2PageChain {
  Fb2PageChain(this.itemCount);

  final int itemCount;
  final Map<int, Fb2ReadingPosition> _breaks = {};
  int? _firstPage;
  int? _lastPage;

  int? get firstPage => _firstPage;
  int? get lastPage => _lastPage;

  Fb2ReadingPosition get bookEnd =>
      Fb2ReadingPosition(item: itemCount, within: 0);

  Fb2ReadingPosition? startOf(int page) => _breaks[page];

  bool contains(int page) =>
      (_firstPage == null || page >= _firstPage!) &&
      (_lastPage == null || page <= _lastPage!);

  Fb2PageSpan? spanOf(int page) {
    if (!contains(page)) return null;
    final start = _breaks[page];
    final end = _breaks[page + 1];
    if (start == null && end == null) return null;
    if (start != null && start.item >= itemCount) return null;
    return (start: start, end: end);
  }

  void reset(int page, Fb2ReadingPosition start) {
    _breaks
      ..clear()
      ..[page] = start;
    _firstPage = null;
    _lastPage = null;
  }

  bool resolve(int page, Fb2ReadingPosition start, Fb2ReadingPosition end) {
    final changed = _breaks[page] != start || _breaks[page + 1] != end;
    if (_breaks.containsKey(page) && _breaks[page] != start) {
      _forgetBefore(page);
    }
    if (_breaks.containsKey(page + 1) && _breaks[page + 1] != end) {
      _forgetAfter(page + 1);
    }
    _breaks[page] = start;
    _breaks[page + 1] = end;
    if (start == Fb2ReadingPosition.start) {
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
