import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/settings/application/settings_providers.dart';
import 'package:reader_documents/features/settings/data/app_settings.dart';
import 'package:reader_documents/features/settings/presentation/page_flow_settings_section.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../contract/document_viewer_controller.dart';

abstract final class DocumentViewSheet {
  static Future<void> show({
    required BuildContext context,
    required DocumentViewerController? controller,
    required bool rotated,
    required bool supportsPageFlow,
    required VoidCallback onToggleWarmFilter,
    required VoidCallback onRotate,
  }) => AppSheet.showContent<void>(
    context: context,
    builder: (context, _) => _DocumentViewSheet(
      controller: controller,
      rotated: rotated,
      supportsPageFlow: supportsPageFlow,
      onToggleWarmFilter: onToggleWarmFilter,
      onRotate: onRotate,
    ),
  );
}

class _DocumentViewSheet extends ConsumerStatefulWidget {
  const _DocumentViewSheet({
    required this.controller,
    required this.rotated,
    required this.supportsPageFlow,
    required this.onToggleWarmFilter,
    required this.onRotate,
  });

  final DocumentViewerController? controller;
  final bool rotated;
  final bool supportsPageFlow;
  final VoidCallback onToggleWarmFilter;
  final VoidCallback onRotate;

  @override
  ConsumerState<_DocumentViewSheet> createState() => _DocumentViewSheetState();
}

class _DocumentViewSheetState extends ConsumerState<_DocumentViewSheet> {
  late bool _rotated = widget.rotated;

  void _rotate() {
    setState(() => _rotated = !_rotated);
    widget.onRotate();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final settings = ref.watch(settingsProvider).value ?? AppSettings.defaults;
    final warm = settings.warmReadingFilter;
    final controller = widget.controller;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.viewSheetTitle,
              style: AppTextStyles.title.copyWith(color: palette.ink),
            ),
          ),
          if (widget.supportsPageFlow)
            _PageFlowPicker(
              pageFlow: settings.pageFlow,
              onChanged: ref.read(settingsProvider.notifier).setPageFlow,
            ),
          AppListGroup(
            children: [
              if (controller?.zoomControls != null)
                ListenableBuilder(
                  listenable: controller!,
                  builder: (context, _) =>
                      _ZoomRow(zoom: controller.zoomControls!),
                ),
              AppListRow(
                title: l10n.viewWarmFilter,
                subtitle: l10n.viewWarmFilterHint,
                leading: AppIcons.lamp,
                trailing: AppSwitch(
                  value: warm,
                  onChanged: (_) => widget.onToggleWarmFilter(),
                ),
                onTap: widget.onToggleWarmFilter,
              ),
              AppListRow(
                title: l10n.pdfMenuRotate,
                subtitle: l10n.viewRotateHint,
                leading: AppIcons.rotateCw,
                trailing: AppSwitch(
                  value: _rotated,
                  onChanged: (_) => _rotate(),
                ),
                onTap: _rotate,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ZoomRow extends StatelessWidget {
  const _ZoomRow({required this.zoom});

  static const _step = 0.1;
  static const _valueWidth = 56.0;

  final DocumentZoomControls zoom;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final percent = (zoom.zoom * 100).round();

    return AppListRow(
      title: l10n.viewZoom,
      subtitle: l10n.viewZoomHint,
      leading: AppIcons.zoomIn,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(
            icon: AppIcons.minus,
            semanticsLabel: l10n.zoomOut,
            onPressed: zoom.zoom > zoom.minZoom
                ? () => zoom.setZoom(zoom.zoom - _step)
                : null,
          ),
          SizedBox(
            width: _valueWidth,
            child: Text(
              '$percent%',
              textAlign: TextAlign.center,
              style: AppTextStyles.meta.copyWith(color: palette.ink),
            ),
          ),
          AppIconButton(
            icon: AppIcons.plus,
            semanticsLabel: l10n.zoomIn,
            onPressed: zoom.zoom < zoom.maxZoom
                ? () => zoom.setZoom(zoom.zoom + _step)
                : null,
          ),
        ],
      ),
    );
  }
}

class _PageFlowPicker extends StatelessWidget {
  const _PageFlowPicker({required this.pageFlow, required this.onChanged});

  final DocumentPageFlow pageFlow;
  final ValueChanged<DocumentPageFlow> onChanged;

  static IconData _icon(DocumentPageFlow flow) => switch (flow) {
    DocumentPageFlow.scroll => AppIcons.arrowDownUp,
    DocumentPageFlow.paged => AppIcons.arrowLeftRight,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(l10n.pageFlowTitle, variant: AppTextVariant.item),
              AppText(l10n.pageFlowViewHint, variant: AppTextVariant.caption),
            ],
          ),
          AppSegmented<DocumentPageFlow>(
            expand: true,
            value: pageFlow,
            onChanged: onChanged,
            segments: [
              for (final flow in DocumentPageFlow.values)
                AppSegment(
                  value: flow,
                  icon: _icon(flow),
                  label: PageFlowSettingsSection.label(l10n, flow),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
