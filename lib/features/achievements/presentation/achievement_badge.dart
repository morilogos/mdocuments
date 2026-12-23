import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

class AchievementBadge extends StatelessWidget {
  const AchievementBadge({
    required this.icon,
    required this.unlocked,
    this.size = 44,
    super.key,
  });

  final IconData icon;
  final bool unlocked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: context.tokens.radii.pill,
        color: unlocked ? palette.ink : palette.shade,
      ),
      child: Icon(
        icon,
        size: size * 0.45,
        color: unlocked ? palette.onInk : palette.ink3,
      ),
    );
  }
}

class AchievementRankPips extends StatelessWidget {
  const AchievementRankPips({
    required this.reached,
    required this.total,
    super.key,
  });

  static const _width = 14.0;
  static const _height = 4.0;

  final int reached;
  final int total;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 3,
      children: [
        for (var index = 0; index < total; index++)
          Container(
            width: _width,
            height: _height,
            decoration: BoxDecoration(
              color: index < reached ? palette.ink : palette.shadeStrong,
              borderRadius: context.tokens.radii.pill,
            ),
          ),
      ],
    );
  }
}
