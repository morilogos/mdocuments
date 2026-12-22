final class ReadingCompletion {
  ReadingCompletion({required this.onFinished, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const _scrollStep = 0.05;
  static const _minimumPages = 3;
  static const _epsilon = 1e-9;
  static const _jumpSettling = Duration(seconds: 1);

  final void Function() onFinished;
  final DateTime Function() _clock;
  _Observation? _previous;
  DateTime? _jumpedAt;
  bool _finished = false;

  void onJump() {
    _previous = null;
    _jumpedAt = _clock();
  }

  void onPage(int? page, int pageCount) {
    if (page == null || pageCount <= 0) return;
    if (pageCount < _minimumPages) {
      _previous = null;
      return;
    }
    _observe(page / pageCount, atEnd: page >= pageCount, step: 1 / pageCount);
  }

  void onScroll(double progress, {required bool atEnd}) =>
      _observe(progress, atEnd: atEnd, step: _scrollStep);

  void _observe(double progress, {required bool atEnd, required double step}) {
    final previous = _previous;
    final current = _Observation(
      progress: progress,
      atEnd: atEnd,
      read:
          previous != null &&
          !_settlingAfterJump &&
          progress - previous.progress <= step + _epsilon,
    );
    _previous = current;
    if (_finished || previous == null || previous.atEnd || !atEnd) return;
    if (current.read && previous.read) {
      _finished = true;
      onFinished();
    }
  }

  bool get _settlingAfterJump {
    final jumpedAt = _jumpedAt;
    return jumpedAt != null && _clock().difference(jumpedAt) < _jumpSettling;
  }
}

final class _Observation {
  const _Observation({
    required this.progress,
    required this.atEnd,
    required this.read,
  });

  final double progress;
  final bool atEnd;
  final bool read;
}
