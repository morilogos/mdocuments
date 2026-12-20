import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/device/android_version.dart';
import 'package:reader_documents/core/device/device_providers.dart';
import 'package:reader_documents/features/documents/application/continue_reading_tile.dart';

enum NativeCapabilityGroup { quickAccess, files, system }

enum NativeCapability {
  continueReadingTile(AndroidVersion.nougat, NativeCapabilityGroup.quickAccess),
  tileQuickAdd(AndroidVersion.tiramisu, NativeCapabilityGroup.quickAccess),
  homeScreenWidget(AndroidVersion.nougat, NativeCapabilityGroup.quickAccess),
  widgetPin(
    AndroidVersion.oreo,
    NativeCapabilityGroup.quickAccess,
    needsLauncher: true,
  ),
  appShortcuts(AndroidVersion.nougatMr1, NativeCapabilityGroup.quickAccess),
  openWith(AndroidVersion.nougat, NativeCapabilityGroup.files),
  shareTarget(AndroidVersion.nougat, NativeCapabilityGroup.files),
  playUpdates(AndroidVersion.nougat, NativeCapabilityGroup.system);

  const NativeCapability(
    this.minimum,
    this.group, {
    this.needsLauncher = false,
  });

  final AndroidVersion minimum;
  final NativeCapabilityGroup group;
  final bool needsLauncher;

  NativeCapability? get shortcut => switch (this) {
    continueReadingTile => tileQuickAdd,
    homeScreenWidget => widgetPin,
    _ => null,
  };

  static Iterable<NativeCapability> of(NativeCapabilityGroup group) =>
      values.where((capability) => capability.group == group);
}

enum NativeCapabilityStatus {
  available,
  needsNewerAndroid,
  launcherUnsupported,
}

final class NativeCapabilities {
  const NativeCapabilities({required this.android, required this.launcherPins});

  static bool supported = Platform.isAndroid;

  final AndroidVersion android;
  final bool launcherPins;

  NativeCapabilityStatus statusOf(NativeCapability capability) {
    if (!android.supports(capability.minimum)) {
      return NativeCapabilityStatus.needsNewerAndroid;
    }
    if (capability.needsLauncher && !launcherPins) {
      return NativeCapabilityStatus.launcherUnsupported;
    }
    return NativeCapabilityStatus.available;
  }

  int get availableCount => NativeCapability.values
      .where(
        (capability) =>
            statusOf(capability) == NativeCapabilityStatus.available,
      )
      .length;
}

final launcherPinsWidgetsProvider = FutureProvider<bool>(
  (ref) => ContinueReadingTile.canPinWidget(),
);

final nativeCapabilitiesProvider = Provider<NativeCapabilities?>((ref) {
  if (!NativeCapabilities.supported) return null;
  final android = ref.watch(deviceProfileProvider).value?.android;
  if (android == null) return null;
  return NativeCapabilities(
    android: android,
    launcherPins: ref.watch(launcherPinsWidgetsProvider).value ?? false,
  );
});
