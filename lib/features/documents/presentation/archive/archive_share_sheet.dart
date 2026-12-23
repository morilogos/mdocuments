import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

import '../../application/archive/archive_export.dart';
import '../../application/archive/archive_notes.dart';
import '../../application/archive_providers.dart';
import '../../data/archive/zip_pack_plan.dart';
import '../../data/archive/zip_packer.dart';
import '../../data/models/document_file.dart';
import '../list/document_mini_thumbnail.dart';

abstract final class ArchiveShareSheet {
  static Future<void> show(
    BuildContext context,
    List<DocumentFile> files,
  ) async {
    if (files.isEmpty) return;
    final export = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(archiveExportProvider);
    final archive = await AppSheet.showContent<File>(
      context: context,
      builder: (context, scrollController) =>
          _ArchiveSheetView(files: files, scrollController: scrollController),
    );
    if (archive == null) return;
    try {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(archive.path, mimeType: 'application/zip')]),
      );
    } finally {
      await export.clear();
    }
  }

  static ArchiveNotesLabels labels(AppLocalizations l10n) => ArchiveNotesLabels(
    fileName: l10n.archiveNotesFile,
    title: l10n.archiveNotesTitle,
    quotes: l10n.archiveNotesQuotes,
    bookmarks: l10n.pdfMenuBookmarks,
    note: l10n.archiveNotesNote,
    page: l10n.bookmarkPageLabel,
  );
}

class _ArchiveSheetView extends ConsumerStatefulWidget {
  const _ArchiveSheetView({
    required this.files,
    required this.scrollController,
  });

  final List<DocumentFile> files;
  final ScrollController scrollController;

  @override
  ConsumerState<_ArchiveSheetView> createState() => _ArchiveSheetViewState();
}

class _ArchiveSheetViewState extends ConsumerState<_ArchiveSheetView> {
  final _name = TextEditingController(
    text: ArchiveName.suggested(DateTime.now()),
  );
  late final ArchiveExport _export = ref.read(archiveExportProvider);
  bool? _hasNotes;
  bool _includeNotes = true;
  ZipPackJob? _job;
  ZipPackProgress? _progress;
  StreamSubscription<ZipPackProgress>? _progressSubscription;

  @override
  void initState() {
    super.initState();
    unawaited(
      _export.hasNotes(widget.files).then((value) {
        if (mounted) setState(() => _hasNotes = value);
      }),
    );
  }

  @override
  void dispose() {
    unawaited(_progressSubscription?.cancel());
    unawaited(_job?.cancel());
    _name.dispose();
    super.dispose();
  }

  int get _totalBytes =>
      widget.files.fold(0, (sum, file) => sum + file.sizeBytes);

  Future<void> _pack() async {
    final l10n = AppLocalizations.of(context)!;
    final job = await _export.start(
      ArchiveRequest(
        files: widget.files,
        fileName: ArchiveName.fileName(
          _name.text,
          fallback: ArchiveName.suggested(DateTime.now()),
        ),
        notes: _hasNotes == true && _includeNotes
            ? ArchiveNotesDigest(ArchiveShareSheet.labels(l10n))
            : null,
      ),
    );
    if (!mounted) {
      await job.cancel();
      return;
    }
    setState(() => _job = job);
    _progressSubscription = job.progress.listen(
      (progress) => setState(() => _progress = progress),
    );
    try {
      final archive = await job.result;
      if (mounted) Navigator.of(context).pop(archive);
    } on ZipPackCancelled {
      return;
    } on Exception {
      if (!mounted) return;
      AppToast.show(
        context: context,
        title: Text(l10n.archivePackFailed),
        variant: AppToastVariant.destructive,
      );
      _reset();
    }
  }

  Future<void> _cancel() async {
    await _job?.cancel();
    if (mounted) _reset();
  }

  void _reset() => setState(() {
    _job = null;
    _progress = null;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final packing = _job != null;

    return ListView(
      controller: widget.scrollController,
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: AppText(
                l10n.archiveSheetTitle,
                variant: AppTextVariant.title,
              ),
            ),
            AppText(
              l10n.archiveSummary(
                widget.files.length,
                DocumentFile.formatBytes(_totalBytes),
              ),
              variant: AppTextVariant.meta,
            ),
          ],
        ),
        const AppGap.md(),
        AppInput(
          controller: _name,
          label: l10n.archiveNameLabel,
          hint: ArchiveName.suggested(DateTime.now()),
          enabled: !packing,
          suffix: const AppText('.zip', variant: AppTextVariant.meta),
          textInputAction: TextInputAction.done,
        ),
        const AppGap.sm(),
        for (final file in widget.files)
          AppListRow(
            title: file.name,
            subtitle: '${file.formatLabel} · ${file.formattedSize}',
            prefix: DocumentMiniThumbnail(file: file),
          ),
        if (_hasNotes != null) ...[
          const AppDivider(),
          _NotesToggle(
            available: _hasNotes!,
            value: _hasNotes! && _includeNotes,
            onChanged: packing
                ? null
                : (value) => setState(() => _includeNotes = value),
          ),
          const AppDivider(),
        ],
        const AppGap.lg(),
        if (packing)
          _PackingProgress(progress: _progress, onCancel: _cancel)
        else
          AppButton(
            onPressed: _pack,
            prefix: const Icon(AppIcons.share2, size: 20),
            child: Text(l10n.archiveShareButton),
          ),
      ],
    );
  }
}

class _NotesToggle extends StatelessWidget {
  const _NotesToggle({
    required this.available,
    required this.value,
    required this.onChanged,
  });

  final bool available;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          const Icon(AppIcons.fileText, size: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                AppText(l10n.archiveNotesToggle, variant: AppTextVariant.item),
                AppText(
                  available
                      ? l10n.archiveNotesHint(l10n.archiveNotesFile)
                      : l10n.archiveNotesNone,
                  variant: AppTextVariant.caption,
                ),
              ],
            ),
          ),
          AppSwitch(value: value, onChanged: available ? onChanged : null),
        ],
      ),
    );
  }
}

class _PackingProgress extends StatelessWidget {
  const _PackingProgress({required this.progress, required this.onCancel});

  final ZipPackProgress? progress;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final progress = this.progress;
    final percent = ((progress?.fraction ?? 0) * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Row(
          children: [
            Expanded(
              child: AppText(l10n.archivePacking, variant: AppTextVariant.item),
            ),
            AppText('$percent%', variant: AppTextVariant.numeral),
          ],
        ),
        AppProgress(value: progress?.fraction ?? 0, height: 6),
        if (progress != null)
          AppText(
            l10n.archivePackingFile(
              progress.entryName,
              progress.entryIndex + 1,
              progress.entryCount,
            ),
            variant: AppTextVariant.meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        AppButton(
          variant: AppButtonVariant.ghost,
          onPressed: onCancel,
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}
