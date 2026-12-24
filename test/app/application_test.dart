import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/app/app_bootstrap.dart';
import 'package:reader_documents/features/documents/application/continue_reading_tile.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/repositories/reading_offset_repository.dart';
import 'package:reader_documents/features/documents/presentation/viewer/document_viewer_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

const splashDuration = Duration(milliseconds: 600);

void main() {
  testWidgets('renders the home tab with its own title', (tester) async {
    await pumpApplication(tester);
    await tester.pump();
    await tester.pump();
    await tester.pump(splashDuration);
    await tester.pump();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Home'), findsWidgets);
  });

  testWidgets('launch screen covers the ready app and then fades away', (
    tester,
  ) async {
    await pumpApplication(tester);
    await tester.pump();

    expect(find.byType(AppSplash), findsOneWidget);
    expect(find.text('Home'), findsWidgets);

    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.byType(AppSplash), findsNothing);
  });

  testWidgets('a failing storage keeps the splash with a retry that recovers', (
    tester,
  ) async {
    var attempts = 0;
    await pumpApplication(
      tester,
      documents: () => _FlakyDocumentsNotifier(() => attempts++),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(AppSplash), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(attempts, 2);
    expect(find.byType(AppSplash), findsNothing);
  });

  testWidgets('cold tile or widget launch opens the document after startup', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final directory = Directory.systemTemp.createTempSync('cold-open-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final document = File('${directory.path}/report.txt')
      ..writeAsStringSync('Cold launch document content');
    final file = DocumentFile(
      path: document.path,
      name: 'report.txt',
      type: DocumentType.plainText,
      sizeBytes: document.lengthSync(),
      modifiedAt: document.lastModifiedSync(),
    );
    final savedPosition = Completer<double?>();
    final wasSupported = ContinueReadingTile.supported;
    ContinueReadingTile.supported = true;
    addTearDown(() => ContinueReadingTile.supported = wasSupported);
    var pendingPath = file.path;
    const channel = MethodChannel(
      'uz.freyzan.mdocumentsmanager/continue_reading_tile',
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method != 'takeOpen') return null;
      final path = pendingPath;
      pendingPath = '';
      return path;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    const sharedEvents = MethodChannel('receive_sharing_intent/events-media');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      sharedEvents,
      (call) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        sharedEvents,
        null,
      ),
    );

    await tester.runAsync(() async {
      await pumpApplication(
        tester,
        documents: () => _LoadedDocuments(file),
        overrides: [
          readingOffsetRepositoryProvider.overrideWithValue(
            _DelayedReadingOffset(savedPosition.future),
          ),
        ],
      );
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(DocumentViewerScreen), findsOneWidget);
      expect(find.byType(AppSplash), findsOneWidget);
      savedPosition.complete(null);
      await tester.pump();
      await tester
          .widget<FutureBuilder<String>>(
            find.descendant(
              of: find.byType(DocumentViewerScreen),
              matching: find.byType(FutureBuilder<String>),
            ),
          )
          .future;
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    });
    expect(find.text('Cold launch document content'), findsOneWidget);
    expect(find.byType(AppSplash), findsNothing);
    expect(pendingPath, isEmpty);
  });
  testWidgets(
    'a widget launch during the splash fade still opens the document',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final directory = Directory.systemTemp.createTempSync('late-open-');
      addTearDown(() => directory.deleteSync(recursive: true));
      final document = File('${directory.path}/notes.txt')
        ..writeAsStringSync('Opened from the widget');
      final file = DocumentFile(
        path: document.path,
        name: 'notes.txt',
        type: DocumentType.plainText,
        sizeBytes: document.lengthSync(),
        modifiedAt: document.lastModifiedSync(),
      );
      const sharedEvents = MethodChannel('receive_sharing_intent/events-media');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        sharedEvents,
        (call) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          sharedEvents,
          null,
        ),
      );

      await tester.runAsync(() async {
        await pumpApplication(tester, documents: () => _LoadedDocuments(file));
        await tester.pump();
        await tester.pump();
        expect(find.byType(AppSplash), findsOneWidget);
        ContinueReadingTile.handleOpen(file.path);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
      });
      expect(find.byType(DocumentViewerScreen), findsOneWidget);
    },
  );
}

class _LoadedDocuments extends TestDocumentsNotifier {
  _LoadedDocuments(this.file);

  final DocumentFile file;

  @override
  Future<List<DocumentFile>> build() async => [file];
}

class _DelayedReadingOffset extends ReadingOffsetRepository {
  _DelayedReadingOffset(this.result);

  final Future<double?> result;

  @override
  Future<double?> load(String documentPath) => result;
}

class _FlakyDocumentsNotifier extends TestDocumentsNotifier {
  _FlakyDocumentsNotifier(this._attempt);

  final int Function() _attempt;

  @override
  Future<List<DocumentFile>> build() async {
    if (_attempt() == 0) throw const FileSystemException('locked');
    return const [];
  }
}
