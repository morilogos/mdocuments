import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/archive/zip_archive_format.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:xml/xml.dart';

const _androidNamespace = 'http://schemas.android.com/apk/res/android';

void main() {
  test('supported formats provide MIME types for the Android picker', () {
    for (final type in DocumentType.supported) {
      expect(
        type.mimeTypes,
        isNotEmpty,
        reason: '${type.name} has no MIME type',
      );
      for (final mime in type.mimeTypeByExtension.values) {
        expect(mime, isIn(type.mimeTypes));
      }
      for (final extension in type.mimeTypeByExtension.keys) {
        expect(extension, isIn(type.extensions));
      }
      if (type.preferredMimeType case final mime?) {
        expect(mime, isIn(type.mimeTypes));
      }
    }
  });

  test('preferred MIME follows the file extension when formats differ', () {
    expect(
      DocumentType.powerpoint.mimeTypeForPath('slides.ppt'),
      'application/vnd.ms-powerpoint',
    );
    expect(
      DocumentType.powerpoint.mimeTypeForPath('slides.pptx'),
      'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    );
    expect(
      DocumentType.fb2.mimeTypeForPath('book.fb2.zip'),
      'application/x-zip-compressed-fb2',
    );
  });

  test('Android open and share filters match format metadata', () {
    final manifest = XmlDocument.parse(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
    );
    final expectedByAction = {
      'android.intent.action.VIEW': ImportableFormats.mimeTypes,
      'android.intent.action.SEND': ImportableFormats.sharedMimeTypes,
    };
    for (final action in expectedByAction.entries) {
      final filter = manifest
          .findAllElements('intent-filter')
          .singleWhere(
            (element) => element
                .findElements('action')
                .any(
                  (entry) =>
                      entry.getAttribute(
                        'name',
                        namespaceUri: _androidNamespace,
                      ) ==
                      action.key,
                ),
          );
      final mimeTypes = [
        for (final data in filter.findElements('data'))
          data.getAttribute('mimeType', namespaceUri: _androidNamespace),
      ];
      expect(mimeTypes, hasLength(mimeTypes.toSet().length));
      expect(mimeTypes, unorderedEquals(action.value));
    }
  });
}
