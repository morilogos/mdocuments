import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/native_capabilities.dart';
import 'native_capability_card.dart';
import 'native_capability_texts.dart';

class NativeCapabilitiesScreen extends ConsumerWidget {
  const NativeCapabilitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final capabilities = ref.watch(nativeCapabilitiesProvider);

    return AppScaffold(
      header: AppHeader(
        title: l10n.nativeFeaturesTitle,
        backLabel: l10n.goBack,
        onBackTap: () => Navigator.of(context).maybePop(),
      ),
      child: AppScrollArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppHeader.topInset(context) + AppSpacing.lg,
            AppSpacing.lg,
            MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
          ),
          child: capabilities == null
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xl,
                  children: [
                    _DeviceSummary(capabilities: capabilities),
                    for (final group in NativeCapabilityGroup.values)
                      _CapabilityGroup(
                        group: group,
                        capabilities: capabilities,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _DeviceSummary extends StatelessWidget {
  const _DeviceSummary({required this.capabilities});

  final NativeCapabilities capabilities;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final android = capabilities.android;

    return AppCard(
      child: Row(
        spacing: AppSpacing.lg,
        children: [
          AppBrandMark(size: 56, borderRadius: context.tokens.radii.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                AppText(android.label(l10n), variant: AppTextVariant.title),
                AppText(
                  l10n.androidApiLevel(android.sdk),
                  variant: AppTextVariant.meta,
                ),
                AppText(
                  l10n.nativeFeaturesSummary(
                    capabilities.availableCount,
                    NativeCapability.values.length,
                  ),
                  variant: AppTextVariant.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CapabilityGroup extends StatelessWidget {
  const _CapabilityGroup({required this.group, required this.capabilities});

  final NativeCapabilityGroup group;
  final NativeCapabilities capabilities;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: AppText(group.label(l10n), variant: AppTextVariant.overline),
        ),
        for (final capability in NativeCapability.of(group))
          NativeCapabilityCard(
            capability: capability,
            capabilities: capabilities,
          ),
      ],
    );
  }
}
