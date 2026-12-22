import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

final class BookReadingInsets {
  const BookReadingInsets({
    required this.top,
    required this.bottom,
    required this.side,
  });

  factory BookReadingInsets.of(BuildContext context, double width) {
    final padding = MediaQuery.paddingOf(context);
    return BookReadingInsets(
      top: AppHeader.height + padding.top,
      bottom: _bottomGap + padding.bottom,
      side: math.max(AppSpacing.xl, (width - _contentWidth) / 2),
    );
  }

  static const _contentWidth = 720.0;
  static const _bottomGap = AppSpacing.xl4 + AppSpacing.xl2;

  final double top;
  final double bottom;
  final double side;
}
