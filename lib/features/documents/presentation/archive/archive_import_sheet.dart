import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/core/navigation/app_nav_tab.dart';
import 'package:reader_documents/core/navigation/navigation_providers.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/archive/archive_import.dart';
import '../../application/archive_providers.dart';
import '../../application/documents_providers.dart';
import '../../data/archive/zip_contents.dart';
import '../../data/models/document_file.dart';
import '../../data/models/document_origin.dart';
import '../actions/document_commands.dart';

abstract final class ArchiveImportFlow {
  static Future<void> start(
    BuildContext context,
    String path, {
    DocumentOrigin origin = const DocumentOrigin.device(),
  }) async {
    final host = Navigator.of(context).context;
    final providers = ProviderScope.containerOf(context, listen: false);
    final importer = providers.read(archiveImportProvider);
    try {
      final ArchiveImportPreview preview;
      try {
        preview = await importer.preview(path);
      } on ZipReadFailure catch (failure) {
        if (host.mounted) await _ArchiveProblem.of(failure).show(host);
        return;
      }
      if (!host.mounted) return;
      if (preview.importable.isEmpty) {
        await _ArchiveProblem.of(ZipReadFailure.empty).show(host);
        return;
      }
      final selected = await AppSheet.showContent<Set<int>>(
        context: host,
        builder: (context, scrollController) => _ArchiveImportView(
          preview: preview,
          scrollController: scrollController,
        ),
      );
      if (selected == null || selected.isEmpty || !host.mounted) return;
      await _import(host, importer, preview, selected);
    } finally {
      await importer.discardSource(path);
      if (origin.originalUri case final uri?) {
        await providers.read(deviceDocumentsProvider).forgetOriginal(uri);
      }
    }
  }

  static Future<void> _import(
    BuildContext host,
    ArchiveImport importer,
    ArchiveImportPreview preview,
    Set<int> selected,
  ) async {
    final l10n = AppLocalizations.of(host)!;
    final progress = AppToast.show(
      context: host,
      icon: AppIcons.archive,
      title: Text(l10n.archiveImporting),
      description: Text(preview.archiveName),
    );
    final ArchiveImportResult result;
    try {
      result = await importer.run(preview, selected);
    } on FileSystemException catch (error) {
      if (host.mounted) {
        AppToast.show(
          context: host,
          title: Text(
            error.osError?.errorCode == _noSpace
                ? l10n.archiveNoSpace
                : l10n.archiveImportFailed,
          ),
          variant: AppToastVariant.destructive,
        );
      }
      return;
    } on ZipReadFailure catch (failure) {
      if (host.mounted) await _ArchiveProblem.of(failure).show(host);
      return;
    } finally {
      if (host.mounted) progress.dismiss();
    }
    if (!host.mounted) return;
    _report(host, result);
  }

  static const _noSpace = 28;

  static void _report(BuildContext host, ArchiveImportResult result) {
    final l10n = AppLocalizations.of(host)!;
    if (result.added.isEmpty) {
      AppToast.show(
        context: host,
        title: Text(l10n.archiveImportFailed),
        variant: AppToastVariant.destructive,
      );
      return;
    }
    final single = result.added.length == 1 ? result.added.first : null;
    AppToast.show(
      context: host,
      icon: AppIcons.archive,
      title: Text(l10n.archiveImported(result.added.length)),
      description: result.skipped > 0
          ? Text(l10n.archiveImportedSkipped(result.skipped))
          : null,
      action: AppToastAction(
        label: single == null
            ? l10n.archiveShowDocuments
            : l10n.documentConversionOpen,
        onPressed: () {
          if (!host.mounted) return;
          if (single != null) {
            DocumentCommands.open(host, single);
          } else {
            ProviderScope.containerOf(
                  host,
                  listen: false,
                ).read(currentNavDestinationProvider.notifier).state =
                AppNavDestination.documents;
          }
        },
      ),
    );
  }
}

class _ArchiveProblem {
  const _ArchiveProblem({
    required this.icon,
    required this.title,
    required this.body,
  });

  factory _ArchiveProblem.of(ZipReadFailure failure) => switch (failure) {
    ZipReadFailure.protected => _ArchiveProblem(
      icon: AppIcons.lock,
      title: (l10n) => l10n.archiveProtectedTitle,
      body: (l10n) => l10n.archiveProtectedBody,
    ),
    ZipReadFailure.damaged => _ArchiveProblem(
      icon: AppIcons.fileWarning,
      title: (l10n) => l10n.archiveDamagedTitle,
      body: (l10n) => l10n.archiveDamagedBody,
    ),
    ZipReadFailure.empty => _ArchiveProblem(
      icon: AppIcons.archive,
      title: (l10n) => l10n.archiveEmptyTitle,
      body: (l10n) => l10n.archiveEmptyBody,
    ),
  };

  final IconData icon;
  final String Function(AppLocalizations l10n) title;
  final String Function(AppLocalizations l10n) body;

  Future<void> show(BuildContext context) => AppSheet.showContent<void>(
    context: context,
    builder: (context, scrollController) {
      final l10n = AppLocalizations.of(context)!;
      final palette = context.tokens.palette;
      return ListView(
        controller: scrollController,
        shrinkWrap: true,
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: palette.shade,
                borderRadius: context.tokens.radii.pill,
              ),
              child: Icon(icon, size: 26, color: palette.ink2),
            ),
          ),
          const AppGap.md(),
          AppText(
            title(l10n),
            variant: AppTextVariant.title,
            textAlign: TextAlign.center,
          ),
          const AppGap.sm(),
          AppText(
            body(l10n),
            variant: AppTextVariant.body,
            textAlign: TextAlign.center,
          ),
          const AppGap.lg(),
          AppButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.archiveErrorDismiss),
          ),
        ],
      );
    },
  );
}

class _ArchiveImportView extends StatefulWidget {
  const _ArchiveImportView({
    required this.preview,
    required this.scrollController,
  });

  final ArchiveImportPreview preview;
  final ScrollController scrollController;

  @override
  State<_ArchiveImportView> createState() => _ArchiveImportViewState();
}

class _ArchiveImportViewState extends State<_ArchiveImportView> {
  late final Set<int> _importable = {
    for (final entry in widget.preview.importable) entry.info.index,
  };
  late final Set<int> _selected = {..._importable};

  bool get _allSelected => _selected.length == _importable.length;

  void _toggle(int index) => setState(() {
    if (!_selected.remove(index)) _selected.add(index);
  });

  void _toggleAll() => setState(() {
    if (_allSelected) {
      _selected.clear();
    } else {
      _selected.addAll(_importable);
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final preview = widget.preview;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              _ArchiveTitle(preview: preview),
              Row(
                children: [
                  Expanded(
                    child: AppText(
                      l10n.archiveImportSelected(
                        _selected.length,
                        _importable.length,
                      ),
                      variant: AppTextVariant.caption,
                    ),
                  ),
                  AppButton(
                    variant: AppButtonVariant.ghost,
                    size: AppButtonSize.sm,
                    mainAxisSize: MainAxisSize.min,
                    onPressed: _toggleAll,
                    child: Text(
                      _allSelected ? l10n.deselectAll : l10n.selectAll,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Flexible(
          child: ListView(
            controller: widget.scrollController,
            shrinkWrap: true,
            children: [
              for (final entry in preview.entries)
                _EntryRow(
                  entry: entry,
                  selected: _selected.contains(entry.info.index),
                  onTap: entry.importable
                      ? () => _toggle(entry.info.index)
                      : null,
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AppButton(
            onPressed: _selected.isEmpty
                ? null
                : () => Navigator.of(context).pop({..._selected}),
            child: Text(
              _selected.isEmpty
                  ? l10n.archiveImportNone
                  : l10n.archiveImportAdd(_selected.length),
            ),
          ),
        ),
      ],
    );
  }
}

class _ArchiveTitle extends StatelessWidget {
  const _ArchiveTitle({required this.preview});

  final ArchiveImportPreview preview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;

    return Row(
      spacing: AppSpacing.md,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: tokens.palette.shade,
            borderRadius: tokens.radii.md,
          ),
          child: const Icon(AppIcons.archive, size: 24),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              AppText(
                preview.archiveName,
                variant: AppTextVariant.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              AppText(
                l10n.archiveImportSummary(
                  preview.entries.length,
                  DocumentFile.formatBytes(preview.totalBytes),
                ),
                variant: AppTextVariant.meta,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final ArchiveImportEntry entry;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final size = DocumentFile.formatBytes(entry.info.size);
    final subtitle = switch (entry.kind) {
      ArchiveEntryKind.document => '${entry.type.label} · $size',
      ArchiveEntryKind.unsupported => l10n.archiveEntryUnsupported,
      ArchiveEntryKind.service => l10n.archiveEntryService,
      ArchiveEntryKind.nestedArchive => l10n.archiveEntryNested,
      ArchiveEntryKind.unreadable => l10n.archiveEntryUnreadable,
    };

    return Opacity(
      opacity: entry.importable ? 1 : 0.45,
      child: AppListRow(
        title: entry.info.path,
        subtitle: subtitle,
        subtitleMaxLines: 1,
        prefix: AppCheckMark(checked: entry.importable && selected),
        onTap: onTap,
      ),
    );
  }
}
