import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class NotificationsEmptyState extends StatelessWidget {
  const NotificationsEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.md,
          children: [
            const _StackedCards(),
            const SizedBox(height: AppSpacing.sm),
            AppText(
              l10n.notificationsEmptyTitle,
              variant: AppTextVariant.title,
              textAlign: TextAlign.center,
            ),
            AppText(
              l10n.notificationsEmptyBody,
              variant: AppTextVariant.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _StackedCards extends StatelessWidget {
  const _StackedCards();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 200,
      height: 120,
      child: Stack(
        children: [
          Positioned(
            left: 30,
            top: 10,
            child: Transform.rotate(
              angle: -0.1,
              child: const _Card(width: 140, height: 44),
            ),
          ),
          const Positioned(
            left: 24,
            top: 50,
            child: _Card(width: 152, height: 52, child: _NotificationSketch()),
          ),
        ],
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.width, required this.height, this.child});

  final double width;
  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.palette.sheet,
        borderRadius: tokens.radii.md,
        border: Border.all(color: tokens.palette.rule),
      ),
      child: child,
    );
  }
}

class _NotificationSketch extends StatelessWidget {
  const _NotificationSketch();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final palette = tokens.palette;
    return Row(
      spacing: AppSpacing.sm,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: palette.shade,
            borderRadius: tokens.radii.sm,
          ),
          child: Icon(AppIcons.bell, size: 15, color: palette.ink),
        ),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              _Line(widthFactor: 0.8, color: palette.ruleStrong),
              _Line(widthFactor: 0.55, color: palette.rule),
            ],
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.widthFactor, required this.color});

  final double widthFactor;
  final Color color;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: widthFactor,
    child: Container(
      height: 6,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    ),
  );
}
