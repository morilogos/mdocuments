import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/config/app_brand.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/settings/presentation/menu/theme_mode_switcher.dart';

class SideMenuHeader extends StatelessWidget {
  const SideMenuHeader({super.key});

  static const _markSize = 44.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.lg,
      AppSpacing.md,
      AppSpacing.md,
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.md,
          children: [
            const AppBrandMark(size: _markSize),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                const AppText(
                  AppBrand.name,
                  variant: AppTextVariant.item,
                  maxLines: 1,
                ),
                AppText(
                  'v${AppBrand.version}',
                  variant: AppTextVariant.meta,
                  maxLines: 1,
                ),
              ],
            ),
          ],
        ),
        const ThemeModeSwitcher(),
      ],
    ),
  );
}
