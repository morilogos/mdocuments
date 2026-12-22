import 'package:flutter/widgets.dart';

import '../tokens/app_spacing.dart';
import '../theme/app_tokens.dart';

mixin _LoopingAnimation<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  late final AnimationController loop = AnimationController(
    vsync: this,
    duration: loopDuration,
    value: restingValue,
  );

  Duration get loopDuration;
  double get restingValue => 0;
  double get startValue => restingValue;
  bool get reverses => false;

  bool get animates => context.tokens.motion.loops;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (animates && !loop.isAnimating) {
      loop
        ..value = startValue
        ..repeat(reverse: reverses);
    } else if (!animates && loop.isAnimating) {
      loop
        ..stop()
        ..value = restingValue;
    }
  }

  @override
  void dispose() {
    loop.dispose();
    super.dispose();
  }
}

class AppPulse extends StatefulWidget {
  const AppPulse({
    required this.child,
    this.minOpacity = 0.45,
    this.phase = 0,
    super.key,
  }) : assert(phase >= 0 && phase <= 1);

  final Widget child;
  final double minOpacity;
  final double phase;

  @override
  State<AppPulse> createState() => _AppPulseState();
}

class _AppPulseState extends State<AppPulse>
    with SingleTickerProviderStateMixin, _LoopingAnimation {
  @override
  Duration get loopDuration => const Duration(milliseconds: 1200);

  @override
  double get restingValue => 1;

  @override
  double get startValue => 1 - widget.phase;

  @override
  bool get reverses => true;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: loop.drive(Tween(begin: widget.minOpacity, end: 1.0)),
    child: widget.child,
  );
}

class AppSkeleton extends StatelessWidget {
  const AppSkeleton({this.width, this.height = 16, super.key})
    : shape = BoxShape.rectangle;

  const AppSkeleton.circle({required double size, super.key})
    : width = size,
      height = size,
      shape = BoxShape.circle;

  final double? width;
  final double height;
  final BoxShape shape;

  @override
  Widget build(BuildContext context) => AppPulse(
    child: Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.tokens.palette.shade,
        shape: shape,
        borderRadius: shape == BoxShape.circle ? null : context.tokens.radii.sm,
      ),
    ),
  );
}

class AppSkeletonText extends StatelessWidget {
  const AppSkeletonText({
    this.lines = 3,
    this.lineHeight = 12,
    this.spacing = AppSpacing.sm,
    this.lastLineWidthFactor = 0.6,
    super.key,
  });

  final int lines;
  final double lineHeight;
  final double spacing;
  final double lastLineWidthFactor;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: spacing,
      children: [
        for (var i = 0; i < lines; i++)
          AppSkeleton(
            height: lineHeight,
            width: i == lines - 1
                ? constraints.maxWidth * lastLineWidthFactor
                : constraints.maxWidth,
          ),
      ],
    ),
  );
}

class AppSkeletonMask extends StatelessWidget {
  const AppSkeletonMask({
    required this.child,
    this.enabled = true,
    this.round = false,
    super.key,
  }) : inset = EdgeInsets.zero;

  const AppSkeletonMask.text({
    required this.child,
    this.enabled = true,
    super.key,
  }) : round = false,
       inset = const EdgeInsets.symmetric(vertical: 3);

  final Widget child;
  final bool enabled;
  final bool round;
  final EdgeInsets inset;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Stack(
      children: [
        ExcludeSemantics(
          child: Visibility(
            visible: false,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: child,
          ),
        ),
        Positioned.fill(
          child: Padding(
            padding: inset,
            child: AppPulse(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.tokens.palette.shade,
                  shape: round ? BoxShape.circle : BoxShape.rectangle,
                  borderRadius: round ? null : context.tokens.radii.sm,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class AppSkeletonParagraph extends StatelessWidget {
  const AppSkeletonParagraph(
    this.text, {
    required this.style,
    this.maxLines,
    super.key,
  });

  final String text;
  final TextStyle style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: maxLines,
        ellipsis: maxLines == null ? null : '…',
      )..layout(maxWidth: constraints.maxWidth);
      final lines = painter.computeLineMetrics();
      final size = painter.size;
      painter.dispose();
      return ExcludeSemantics(
        child: AppPulse(
          child: CustomPaint(
            size: size,
            painter: _LineBarsPainter(
              lines: lines,
              color: context.tokens.palette.shade,
              radius: context.tokens.radii.sm,
            ),
          ),
        ),
      );
    },
  );
}

class _LineBarsPainter extends CustomPainter {
  const _LineBarsPainter({
    required this.lines,
    required this.color,
    required this.radius,
  });

  static const _inset = 3.0;

  final List<LineMetrics> lines;
  final Color color;
  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    var top = 0.0;
    for (final line in lines) {
      canvas.drawRRect(
        radius.toRRect(
          Rect.fromLTWH(
            line.left,
            top + _inset,
            line.width,
            line.height - 2 * _inset,
          ),
        ),
        paint,
      );
      top += line.height;
    }
  }

  @override
  bool shouldRepaint(_LineBarsPainter old) =>
      old.lines != lines || old.color != color || old.radius != radius;
}

class AppShimmer extends StatefulWidget {
  const AppShimmer({required this.child, super.key});

  final Widget child;

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer>
    with SingleTickerProviderStateMixin, _LoopingAnimation {
  static const _band = 0.45;

  @override
  Duration get loopDuration => const Duration(milliseconds: 1600);

  @override
  Widget build(BuildContext context) {
    final glow = context.tokens.palette.sheet;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (animates)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: loop,
                builder: (context, _) => DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: const Alignment(-1, -0.3),
                      end: const Alignment(1, 0.3),
                      colors: [
                        glow.withValues(alpha: 0),
                        glow.withValues(alpha: _band),
                        glow.withValues(alpha: 0),
                      ],
                      stops: const [0.4, 0.5, 0.6],
                      transform: _SlideGradient(loop.value * 3 - 1.5),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SlideGradient extends GradientTransform {
  const _SlideGradient(this.shift);

  final double shift;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * shift, 0, 0);
}
