import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/notifications_notifier.dart';
import '../data/notification_entry.dart';
import '../data/notification_inbox.dart';
import 'notification_moment.dart';
import 'notification_row.dart';
import 'notifications_empty_state.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final inbox =
        ref.watch(notificationsProvider).value ?? const NotificationInbox();
    final notifications = ref.read(notificationsProvider.notifier);

    return AppScaffold(
      header: AppHeader(
        title: l10n.notificationsTitle,
        backLabel: l10n.goBack,
        onBackTap: () => Navigator.of(context).maybePop(),
        actions: [
          if (inbox.hasUnread)
            AppIconButton(
              icon: AppIcons.checkCheck,
              semanticsLabel: l10n.notificationsMarkAllRead,
              onPressed: notifications.markAllRead,
            ),
          if (!inbox.isEmpty)
            AppIconButton(
              icon: AppIcons.trash2,
              semanticsLabel: l10n.notificationsClear,
              onPressed: notifications.clear,
            ),
        ],
      ),
      child: inbox.isEmpty
          ? const NotificationsEmptyState()
          : AppScrollArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppHeader.topInset(context) + AppSpacing.lg,
                  AppSpacing.lg,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
                ),
                child: _NotificationGroups(entries: inbox.entries),
              ),
            ),
    );
  }
}

class _NotificationGroups extends StatelessWidget {
  const _NotificationGroups({required this.entries});

  final List<NotificationEntry> entries;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final moment = NotificationMoment(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xl,
      children: [
        for (final (label, group) in moment.groups(entries, l10n))
          AppListGroup(
            label: label,
            children: [
              for (final entry in group)
                NotificationRow(
                  key: ValueKey(entry.id),
                  entry: entry,
                  moment: moment,
                ),
            ],
          ),
      ],
    );
  }
}
