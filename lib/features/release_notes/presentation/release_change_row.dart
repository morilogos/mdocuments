import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

import '../data/release_notes.dart';
import 'release_notes_texts.dart';

class ReleaseChangeRow extends StatelessWidget {
  const ReleaseChangeRow({
    required this.change,
    this.compact = false,
    super.key,
  });

  static const _box = 40.0;
  static const _compactBox = 32.0;
  static const compactTextInset = _compactBox + AppSpacing.md;
  static const _icon = 20.0;
  static const _compactIcon = 18.0;

  final ReleaseChange change;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final palette = tokens.palette;
    final box = compact ? _compactBox : _box;

    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          Container(
            width: box,
            height: box,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.paper,
              borderRadius: tokens.radii.sm,
              border: Border.all(color: palette.rule),
            ),
            child: Icon(
              change.icon.data,
              size: compact ? _compactIcon : _icon,
              color: palette.ink,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                AppText(
                  change.title.resolve(context),
                  variant: AppTextVariant.item,
                ),
                AppText(change.body.resolve(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
