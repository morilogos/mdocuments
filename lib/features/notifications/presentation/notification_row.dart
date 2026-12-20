import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/notifications_notifier.dart';
import '../data/notification_entry.dart';
import 'notification_actions.dart';
import 'notification_moment.dart';
import 'notification_texts.dart';

class NotificationRow extends ConsumerWidget {
  const NotificationRow({required this.entry, required this.moment, super.key});

  static const _iconSize = 36.0;

  final NotificationEntry entry;
  final NotificationMoment moment;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    await ref.read(notificationsProvider.notifier).markRead(entry.id);
    if (!context.mounted) return;
    await NotificationActions.run(context, ref, entry.event);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final palette = tokens.palette;
    final event = entry.event;
    final action = event.actionLabel(l10n);

    return Dismissible(
      key: ValueKey(entry.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) =>
          ref.read(notificationsProvider.notifier).dismiss(entry.id),
      background: _DismissBackground(label: l10n.notificationsDismiss),
      child: AppTappable(
        onPressed: () => _open(context, ref),
        child: ColoredBox(
          color: palette.sheet,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.md,
              children: [
                Container(
                  width: _iconSize,
                  height: _iconSize,
                  decoration: BoxDecoration(
                    color: palette.shade,
                    borderRadius: tokens.radii.sm,
                  ),
                  child: Icon(event.icon, size: 18, color: palette.ink),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.sm,
                        children: [
                          Expanded(
                            child: AppText(
                              event.title(l10n),
                              variant: AppTextVariant.item,
                            ),
                          ),
                          AppText(
                            moment.label(entry.at, l10n),
                            variant: AppTextVariant.meta,
                          ),
                        ],
                      ),
                      AppText(
                        event.body(l10n),
                        variant: AppTextVariant.caption,
                        maxLines: 3,
                      ),
                      if (action != null)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: AppButton(
                            size: AppButtonSize.sm,
                            mainAxisSize: MainAxisSize.min,
                            onPressed: () => _open(context, ref),
                            child: Text(action),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(
                  width: AppFreshDot.size,
                  child: entry.read
                      ? null
                      : const Padding(
                          padding: EdgeInsets.only(top: AppSpacing.xs),
                          child: AppFreshDot(),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DismissBackground extends StatelessWidget {
  const _DismissBackground({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    return ColoredBox(
      color: palette.ink,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: AppSpacing.sm,
          children: [
            Icon(AppIcons.trash2, size: 18, color: palette.onInk),
            AppText(label, variant: AppTextVariant.label, color: palette.onInk),
          ],
        ),
      ),
    );
  }
}
