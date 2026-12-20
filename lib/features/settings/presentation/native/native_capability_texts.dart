import 'package:reader_documents/core/device/android_version.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/native_capabilities.dart';

extension NativeCapabilityTexts on NativeCapability {
  String title(AppLocalizations l10n) => switch (this) {
    NativeCapability.continueReadingTile => l10n.nativeTileTitle,
    NativeCapability.tileQuickAdd => l10n.nativeTileQuickAddTitle,
    NativeCapability.homeScreenWidget => l10n.nativeWidgetTitle,
    NativeCapability.widgetPin => l10n.nativeWidgetPinTitle,
    NativeCapability.appShortcuts => l10n.nativeShortcutsTitle,
    NativeCapability.openWith => l10n.nativeOpenWithTitle,
    NativeCapability.shareTarget => l10n.nativeShareTitle,
    NativeCapability.playUpdates => l10n.nativeUpdatesTitle,
  };

  String body(AppLocalizations l10n) => switch (this) {
    NativeCapability.continueReadingTile => l10n.nativeTileBody,
    NativeCapability.tileQuickAdd => l10n.nativeTileQuickAddBody,
    NativeCapability.homeScreenWidget => l10n.nativeWidgetBody,
    NativeCapability.widgetPin => l10n.nativeWidgetPinBody,
    NativeCapability.appShortcuts => l10n.nativeShortcutsBody,
    NativeCapability.openWith => l10n.nativeOpenWithBody,
    NativeCapability.shareTarget => l10n.nativeShareBody,
    NativeCapability.playUpdates => l10n.nativeUpdatesBody,
  };
}

extension NativeCapabilityGroupTexts on NativeCapabilityGroup {
  String label(AppLocalizations l10n) => switch (this) {
    NativeCapabilityGroup.quickAccess => l10n.nativeGroupQuickAccess,
    NativeCapabilityGroup.files => l10n.nativeGroupFiles,
    NativeCapabilityGroup.system => l10n.nativeGroupSystem,
  };
}

extension AndroidVersionLabel on AndroidVersion {
  String label(AppLocalizations l10n) => l10n.androidVersionName(name);
}
