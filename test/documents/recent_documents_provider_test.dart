import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

final _book = DocumentFile(
  path: '/documents/book.pdf',
  name: 'book.pdf',
  type: DocumentType.pdf,
  sizeBytes: 1,
  modifiedAt: DateTime(2026),
);

class _Documents extends DocumentsNotifier {
  @override
  Future<List<DocumentFile>> build() async => [_book];
}

class _History extends RecentlyOpenedNotifier {
  _History(this._loaded);

  final Completer<Map<String, DateTime>> _loaded;

  @override
  Future<Map<String, DateTime>> build() => _loaded.future;
}

void main() {
  test('recent documents stay loading until the history loads', () async {
    final history = Completer<Map<String, DateTime>>();
    final container = ProviderContainer(
      overrides: [
        documentsProvider.overrideWith(_Documents.new),
        recentlyOpenedProvider.overrideWith(() => _History(history)),
      ],
    );
    addTearDown(container.dispose);
    container.listen(recentDocumentsProvider, (_, _) {});

    await container.read(documentsProvider.future);
    expect(container.read(recentDocumentsProvider).isLoading, isTrue);

    history.complete({_book.path: DateTime(2026)});
    await container.read(recentlyOpenedProvider.future);
    expect(container.read(recentDocumentsProvider).value, [_book]);
  });
}
