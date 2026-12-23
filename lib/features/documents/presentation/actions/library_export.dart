import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../data/models/document_file.dart';
import '../archive/archive_share_sheet.dart';
import 'document_sharing.dart';

enum LibraryExportFormat { zip, files }

abstract final class LibraryExport {
  static Future<void> exportAll(BuildContext context, WidgetRef ref) async {
    final documents = await ref.read(documentsProvider.future);
    if (!context.mounted) return;
    if (documents.isEmpty) {
      AppToast.show(
        context: context,
        title: Text(AppLocalizations.of(context)!.exportAllEmptyToast),
      );
      return;
    }
    final format = await AppSheet.showContent<LibraryExportFormat>(
      context: context,
      builder: (context, scrollController) => _ExportFormatView(
        documents: documents,
        scrollController: scrollController,
      ),
    );
    if (format == null || !context.mounted) return;
    switch (format) {
      case LibraryExportFormat.zip:
        await ArchiveShareSheet.show(context, documents);
      case LibraryExportFormat.files:
        await DocumentSharing.shareMany(context, documents);
    }
  }
}

class _ExportFormatView extends StatelessWidget {
  const _ExportFormatView({
    required this.documents,
    required this.scrollController,
  });

  final List<DocumentFile> documents;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    void pick(LibraryExportFormat format) => Navigator.of(context).pop(format);

    return ListView(
      controller: scrollController,
      shrinkWrap: true,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              AppText(l10n.exportFormatTitle, variant: AppTextVariant.title),
              AppText(
                l10n.archiveSummary(
                  documents.length,
                  DocumentFile.formatBytes(DocumentFile.totalSize(documents)),
                ),
                variant: AppTextVariant.meta,
              ),
            ],
          ),
        ),
        AppList(
          framed: false,
          items: [
            AppListItem(
              title: l10n.exportAsZip,
              subtitle: l10n.exportAsZipHint,
              leading: AppIcons.archive,
              onTap: () => pick(LibraryExportFormat.zip),
            ),
            AppListItem(
              title: l10n.exportAsFiles,
              subtitle: l10n.exportAsFilesHint,
              leading: AppIcons.share2,
              onTap: () => pick(LibraryExportFormat.files),
            ),
          ],
        ),
        const AppGap.lg(),
      ],
    );
  }
}
