import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../contract/document_viewer_controller.dart';

abstract final class DocumentSectionsSheet {
  static Future<void> show({
    required BuildContext context,
    required DocumentSectionNavigation navigation,
  }) {
    final current = navigation.currentSection;
    return AppSheet.showContent<void>(
      context: context,
      builder: (sheetContext, scrollController) => _DocumentSections(
        sections: navigation.sections,
        current: current,
        scrollController: scrollController,
        onSelect: (index) {
          Navigator.of(sheetContext).pop();
          navigation.goToSection(index);
        },
      ),
    );
  }
}

class _DocumentSections extends StatelessWidget {
  const _DocumentSections({
    required this.sections,
    required this.current,
    required this.scrollController,
    required this.onSelect,
  });

  static const _rowExtent = 48.0;
  static const _maxDepth = 3;

  final List<DocumentSection> sections;
  final int? current;
  final ScrollController scrollController;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.tokens.palette;
    final minDepth = sections.map((section) => section.depth).reduce(math.min);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Semantics(
            header: true,
            child: Text(
              l10n.bookContents,
              style: AppTextStyles.title.copyWith(color: palette.ink),
            ),
          ),
        ),
        Flexible(
          child: ListView.builder(
            controller: scrollController,
            shrinkWrap: true,
            itemExtent: _rowExtent,
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.md,
            ),
            itemCount: sections.length,
            itemBuilder: (context, index) {
              final section = sections[index];
              final selected = index == current;
              final depth = (section.depth - minDepth).clamp(0, _maxDepth);
              return AppTappable(
                onPressed: () => onSelect(index),
                semanticsLabel: section.title,
                child: ColoredBox(
                  color: selected ? palette.shade : const Color(0x00000000),
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: AppSpacing.lg + depth * AppSpacing.lg,
                      right: AppSpacing.lg,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AppText(
                        section.title,
                        variant: depth == 0
                            ? AppTextVariant.item
                            : AppTextVariant.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
