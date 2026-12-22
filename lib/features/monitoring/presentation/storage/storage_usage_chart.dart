import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/storage_usage.dart';
import 'format_palette.dart';
import 'format_usage_text.dart';

class StorageUsageChart extends StatefulWidget {
  const StorageUsageChart({
    required this.usage,
    this.skeleton = false,
    super.key,
  });

  final StorageUsage usage;
  final bool skeleton;

  @override
  State<StorageUsageChart> createState() => _StorageUsageChartState();
}

class _StorageUsageChartState extends State<StorageUsageChart> {
  DocumentType? _selectedType;

  void _toggle(FormatUsage format) => setState(
    () => _selectedType = _selectedType == format.types.first
        ? null
        : format.types.first,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final usage = widget.usage;
    final colors = FormatPalette(context.tokens.palette);
    final text = FormatUsageText(l10n);
    final slices = usage.slices();
    final selectedIndex = slices.indexWhere(
      (format) => format.types.first == _selectedType,
    );
    final selected = selectedIndex < 0 ? null : slices[selectedIndex];
    final skeleton = widget.skeleton;
    final center = selected == null
        ? _CenterFigure(
            caption: l10n.monitoringDocumentsCaption,
            value: DocumentFile.formatBytes(usage.documentsBytes),
            detail: l10n.menuDocumentsCount(usage.documentCount),
            skeleton: skeleton,
          )
        : _CenterFigure(
            caption: text.label(selected),
            value: text.size(selected),
            detail: text.share(usage.shareOf(selected)),
          );

    return AppCard(
      child: Column(
        spacing: AppSpacing.lg,
        children: [
          if (skeleton)
            AppDonutSkeleton(center: center)
          else
            AppDonutChart(
              selected: selected == null ? null : selectedIndex,
              onSelected: (index) => setState(
                () => _selectedType = index == null
                    ? null
                    : slices[index].types.first,
              ),
              slices: [
                for (final format in slices)
                  AppDonutSlice(
                    value: format.bytes.toDouble(),
                    color: colors.of(format),
                    label: '${text.label(format)}: ${text.size(format)}',
                  ),
              ],
              center: center,
            ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              for (final format in slices)
                _LegendEntry(
                  label: text.label(format),
                  color: colors.of(format),
                  selected: format == selected,
                  skeleton: skeleton,
                  onPressed: () => _toggle(format),
                ),
            ],
          ),
          AppText(
            l10n.monitoringCopiesHint,
            variant: AppTextVariant.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _CenterFigure extends StatelessWidget {
  const _CenterFigure({
    required this.caption,
    required this.value,
    required this.detail,
    this.skeleton = false,
  });

  final String caption;
  final String value;
  final String detail;
  final bool skeleton;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(caption, variant: AppTextVariant.caption),
        AppSkeletonMask.text(
          enabled: skeleton,
          child: AppText(value, variant: AppTextVariant.title),
        ),
        AppSkeletonMask.text(
          enabled: skeleton,
          child: AppText(detail, variant: AppTextVariant.meta),
        ),
      ],
    ),
  );
}

class _LegendEntry extends StatelessWidget {
  const _LegendEntry({
    required this.label,
    required this.color,
    required this.selected,
    required this.onPressed,
    this.skeleton = false,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onPressed;
  final bool skeleton;

  @override
  Widget build(BuildContext context) => AppTappable(
    onPressed: skeleton ? null : onPressed,
    selected: selected,
    semanticsLabel: label,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xs,
        children: [
          AppSkeletonMask(
            enabled: skeleton,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: color,
                borderRadius: context.tokens.radii.xs,
              ),
            ),
          ),
          Flexible(
            child: AppSkeletonMask.text(
              enabled: skeleton,
              child: AppText(
                label,
                variant: AppTextVariant.caption,
                color: selected ? context.tokens.palette.ink : null,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
