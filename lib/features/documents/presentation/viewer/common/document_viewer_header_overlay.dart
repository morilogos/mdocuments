import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

enum DocumentViewerBarEdge { top, bottom }

class DocumentViewerHeaderOverlay extends StatelessWidget {
  const DocumentViewerHeaderOverlay({
    required this.visible,
    required this.child,
    this.onInteractionStart,
    this.onInteractionEnd,
    this.topSafeArea = true,
    this.edge = DocumentViewerBarEdge.top,
    this.maxWidth = double.infinity,
    super.key,
  });

  final bool visible;
  final Widget child;
  final VoidCallback? onInteractionStart;
  final VoidCallback? onInteractionEnd;
  final bool topSafeArea;
  final DocumentViewerBarEdge edge;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final top = edge == DocumentViewerBarEdge.top;
    return Positioned(
      top: top ? 0 : null,
      bottom: top ? null : 0,
      left: 0,
      right: 0,
      child: Listener(
        onPointerDown: (_) => onInteractionStart?.call(),
        onPointerUp: (_) => onInteractionEnd?.call(),
        onPointerCancel: (_) => onInteractionEnd?.call(),
        child: AppFade(
          visible: visible,
          child: SafeArea(
            top: top && topSafeArea,
            bottom: !top && topSafeArea,
            child: top
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.sm,
                      AppSpacing.sm,
                      AppSpacing.sm,
                      0,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: SizedBox(height: AppHeader.height, child: child),
                      ),
                    ),
                  )
                : child,
          ),
        ),
      ),
    );
  }
}
