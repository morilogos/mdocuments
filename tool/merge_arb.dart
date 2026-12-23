import 'dart:convert';
import 'dart:io';

// Uses only dart: libraries so CI can run it before `flutter pub get`, which
// needs the merged ARB files it writes.
String _join(String a, String b, [String? c]) =>
    [a, b, ?c].join(Platform.pathSeparator);

String _basename(String path) => path.split(RegExp(r'[/\\]')).last;

class ArbMerger {
  const ArbMerger({
    required this.sections,
    required this.sourceDir,
    required this.outputDir,
  });

  final List<String> sections;
  final String sourceDir;
  final String outputDir;

  void run() {
    final locales = _findLocales();
    final messageKeysByLocale = <String, Set<String>>{};

    for (final locale in locales) {
      final merged = _mergeLocale(locale);
      messageKeysByLocale[locale] = merged.keys
          .where((key) => !key.startsWith('@'))
          .toSet();
      _writeMerged(locale, merged);
    }

    _reportDrift(messageKeysByLocale);
  }

  List<String> _findLocales() {
    final root = Directory(sourceDir);
    if (!root.existsSync()) {
      stderr.writeln('No $sourceDir directory found.');
      exit(1);
    }

    final locales =
        root
            .listSync()
            .whereType<Directory>()
            .map((dir) => _basename(dir.path))
            .toList()
          ..sort();

    if (locales.isEmpty) {
      stderr.writeln('No locale directories found under $sourceDir.');
      exit(1);
    }
    return locales;
  }

  Map<String, dynamic> _mergeLocale(String locale) {
    final merged = <String, dynamic>{'@@locale': locale};

    for (final section in sections) {
      final file = File(_join(sourceDir, locale, '$section.arb'));
      if (!file.existsSync()) continue;
      final entries =
          jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      merged.addAll(entries);
    }

    return merged;
  }

  void _writeMerged(String locale, Map<String, dynamic> merged) {
    final encoded = const JsonEncoder.withIndent('  ').convert(merged);
    final outFile = File(_join(outputDir, 'app_$locale.arb'));
    outFile.writeAsStringSync('$encoded\n');
    stdout.writeln('Wrote ${outFile.path} (${merged.length} entries)');
  }

  void _reportDrift(Map<String, Set<String>> messageKeysByLocale) {
    final allKeys = messageKeysByLocale.values.expand((keys) => keys).toSet();
    var hasDrift = false;

    for (final entry in messageKeysByLocale.entries) {
      final missing = allKeys.difference(entry.value);
      if (missing.isEmpty) continue;
      hasDrift = true;
      stderr.writeln('${entry.key} is missing: ${missing.join(', ')}');
    }

    if (hasDrift) exit(1);
  }
}

void main() {
  const ArbMerger(
    sections: [
      'common',
      'navigation',
      'home',
      'documents',
      'tags',
      'pdfview',
      'library',
      'settings',
      'notifications',
      'achievements',
      'release_notes',
      'video',
      'audio',
      'archive',
    ],
    sourceDir: 'lib/l10n/src',
    outputDir: 'lib/l10n',
  ).run();
}
