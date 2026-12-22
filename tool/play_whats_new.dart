import 'dart:convert';
import 'dart:io';

import 'package:reader_documents/features/release_notes/data/play_release_notes.dart';
import 'package:reader_documents/features/release_notes/data/release_notes.dart';

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('Usage: dart tool/play_whats_new.dart <version> <out-dir>');
    exit(64);
  }
  final [version, outDir] = args;
  final source = File('assets/release_notes/$version.json');
  if (!source.existsSync()) {
    stdout.writeln('No release notes for $version');
    return;
  }
  final release = ReleaseNotes.fromJson(
    jsonDecode(source.readAsStringSync()) as Map<String, Object?>,
  );
  final out = Directory(outDir)..createSync(recursive: true);
  for (final MapEntry(key: locale, value: text) in PlayReleaseNotes(
    release,
  ).texts.entries) {
    File('${out.path}/whatsnew-$locale').writeAsStringSync(text);
    stdout.writeln('whatsnew-$locale: ${text.length} characters');
  }
}
