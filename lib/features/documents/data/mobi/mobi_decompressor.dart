import 'dart:math' as math;
import 'dart:typed_data';

import 'mobi_header.dart';
import 'mobi_problem.dart';
import 'mobi_records.dart';

const _damaged = UnreadableMobiDocument(MobiProblem.damaged);

abstract interface class MobiDecompressor {
  factory MobiDecompressor.of(MobiHeader header, MobiRecords records) =>
      switch (header.compression) {
        MobiCompression.none => const _Uncompressed(),
        MobiCompression.palmDoc => const PalmDocDecompressor(),
        MobiCompression.huffCdic => HuffCdicDecompressor([
          for (var index = 0; index < header.huffRecordCount; index++)
            records[header.huffRecord + index],
        ]),
      };

  Uint8List decompress(Uint8List data);
}

final class _Uncompressed implements MobiDecompressor {
  const _Uncompressed();

  @override
  Uint8List decompress(Uint8List data) => data;
}

final class PalmDocDecompressor implements MobiDecompressor {
  const PalmDocDecompressor();

  static const _maxLiteralRun = 8;
  static const _maxLiteral = 0x7F;
  static const _spacePair = 0xC0;
  static const _space = 0x20;

  @override
  Uint8List decompress(Uint8List data) {
    final out = <int>[];
    var index = 0;
    while (index < data.length) {
      final byte = data[index++];
      if (byte >= 1 && byte <= _maxLiteralRun) {
        final end = math.min(index + byte, data.length);
        out.addAll(Uint8List.sublistView(data, index, end));
        index = end;
      } else if (byte <= _maxLiteral) {
        out.add(byte);
      } else if (byte >= _spacePair) {
        out
          ..add(_space)
          ..add(byte ^ 0x80);
      } else {
        if (index >= data.length) break;
        final pair = (byte << 8) | data[index++];
        final distance = (pair >> 3) & 0x7FF;
        final length = (pair & 0x7) + 3;
        if (distance == 0 || distance > out.length) throw _damaged;
        final start = out.length - distance;
        for (var offset = 0; offset < length; offset++) {
          out.add(out[start + offset]);
        }
      }
    }
    return Uint8List.fromList(out);
  }
}

final class HuffCdicDecompressor implements MobiDecompressor {
  factory HuffCdicDecompressor(List<Uint8List> records) {
    if (records.isEmpty || !_hasSignature(records.first, _huffSignature)) {
      throw _damaged;
    }
    final huff = records.first;
    final data = ByteData.sublistView(huff);
    final codesOffset = data.getUint32(8);
    final limitsOffset = data.getUint32(12);
    if (codesOffset + _codeCount * 4 > huff.length ||
        limitsOffset + _maxCodeLength * 8 > huff.length) {
      throw _damaged;
    }
    final codes = [
      for (var index = 0; index < _codeCount; index++)
        _HuffCode.parse(data.getUint32(codesOffset + index * 4)),
    ];
    final minCodes = List.filled(_maxCodeLength + 1, 0);
    final maxCodes = List.filled(_maxCodeLength + 1, 0);
    for (var length = 1; length <= _maxCodeLength; length++) {
      final offset = limitsOffset + (length - 1) * 8;
      minCodes[length] = data.getUint32(offset) << (32 - length);
      maxCodes[length] =
          ((data.getUint32(offset + 4) + 1) << (32 - length)) - 1;
    }
    final phrases = <_Phrase>[];
    for (final cdic in records.skip(1)) {
      _readPhrases(cdic, phrases);
    }
    return HuffCdicDecompressor._(codes, minCodes, maxCodes, phrases);
  }

  HuffCdicDecompressor._(
    this._codes,
    this._minCodes,
    this._maxCodes,
    this._phrases,
  );

  static const _huffSignature = [
    0x48,
    0x55,
    0x46,
    0x46,
    0x00,
    0x00,
    0x00,
    0x18,
  ];
  static const _cdicSignature = [
    0x43,
    0x44,
    0x49,
    0x43,
    0x00,
    0x00,
    0x00,
    0x10,
  ];
  static const _codeCount = 256;
  static const _maxCodeLength = 32;
  static const _maxDepth = 32;
  static const _word = 0xFFFFFFFF;

  final List<_HuffCode> _codes;
  final List<int> _minCodes;
  final List<int> _maxCodes;
  final List<_Phrase> _phrases;

  static bool _hasSignature(Uint8List record, List<int> signature) {
    if (record.length < signature.length) return false;
    for (final (index, byte) in signature.indexed) {
      if (record[index] != byte) return false;
    }
    return true;
  }

  static void _readPhrases(Uint8List cdic, List<_Phrase> phrases) {
    if (!_hasSignature(cdic, _cdicSignature) || cdic.length < 16) {
      throw _damaged;
    }
    final data = ByteData.sublistView(cdic);
    final total = data.getUint32(8);
    final bits = data.getUint32(12);
    final count = math.max(0, math.min(1 << bits, total - phrases.length));
    for (var index = 0; index < count; index++) {
      final entry = 16 + index * 2;
      if (entry + 2 > cdic.length) throw _damaged;
      final offset = 16 + data.getUint16(entry);
      if (offset + 2 > cdic.length) throw _damaged;
      final header = data.getUint16(offset);
      final end = offset + 2 + (header & 0x7FFF);
      if (end > cdic.length) throw _damaged;
      phrases.add(
        _Phrase(
          Uint8List.sublistView(cdic, offset + 2, end),
          literal: header & 0x8000 != 0,
        ),
      );
    }
  }

  @override
  Uint8List decompress(Uint8List data) {
    final out = BytesBuilder(copy: false);
    _unpack(data, out, 0);
    return out.takeBytes();
  }

  void _unpack(Uint8List data, BytesBuilder out, int depth) {
    if (depth > _maxDepth) throw _damaged;
    final padded = Uint8List(data.length + 8)..setAll(0, data);
    final bytes = ByteData.sublistView(padded);
    var bitsLeft = data.length * 8;
    var position = 0;
    var window = bytes.getUint64(position);
    var shift = 32;
    while (true) {
      if (shift <= 0) {
        position += 4;
        window = bytes.getUint64(position);
        shift += 32;
      }
      final code = (window >>> shift) & _word;
      final entry = _codes[code >>> 24];
      var length = entry.length;
      var maxCode = entry.maxCode;
      if (!entry.terminal) {
        while (length < _maxCodeLength && code < _minCodes[length]) {
          length++;
        }
        maxCode = _maxCodes[length];
      }
      shift -= length;
      bitsLeft -= length;
      if (bitsLeft < 0) break;
      final index = (maxCode - code) >>> (32 - length);
      if (index >= _phrases.length) throw _damaged;
      final phrase = _phrases[index];
      if (phrase.literal) {
        out.add(phrase.bytes);
      } else {
        final expanded = BytesBuilder(copy: false);
        _unpack(phrase.bytes, expanded, depth + 1);
        final bytes = expanded.takeBytes();
        _phrases[index] = _Phrase(bytes, literal: true);
        out.add(bytes);
      }
    }
  }
}

final class _HuffCode {
  const _HuffCode(this.length, this.maxCode, {required this.terminal});

  factory _HuffCode.parse(int value) {
    final length = value & 0x1F;
    if (length == 0) throw _damaged;
    return _HuffCode(
      length,
      (((value >>> 8) + 1) << (32 - length)) - 1,
      terminal: value & 0x80 != 0,
    );
  }

  final int length;
  final int maxCode;
  final bool terminal;
}

final class _Phrase {
  const _Phrase(this.bytes, {required this.literal});

  final Uint8List bytes;
  final bool literal;
}

abstract final class MobiText {
  static Uint8List read(MobiRecords records, MobiHeader header) {
    final decompressor = MobiDecompressor.of(header, records);
    final text = BytesBuilder(copy: false);
    for (var index = 1; index <= header.textRecordCount; index++) {
      final record = records[index];
      final end = record.length - _trailing(record, header.extraDataFlags);
      if (end < 0) throw _damaged;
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
      if (at < 0) throw _damaged;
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
