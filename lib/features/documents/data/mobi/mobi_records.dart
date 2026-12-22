import 'dart:convert';
import 'dart:typed_data';

import 'mobi_problem.dart';

final class MobiRecords {
  MobiRecords._(this._bytes, this._offsets);

  factory MobiRecords.parse(Uint8List bytes) {
    if (!isMobi(bytes)) throw _damaged;
    final data = ByteData.sublistView(bytes);
    final count = data.getUint16(_countOffset);
    if (count == 0 || bytes.length < _headerSize + count * _entrySize) {
      throw _damaged;
    }
    final offsets = [
      for (var index = 0; index < count; index++)
        data.getUint32(_headerSize + index * _entrySize),
    ];
    for (final (index, offset) in offsets.indexed) {
      final previous = index == 0 ? 0 : offsets[index - 1];
      if (offset < previous || offset > bytes.length) throw _damaged;
    }
    return MobiRecords._(bytes, offsets);
  }

  static const _signature = 'BOOKMOBI';
  static const _signatureOffset = 60;
  static const _countOffset = 76;
  static const _headerSize = 78;
  static const _entrySize = 8;
  static const _damaged = UnreadableMobiDocument(MobiProblem.damaged);

  static bool isMobi(Uint8List bytes) =>
      bytes.length >= _headerSize &&
      latin1.decode(
            Uint8List.sublistView(
              bytes,
              _signatureOffset,
              _signatureOffset + _signature.length,
            ),
          ) ==
          _signature;

  final Uint8List _bytes;
  final List<int> _offsets;

  int get length => _offsets.length;

  Uint8List operator [](int index) {
    if (index < 0 || index >= length) throw _damaged;
    final end = index + 1 < length ? _offsets[index + 1] : _bytes.length;
    return Uint8List.sublistView(_bytes, _offsets[index], end);
  }

  Uint8List? tryAt(int index) =>
      index >= 0 && index < length ? this[index] : null;
}
