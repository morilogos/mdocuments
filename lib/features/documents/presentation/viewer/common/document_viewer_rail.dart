import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../contract/document_viewer_controller.dart';
import 'document_reading_progress.dart';
import 'document_viewer_actions.dart';

class DocumentViewerRail extends StatelessWidget {
  const DocumentViewerRail({
    required this.visible,
    required this.controller,
    required this.actions,
    this.onInteractionStart,
    this.onInteractionEnd,
    super.key,
  });

  final bool visible;
  final DocumentViewerController? controller;
  final DocumentViewerActions actions;
  final VoidCallback? onInteractionStart;
  final VoidCallback? onInteractionEnd;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    return Positioned(
      top: 0,
      bottom: 0,
      right: 0,
      child: Listener(
        onPointerDown: (_) => onInteractionStart?.call(),
        onPointerUp: (_) => onInteractionEnd?.call(),
        onPointerCancel: (_) => onInteractionEnd?.call(),
        child: AppFade(
          visible: visible,
          child: SafeArea(
            left: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: AppCapsuleSurface(
                child: Column(
                  children: [
                    DocumentViewerActionButton.contents(
                      actions: actions,
                      controller: controller,
                    ),
                    Expanded(
                      child: controller == null
                          ? const SizedBox.shrink()
                          : _RailProgress(
                              controller: controller,
                              onOpenPageJump: actions.openPageJump,
                            ),
                    ),
                    DocumentViewerActionButton.rotate(actions: actions),
                    DocumentViewerActionButton.view(actions: actions),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RailProgress extends StatelessWidget {
  const _RailProgress({required this.controller, this.onOpenPageJump});

  static const _trackWidth = 4.0;
  static const _hitWidth = 44.0;

  final DocumentViewerController controller;
  final VoidCallback? onOpenPageJump;

  void _seek(double fraction) {
    final value = fraction.clamp(0.0, 1.0);
    final pages = controller.pageNavigation;
    if (pages != null && pages.pageCount > 1) {
      pages.goToPage((value * (pages.pageCount - 1)).round() + 1);
      return;
    }
    controller.scrollNavigation?.seekToReadingProgress(value);
  }

  String _label(DocumentReadingProgress progress) =>
      controller.pageNavigation?.currentPage?.toString() ?? progress.label;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final progress = DocumentReadingProgress.of(controller);
        if (progress == null) return const SizedBox.shrink();
        return Column(
          spacing: AppSpacing.xs,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final height = constraints.maxHeight;
                  void seekTo(Offset local) => _seek(local.dy / height);
                  return Semantics(
                    slider: true,
                    label: l10n.documentSeekProgressHint,
                    value: progress.label,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) => seekTo(details.localPosition),
                      onVerticalDragUpdate: (details) =>
                          seekTo(details.localPosition),
                      child: SizedBox(
                        width: _hitWidth,
                        child: Center(
                          child: SizedBox(
                            width: _trackWidth,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: palette.shadeStrong,
                                borderRadius: context.tokens.radii.pill,
                              ),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: FractionallySizedBox(
                                  heightFactor: progress.fraction,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: palette.ink,
                                      borderRadius: context.tokens.radii.pill,
                                    ),
                                    child: const SizedBox.expand(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            AppTappable(
              onPressed: onOpenPageJump,
              semanticsLabel: progress.label,
              child: SizedBox(
                width: _hitWidth,
                height: _hitWidth,
                child: Center(
                  child: Text(
                    _label(progress),
                    maxLines: 1,
                    style: AppTextStyles.meta.copyWith(color: palette.ink),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
