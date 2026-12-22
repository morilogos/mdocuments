import 'dart:typed_data';

import 'mobi_decompressor.dart';
import 'mobi_header.dart';
import 'mobi_problem.dart';
import 'mobi_records.dart';

abstract final class MobiText {
  static Uint8List read(MobiRecords records, MobiHeader header) {
    final decompressor = MobiDecompressor.of(header, records);
    final text = BytesBuilder(copy: false);
    for (var index = 1; index <= header.textRecordCount; index++) {
      final record = records[index];
      final end = record.length - _trailing(record, header.extraDataFlags);
      if (end < 0) throw UnreadableMobiDocument.damaged;
      text.add(decompressor.decompress(Uint8List.sublistView(record, 0, end)));
    }
    final bytes = text.takeBytes();
    return bytes.length > header.textLength
        ? Uint8List.sublistView(bytes, 0, header.textLength)
        : bytes;
  }

  static int _trailing(Uint8List record, int flags) {
    var size = 0;
    for (var rest = flags >> 1; rest != 0; rest >>= 1) {
      if (rest & 1 != 0) size += _entrySize(record, record.length - size);
    }
    if (flags & 1 != 0) {
      final at = record.length - size - 1;
      if (at < 0) throw UnreadableMobiDocument.damaged;
      size += (record[at] & 0x3) + 1;
    }
    return size;
  }

  static int _entrySize(Uint8List record, int end) {
    var result = 0;
    var shift = 0;
    var position = end;
    while (position > 0) {
      final byte = record[--position];
      result |= (byte & 0x7F) << shift;
      shift += 7;
      if (byte & 0x80 != 0 || shift >= 28) break;
    }
    return result;
  }
}
