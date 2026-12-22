import 'release_notes.dart';

final class PlayReleaseNotes {
  const PlayReleaseNotes(this.release);

  static const maxLength = 500;
  static const locales = {'en': 'en-US', 'ru': 'ru-RU'};

  final ReleaseNotes release;

  Map<String, String> get texts => {
    for (final MapEntry(key: language, value: locale) in locales.entries)
      locale: textFor(language),
  };

  String textFor(String language) {
    final lines = [
      for (final change in release.changes) '• ${change.title.of(language)}',
    ];
    for (final (index, change) in release.changes.indexed) {
      final detailed = '${lines[index]}: ${change.body.of(language)}';
      final grown = _length(lines) - lines[index].length + detailed.length;
      if (grown <= maxLength) lines[index] = detailed;
    }
    return lines.join('\n');
  }

  static int _length(List<String> lines) =>
      lines.fold(lines.length - 1, (sum, line) => sum + line.length);
}
