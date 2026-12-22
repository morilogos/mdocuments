import 'package:flutter/widgets.dart';

import '../controls/checkbox.dart';
import '../controls/icon_button.dart';
import '../feedback/progress.dart';
import '../primitives/motion.dart';
import '../primitives/tappable.dart';
import '../theme/app_tokens.dart';
import '../tokens/app_icons.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import 'badge.dart';
import 'text.dart';

final class AppPageRatio {
  const AppPageRatio._();

  static const widthToHeight = 1 / 1.414;
}

class AppPageThumbnail extends StatelessWidget {
  const AppPageThumbnail({
    this.image,
    this.format,
    this.progress,
    this.favorite = false,
    this.read = false,
    this.selected,
    this.scanned = false,
    this.borderRadius,
    this.fill = false,
    this.heroTag,
    super.key,
  });

  final Widget? image;
  final String? format;
  final double? progress;
  final bool favorite;
  final bool read;
  final bool? selected;
  final bool scanned;
  final BorderRadius? borderRadius;
  final bool fill;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final borderRadius = this.borderRadius ?? context.tokens.radii.sm;
    final format = this.format;
    final progress = this.progress;
    final selected = this.selected;
    final isSelected = selected ?? false;

    final sheet = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: Border.all(
          color: isSelected ? palette.ink : palette.rule,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: scanned ? palette.shade : palette.sheet),
            const _PagePlaceholder(),
            ?image,
            if (format != null)
              Positioned(
                left: 6,
                top: 6,
                child: AppBadge(
                  variant: AppBadgeVariant.outline,
                  child: Text(format.toUpperCase()),
                ),
              ),
            if (selected != null)
              Positioned(
                right: 6,
                top: 6,
                child: AppPop(
                  active: selected,
                  child: AppCheckMark(checked: selected, round: true, size: 20),
                ),
              )
            else
              Positioned(
                right: 4,
                top: 4,
                child: Row(
                  spacing: 4,
                  children: [
                    AppPop(
                      active: read,
                      child: read
                          ? const _StateBadge(AppIcons.bookCheck)
                          : const SizedBox.shrink(),
                    ),
                    AppPop(
                      active: favorite,
                      child: favorite
                          ? const _StateBadge(AppIcons.star)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            if (progress != null && !read)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: AppProgress(value: progress, height: 3),
              ),
          ],
        ),
      ),
    );
    final hero = AppHero(tag: heroTag, child: sheet);
    return fill
        ? hero
        : AspectRatio(aspectRatio: AppPageRatio.widthToHeight, child: hero);
  }
}

class _StateBadge extends StatelessWidget {
  const _StateBadge(this.icon);

  static const _size = 26.0;

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: palette.sheet,
        shape: BoxShape.circle,
        border: Border.all(color: palette.rule),
      ),
      child: Icon(icon, size: 14, color: palette.ink),
    );
  }
}

class _PagePlaceholder extends StatelessWidget {
  const _PagePlaceholder();

  static const _widths = [0.62, 1, 1, 0.84, 0.46, 1, 1, 0.84, 1, 0.46];

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth * 0.76;
        final height = constraints.maxHeight;
        final headLine = (height * 0.035).clamp(1.5, 5.0);
        final bodyLine = (height * 0.022).clamp(1.0, 3.0);
        return Padding(
          padding: EdgeInsets.fromLTRB(
            constraints.maxWidth * 0.12,
            constraints.maxHeight * 0.12,
            constraints.maxWidth * 0.12,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: constraints.maxHeight * 0.03,
            children: [
              for (final (index, factor) in _widths.indexed)
                Container(
                  width: width * factor,
                  height: index == 0 ? headLine : bodyLine,
                  decoration: BoxDecoration(
                    color: index == 0
                        ? palette.ruleStrong
                        : palette.shadeStrong,
                    borderRadius: BorderRadius.circular(bodyLine),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class AppFreshDot extends StatelessWidget {
  const AppFreshDot({super.key});

  static const size = 8.0;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: context.tokens.palette.ink,
      shape: BoxShape.circle,
    ),
  );
}

class _DocumentTitle extends StatelessWidget {
  const _DocumentTitle(
    this.title, {
    required this.fresh,
    required this.maxLines,
  });

  final String title;
  final bool fresh;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final text = AppText(
      title,
      variant: AppTextVariant.item,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
    if (!fresh) return text;
    final style = AppTextStyles.item;
    final line = MediaQuery.textScalerOf(context)
        .scale(style.fontSize! * style.height!);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Padding(
          padding: EdgeInsets.only(top: (line - AppFreshDot.size) / 2),
          child: const AppFreshDot(),
        ),
        Flexible(child: text),
      ],
    );
  }
}

class AppDocumentCard extends StatelessWidget {
  const AppDocumentCard({
    required this.title,
    required this.meta,
    this.format,
    this.thumbnail,
    this.heroTag,
    this.progress,
    this.favorite = false,
    this.read = false,
    this.fresh = false,
    this.selected,
    this.scanned = false,
    this.onTap,
    this.onLongPress,
    this.semanticsHint,
    super.key,
  });

  final String title;
  final String meta;
  final String? format;
  final Widget? thumbnail;
  final Object? heroTag;
  final double? progress;
  final bool favorite;
  final bool read;
  final bool fresh;
  final bool? selected;
  final bool scanned;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticsHint;

  @override
  Widget build(BuildContext context) => AppTappable(
    onPressed: onTap,
    onLongPress: onLongPress,
    selected: selected ?? false,
    semanticsHint: semanticsHint,
    pressedOpacity: 0.8,
    pressedScale: 0.97,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        AppPageThumbnail(
          image: thumbnail,
          heroTag: heroTag,
          format: format,
          progress: progress,
          favorite: favorite,
          read: read,
          selected: selected,
          scanned: scanned,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            _DocumentTitle(title, fresh: fresh, maxLines: 2),
            AppText(
              meta,
              variant: AppTextVariant.meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ],
    ),
  );
}

class AppDocumentRow extends StatelessWidget {
  const AppDocumentRow({
    required this.title,
    required this.meta,
    this.format,
    this.thumbnail,
    this.heroTag,
    this.progress,
    this.favorite = false,
    this.read = false,
    this.fresh = false,
    this.selected,
    this.scanned = false,
    this.onTap,
    this.onLongPress,
    this.onMore,
    this.moreLabel,
    this.semanticsHint,
    super.key,
  });

  static const thumbWidth = 42.0;
  static const minHeight = 76.0;
  static const padding = EdgeInsets.fromLTRB(
    AppSpacing.lg,
    AppSpacing.sm,
    AppSpacing.sm,
    AppSpacing.sm,
  );
  static const dividerIndent = AppSpacing.lg + thumbWidth + AppSpacing.md;

  final String title;
  final String meta;
  final String? format;
  final Widget? thumbnail;
  final Object? heroTag;
  final double? progress;
  final bool favorite;
  final bool read;
  final bool fresh;
  final bool? selected;
  final bool scanned;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMore;
  final String? moreLabel;
  final String? semanticsHint;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final palette = tokens.palette;
    final selected = this.selected;
    final format = this.format;
    final progress = this.progress;
    final onMore = this.onMore;

    return AppTappable(
      onPressed: onTap,
      onLongPress: onLongPress,
      selected: selected ?? false,
      semanticsHint: semanticsHint,
      pressedOpacity: 0.8,
      child: AnimatedContainer(
        duration: tokens.motion.quick,
        constraints: const BoxConstraints(minHeight: minHeight),
        padding: padding,
        color: selected ?? false ? palette.shade : const Color(0x00000000),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            if (selected != null)
              AppCheckMark(checked: selected, round: true, size: 20),
            SizedBox(
              width: thumbWidth,
              child: AppPageThumbnail(
                image: thumbnail,
                heroTag: heroTag,
                scanned: scanned,
                borderRadius: context.tokens.radii.xs,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  _DocumentTitle(title, fresh: fresh, maxLines: 1),
                  Row(
                    spacing: 6,
                    children: [
                      if (format != null)
                        AppBadge(
                          variant: AppBadgeVariant.outline,
                          child: Text(format.toUpperCase()),
                        ),
                      if (read)
                        Icon(AppIcons.bookCheck, size: 12, color: palette.ink),
                      if (favorite)
                        Icon(AppIcons.star, size: 12, color: palette.ink),
                      Flexible(
                        child: AppText(
                          meta,
                          variant: AppTextVariant.meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (progress != null && !read)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 160),
                        child: AppProgress(value: progress, height: 3),
                      ),
                    ),
                ],
              ),
            ),
            if (onMore != null && selected == null)
              AppIconButton(
                icon: AppIcons.ellipsisVertical,
                onPressed: onMore,
                semanticsLabel: moreLabel,
              ),
          ],
        ),
      ),
    );
  }
}

class AppContinueReadingCard extends StatelessWidget {
  const AppContinueReadingCard({
    required this.overline,
    required this.title,
    required this.meta,
    this.progress,
    this.thumbnail,
    this.heroTag,
    this.onTap,
    super.key,
  });

  static const _thumbWidth = 72.0;

  final String overline;
  final String title;
  final String meta;
  final double? progress;
  final Widget? thumbnail;
  final Object? heroTag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final progress = this.progress;
    return AppTappable(
      onPressed: onTap,
      pressedOpacity: 0.85,
      pressedScale: 0.97,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: palette.sheet,
          borderRadius: context.tokens.radii.md,
          border: Border.all(color: palette.rule),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              SizedBox(
                width: _thumbWidth,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: AppPageThumbnail(
                    image: thumbnail,
                    heroTag: heroTag,
                    borderRadius: context.tokens.radii.xs,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    AppText(overline, variant: AppTextVariant.overline),
                    AppText(
                      title,
                      variant: AppTextVariant.item,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    AppText(meta, variant: AppTextVariant.meta),
                    const Spacer(),
                    if (progress != null)
                      Row(
                        spacing: AppSpacing.md,
                        children: [
                          Expanded(child: AppProgress(value: progress)),
                          Text(
                            '${(progress.clamp(0.0, 1.0) * 100).round()}%',
                            style: AppTextStyles.meta.copyWith(
                              color: palette.ink2,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
