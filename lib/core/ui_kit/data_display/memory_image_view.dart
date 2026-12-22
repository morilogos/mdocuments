import 'dart:typed_data';

import 'package:flutter/widgets.dart';

class AppMemoryImage extends StatelessWidget {
  const AppMemoryImage(
    this.bytes, {
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.errorBuilder,
    super.key,
  });

  final Uint8List bytes;
  final BoxFit fit;
  final Alignment alignment;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.hasBoundedWidth
          ? constraints.maxWidth
          : MediaQuery.sizeOf(context).width;
      final pixels = (width * MediaQuery.devicePixelRatioOf(context)).ceil();
      return Image(
        image: ResizeImage(
          MemoryImage(bytes),
          width: pixels,
          policy: ResizeImagePolicy.fit,
        ),
        fit: fit,
        alignment: alignment,
        gaplessPlayback: true,
        errorBuilder: errorBuilder,
      );
    },
  );
}
