import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

import 'video_style.dart';

class VideoScrubber extends StatefulWidget {
  const VideoScrubber({
    required this.fraction,
    required this.buffered,
    required this.onSeek,
    this.onPreview,
    this.semanticsLabel,
    this.color = VideoStyle.ink,
    this.trackColor = VideoStyle.track,
    this.bufferedColor = VideoStyle.buffered,
    super.key,
  });

  static const _height = 28.0;
  static const _track = 4.0;
  static const _thumb = 16.0;

  final double fraction;
  final double buffered;
  final ValueChanged<double> onSeek;
  final ValueChanged<double?>? onPreview;
  final String? semanticsLabel;
  final Color color;
  final Color trackColor;
  final Color bufferedColor;

  @override
  State<VideoScrubber> createState() => _VideoScrubberState();
}

class _VideoScrubberState extends State<VideoScrubber> {
  double? _dragging;

  double _fractionAt(Offset local, double width) =>
      width <= 0 ? 0 : (local.dx / width).clamp(0.0, 1.0);

  void _update(double? fraction) {
    setState(() => _dragging = fraction);
    widget.onPreview?.call(fraction);
  }

  void _finish() {
    final fraction = _dragging;
    _update(null);
    if (fraction != null) widget.onSeek(fraction);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final shown = _dragging ?? widget.fraction;
      return Semantics(
        slider: true,
        label: widget.semanticsLabel,
        value: '${(shown * 100).round()}%',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) =>
              widget.onSeek(_fractionAt(details.localPosition, width)),
          onHorizontalDragStart: (details) =>
              _update(_fractionAt(details.localPosition, width)),
          onHorizontalDragUpdate: (details) =>
              _update(_fractionAt(details.localPosition, width)),
          onHorizontalDragEnd: (_) => _finish(),
          onHorizontalDragCancel: () => _update(null),
          child: SizedBox(
            height: VideoScrubber._height,
            child: Stack(
              alignment: Alignment.centerLeft,
              clipBehavior: Clip.none,
              children: [
                _bar(context, width, widget.trackColor),
                _bar(
                  context,
                  width * widget.buffered.clamp(0.0, 1.0),
                  widget.bufferedColor,
                ),
                _bar(context, width * shown, widget.color),
                Positioned(
                  left: width * shown - VideoScrubber._thumb / 2,
                  child: Container(
                    width: VideoScrubber._thumb,
                    height: VideoScrubber._thumb,
                    decoration: BoxDecoration(
                      color: widget.color,
                      borderRadius: context.tokens.radii.pill,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _bar(BuildContext context, double width, Color color) => Container(
    width: width,
    height: VideoScrubber._track,
    decoration: BoxDecoration(
      color: color,
      borderRadius: context.tokens.radii.pill,
    ),
  );
}
