import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

abstract final class Fb2TextDecoder {
  static const _root = 'FictionBook';
  static const _notFictionBook = 'Not a FictionBook document';
  static const _noBookInArchive = 'No .fb2 entry in the archive';
  static const _zipMagic = [0x50, 0x4b, 0x03, 0x04];
  static const _headerBytes = 256;
  static final _encoding = RegExp(r'''encoding\s*=\s*["']([^"']+)["']''');

  static const _cp1251High = [
    0x0402,
    0x0403,
    0x201A,
    0x0453,
    0x201E,
    0x2026,
    0x2020,
    0x2021,
    0x20AC,
    0x2030,
    0x0409,
    0x2039,
    0x040A,
    0x040C,
    0x040B,
    0x040F,
    0x0452,
    0x2018,
    0x2019,
    0x201C,
    0x201D,
    0x2022,
    0x2013,
    0x2014,
    0xFFFD,
    0x2122,
    0x0459,
    0x203A,
    0x045A,
    0x045C,
    0x045B,
    0x045F,
    0x00A0,
    0x040E,
    0x045E,
    0x0408,
    0x00A4,
    0x0490,
    0x00A6,
    0x00A7,
    0x0401,
    0x00A9,
    0x0404,
    0x00AB,
    0x00AC,
    0x00AD,
    0x00AE,
    0x0407,
    0x00B0,
    0x00B1,
    0x0406,
    0x0456,
    0x0491,
    0x00B5,
    0x00B6,
    0x00B7,
    0x0451,
    0x2116,
    0x0454,
    0x00BB,
    0x0458,
    0x0405,
    0x0455,
    0x0457,
  ];

  static Uint8List xmlBytes(Uint8List bytes) =>
      _isZip(bytes) ? _unzip(bytes) : bytes;

  static String decode(Uint8List bytes) {
    final xml = xmlBytes(bytes);
    final header = latin1.decode(
      xml.sublist(0, xml.length < _headerBytes ? xml.length : _headerBytes),
    );
    final encoding = _encoding.firstMatch(header)?.group(1)?.toLowerCase();
    final text = switch (encoding) {
      'windows-1251' || 'cp1251' || 'cp-1251' => _decodeCp1251(xml),
      _ => const Utf8Decoder(allowMalformed: true).convert(xml),
    };
    if (!text.contains(_root)) throw const FormatException(_notFictionBook);
    return text.startsWith('\uFEFF') ? text.substring(1) : text;
  }

  static bool _isZip(Uint8List bytes) {
    if (bytes.length < _zipMagic.length) return false;
    for (final (index, byte) in _zipMagic.indexed) {
      if (bytes[index] != byte) return false;
    }
    return true;
  }

  static Uint8List _unzip(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    for (final file in archive.files) {
      if (file.isFile && file.name.toLowerCase().endsWith('.fb2')) {
        return file.content;
      }
    }
    throw const FormatException(_noBookInArchive);
  }

  static final _cp1251Table = Uint16List.fromList([
    for (var byte = 0; byte < 256; byte++)
      byte < 0x80
          ? byte
          : byte >= 0xC0
          ? 0x0410 + byte - 0xC0
          : _cp1251High[byte - 0x80],
  ]);

  static String _decodeCp1251(Uint8List bytes) {
    final units = Uint16List(bytes.length);
    for (var index = 0; index < bytes.length; index++) {
      units[index] = _cp1251Table[bytes[index]];
    }
    return String.fromCharCodes(units);
  }
}
