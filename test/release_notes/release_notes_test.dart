import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/release_notes/application/whats_new.dart';
import 'package:reader_documents/features/release_notes/data/app_version.dart';
import 'package:reader_documents/features/release_notes/data/pending_release_notes_store.dart';
import 'package:reader_documents/features/release_notes/data/play_release_notes.dart';
import 'package:reader_documents/features/release_notes/data/release_notes.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _languages = ['en', 'ru', 'uz'];

ReleaseNotes _release(String version) => ReleaseNotes(
  version: AppVersion.parse(version),
  date: DateTime(2026, 12, 20),
  changes: const [],
);

void main() {
  group('release notes files', () {
    final files = Directory('assets/release_notes')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.json'))
        .toList();

    test('exist', () => expect(files, isNotEmpty));

    for (final file in files) {
      final name = file.uri.pathSegments.last;

      test('$name is complete in every language and fits Google Play', () {
        final release = ReleaseNotes.fromJson(
          jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
        );

        expect('${release.version}.json', name);
        expect(release.changes, isNotEmpty);
        for (final change in release.changes) {
          for (final text in [change.title, change.body]) {
            expect(text.languages, unorderedEquals(_languages));
            for (final language in _languages) {
              expect(text.of(language).trim(), isNotEmpty);
            }
          }
        }
        for (final text in PlayReleaseNotes(release).texts.values) {
          expect(text.length, lessThanOrEqualTo(PlayReleaseNotes.maxLength));
        }
      });
    }
  });

  group('WhatsNew', () {
    late WhatsNew whatsNew;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      final history = ReleaseHistory([
        _release('1.1.0'),
        _release('1.3.0'),
        _release('1.2.0'),
        _release('1.4.0'),
      ]);
      whatsNew = WhatsNew(
        store: const PendingReleaseNotesStore(),
        history: () async => history,
      );
    });

    test('shows nothing without an update', () async {
      expect(await whatsNew.takePending('1.3.0'), isEmpty);
    });

    test('shows every skipped release once, newest first', () async {
      await whatsNew.noticeUpdate('1.1.0');

      final shown = await whatsNew.takePending('1.3.0');

      expect(shown.map((release) => '${release.version}'), ['1.3.0', '1.2.0']);
      expect(await whatsNew.takePending('1.3.0'), isEmpty);
    });

    test('keeps the oldest version until the notes are shown', () async {
      await whatsNew.noticeUpdate('1.1.0');
      await whatsNew.noticeUpdate('1.2.0');

      final shown = await whatsNew.takePending('1.3.0');

      expect(shown, hasLength(2));
    });
  });
}
