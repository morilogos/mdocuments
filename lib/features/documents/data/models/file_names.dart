import 'package:path/path.dart' as p;

abstract final class SafeFileName {
  static final _forbidden = RegExp(r'[\\/:*?"<>|\x00-\x1F]');
  static final _spaces = RegExp(r'\s+');
  static const _doubleExtensions = ['.fb2.zip'];

  static String clean(String text) =>
      text.replaceAll(_forbidden, ' ').replaceAll(_spaces, ' ').trim();

  static String extensionOf(String name) {
    final lower = name.toLowerCase();
    for (final extension in _doubleExtensions) {
      if (lower.endsWith(extension)) {
        return name.substring(name.length - extension.length);
      }
    }
    return p.extension(name);
  }

  static String baseOf(String name) =>
      name.substring(0, name.length - extensionOf(name).length);
}

class UniqueFileNames {
  final _taken = <String>{};

  String claim(String name) {
    final base = SafeFileName.baseOf(name);
    final extension = SafeFileName.extensionOf(name);
    var candidate = name;
    for (var n = 2; !_taken.add(candidate.toLowerCase()); n++) {
      candidate = '$base ($n)$extension';
    }
    return candidate;
  }
}
