import 'dart:convert';
import 'dart:typed_data';

abstract final class MobiExthType {
  static const author = 100;
  static const description = 103;
  static const kf8Boundary = 121;
  static const cover = 201;
  static const thumbnail = 202;
  static const title = 503;
}

final class MobiExth {
  const MobiExth._(this._records);

  factory MobiExth.parse(Uint8List record, int offset) {
    if (offset + _headerSize > record.length ||
        latin1.decode(Uint8List.sublistView(record, offset, offset + 4)) !=
            _signature) {
      return empty;
    }
    final data = ByteData.sublistView(record);
    final count = data.getUint32(offset + 8);
    final records = <int, List<Uint8List>>{};
    var position = offset + _headerSize;
    for (var index = 0; index < count; index++) {
      if (position + _entryHeaderSize > record.length) break;
      final type = data.getUint32(position);
      final length = data.getUint32(position + 4);
      if (length < _entryHeaderSize || position + length > record.length) {
        break;
      }
      (records[type] ??= []).add(
        Uint8List.sublistView(
          record,
          position + _entryHeaderSize,
          position + length,
        ),
      );
      position += length;
    }
    return MobiExth._(records);
  }

  static const empty = MobiExth._({});

  static const _signature = 'EXTH';
  static const _headerSize = 12;
  static const _entryHeaderSize = 8;
  static const _none = 0xFFFFFFFF;

  final Map<int, List<Uint8List>> _records;

  List<Uint8List> all(int type) => _records[type] ?? const [];

  int? number(int type) {
    final value = all(type).firstOrNull;
    if (value == null || value.length != 4) return null;
    final number = ByteData.sublistView(value).getUint32(0);
    return number == _none ? null : number;
  }
}
