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
    final actions = [
      _QuickAction(
        icon: AppIcons.upload,
        label: l10n.menuImportTile,
        caption: l10n.menuImportHint,
        onPressed: onImport,
      ),
      _QuickAction(
        icon: AppIcons.star,
        label: l10n.homeFavoritesTitle,
        caption: l10n.menuDocumentsCount(favorites),
        onPressed: onFavorites,
      ),
      _QuickAction(
        icon: AppIcons.download,
        label: l10n.libraryDownloadsTitle,
        caption: _downloadsCaption(l10n, ref),
        onPressed: onDownloads,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columnWidth =
            (constraints.maxWidth - AppSpacing.sm * (actions.length - 1)) /
            actions.length;
        final fitsColumns = _QuickActionMeasure(context)
            .fitsColumn(actions, columnWidth);
        if (!fitsColumns) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              for (final action in actions)
                _QuickActionTile(action: action, stacked: true),
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              for (final action in actions)
                Expanded(child: _QuickActionTile(action: action)),
            ],
          ),
        );
      },
    );
  }
}

class _QuickAction {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.caption,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final String? caption;
  final VoidCallback onPressed;

  String get semanticsLabel => caption == null ? label : '$label, $caption';
}

class _QuickActionMeasure {
  _QuickActionMeasure(BuildContext context)
    : _textScaler = MediaQuery.textScalerOf(context),
      _labelStyle = AppText.styleOf(context, AppTextVariant.label),
      _captionStyle = AppText.styleOf(context, AppTextVariant.meta);

  static final _whitespace = RegExp(r'\s+');

  final TextScaler _textScaler;
  final TextStyle _labelStyle;
  final TextStyle _captionStyle;

  bool fitsColumn(List<_QuickAction> actions, double columnWidth) {
    final content = columnWidth - _QuickActionTile.padding * 2;
    return actions.every(
      (action) =>
          _width(action.label, _labelStyle) <= content &&
          _longestWord(action.caption) <= content,
    );
  }

  double _longestWord(String? caption) {
    if (caption == null) return 0;
    var widest = 0.0;
    for (final word in caption.split(_whitespace)) {
      final width = _width(word, _captionStyle);
      if (width > widest) widest = width;
    }
    return widest;
  }

  double _width(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: _textScaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({required this.action, this.stacked = false});

  static const padding = AppSpacing.md;
  static const _radius = 16.0;
  static const _iconSize = 18.0;

  final _QuickAction action;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppTappable.builder(
      onPressed: action.onPressed,
      semanticsLabel: action.semanticsLabel,
      excludeChildSemantics: true,
      builder: (context, state) => AnimatedContainer(
        duration: tokens.motion.quick,
        padding: const EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: state.pressed
              ? tokens.palette.shadeStrong
              : tokens.palette.shade,
          borderRadius: tokens.radii.circular(_radius),
        ),
        child: stacked ? _row() : _column(),
      ),
    );
  }

  Widget _column() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.sm,
    children: [
      Icon(action.icon, size: _iconSize),
      _texts(),
    ],
  );

  Widget _row() => Row(
    spacing: AppSpacing.md,
    children: [
      Icon(action.icon, size: _iconSize),
      Expanded(child: _texts()),
    ],
  );

  Widget _texts() {
    final caption = action.caption;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          action.label,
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
    );
  }
}
