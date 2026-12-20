import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/device/android_version.dart';
import 'package:reader_documents/core/device/device_profile.dart';
import 'package:reader_documents/features/settings/application/native_capabilities.dart';

void main() {
  test('older Android lacks the one-tap tile and widget pinning', () {
    const capabilities = NativeCapabilities(
      android: AndroidVersion(25),
      launcherPins: true,
    );

    expect(
      capabilities.statusOf(NativeCapability.appShortcuts),
      NativeCapabilityStatus.available,
    );
    expect(
      capabilities.statusOf(NativeCapability.widgetPin),
      NativeCapabilityStatus.needsNewerAndroid,
    );
    expect(
      capabilities.statusOf(NativeCapability.tileQuickAdd),
      NativeCapabilityStatus.needsNewerAndroid,
    );
    expect(capabilities.availableCount, NativeCapability.values.length - 2);
  });

  test('widget pinning also depends on the launcher', () {
    const capabilities = NativeCapabilities(
      android: AndroidVersion(34),
      launcherPins: false,
    );

    expect(
      capabilities.statusOf(NativeCapability.widgetPin),
      NativeCapabilityStatus.launcherUnsupported,
    );
    expect(
      capabilities.statusOf(NativeCapability.tileQuickAdd),
      NativeCapabilityStatus.available,
    );
  });

  test('device profile reads the Android version', () {
    final profile = DeviceProfile.fromMap({
      'androidSdk': 34,
      'androidRelease': '14',
    });

    expect(profile.android, const AndroidVersion(34, release: '14'));
    expect(DeviceProfile.fromMap({}).android, isNull);
  });
}
