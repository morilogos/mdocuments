import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/list/document_mini_thumbnail.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class ContinueReadingMenuCard extends ConsumerWidget {
  const ContinueReadingMenuCard({required this.onOpen, super.key});

  static const _thumbWidth = 44.0;
  static const _radius = 20.0;
  static const _progressHeight = 3.0;
  static const _inset = 14.0;
  static const _lineGap = 6.0;

  final ValueChanged<DocumentFile> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(mostRecentDocumentProvider).value;
    if (file == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final palette = tokens.palette;
    final title = ref.watch(documentTitleProvider(file.path)) ?? file.name;
    final progress = ref.watch(readingFractionProvider(file.path));
    final dim = palette.onInk.withValues(alpha: 0.7);

    return AppTappable(
      onPressed: () => onOpen(file),
      semanticsLabel: '${l10n.homeContinueReadingTitle}: $title',
      excludeChildSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(_inset),
        decoration: BoxDecoration(
          color: palette.ink,
          borderRadius: tokens.radii.circular(_radius),
        ),
        child: Row(
          spacing: _inset,
          children: [
            DocumentMiniThumbnail(file: file, width: _thumbWidth),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: _lineGap,
                children: [
                  AppText(
                    l10n.homeContinueReadingTitle,
                    variant: AppTextVariant.overline,
                    color: dim,
                  ),
                  AppText(
                    title,
                    variant: AppTextVariant.item,
                    color: palette.onInk,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (progress == null)
                    AppText(
                      file.formatLabel,
                      variant: AppTextVariant.meta,
                      color: dim,
                    )
                  else
                    Row(
                      spacing: AppSpacing.sm,
                      children: [
                        Expanded(
                          child: AppProgress(
                            value: progress,
                            height: _progressHeight,
                            fillColor: palette.onInk,
                            trackColor: palette.onInk.withValues(alpha: 0.2),
                          ),
                        ),
                        AppText(
                          '${(progress * 100).round()}%',
                          variant: AppTextVariant.meta,
                          color: dim,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
