import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import '../tokens/app_palette.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_typography.dart';

enum AppSliderMarkKind { tick, dot }

class AppSliderMark {
  const AppSliderMark(this.fraction, {this.kind = AppSliderMarkKind.tick});

  final double fraction;
  final AppSliderMarkKind kind;
}

class AppSlider extends StatelessWidget {
  const AppSlider({
    this.value = 0.25,
    this.marks = const [],
    this.breaks = const [],
    this.thumbLabel,
    this.onThumbTap,
    this.onChanged,
    this.enabled = true,
    this.semanticsLabel,
    super.key,
  });

  static const _trackHeight = 4.0;
  static const _activeSegmentHeight = 6.0;
  static const _segmentGap = 3.0;
  static const thumbSize = 20.0;
  static const _labelThumb = Size(48, 28);
  static const _height = 32.0;
  static const _step = 0.05;
  static const _tickSize = Size(2, 10);
  static const _dotSize = 5.0;
  static const _dotTop = 2.0;

  final double value;
  final List<AppSliderMark> marks;
  final List<double> breaks;
  final String? thumbLabel;
  final VoidCallback? onThumbTap;
  final ValueChanged<double>? onChanged;
  final bool enabled;
  final String? semanticsLabel;

  static double thumbWidthFor({String? label}) =>
      label == null ? thumbSize : _labelThumb.width;

  bool get _active => enabled && onChanged != null;

  double get _thumbWidth => thumbWidthFor(label: thumbLabel);

  static String _percent(double fraction) =>
      '${(fraction.clamp(0.0, 1.0) * 100).round()}%';

  void _emit(double next) => onChanged?.call(next.clamp(0.0, 1.0));

  void _seek(Offset local, double width) {
    final usable = width - _thumbWidth;
    if (usable <= 0) return;
    _emit((local.dx - _thumbWidth / 2) / usable);
  }

  void _tap(Offset local, double width) {
    final onThumbTap = this.onThumbTap;
    final center =
        _thumbWidth / 2 + (width - _thumbWidth) * value.clamp(0.0, 1.0);
    if (onThumbTap != null && (local.dx - center).abs() <= _thumbWidth / 2) {
      onThumbTap();
      return;
    }
    _seek(local, width);
  }

  List<Widget> _track(
    double usable,
    double fraction,
    AppPalette palette,
    AppRadii radii,
  ) {
    final edges = [
      0.0,
      ...breaks.where((b) => b > 0 && b < 1).toList()..sort(),
      1.0,
    ];
    final segmented = edges.length > 2;
    final gap = segmented ? _segmentGap : 0.0;
    return [
      for (var i = 0; i + 1 < edges.length; i++)
        _segment(
          start: edges[i],
          end: edges[i + 1],
          usable: usable,
          fraction: fraction,
          gap: gap,
          current:
              segmented && fraction >= edges[i] && fraction <= edges[i + 1],
          palette: palette,
          radii: radii,
        ),
    ];
  }

  Widget _segment({
    required double start,
    required double end,
    required double usable,
    required double fraction,
    required double gap,
    required bool current,
    required AppPalette palette,
    required AppRadii radii,
  }) {
    final left = start > 0 ? _thumbWidth / 2 + usable * start + gap / 2 : 0.0;
    final right = end < 1
        ? _thumbWidth / 2 + usable * end - gap / 2
        : usable + _thumbWidth;
    final width = (right - left).clamp(0.0, double.infinity);
    final filled = ((_thumbWidth / 2 + usable * fraction) - left).clamp(
      0.0,
      width,
    );

    return Positioned(
      left: left,
      width: width,
      child: ClipRRect(
        borderRadius: radii.pill,
        child: SizedBox(
          height: current ? _activeSegmentHeight : _trackHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: palette.shadeStrong),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: filled,
                child: ColoredBox(color: palette.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _markAt(
    AppSliderMark mark,
    double usable,
    AppPalette palette,
    AppRadii radii,
  ) {
    final center = _thumbWidth / 2 + usable * mark.fraction.clamp(0.0, 1.0);
    return switch (mark.kind) {
      AppSliderMarkKind.tick => Positioned(
        left: center - _tickSize.width / 2,
        child: Container(
          width: _tickSize.width,
          height: _tickSize.height,
          decoration: BoxDecoration(
            color: palette.ink3,
            borderRadius: radii.xs,
          ),
        ),
      ),
      AppSliderMarkKind.dot => Positioned(
        left: center - _dotSize / 2,
        top: _dotTop,
        child: Container(
          width: _dotSize,
          height: _dotSize,
          decoration: BoxDecoration(
            color: palette.ink,
            borderRadius: radii.pill,
          ),
        ),
      ),
    };
  }

  Widget _thumb(AppPalette palette, AppRadii radii) {
    final label = thumbLabel;
    final ring = Border.all(
      color: palette.sheet,
      width: 3,
      strokeAlign: BorderSide.strokeAlignOutside,
    );
    if (label == null) {
      return Container(
        width: thumbSize,
        height: thumbSize,
        decoration: BoxDecoration(
          color: palette.ink,
          borderRadius: radii.pill,
          border: ring,
        ),
      );
    }
    return Container(
      width: _labelThumb.width,
      height: _labelThumb.height,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: palette.ink,
        borderRadius: radii.pill,
        border: ring,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: AppTextStyles.meta.copyWith(
            fontWeight: FontWeight.w600,
            color: palette.onInk,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final fraction = value.clamp(0.0, 1.0);

    return Semantics(
      slider: true,
      enabled: _active,
      label: semanticsLabel,
      value: thumbLabel ?? _percent(fraction),
      increasedValue: _percent(fraction + _step),
      decreasedValue: _percent(fraction - _step),
      onIncrease: _active ? () => _emit(fraction + _step) : null,
      onDecrease: _active ? () => _emit(fraction - _step) : null,
      onTap: onThumbTap,
      child: Opacity(
        opacity: _active ? 1 : 0.38,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final usable = width - _thumbWidth;
            final thumbLeft = usable * fraction;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapUp: _active
                  ? (details) => _tap(details.localPosition, width)
                  : null,
              onHorizontalDragUpdate: _active
                  ? (details) => _seek(details.localPosition, width)
                  : null,
              child: SizedBox(
                height: _height,
                width: width,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    ..._track(usable, fraction, palette, context.tokens.radii),
                    for (final mark in marks)
                      _markAt(mark, usable, palette, context.tokens.radii),
                    Positioned(
                      left: thumbLeft,
                      child: _thumb(palette, context.tokens.radii),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
