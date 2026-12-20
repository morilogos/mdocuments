import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/device/android_version.dart';
import 'package:reader_documents/features/settings/application/native_capabilities.dart';
import 'package:reader_documents/features/settings/presentation/native/native_capability_card.dart';

import '../helpers/test_app.dart';

void main() {
  const manualTile =
      'Open Quick Settings, tap Edit, then add the «Continue reading» tile';

  Future<void> pumpTileCard(WidgetTester tester, int sdk) => pumpTestApp(
    tester,
    SingleChildScrollView(
      child: NativeCapabilityCard(
        capability: NativeCapability.continueReadingTile,
        capabilities: NativeCapabilities(
          android: AndroidVersion(sdk),
          launcherPins: true,
        ),
      ),
    ),
  );

  testWidgets('the tile card explains manual setup without one-tap add', (
    tester,
  ) async {
    await pumpTileCard(tester, 30);
    expect(find.text(manualTile), findsOneWidget);
  });

  testWidgets('the tile card skips manual setup when one tap adds it', (
    tester,
  ) async {
    await pumpTileCard(tester, 34);
    expect(find.text(manualTile), findsNothing);
  });
}
