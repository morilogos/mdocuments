import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/library/application/library_downloads_notifier.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

class SideMenuQuickActions extends ConsumerWidget {
  const SideMenuQuickActions({
    required this.onImport,
    required this.onFavorites,
    required this.onDownloads,
    super.key,
  });

  final VoidCallback onImport;
  final VoidCallback onFavorites;
  final VoidCallback onDownloads;

  String? _downloadsCaption(AppLocalizations l10n, WidgetRef ref) {
    final active = ref.watch(activeLibraryDownloadsProvider);
    if (active > 0) return l10n.menuDownloadsTileActive(active);
    final empty = ref.watch(
      libraryDownloadsProvider.select((downloads) => downloads.isEmpty),
    );
    return empty ? l10n.libraryDownloadsEmpty : null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final favorites = ref.watch(favoriteDocumentsProvider).value?.length ?? 0;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          for (final tile in [
            _QuickActionTile(
              icon: AppIcons.upload,
              label: l10n.menuImportTile,
              caption: l10n.menuImportHint,
              onPressed: onImport,
            ),
            _QuickActionTile(
              icon: AppIcons.star,
              label: l10n.homeFavoritesTitle,
              caption: l10n.menuDocumentsCount(favorites),
              onPressed: onFavorites,
            ),
            _QuickActionTile(
              icon: AppIcons.download,
              label: l10n.libraryDownloadsTitle,
              caption: _downloadsCaption(l10n, ref),
              onPressed: onDownloads,
            ),
          ])
            Expanded(child: tile),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.caption,
    required this.onPressed,
  });

  static const _radius = 16.0;
  static const _iconSize = 18.0;

  final IconData icon;
  final String label;
  final String? caption;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final caption = this.caption;
    return AppTappable.builder(
      onPressed: onPressed,
      semanticsLabel: caption == null ? label : '$label, $caption',
      excludeChildSemantics: true,
      builder: (context, state) => AnimatedContainer(
        duration: tokens.motion.quick,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: state.pressed
              ? tokens.palette.shadeStrong
              : tokens.palette.shade,
          borderRadius: tokens.radii.circular(_radius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Icon(icon, size: _iconSize),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  label,
                  variant: AppTextVariant.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (caption != null)
                  AppText(
                    caption,
                    variant: AppTextVariant.meta,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
