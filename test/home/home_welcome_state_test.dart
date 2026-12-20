import 'package:flutter/widgets.dart' show Navigator, Size, ValueKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/navigation/app_nav_tab.dart';
import 'package:reader_documents/core/navigation/navigation_providers.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/device/device_documents.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/home/presentation/home_link_cards.dart';
import 'package:reader_documents/features/home/presentation/home_screen.dart';
import 'package:reader_documents/features/home/presentation/home_welcome_state.dart';
import 'package:reader_documents/features/home/presentation/recent/home_recent_section.dart';
import 'package:reader_documents/features/home/presentation/stats/home_stats_section.dart';
import 'package:reader_documents/features/settings/presentation/about_screen.dart';
import 'package:reader_documents/features/settings/presentation/appearance_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

class _Documents extends DocumentsNotifier {
  static final first = DocumentFile(
    path: '/documents/first.pdf',
    name: 'first.pdf',
    type: DocumentType.pdf,
    sizeBytes: 1,
    modifiedAt: DateTime(2026),
  );
  static final second = DocumentFile(
    path: '/documents/second.pdf',
    name: 'second.pdf',
    type: DocumentType.pdf,
    sizeBytes: 1,
    modifiedAt: DateTime(2026),
  );

  @override
  Future<List<DocumentFile>> build() async => const [];

  void addDocument() => state = AsyncData([first]);

  void addSecondDocument() => state = AsyncData([first, second]);
}

class _Picker implements DeviceDocuments {
  int calls = 0;

  @override
  Future<PickedDocument?> pick({bool showAllFiles = false}) async {
    calls++;
    return null;
  }

  @override
  Future<bool> deleteOriginal(String uri) async => false;

  @override
  Future<void> forgetOriginal(String uri) async {}
}

class _History extends RecentlyOpenedNotifier {
  @override
  Future<Map<String, DateTime>> build() async => const {};

  void open(String path) => state = AsyncData({path: DateTime(2026)});

  void openBoth() => state = AsyncData({
    _Documents.first.path: DateTime(2026, 1, 2),
    _Documents.second.path: DateTime(2026, 1, 1),
  });
}

void main() {
  testWidgets('welcome artwork respects graphics mode', (tester) async {
    for (final graphics in GraphicsMode.values) {
      await pumpTestApp(
        tester,
        const HomeWelcomeState(),
        graphics: graphics,
        wrapApp: (app) => ProviderScope(child: app),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('welcome-glow')),
        graphics == GraphicsMode.quality ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('home guides a new reader and returns to regular sections', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view
      ..physicalSize = const Size(360, 720)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final picker = _Picker();
    await pumpTestApp(
      tester,
      const HomeScreen(),
      wrapApp: (app) => ProviderScope(
        overrides: [
          documentsProvider.overrideWith(_Documents.new),
          recentlyOpenedProvider.overrideWith(_History.new),
          deviceDocumentsProvider.overrideWithValue(picker),
        ],
        child: app,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeWelcomeState), findsOneWidget);
    expect(find.byType(HomeAboutCard), findsOneWidget);
    expect(find.text('Start reading'), findsOneWidget);
    expect(find.byType(HomeRecentSection), findsNothing);
    expect(
      tester.getRect(find.byType(HomeAboutCard)).bottom,
      lessThan(720 - 64),
    );

    await tester.ensureVisible(find.byType(HomeAboutCard));
    await tester.tap(find.byType(HomeAboutCard));
    await tester.pumpAndSettle();
    expect(find.byType(AboutScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(AboutScreen))).pop();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(HomeAppearanceCard));
    await tester.tap(find.byType(HomeAppearanceCard));
    await tester.pumpAndSettle();
    expect(find.byType(AppearanceScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(AppearanceScreen))).pop();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Choose a document'));
    await tester.tap(find.text('Choose a document'));
    await tester.pump();
    expect(picker.calls, 1);

    await tester.tap(find.text('Open library'));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeWelcomeState)),
    );
    expect(
      container.read(currentNavDestinationProvider),
      AppNavDestination.library,
    );

    (container.read(documentsProvider.notifier) as _Documents).addDocument();
    await tester.pump();
    expect(find.text('Open your first document'), findsOneWidget);
    expect(find.byType(HomeAboutCard), findsOneWidget);
    await tester.tap(find.text('Open documents'));
    expect(
      container.read(currentNavDestinationProvider),
      AppNavDestination.documents,
    );

    (container.read(recentlyOpenedProvider.notifier) as _History).open(
      '/documents/first.pdf',
    );
    await tester.pump();
    expect(find.byType(HomeWelcomeState), findsNothing);
    expect(find.byType(HomeAboutCard), findsNothing);
    expect(find.byType(HomeRecentSection), findsOneWidget);
    expect(find.text('Recently opened'), findsNothing);
    expect(find.byType(HomeStatsSection), findsNothing);

    (container.read(documentsProvider.notifier) as _Documents)
        .addSecondDocument();
    (container.read(recentlyOpenedProvider.notifier) as _History).openBoth();
    await tester.pump();
    expect(find.text('Recently opened'), findsOneWidget);
  });
}
