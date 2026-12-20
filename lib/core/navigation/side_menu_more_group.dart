import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/monitoring/application/monitoring_providers.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class SideMenuMoreGroup extends ConsumerWidget {
  const SideMenuMoreGroup({
    required this.onAllFiles,
    required this.onStorage,
    required this.onAbout,
    super.key,
  });

  final VoidCallback onAllFiles;
  final VoidCallback onStorage;
  final VoidCallback onAbout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final usage = ref.watch(storageUsageProvider).value;

    return AppListGroup(
      children: [
        AppListRow(
          title: l10n.menuAllFilesTitle,
          subtitle: l10n.menuAllFilesHint,
          leading: AppIcons.folder,
          chevron: true,
          onTap: onAllFiles,
        ),
        AppListRow(
          title: l10n.menuStorageTitle,
          leading: AppIcons.hardDrive,
          value: usage == null
              ? null
              : DocumentFile.formatBytes(usage.totalBytes),
          chevron: true,
          onTap: onStorage,
        ),
        AppListRow(
          title: l10n.aboutSectionTitle,
          leading: AppIcons.info,
          chevron: true,
          onTap: onAbout,
        ),
      ],
    );
  }
}
