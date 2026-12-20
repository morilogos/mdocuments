import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/presentation/actions/continue_reading_tile_commands.dart';
import 'package:reader_documents/features/documents/presentation/actions/continue_reading_widget_commands.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/native_capabilities.dart';
import 'native_capability_illustration.dart';
import 'native_capability_texts.dart';

class NativeCapabilityCard extends StatelessWidget {
  const NativeCapabilityCard({
    required this.capability,
    required this.capabilities,
    super.key,
  });

  final NativeCapability capability;
  final NativeCapabilities capabilities;

  NativeCapabilityStatus get _status => capabilities.statusOf(capability);

  bool get _available => _status == NativeCapabilityStatus.available;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final action = _available ? _actionOf(context, l10n) : null;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NativeCapabilityIllustration(
            capability: capability,
            dimmed: !_available,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.sm,
                  children: [
                    Expanded(
                      child: AppText(
                        capability.title(l10n),
                        variant: AppTextVariant.item,
                      ),
                    ),
                    _RequirementBadge(
                      version: '${capability.minimum.label(l10n)}+',
                      available: _available,
                      availableLabel: l10n.nativeAvailable,
                    ),
                  ],
                ),
                Text(
                  capability.body(l10n),
                  style: AppTextStyles.caption.copyWith(color: palette.ink3),
                ),
                if (_note(l10n) case final note?)
                  Text(
                    note,
                    style: AppTextStyles.caption.copyWith(color: palette.ink),
                  ),
                if (action != null) ...[const AppGap.xs(), action],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _note(AppLocalizations l10n) => switch (_status) {
    NativeCapabilityStatus.available => _manualStep(l10n),
    NativeCapabilityStatus.needsNewerAndroid => l10n.nativeNeedsAndroid(
      capability.minimum.name,
    ),
    NativeCapabilityStatus.launcherUnsupported =>
      l10n.nativeLauncherUnsupported,
  };

  String? _manualStep(AppLocalizations l10n) {
    final shortcut = capability.shortcut;
    if (shortcut == null) return null;
    if (capabilities.statusOf(shortcut) == NativeCapabilityStatus.available) {
      return null;
    }
    return switch (capability) {
      NativeCapability.continueReadingTile =>
        l10n.continueReadingTileManualHint,
      NativeCapability.homeScreenWidget => l10n.continueReadingWidgetManualHint,
      _ => null,
    };
  }

  Widget? _actionOf(BuildContext context, AppLocalizations l10n) =>
      switch (capability) {
        NativeCapability.tileQuickAdd => _ActionButton(
          label: l10n.addContinueReadingTile,
          onPressed: () => ContinueReadingTileCommands.requestAdd(context),
        ),
        NativeCapability.widgetPin => _ActionButton(
          label: l10n.nativeWidgetPinAction,
          onPressed: () => ContinueReadingWidgetCommands.pin(context),
        ),
        _ => null,
      };
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => AppButton(
    onPressed: onPressed,
    size: AppButtonSize.sm,
    mainAxisSize: MainAxisSize.min,
    prefix: const Icon(AppIcons.plus),
    child: Text(label),
  );
}

class _RequirementBadge extends StatelessWidget {
  const _RequirementBadge({
    required this.version,
    required this.available,
    required this.availableLabel,
  });

  final String version;
  final bool available;
  final String availableLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: available ? '$version, $availableLabel' : version,
    excludeSemantics: true,
    child: AppBadge(
      variant: available ? AppBadgeVariant.secondary : AppBadgeVariant.outline,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(available ? AppIcons.check : AppIcons.lock),
          Text(version),
        ],
      ),
    ),
  );
}
