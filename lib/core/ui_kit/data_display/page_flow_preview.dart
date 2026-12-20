import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';
import '../tokens/app_palette.dart';
import '../tokens/app_radius.dart';

class AppPageFlowPreview extends StatelessWidget {
  const AppPageFlowPreview({required this.axis, super.key});

  final Axis axis;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ClipRRect(
      borderRadius: tokens.radii.sm,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: tokens.radii.sm,
          border: Border.all(color: tokens.palette.rule),
        ),
        child: ColoredBox(
          color: tokens.palette.shade,
          child: LayoutBuilder(
            builder: (context, constraints) => _PageFlowScene(
              axis: axis,
              unit: constraints.maxWidth / 24,
              radii: tokens.radii,
              palette: tokens.palette,
            ),
          ),
        ),
      ),
    );
  }
}

class _PageFlowScene extends StatelessWidget {
  const _PageFlowScene({
    required this.axis,
    required this.unit,
    required this.radii,
    required this.palette,
  });

  static const _lines = [0.7, 1.0, 1.0, 0.85];

  final Axis axis;
  final double unit;
  final AppRadii radii;
  final AppPalette palette;

  Widget _page({required bool faded}) => Container(
    width: unit * 9,
    height: unit * 12,
    padding: EdgeInsets.all(unit * 1.2),
    decoration: BoxDecoration(
      color: palette.paper.withValues(alpha: faded ? 0.6 : 1),
      borderRadius: radii.circular(unit * 0.6),
      border: Border.all(color: palette.rule),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: unit * 0.8,
      children: [
        for (final width in _lines)
          FractionallySizedBox(
            widthFactor: width,
            child: Container(
              height: unit * 0.7,
              decoration: BoxDecoration(
                color: faded ? palette.shade : palette.shadeStrong,
                borderRadius: radii.circular(unit * 0.35),
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => OverflowBox(
    maxWidth: double.infinity,
    maxHeight: double.infinity,
    child: Flex(
      direction: axis,
      mainAxisSize: MainAxisSize.min,
      spacing: unit * 1.2,
      children: [_page(faded: true), _page(faded: false), _page(faded: true)],
    ),
  );
}
