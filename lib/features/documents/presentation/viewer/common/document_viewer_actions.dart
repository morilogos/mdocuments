import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../contract/document_viewer_controller.dart';

final class DocumentViewerActions {
  const DocumentViewerActions({
    required this.openView,
    required this.rotate,
    this.openNavigator,
    this.openSections,
    this.openPageJump,
  });

  final VoidCallback openView;
  final VoidCallback rotate;
  final VoidCallback? openNavigator;
  final VoidCallback? openSections;
  final VoidCallback? openPageJump;

  VoidCallback? contentsOf(DocumentViewerController? controller) {
    if (controller?.pageNavigation != null) return openNavigator;
    if (controller?.sectionNavigation != null) return openSections;
    return null;
  }
}

class DocumentViewerActionButton extends StatelessWidget {
  const DocumentViewerActionButton._(this._kind, this.actions, this.controller);

  const DocumentViewerActionButton.contents({
    required DocumentViewerActions actions,
    required DocumentViewerController? controller,
  }) : this._(_ActionKind.contents, actions, controller);

  const DocumentViewerActionButton.rotate({
    required DocumentViewerActions actions,
  }) : this._(_ActionKind.rotate, actions, null);

  const DocumentViewerActionButton.view({
    required DocumentViewerActions actions,
  }) : this._(_ActionKind.view, actions, null);

  final _ActionKind _kind;
  final DocumentViewerActions actions;
  final DocumentViewerController? controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (icon, label, onPressed) = switch (_kind) {
      _ActionKind.contents => (
        AppIcons.tableOfContents,
        controller?.pageNavigation != null
            ? l10n.pdfMenuNavigator
            : l10n.bookContents,
        actions.contentsOf(controller),
      ),
      _ActionKind.rotate => (
        AppIcons.rotateCw,
        l10n.pdfMenuRotate,
        actions.rotate,
      ),
      _ActionKind.view => (
        AppIcons.type,
        l10n.viewSheetTitle,
        actions.openView,
      ),
    };
    if (onPressed == null) return const SizedBox.shrink();
    return AppIconButton(
      icon: icon,
      semanticsLabel: label,
      onPressed: onPressed,
    );
  }
}

enum _ActionKind { contents, rotate, view }
