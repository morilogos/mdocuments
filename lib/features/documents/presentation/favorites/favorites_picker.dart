import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/documents_providers.dart';
import '../../data/models/document_file.dart';
import '../actions/document_commands.dart';

abstract final class FavoritesPicker {
  static Future<void> show(BuildContext context, WidgetRef ref) async {
    final picked = await AppSheet.showContent<Set<String>>(
      context: context,
      builder: (context, scrollController) =>
          _FavoritesPickerSheet(scrollController: scrollController),
    );
    if (picked == null || picked.isEmpty || !context.mounted) return;
    await DocumentCommands.toggleFavoriteMany(context, ref, picked);
  }
}

class _FavoritesPickerSheet extends ConsumerStatefulWidget {
  const _FavoritesPickerSheet({required this.scrollController});

  final ScrollController scrollController;

  @override
  ConsumerState<_FavoritesPickerSheet> createState() =>
      _FavoritesPickerSheetState();
}

class _FavoritesPickerSheetState extends ConsumerState<_FavoritesPickerSheet> {
  final Set<String> _picked = {};

  void _toggle(DocumentFile file) => setState(() {
    if (!_picked.remove(file.path)) _picked.add(file.path);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final candidates = ref.watch(favoriteCandidatesProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.favoritesPickAction,
                    style: AppTextStyles.title.copyWith(color: palette.ink),
                  ),
                ),
              ),
              if (_picked.isNotEmpty)
                Text(
                  '${_picked.length}',
                  style: AppTextStyles.meta.copyWith(color: palette.ink3),
                ),
            ],
          ),
          Flexible(
            child: SingleChildScrollView(
              controller: widget.scrollController,
              child: AppListGroup(
                children: [
                  for (final file in candidates)
                    _CandidateRow(
                      file: file,
                      picked: _picked.contains(file.path),
                      onTap: () => _toggle(file),
                    ),
                ],
              ),
            ),
          ),
          AppButton(
            prefix: const Icon(AppIcons.star),
            onPressed: _picked.isEmpty
                ? null
                : () => Navigator.of(context).pop({..._picked}),
            child: Text(l10n.favoriteSelected),
          ),
        ],
      ),
    );
  }
}

class _CandidateRow extends ConsumerWidget {
  const _CandidateRow({
    required this.file,
    required this.picked,
    required this.onTap,
  });

  final DocumentFile file;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Semantics(
    checked: picked,
    child: AppListRow(
      title: ref.watch(documentTitleProvider(file.path)) ?? file.name,
      subtitle:
          '${file.formatLabel} · ${DocumentFile.formatBytes(file.sizeBytes)}',
      subtitleMaxLines: 1,
      prefix: AppCheckbox(value: picked, onChanged: (_) => onTap()),
      onTap: onTap,
    ),
  );
}
