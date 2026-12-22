import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

/// Keeps both library previews and the viewer inside a bounded decode size.
abstract final class ImageDocumentSource {
  static ResizeImage viewer(String path, GraphicsMode graphics) =>
      _resized(path, graphics == GraphicsMode.quality ? 3072 : 2048);

  static ResizeImage thumbnail(
    String path,
    GraphicsMode graphics, {
    required bool preview,
  }) => _resized(
    path,
    preview ? (graphics == GraphicsMode.quality ? 384 : 256) : 96,
  );

  static ResizeImage _resized(String path, int maxPixels) => ResizeImage(
    FileImage(File(path)),
    width: maxPixels,
    height: maxPixels,
    policy: ResizeImagePolicy.fit,
  );
}
