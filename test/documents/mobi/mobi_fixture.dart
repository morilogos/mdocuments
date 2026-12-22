import 'dart:convert';
import 'dart:typed_data';

final class MobiFixture {
  const MobiFixture({
    required this.markup,
    this.title = 'Test Book',
    this.author = 'Test Author',
    this.images = const [],
    this.coverImage,
    this.version = 6,
    this.encryption = 0,
  });

  static final pixel = base64.decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );

  static const _recordSize = 4096;
  static const _mobiHeaderLength = 0xE8;
  static final _marker = RegExp(r'<<(\w+)>>');
  static final _placeholder = RegExp(r'filepos=\[(\w+)\s*\]');

  final String markup;
  final String title;
  final String author;
  final List<Uint8List> images;
  final int? coverImage;
  final int version;
  final int encryption;

  static String link(String name) => 'filepos=[${name.padRight(8)}]';

  Uint8List build() {
    final text = _text();
    final textRecords = [
      for (var start = 0; start < text.length; start += _recordSize)
        Uint8List.fromList([
          ...text.sublist(
            start,
            start + _recordSize > text.length
                ? text.length
                : start + _recordSize,
          ),
          0x00,
        ]),
    ];
    final firstImage = 1 + textRecords.length;
    return _palmDb([
      _header(text.length, textRecords.length, firstImage),
      ...textRecords,
      ...images,
    ]);
  }

  Uint8List _text() {
    final positions = <String, int>{};
    final buffer = BytesBuilder();
    var last = 0;
    for (final match in _marker.allMatches(markup)) {
      buffer.add(utf8.encode(markup.substring(last, match.start)));
      positions[match.group(1)!] = buffer.length;
      last = match.end;
    }
    buffer.add(utf8.encode(markup.substring(last)));
    final resolved = latin1
        .decode(buffer.takeBytes())
        .replaceAllMapped(
          _placeholder,
          (match) =>
              'filepos=${positions[match.group(1)]!.toString().padLeft(10, '0')}',
        );
    return latin1.encode(resolved);
  }

  Uint8List _header(int textLength, int textRecords, int firstImage) {
    final exth = _exth();
    final name = utf8.encode(title);
    final nameOffset = 16 + _mobiHeaderLength + exth.length;
    final record = ByteData(nameOffset + name.length + 4);
    record
      ..setUint16(0, 1)
      ..setUint32(4, textLength)
      ..setUint16(8, textRecords)
      ..setUint16(10, _recordSize)
      ..setUint16(12, encryption);
    final bytes = record.buffer.asUint8List()..setAll(16, ascii.encode('MOBI'));
    record
      ..setUint32(20, _mobiHeaderLength)
      ..setUint32(24, 2)
      ..setUint32(28, 65001)
      ..setUint32(36, version)
      ..setUint32(84, nameOffset)
      ..setUint32(88, name.length)
      ..setUint32(108, images.isEmpty ? 0xFFFFFFFF : firstImage)
      ..setUint32(128, 0x40)
      ..setUint16(0xF2, 1);
    bytes
      ..setAll(16 + _mobiHeaderLength, exth)
      ..setAll(nameOffset, name);
    return bytes;
  }

  Uint8List _exth() {
    final entries = <(int, List<int>)>[
      (100, utf8.encode(author)),
      (503, utf8.encode(title)),
      if (coverImage case final cover?)
        (201, (ByteData(4)..setUint32(0, cover)).buffer.asUint8List()),
    ];
    final body = BytesBuilder();
    for (final (type, value) in entries) {
      body.add(
        (ByteData(8)
              ..setUint32(0, type)
              ..setUint32(4, value.length + 8))
            .buffer
            .asUint8List(),
      );
      body.add(value);
    }
    final content = body.takeBytes();
    final header = ByteData(12)
      ..setUint32(4, content.length + 12)
      ..setUint32(8, entries.length);
    final bytes = header.buffer.asUint8List()..setAll(0, ascii.encode('EXTH'));
    return Uint8List.fromList([...bytes, ...content]);
  }

  static Uint8List _palmDb(List<Uint8List> records) {
    const headerSize = 78;
    final start = headerSize + records.length * 8 + 2;
    final header = ByteData(start);
    final bytes = header.buffer.asUint8List()
      ..setAll(0, ascii.encode('test-book'))
      ..setAll(60, ascii.encode('BOOKMOBI'));
    header.setUint16(76, records.length);
    var offset = start;
    for (final (index, record) in records.indexed) {
      header
        ..setUint32(headerSize + index * 8, offset)
        ..setUint32(headerSize + index * 8 + 4, index * 2);
      offset += record.length;
    }
    return Uint8List.fromList([
      ...bytes,
      for (final record in records) ...record,
    ]);
  }
}
