import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'video_style.dart';

class VideoErrorView extends StatelessWidget {
  const VideoErrorView({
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
                decoration: VideoStyle.glassDecoration(
                  BorderRadius.circular(_iconBox),
                ),
                child: const Icon(AppIcons.videoOff, color: VideoStyle.ink),
              ),
              AppText(
                l10n.videoErrorTitle,
                variant: AppTextVariant.title,
                color: VideoStyle.ink,
                textAlign: TextAlign.center,
              ),
              AppText(
                l10n.videoErrorBody,
                variant: AppTextVariant.body,
                color: VideoStyle.inkMuted,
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
                    color: VideoStyle.ink,
                    borderRadius: BorderRadius.circular(_iconBox),
                  ),
                  child: AppText(
                    l10n.videoOpenExternally,
                    variant: AppTextVariant.item,
                    color: VideoStyle.background,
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
                    color: VideoStyle.inkMuted,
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
