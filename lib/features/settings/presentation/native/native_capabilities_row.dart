import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/native_capabilities.dart';
import 'native_capabilities_screen.dart';
import 'native_capability_texts.dart';

class NativeCapabilitiesRow extends ConsumerWidget {
  const NativeCapabilitiesRow({super.key});

  static bool visible(WidgetRef ref) =>
      ref.watch(nativeCapabilitiesProvider) != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final android = ref.watch(nativeCapabilitiesProvider)?.android;

    return AppListRow(
      title: l10n.nativeFeaturesRowTitle,
      subtitle: l10n.nativeFeaturesRowSubtitle,
      leading: AppIcons.monitor,
      value: android?.label(l10n),
      chevron: true,
      onTap: () => Navigator.of(context).push(
        AppPageRoute<void>(builder: (_) => const NativeCapabilitiesScreen()),
      ),
    );
  }
}
