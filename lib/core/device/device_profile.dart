import 'package:flutter/services.dart';

import 'android_version.dart';
import 'vulkan_version.dart';

final class DeviceProfile {
  const DeviceProfile({
    required this.totalMemoryBytes,
    required this.lowRamDevice,
    required this.powerSaveMode,
    this.android,
    this.vulkan,
  });

  static const unknown = DeviceProfile(
    totalMemoryBytes: null,
    lowRamDevice: false,
    powerSaveMode: false,
  );

  factory DeviceProfile.fromMap(Map<Object?, Object?> map) => DeviceProfile(
    totalMemoryBytes: (map['totalMemoryBytes'] as num?)?.toInt(),
    lowRamDevice: map['lowRamDevice'] == true,
    powerSaveMode: map['powerSaveMode'] == true,
    android: switch (map['androidSdk']) {
      final num sdk => AndroidVersion(
        sdk.toInt(),
        release: map['androidRelease'] as String?,
      ),
      _ => null,
    },
    vulkan: switch (map['vulkanVersion']) {
      final num encoded => VulkanVersion.decode(encoded.toInt()),
      _ => null,
    },
  );

  final int? totalMemoryBytes;
  final bool lowRamDevice;
  final bool powerSaveMode;
  final AndroidVersion? android;
  final VulkanVersion? vulkan;

  bool get lacksFastGpuBackend {
    final version = vulkan;
    return version != null && version < VulkanVersion.impellerMinimum;
  }
}

final class DeviceProfileSource {
  const DeviceProfileSource();

  static const _channel = MethodChannel(
    'uz.freyzan.mdocumentsmanager/device_profile',
  );

  Future<DeviceProfile> read() async {
    try {
      final map = await _channel.invokeMapMethod<Object?, Object?>('read');
      return map == null ? DeviceProfile.unknown : DeviceProfile.fromMap(map);
    } on PlatformException {
      return DeviceProfile.unknown;
    } on MissingPluginException {
      return DeviceProfile.unknown;
    }
  }
}
