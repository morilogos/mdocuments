import 'dart:typed_data';

final class MobiSignature {
  const MobiSignature(this._bytes);

  MobiSignature.ascii(String text) : _bytes = text.codeUnits;

  static final palmDb = MobiSignature.ascii('BOOKMOBI');
  static final mobi = MobiSignature.ascii('MOBI');
  static final exth = MobiSignature.ascii('EXTH');
  static final huff = MobiSignature([...'HUFF'.codeUnits, 0, 0, 0, 0x18]);
  static final cdic = MobiSignature([...'CDIC'.codeUnits, 0, 0, 0, 0x10]);
  static const _images = [
    MobiSignature([0xFF, 0xD8, 0xFF]),
    MobiSignature([0x89, 0x50, 0x4E, 0x47]),
    MobiSignature([0x47, 0x49, 0x46, 0x38]),
    MobiSignature([0x42, 0x4D]),
  ];

  final List<int> _bytes;

  int get length => _bytes.length;

  static bool isImage(Uint8List bytes) =>
      _images.any((signature) => signature.matches(bytes));

  bool matches(Uint8List bytes, [int offset = 0]) {
    if (offset < 0 || offset + _bytes.length > bytes.length) return false;
    for (final (index, byte) in _bytes.indexed) {
      if (bytes[offset + index] != byte) return false;
    }
    return true;
  }
}
