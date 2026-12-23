import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/settings/application/settings_providers.dart';
import 'package:reader_documents/features/settings/presentation/settings_screen.dart';

import '../helpers/test_app.dart';

const _share = MethodChannel('dev.fluttercommunity.plus/share');

class _Documents extends DocumentsNotifier {
  _Documents(this.files);

  final List<DocumentFile> files;

  @override
  Future<List<DocumentFile>> build() async => files;
}

DocumentFile _file(String name, int size) => DocumentFile(
  path: '/library/$name',
  name: name,
  type: DocumentType.pdf,
  sizeBytes: size,
  modifiedAt: DateTime(2026),
);

Future<List<Object?>> _pump(
  WidgetTester tester,
  List<DocumentFile> files,
) async {
  final shared = <Object?>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_share, (
    call,
  ) async {
    shared.add((call.arguments as Map)['paths']);
    return 'dev.fluttercommunity.plus/share/unavailable';
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _share,
      null,
    ),
  );
  await pumpTestApp(
    tester,
    ProviderScope(
      overrides: [
        settingsProvider.overrideWith(TestSettingsNotifier.new),
        documentsProvider.overrideWith(() => _Documents(files)),
      ],
      child: const SettingsScreen(),
    ),
  );
  await tester.pumpAndSettle();
  return shared;
}

void main() {
  testWidgets('warns the library lives in the app and exports all of it', (
    tester,
  ) async {
    final shared = await _pump(tester, [
      _file('a.pdf', 1024),
      _file('b.pdf', 1024),
    ]);

    expect(find.text('Export all documents'), findsOneWidget);
    expect(find.text('A copy in case the app is removed'), findsOneWidget);

    await tester.ensureVisible(find.text('Export all documents'));
    await tester.tap(find.text('Export all documents'));
    await tester.pumpAndSettle();

    expect(find.text('As one ZIP archive'), findsOneWidget);
    await tester.tap(find.text('As separate files'));
    await tester.pumpAndSettle();

    expect(shared, [
      ['/library/a.pdf', '/library/b.pdf'],
    ]);
  });

  testWidgets('says so when there is nothing to export', (tester) async {
    final shared = await _pump(tester, const []);

    await tester.ensureVisible(find.text('Export all documents'));
    await tester.tap(find.text('Export all documents'));
    await tester.pumpAndSettle();

    expect(shared, isEmpty);
    expect(find.text('No documents to export'), findsOneWidget);
  });
}
