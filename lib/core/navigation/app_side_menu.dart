import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/actions/document_commands.dart';
import 'package:reader_documents/features/documents/presentation/menu/continue_reading_menu_card.dart';
import 'package:reader_documents/features/documents/presentation/menu/recent_documents_menu_section.dart';
import 'package:reader_documents/features/library/presentation/downloads/library_downloads_sheet.dart';
import 'package:reader_documents/features/monitoring/presentation/monitoring_screen.dart';
import 'package:reader_documents/features/settings/presentation/about_screen.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'side_menu_header.dart';
import 'side_menu_more_group.dart';
import 'side_menu_quick_actions.dart';

class AppSideMenuActions {
  const AppSideMenuActions({
    required this.context,
    required this.ref,
    required this.controller,
  });

  final BuildContext context;
  final WidgetRef ref;
  final AppSidePanelController controller;

  Future<void> _afterClose(Future<void> Function(BuildContext) action) async {
    await controller.close();
    if (!context.mounted) return;
    await action(context);
  }

  Future<void> _push(Widget screen) => _afterClose(
    (context) =>
        Navigator.of(context).push(AppPageRoute<void>(builder: (_) => screen)),
  );

  Future<void> openDocument(DocumentFile file) =>
      _afterClose((context) => DocumentCommands.open(context, file));

  Future<void> importDocument({bool showAllFiles = false}) => _afterClose(
    (context) => DocumentCommands.importDocument(
      context,
      ref,
      showAllFiles: showAllFiles,
    ),
  );

  Future<void> importAnyFile() => importDocument(showAllFiles: true);

  Future<void> openFavorites() => _afterClose(DocumentCommands.openFavorites);

  Future<void> openDownloads() => _afterClose(LibraryDownloadsSheet.show);

  Future<void> openStorage() => _push(const MonitoringScreen());

  Future<void> openAbout() => _push(const AboutScreen());
}

abstract final class AppSideMenu {
  static const _panelFraction = 0.9;

  static void show(BuildContext context, WidgetRef ref) {
    AppSidePanel.show(
      context: context,
      side: AppEdge.left,
      panelFraction: _panelFraction,
      floating: true,
      dismissLabel: AppLocalizations.of(context)!.menuTitle,
      builder: (_, controller) => _SideMenuContent(
        actions: AppSideMenuActions(
          context: context,
          ref: ref,
          controller: controller,
        ),
      ),
    );
  }
}

class _SideMenuContent extends StatelessWidget {
  const _SideMenuContent({required this.actions});

  static const _padding = EdgeInsets.fromLTRB(
    AppSpacing.md,
    0,
    AppSpacing.md,
    AppSpacing.lg,
  );

  final AppSideMenuActions actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SideMenuHeader(),
      Expanded(
        child: SingleChildScrollView(
          padding: _padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              ContinueReadingMenuCard(onOpen: actions.openDocument),
              SideMenuQuickActions(
                onImport: actions.importDocument,
                onFavorites: actions.openFavorites,
                onDownloads: actions.openDownloads,
              ),
              RecentDocumentsMenuSection(onOpen: actions.openDocument),
              SideMenuMoreGroup(
                onAllFiles: actions.importAnyFile,
                onStorage: actions.openStorage,
                onAbout: actions.openAbout,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
