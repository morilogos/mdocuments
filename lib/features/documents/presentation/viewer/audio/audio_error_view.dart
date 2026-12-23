import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class AudioErrorView extends StatelessWidget {
  const AudioErrorView({
    required this.onOpenExternally,
    required this.onBack,
    super.key,
  });

  static const _iconBox = 64.0;
  static const _maxWidth = 320.0;

  final VoidCallback onOpenExternally;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.md,
            children: [
              Container(
                width: _iconBox,
                height: _iconBox,
                decoration: BoxDecoration(
                  color: palette.shade,
                  borderRadius: context.tokens.radii.pill,
                ),
                child: Icon(AppIcons.audioOff, color: palette.ink2),
              ),
              AppText(
                l10n.audioErrorTitle,
                variant: AppTextVariant.title,
                textAlign: TextAlign.center,
              ),
              AppText(
                l10n.audioErrorBody,
                variant: AppTextVariant.body,
                color: palette.ink2,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTappable(
                semanticsLabel: l10n.videoOpenExternally,
                onPressed: onOpenExternally,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: palette.ink,
                    borderRadius: context.tokens.radii.pill,
                  ),
                  child: AppText(
                    l10n.videoOpenExternally,
                    variant: AppTextVariant.item,
                    color: palette.onInk,
                  ),
                ),
              ),
              AppTappable(
                semanticsLabel: l10n.videoBackToDocuments,
                onPressed: onBack,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: AppText(
                    l10n.videoBackToDocuments,
                    variant: AppTextVariant.label,
                    color: palette.ink2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
