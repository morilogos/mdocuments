import 'dart:convert';

final class MobiEncoding {
  const MobiEncoding._(this._utf8);

  factory MobiEncoding.of(int code) =>
      code == _utf8Code ? MobiEncoding.utf8 : MobiEncoding.cp1252;

  static const utf8 = MobiEncoding._(true);
  static const cp1252 = MobiEncoding._(false);

  static const _utf8Code = 65001;
  static const _high = 0x80;
  static const _highEnd = 0xA0;
  static const _cp1252High = [
    0x20AC,
    0xFFFD,
    0x201A,
    0x0192,
    0x201E,
    0x2026,
    0x2020,
    0x2021,
    0x02C6,
    0x2030,
    0x0160,
    0x2039,
    0x0152,
    0xFFFD,
    0x017D,
    0xFFFD,
    0xFFFD,
    0x2018,
    0x2019,
    0x201C,
    0x201D,
    0x2022,
    0x2013,
    0x2014,
    0x02DC,
    0x2122,
    0x0161,
    0x203A,
    0x0153,
    0xFFFD,
    0x017E,
    0x0178,
  ];

  final bool _utf8;

  String decode(List<int> bytes) {
    if (_utf8) return const Utf8Decoder(allowMalformed: true).convert(bytes);
    return String.fromCharCodes([
      for (final byte in bytes)
        byte >= _high && byte < _highEnd ? _cp1252High[byte - _high] : byte,
    ]);
  }
}
