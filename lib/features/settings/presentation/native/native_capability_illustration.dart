import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/native_capabilities.dart';

class NativeCapabilityIllustration extends StatelessWidget {
  const NativeCapabilityIllustration({
    required this.capability,
    this.dimmed = false,
    super.key,
  });

  static const height = 148.0;
  static const _dimmedOpacity = 0.4;

  final NativeCapability capability;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return ExcludeSemantics(
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: palette.shade,
          borderRadius: context.tokens.radii.sm,
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Opacity(
          opacity: dimmed ? _dimmedOpacity : 1,
          child: FittedBox(fit: BoxFit.scaleDown, child: _scene()),
        ),
      ),
    );
  }

  Widget _scene() => switch (capability) {
    NativeCapability.continueReadingTile => const _QuickSettingsScene(),
    NativeCapability.tileQuickAdd => const _AddDialogScene(
      preview: _ReadingTile(wide: true),
    ),
    NativeCapability.homeScreenWidget => const _HomeScreenScene(),
    NativeCapability.widgetPin => const _AddDialogScene(
      preview: _MiniWidget(scale: 0.8),
    ),
    NativeCapability.appShortcuts => const _ShortcutsScene(),
    NativeCapability.openWith => const _OpenWithScene(),
    NativeCapability.shareTarget => const _ShareScene(),
    NativeCapability.playUpdates => const _UpdateScene(),
  };
}

class _QuickSettingsScene extends StatelessWidget {
  const _QuickSettingsScene();

  @override
  Widget build(BuildContext context) => const Column(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.sm,
    children: [
      _Bar(width: 28, height: 4),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [_IdleTile(), _ReadingTile()],
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [_IdleTile(), _IdleTile()],
      ),
    ],
  );
}

class _AddDialogScene extends StatelessWidget {
  const _AddDialogScene({required this.preview});

  final Widget preview;

  @override
  Widget build(BuildContext context) => _Panel(
    width: 220,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.sm,
      children: [
        const _Bar(width: 96),
        preview,
        const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: AppSpacing.xs,
          children: [
            _Capsule(width: 44),
            _Capsule(width: 56, filled: true, icon: AppIcons.plus),
          ],
        ),
      ],
    ),
  );
}

class _HomeScreenScene extends StatelessWidget {
  const _HomeScreenScene();

  @override
  Widget build(BuildContext context) => const Column(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.md,
    children: [
      _MiniWidget(scale: 1),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.lg,
        children: [_AppDot(), _AppDot(), _AppDot(), _AppDot()],
      ),
    ],
  );
}

class _ShortcutsScene extends StatelessWidget {
  const _ShortcutsScene();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: AppSpacing.sm,
    children: [
      AppBrandMark(size: 44, borderRadius: context.tokens.radii.sm),
      const _Panel(
        width: 168,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.sm,
          children: [
            _ShortcutRow(width: 92),
            _ShortcutRow(width: 72),
            _ShortcutRow(width: 84),
          ],
        ),
      ),
    ],
  );
}

class _OpenWithScene extends StatelessWidget {
  const _OpenWithScene();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.sm,
      children: [
        const _FileChip(),
        _Panel(
          width: 220,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.sm,
            children: [
              const _Bar(width: 84),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _AppDot(),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: tokens.radii.sm,
                      border: Border.all(color: tokens.palette.ink, width: 2),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: AppBrandMark(
                        size: 32,
                        borderRadius: tokens.radii.xs,
                      ),
                    ),
                  ),
                  const _AppDot(),
                  const _AppDot(),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ShareScene extends StatelessWidget {
  const _ShareScene();

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.md,
      children: [
        const _Panel(
          width: 64,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xs,
            children: [Icon(AppIcons.fileText, size: 28), _Bar(width: 36)],
          ),
        ),
        Icon(AppIcons.send, size: 22, color: palette.ink2),
        AppBrandMark(size: 56, borderRadius: context.tokens.radii.md),
        Icon(AppIcons.arrowRight, size: 22, color: palette.ink2),
        const _Panel(
          width: 64,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xs,
            children: [Icon(AppIcons.library, size: 28), _Bar(width: 36)],
          ),
        ),
      ],
    );
  }
}

class _UpdateScene extends StatelessWidget {
  const _UpdateScene();

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return _Panel(
      width: 240,
      child: Row(
        spacing: AppSpacing.md,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: palette.shade,
              borderRadius: context.tokens.radii.pill,
            ),
            child: Icon(AppIcons.download, size: 18, color: palette.ink),
          ),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [_Bar(width: 88), _Progress(value: 0.64)],
            ),
          ),
          const _Capsule(width: 40, filled: true, icon: AppIcons.rotateCw),
        ],
      ),
    );
  }
}

class _ReadingTile extends StatelessWidget {
  const _ReadingTile({this.wide = false});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return Container(
      width: wide ? 168 : 132,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.ink,
        borderRadius: context.tokens.radii.pill,
      ),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          Icon(AppIcons.bookOpen, size: 16, color: palette.onInk),
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.continueReadingTileShortLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.meta.copyWith(color: palette.onInk),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdleTile extends StatelessWidget {
  const _IdleTile();

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return Container(
      width: 132,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.sheet,
        borderRadius: context.tokens.radii.pill,
      ),
      child: const Row(
        spacing: AppSpacing.sm,
        children: [_Dot(size: 16), _Bar(width: 56)],
      ),
    );
  }
}

class _MiniWidget extends StatelessWidget {
  const _MiniWidget({required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return Container(
      width: 196 * scale,
      height: 84 * scale,
      padding: EdgeInsets.all(10 * scale),
      decoration: BoxDecoration(
        color: palette.sheet,
        borderRadius: context.tokens.radii.lg * scale,
        border: Border.all(color: palette.rule),
      ),
      child: Row(
        spacing: 10 * scale,
        children: [
          Container(
            width: 44 * scale,
            decoration: BoxDecoration(
              color: palette.ink2,
              borderRadius: context.tokens.radii.xs * scale,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6 * scale,
              children: [
                _Bar(width: 84 * scale, strong: true),
                _Bar(width: 56 * scale),
                const Spacer(),
                const _Progress(value: 0.32),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpacing.sm,
    children: [
      Icon(AppIcons.fileText, size: 16, color: context.tokens.palette.ink2),
      _Bar(width: width),
    ],
  );
}

class _FileChip extends StatelessWidget {
  const _FileChip();

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: palette.sheet,
        borderRadius: context.tokens.radii.xs,
        border: Border.all(color: palette.rule),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xs,
        children: [
          Icon(AppIcons.file, size: 14, color: palette.ink2),
          const _Bar(width: 48),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return Container(
      width: width,
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: palette.sheet,
        borderRadius: context.tokens.radii.md,
        border: Border.all(color: palette.rule),
      ),
      child: IconTheme.merge(
        data: IconThemeData(color: palette.ink2),
        child: child,
      ),
    );
  }
}

class _Capsule extends StatelessWidget {
  const _Capsule({required this.width, this.filled = false, this.icon});

  final double width;
  final bool filled;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final icon = this.icon;
    return Container(
      width: width,
      height: 24,
      decoration: BoxDecoration(
        color: filled ? palette.ink : palette.shade,
        borderRadius: context.tokens.radii.pill,
      ),
      child: icon == null
          ? null
          : Icon(icon, size: 14, color: filled ? palette.onInk : palette.ink),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return ClipRRect(
      borderRadius: context.tokens.radii.xs,
      child: SizedBox(
        height: 4,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: palette.rule),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: ColoredBox(color: palette.ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.width, this.height = 6, this.strong = false});

  final double width;
  final double height;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: strong ? palette.ink2 : palette.ruleStrong,
        borderRadius: context.tokens.radii.pill,
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: context.tokens.palette.ruleStrong,
      borderRadius: context.tokens.radii.pill,
    ),
  );
}

class _AppDot extends StatelessWidget {
  const _AppDot();

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    decoration: BoxDecoration(
      color: context.tokens.palette.ruleStrong,
      borderRadius: context.tokens.radii.sm,
    ),
  );
}
