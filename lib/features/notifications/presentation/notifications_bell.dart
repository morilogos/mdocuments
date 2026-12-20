import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/notifications_notifier.dart';
import 'notifications_screen.dart';

class NotificationsBellButton extends ConsumerWidget {
  const NotificationsBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final unread = ref.watch(hasUnreadNotificationsProvider);
    final paper = context.tokens.palette.paper;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AppIconButton(
          icon: AppIcons.bell,
          semanticsLabel: unread
              ? l10n.notificationsUnreadLabel
              : l10n.notificationsTitle,
          onPressed: () => Navigator.of(context).push(
            AppPageRoute<void>(builder: (_) => const NotificationsScreen()),
          ),
        ),
        if (unread)
          Positioned(
            top: 9,
            right: 9,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: paper, width: 2),
                ),
                child: const AppFreshDot(),
              ),
            ),
          ),
      ],
    );
  }
}
