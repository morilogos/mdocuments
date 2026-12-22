import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/home/presentation/continue_reading/home_continue_reading_section.dart';
import 'package:reader_documents/features/home/presentation/recent/home_recent_section.dart';
import 'package:reader_documents/features/home/presentation/tags/home_tags_section.dart';

import 'home_welcome_state.dart';
import 'home_link_cards.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _gutter = EdgeInsets.symmetric(horizontal: AppSpacing.lg);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentsProvider);
    final history = ref.watch(recentlyOpenedProvider);
    final recent = ref.watch(recentDocumentsProvider);
    final hasDocuments = switch (documents) {
      AsyncData(value: final files) => files.isNotEmpty,
      _ => false,
    };
    final noHistory = switch ((history, recent)) {
      (AsyncData(), AsyncData(value: final files)) => files.isEmpty,
      _ => false,
    };
    final showWelcome =
        (documents is AsyncData && !hasDocuments) ||
        (hasDocuments && noHistory);
    final top = AppHeader.topInset(context) + AppSpacing.sm;
    final bottom = AppBottomNav.bottomInset(context) + AppSpacing.lg;

    return AppScrollArea(
      child: Padding(
        padding: EdgeInsets.only(top: top, bottom: bottom),
        child: showWelcome
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HomeWelcomeState(hasDocuments: hasDocuments),
                  const Padding(
                    padding: _gutter,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.sm,
                      children: [
                        HomeAboutCard(),
                        HomeAppearanceCard(),
                        HomeWhatsNewCard(),
                      ],
                    ),
                  ),
                ],
              )
            : const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [
                  Padding(
                    padding: _gutter,
                    child: HomeContinueReadingSection(),
                  ),
                  HomeRecentSection(),
                  Padding(padding: _gutter, child: HomeTagsSection()),
                ],
              ),
      ),
    );
  }
}
