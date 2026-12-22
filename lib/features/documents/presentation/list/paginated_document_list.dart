import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_removal.dart';

import '../../application/documents_providers.dart';
import '../actions/document_commands.dart';
import 'document_card.dart';
import 'document_gesture_hint_banner.dart';
import 'document_grid.dart';

import 'package:reader_documents/features/settings/data/app_settings.dart';

class PaginatedDocumentList extends ConsumerStatefulWidget {
  const PaginatedDocumentList({
    required this.files,
    required this.onOpen,
    required this.confirmDelete,
    required this.onDelete,
    this.layout = DocumentsLayout.auto,
    super.key,
  });

  static const pageSize = 10;

  final List<DocumentFile> files;
  final ValueChanged<DocumentFile> onOpen;
  final Future<DocumentRemoval?> Function(DocumentFile file) confirmDelete;
  final ValueChanged<DocumentRemoval> onDelete;
  final DocumentsLayout layout;

  @override
  ConsumerState<PaginatedDocumentList> createState() =>
      _PaginatedDocumentListState();
}

class _PaginatedDocumentListState extends ConsumerState<PaginatedDocumentList> {
  int _page = 0;
  final _pendingRemovals = <String, DocumentRemoval>{};

  @override
  void initState() {
    super.initState();
    _syncSelection();
  }

  void _syncSelection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(documentSelectionProvider.notifier).sync(widget.files);
      }
    });
  }

  @override
  void didUpdateWidget(covariant PaginatedDocumentList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.files, widget.files)) _syncSelection();
  }

  void _startSelection(DocumentFile file) =>
      ref.read(documentSelectionProvider.notifier).start(file, widget.files);

  void _toggleSelection(DocumentFile file) =>
      ref.read(documentSelectionProvider.notifier).toggle(file);

  Future<bool> _confirmDismiss(
    DocumentFile file,
    DismissDirection direction,
  ) async {
    if (direction == DismissDirection.startToEnd) {
      HapticFeedback.mediumImpact();
      await DocumentCommands.toggleFavorite(context, ref, file);
      return false;
    }
    final removal = await widget.confirmDelete(file);
    if (removal == null) return false;
    _pendingRemovals[file.path] = removal;
    return true;
  }

  void _dismissed(DocumentFile file) {
    final removal = _pendingRemovals.remove(file.path);
    if (removal != null) widget.onDelete(removal);
  }

  @override
  Widget build(BuildContext context) {
    final selection = ref.watch(documentSelectionProvider);
    final selecting = selection.isNotEmpty;

    final pageCount = (widget.files.length / PaginatedDocumentList.pageSize)
        .ceil();
    final page = _page.clamp(0, pageCount - 1);
    final pageFiles = widget.files
        .skip(page * PaginatedDocumentList.pageSize)
        .take(PaginatedDocumentList.pageSize)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!selecting)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: DocumentGestureHintBanner(
              swipe: !widget.layout.useCardRow(context.screenSize),
            ),
          ),
        if (widget.layout.useCardRow(context.screenSize))
          DocumentGrid(
            itemCount: pageFiles.length,
            itemBuilder: (context, index) {
              final file = pageFiles[index];
              return AppEntrance(
                index: index,
                child: DocumentCard(
                  file: file,
                  tile: true,
                  onTap: () =>
                      selecting ? _toggleSelection(file) : widget.onOpen(file),
                  onLongPress: () => selecting
                      ? _toggleSelection(file)
                      : _startSelection(file),
                  selectionMode: selecting,
                  selected: selection.contains(file.path),
                ),
              );
            },
          )
        else
          for (final (index, file) in pageFiles.indexed) ...[
            if (index > 0)
              const AppDivider(indent: AppDocumentRow.dividerIndent),
            AppEntrance(
              index: index,
              child: AppDismissible(
                itemKey: ValueKey(file.path),
                direction: selecting
                    ? DismissDirection.none
                    : DismissDirection.horizontal,
                confirmDismiss: selecting
                    ? null
                    : (direction) => _confirmDismiss(file, direction),
                onDismissed: () => _dismissed(file),
                background: AppDismissibleAction(
                  icon: AppIcons.star,
                  color: context.tokens.palette.ink,
                  foregroundColor: context.tokens.palette.onInk,
                  alignment: Alignment.centerLeft,
                ),
                child: DocumentCard(
                  file: file,
                  onTap: () =>
                      selecting ? _toggleSelection(file) : widget.onOpen(file),
                  onLongPress: () => selecting
                      ? _toggleSelection(file)
                      : _startSelection(file),
                  selectionMode: selecting,
                  selected: selection.contains(file.path),
                ),
              ),
            ),
          ],
        if (pageCount > 1) ...[
          const AppGap.sm(),
          Center(
            child: AppPagination(
              pageCount: pageCount,
              initial: page,
              onChanged: (next) => setState(() => _page = next),
            ),
          ),
        ],
      ],
    );
  }
}
