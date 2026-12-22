import 'dart:convert';
import 'dart:typed_data';

import 'mobi_encoding.dart';
import 'mobi_exth.dart';
import 'mobi_problem.dart';

enum MobiCompression { none, palmDoc, huffCdic }

final class MobiHeader {
  const MobiHeader._({
    required this.compression,
    required this.textLength,
    required this.textRecordCount,
    required this.encrypted,
    required this.encoding,
    required this.version,
    required this.firstImageIndex,
    required this.huffRecord,
    required this.huffRecordCount,
    required this.extraDataFlags,
    required this.fullName,
    required this.exth,
  });

  factory MobiHeader.parse(Uint8List record) {
    if (record.length < _mobiOffset + _minimumMobiLength ||
        latin1.decode(
              Uint8List.sublistView(record, _mobiOffset, _mobiOffset + 4),
            ) !=
            _signature) {
      throw _damaged;
    }
    final data = ByteData.sublistView(record);
    final headerLength = data.getUint32(_mobiOffset + 4);
    final headerEnd = _mobiOffset + headerLength;
    int field(int offset, {int ifMissing = 0}) =>
        offset + 4 <= headerEnd && offset + 4 <= record.length
        ? data.getUint32(offset)
        : ifMissing;

    final nameOffset = field(84);
    final nameLength = field(88);
    final hasExth = field(128) & _exthFlag != 0;
    return MobiHeader._(
      compression: switch (data.getUint16(0)) {
        1 => MobiCompression.none,
        2 => MobiCompression.palmDoc,
        17480 => MobiCompression.huffCdic,
        _ => throw _damaged,
      },
      textLength: data.getUint32(4),
      textRecordCount: data.getUint16(8),
      encrypted: data.getUint16(12) != 0,
      encoding: MobiEncoding.of(field(28)),
      version: field(36),
      firstImageIndex: field(108, ifMissing: _noIndex),
      huffRecord: field(112),
      huffRecordCount: field(116),
      extraDataFlags:
          headerLength >= _extraFlagsMinimumLength &&
              _extraFlagsOffset + 2 <= record.length
          ? data.getUint16(_extraFlagsOffset)
          : 0,
      fullName: nameOffset + nameLength <= record.length
          ? Uint8List.sublistView(record, nameOffset, nameOffset + nameLength)
          : Uint8List(0),
      exth: hasExth ? MobiExth.parse(record, headerEnd) : MobiExth.empty,
    );
  }

  static const _signature = 'MOBI';
  static const _mobiOffset = 16;
  static const _minimumMobiLength = 24;
  static const _exthFlag = 0x40;
  static const _extraFlagsOffset = 0xF2;
  static const _extraFlagsMinimumLength = 0xE4;
  static const _noIndex = 0xFFFFFFFF;
  static const _kf8Version = 8;
  static const _damaged = UnreadableMobiDocument(MobiProblem.damaged);

  final MobiCompression compression;
  final int textLength;
  final int textRecordCount;
  final bool encrypted;
  final MobiEncoding encoding;
  final int version;
  final int firstImageIndex;
  final int huffRecord;
  final int huffRecordCount;
  final int extraDataFlags;
  final Uint8List fullName;
  final MobiExth exth;

  bool get isKf8 => version >= _kf8Version;

  bool get hasImages => firstImageIndex != _noIndex;

  String get title {
    final updated = exth.all(MobiExthType.title).firstOrNull;
    return encoding.decode(updated ?? fullName).trim();
  }

  List<String> get authors => [
    for (final author in exth.all(MobiExthType.author))
      if (encoding.decode(author).trim() case final name when name.isNotEmpty)
        name,
  ];

  String get description {
    final value = exth.all(MobiExthType.description).firstOrNull;
    return value == null ? '' : encoding.decode(value);
  }

  int? get coverRecord {
    if (!hasImages) return null;
    final offset =
        exth.number(MobiExthType.cover) ?? exth.number(MobiExthType.thumbnail);
    return offset == null ? null : firstImageIndex + offset;
  }

  int imageRecord(int recordIndex) => firstImageIndex + recordIndex - 1;

  void ensureReadable() {
    if (encrypted) {
      throw const UnreadableMobiDocument(MobiProblem.protected);
    }
    if (isKf8) {
      throw const UnreadableMobiDocument(MobiProblem.unsupportedKf8);
    }
  }
}
