import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/settings/data/app_settings.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class PageFlowSettingsSection extends StatelessWidget {
  const PageFlowSettingsSection({
    required this.pageFlow,
    required this.onChanged,
    super.key,
  });

  final DocumentPageFlow pageFlow;
  final ValueChanged<DocumentPageFlow> onChanged;

  static String label(AppLocalizations l10n, DocumentPageFlow flow) =>
      switch (flow) {
        DocumentPageFlow.scroll => l10n.pageFlowScroll,
        DocumentPageFlow.paged => l10n.pageFlowPaged,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Semantics(
      container: true,
      label: l10n.pageFlowTitle,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            for (final flow in DocumentPageFlow.values)
              Expanded(
                child: AppPreviewChoiceCard(
                  label: label(l10n, flow),
                  sub: flow == DocumentPageFlow.paged
                      ? l10n.pageFlowPagedHint
                      : null,
                  preview: AppPageFlowPreview(axis: flow.axis),
                  previewAspectRatio: AppPreviewChoiceCard.landscape,
                  selected: flow == pageFlow,
                  onPressed: () => onChanged(flow),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
