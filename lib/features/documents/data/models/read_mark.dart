enum ReadMarkSource { auto, manual }

final class ReadMark {
  const ReadMark({required this.read, required this.source, required this.at});

  factory ReadMark.fromJson(Object? json) {
    final map = json! as Map<String, Object?>;
    return ReadMark(
      read: map[_read]! as bool,
      source: ReadMarkSource.values.byName(map[_source]! as String),
      at: DateTime.fromMillisecondsSinceEpoch(map[_at]! as int),
    );
  }

  static const _read = 'read';
  static const _source = 'source';
  static const _at = 'at';

  final bool read;
  final ReadMarkSource source;
  final DateTime at;

  bool get isManual => source == ReadMarkSource.manual;

  Map<String, Object?> toJson() => {
    _read: read,
    _source: source.name,
    _at: at.millisecondsSinceEpoch,
  };
}
