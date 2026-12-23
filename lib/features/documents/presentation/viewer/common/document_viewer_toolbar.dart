import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/document_conversion.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_chapters.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/source_code_language.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../actions/document_commands.dart';
import '../../actions/document_conversion_action.dart';
import '../../actions/document_rename.dart';
import '../../actions/document_sharing.dart';
import '../contract/document_viewer_controller.dart';
import 'document_info_sheet.dart';

class DocumentViewerToolbar extends ConsumerWidget {
  const DocumentViewerToolbar({
    required this.file,
    required this.title,
    required this.viewerController,
    required this.onSearch,
    required this.onScreenshot,
    required this.onShowPages,
    required this.isBookmarked,
    required this.onToggleBookmark,
    required this.onMenuOpenChanged,
    this.onExportNotes,
    this.notesCount = 0,
    super.key,
  });

  final DocumentFile file;
  final String title;
  final DocumentViewerController? viewerController;
  final VoidCallback onSearch;
  final VoidCallback onScreenshot;
  final VoidCallback onShowPages;
  final bool isBookmarked;
  final VoidCallback onToggleBookmark;
  final ValueChanged<bool> onMenuOpenChanged;
  final VoidCallback? onExportNotes;
  final int notesCount;

  String _subtitle(AppLocalizations l10n) {
    final pages = viewerController?.pageNavigation;
    final page = pages?.currentPage;
    if (pages != null && page != null) {
      final chapter = DocumentChapters.of(pages.outline).at(page);
      if (chapter != null) return chapter.title;
    }
    return _meta(l10n);
  }

  String _meta(AppLocalizations l10n) {
    if (file.type == DocumentType.sourceCode) {
      final language = SourceCodeLanguage.fromPath(file.name)?.label;
      return language == null
          ? file.type.label
          : '${file.type.label} · $language';
    }
    final pages = viewerController?.pageNavigation;
    return pages != null
        ? '${file.type.label} · ${l10n.pageCountShort(pages.pageCount)}'
        : file.type.label;
  }

  _ViewerMenu _menu(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final isFavorite = ref.watch(isFavoriteProvider(file.path));
    final isRead = ref.watch(isReadProvider(file.path));
    final onExportNotes = this.onExportNotes;
    final conversions = DocumentConversion.forType(file.type);
    return _ViewerMenu(
      tiles: [
        AppCommandItem(
          label: isFavorite ? l10n.menuFavoriteTileOn : l10n.menuFavoriteTile,
          icon: AppIcons.star,
          selected: isFavorite,
          onSelect: () => DocumentCommands.toggleFavorite(context, ref, file),
        ),
        if (file.type.canBeMarkedRead)
          AppCommandItem(
            label: l10n.menuReadTile,
            icon: AppIcons.bookCheck,
            selected: isRead,
            onSelect: () => DocumentCommands.toggleRead(context, ref, file),
          ),
        AppCommandItem(
          label: l10n.pdfMenuShare,
          icon: AppIcons.share2,
          onSelect: () => DocumentSharing.share(context, file),
        ),
        if (file.type != DocumentType.image)
          AppCommandItem(
            label: l10n.pdfMenuScreenshot,
            icon: AppIcons.camera,
            onSelect: onScreenshot,
          ),
      ],
      items: [
        if (viewerController?.pageNavigation != null)
          AppCommandItem(
            label: l10n.menuAllPages,
            icon: AppIcons.layoutGrid,
            onSelect: onShowPages,
          ),
        AppCommandItem(
          label: l10n.pdfMenuRename,
          icon: AppIcons.pencil,
          onSelect: () =>
              DocumentRename.show(context: context, ref: ref, file: file),
        ),
        if (conversions.isNotEmpty)
          AppCommandItem(
            label: l10n.documentConvertAction,
            subtitle: l10n.menuConvertSubtitle(
              conversions.map((c) => c.target.label).join(', '),
            ),
            icon: AppIcons.fileText,
            onSelect: () => DocumentConversionAction.show(context, file),
          ),
        if (onExportNotes != null)
          AppCommandItem(
            label: l10n.pdfMenuExportNotes,
            subtitle: l10n.menuNotesSubtitle(notesCount),
            icon: AppIcons.download,
            onSelect: onExportNotes,
          ),
      ],
      footer: AppPopoverMenuFooter(
        caption: '${_meta(l10n)} · ${DocumentFile.formatBytes(file.sizeBytes)}',
        action: l10n.documentInfoTitle,
        onSelect: () => _showInfo(context, l10n),
      ),
    );
  }

  void _showInfo(BuildContext context, AppLocalizations l10n) =>
      DocumentInfoSheet.show(
        context: context,
        file: file,
        title: title,
        format: _meta(l10n),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final controller = viewerController;

    return Row(
      spacing: AppSpacing.sm,
      children: [
        AppCapsuleSurface(
          child: AppIconButton(
            icon: AppIcons.arrowLeft,
            semanticsLabel: l10n.goBack,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        Expanded(
          child: AppTitleIsland(
            title: title,
            subtitle: _subtitle(l10n),
            semanticsHint: l10n.documentInfoTitle,
            onPressed: () => _showInfo(context, l10n),
          ),
        ),
        AppCapsuleGroup(
          children: [
            if (controller?.search != null)
              AppIconButton(
                icon: AppIcons.search,
                semanticsLabel: l10n.pdfMenuSearch,
                onPressed: onSearch,
              ),
            if (controller?.pageNavigation != null)
              AppIconButton(
                icon: isBookmarked ? AppIcons.bookmarkCheck : AppIcons.bookmark,
                semanticsLabel: l10n.addBookmarkTitle,
                variant: isBookmarked
                    ? AppIconButtonVariant.inverse
                    : AppIconButtonVariant.ghost,
                onPressed: onToggleBookmark,
              ),
            _OverflowMenu(
              menu: _menu(context, ref, l10n),
              onOpenChanged: onMenuOpenChanged,
            ),
          ],
        ),
      ],
    );
  }
}

class _ViewerMenu {
  const _ViewerMenu({
    required this.tiles,
    required this.items,
    required this.footer,
  });

  final List<AppCommandItem> tiles;
  final List<AppCommandItem> items;
  final AppPopoverMenuFooter footer;

  List<AppCommandItem> get flattened => [...tiles, ...items, footer.toItem()];
}

class _OverflowMenu extends StatelessWidget {
  const _OverflowMenu({required this.menu, required this.onOpenChanged});

  final _ViewerMenu menu;
  final ValueChanged<bool> onOpenChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (AppRotation.of(context) != 0) {
      return AppIconButton(
        icon: AppIcons.ellipsisVertical,
        semanticsLabel: l10n.viewerMenuLabel,
        onPressed: () {
          onOpenChanged(true);
          AppCommandSidePanel.show(
            context: context,
            items: menu.flattened,
            onClosed: () => onOpenChanged(false),
          );
        },
      );
    }
    return AppPopoverMenu(
      tiles: menu.tiles,
      items: menu.items,
      footer: menu.footer,
      semanticsLabel: l10n.viewerMenuLabel,
      onOpenChanged: onOpenChanged,
      builder: (context, open) => AppIconButton(
        icon: AppIcons.ellipsisVertical,
        variant: open
            ? AppIconButtonVariant.inverse
            : AppIconButtonVariant.ghost,
        onPressed: null,
        enabled: true,
      ),
    );
  }
}
