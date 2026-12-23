import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/navigation/side_menu_quick_actions.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/library/application/library_downloads_notifier.dart';

import '../helpers/test_app.dart';

class _NoDownloads extends LibraryDownloadsNotifier {
  @override
  Map<String, LibraryDownload> build() => const {};
}

Future<void> _pumpMenu(
  WidgetTester tester, {
  required double width,
  required double textScale,
}) => pumpTestApp(
  tester,
  MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: Center(
      child: SizedBox(
        width: width,
        child: SideMenuQuickActions(
          onImport: () {},
          onFavorites: () {},
          onDownloads: () {},
        ),
      ),
    ),
  ),
  locale: const Locale('ru'),
  wrapApp: (app) => ProviderScope(
    overrides: [
      favoriteDocumentsProvider.overrideWithValue(const AsyncData([])),
      libraryDownloadsProvider.overrideWith(_NoDownloads.new),
    ],
    child: app,
  ),
);

double _top(WidgetTester tester, String label) =>
    tester.getTopLeft(find.text(label)).dy;

void main() {
  testWidgets('quick actions sit side by side when their words fit', (
    tester,
  ) async {
    await _pumpMenu(tester, width: 640, textScale: 1);

    expect(_top(tester, 'Избранное'), _top(tester, 'Импорт'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('quick actions stack under large text instead of truncating', (
    tester,
  ) async {
    await _pumpMenu(tester, width: 640, textScale: 1.6);

    expect(_top(tester, 'Избранное'), greaterThan(_top(tester, 'Импорт')));
    expect(_top(tester, 'Загрузки'), greaterThan(_top(tester, 'Избранное')));
    expect(tester.takeException(), isNull);
  });
}
