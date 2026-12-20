import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import '../theme/graphics_mode.dart';
import '../tokens/app_spacing.dart';
import '../layout/app_viewport.dart';
import 'barrier.dart';
import 'edge.dart';
import 'modal_route.dart';
import 'sheet_surface.dart';

typedef AppSheetBuilder = Widget Function(
  BuildContext context,
  ScrollController scrollController,
);

abstract final class AppSheet {
  static Future<T?> show<T>({
    required BuildContext context,
    required AppSheetBuilder builder,
    double initialSize = 0.5,
    double minSize = 0.25,
    double maxSize = 1.0,
    AppBarrierVariant? barrierVariant,
    String? dismissLabel,
  }) => _push(
    context,
    content: builder,
    barrierVariant: barrierVariant,
    dismissLabel: dismissLabel,
    bottom: (context) => _DraggableSheet(
      initialSize: initialSize,
      minSize: minSize,
      maxSize: maxSize,
      builder: builder,
    ),
  );

  static Future<T?> showContent<T>({
    required BuildContext context,
    required AppSheetBuilder builder,
    AppBarrierVariant? barrierVariant,
    String? dismissLabel,
  }) => _push(
    context,
    content: builder,
    barrierVariant: barrierVariant,
    dismissLabel: dismissLabel,
    bottom: (context) => _ContentSheet(builder: builder),
  );

  static Future<T?> _push<T>(
    BuildContext context, {
    required AppSheetBuilder content,
    required WidgetBuilder bottom,
    AppBarrierVariant? barrierVariant,
    String? dismissLabel,
  }) {
    HapticFeedback.lightImpact();
    final side = AppViewport.isShortLandscape(MediaQuery.sizeOf(context));
    return Navigator.of(context).push(
      AppModalRoute<T>(
        placement: side ? AppModalPlacement.end : AppModalPlacement.bottom,
        tokens: context.tokens,
        barrier: AppBarrier.resolve(context, barrierVariant),
        dismissLabel: dismissLabel,
        builder: (context) => _KeyboardAware(
          child: side ? _SideSheet(builder: content) : bottom(context),
        ),
      ),
    );
  }
}

class _SideSheet extends StatefulWidget {
  const _SideSheet({required this.builder});

  static const _width = 400.0;
  static const _maxShare = 0.5;

  final AppSheetBuilder builder;

  @override
  State<_SideSheet> createState() => _SideSheetState();
}

class _SideSheetState extends State<_SideSheet> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width * _SideSheet._maxShare;
    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        width: width < _SideSheet._width ? width : _SideSheet._width,
        child: SheetSurface(
          side: AppEdge.right,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: widget.builder(context, _controller),
          ),
        ),
      ),
    );
  }
}

class _KeyboardAware extends StatelessWidget {
  const _KeyboardAware({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: child,
  );
}

class _ContentSheet extends StatefulWidget {
  const _ContentSheet({required this.builder});

  final AppSheetBuilder builder;

  @override
  State<_ContentSheet> createState() => _ContentSheetState();
}

class _ContentSheetState extends State<_ContentSheet>
    with SingleTickerProviderStateMixin {
  final ScrollController _controller = ScrollController();
  late final AnimationController _collapseController;
  late final Animation<double> _collapseFactor;
  bool _collapsed = false;

  @override
  void initState() {
    super.initState();
    _collapseController = AnimationController(vsync: this);
    _collapseFactor = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _collapseController, curve: AppMotion.curve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _collapseController.duration = context.tokens.motion.sheet;
  }

  @override
  void dispose() {
    _collapseController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _setCollapsed(bool value) {
    if (_collapsed == value) return;
    setState(() => _collapsed = value);
    if (value) {
      _collapseController.forward();
    } else {
      _collapseController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: SheetSurface(
        side: AppEdge.bottom,
        expand: false,
        onHandleDismiss: () => Navigator.of(context).maybePop(),
        onHandleCollapse: () => _setCollapsed(true),
        onHandleExpand: () => _setCollapsed(false),
        onHandleTap: () => _setCollapsed(!_collapsed),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                media.size.height -
                media.padding.vertical -
                media.viewInsets.bottom,
          ),
          child: SizeTransition(
            sizeFactor: _collapseFactor,
            alignment: Alignment.topCenter,
            child: widget.builder(context, _controller),
          ),
        ),
      ),
    );
  }
}

class _DraggableSheet extends StatefulWidget {
  const _DraggableSheet({
    required this.initialSize,
    required this.minSize,
    required this.maxSize,
    required this.builder,
  });

  final double initialSize;
  final double minSize;
  final double maxSize;
  final AppSheetBuilder builder;

  @override
  State<_DraggableSheet> createState() => _DraggableSheetState();
}

class _DraggableSheetState extends State<_DraggableSheet> {
  static const _handleHeight = 20.0;

  final DraggableScrollableController _controller =
      DraggableScrollableController();
  bool _armed = true;
  bool _collapsed = false;
  bool _animating = false;
  double? _lastExpandedSize;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _collapsedSize {
    final media = MediaQuery.of(context);
    final height = media.size.height;
    return height > 0
        ? ((_handleHeight + media.padding.bottom) / height).clamp(0.01, 0.2)
        : 0.05;
  }

  void _animateTo(double extent) {
    if (!_controller.isAttached) return;
    _animating = true;
    _controller
        .animateTo(
          extent,
          duration: context.tokens.motion.sheet,
          curve: AppMotion.curve,
        )
        .whenComplete(() => _animating = false);
  }

  void _collapse() {
    if (_collapsed || !_controller.isAttached) return;
    final current = _controller.size;
    final collapsed = _collapsedSize;
    if (current > collapsed + 0.02) _lastExpandedSize = current;
    _collapsed = true;
    _animateTo(collapsed);
  }

  void _expand() {
    if (!_collapsed || !_controller.isAttached) return;
    _collapsed = false;
    _animateTo(_lastExpandedSize ?? widget.initialSize);
  }

  bool _onNotification(DraggableScrollableNotification notification) {
    final atThreshold = notification.extent <= notification.minExtent + 0.001;
    if (atThreshold && _armed && !_animating) {
      _armed = false;
      HapticFeedback.mediumImpact();
    } else if (!atThreshold) {
      _armed = true;
      if (_collapsed && !_animating) {
        _collapsed = false;
        _lastExpandedSize = notification.extent;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final collapsed = _collapsedSize;
    return NotificationListener<DraggableScrollableNotification>(
      onNotification: _onNotification,
      child: DraggableScrollableSheet(
        controller: _controller,
        initialChildSize: widget.initialSize,
        minChildSize: collapsed < widget.minSize ? collapsed : widget.minSize,
        maxChildSize: widget.maxSize,
        builder: (context, scrollController) => SheetSurface(
          side: AppEdge.bottom,
          onHandleDismiss: () => Navigator.of(context).maybePop(),
          onHandleCollapse: _collapse,
          onHandleExpand: _expand,
          onHandleTap: () {
            if (_collapsed) {
              _expand();
            } else {
              _collapse();
            }
          },
          child: widget.builder(context, scrollController),
        ),
      ),
    );
  }
}
