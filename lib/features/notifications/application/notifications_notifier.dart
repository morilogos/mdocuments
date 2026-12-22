import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/last_app_version_repository.dart';
import '../data/notification_event.dart';
import '../data/notification_inbox.dart';
import '../data/notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => const NotificationsRepository(),
);

final lastAppVersionRepositoryProvider = Provider<LastAppVersionRepository>(
  (ref) => const LastAppVersionRepository(),
);

class NotificationsNotifier extends AsyncNotifier<NotificationInbox> {
  @override
  Future<NotificationInbox> build() async {
    final repository = ref.read(notificationsRepositoryProvider);
    final stored = await repository.load() ?? const NotificationInbox();
    final inbox = stored.pruned(DateTime.now());
    if (!identical(inbox, stored)) await repository.save(inbox);
    return inbox;
  }

  Future<void> post(NotificationEvent event) =>
      _apply((inbox) => inbox.post(event, DateTime.now()));

  Future<void> markRead(String id) => _apply((inbox) => inbox.markRead(id));

  Future<void> markAllRead() => _apply((inbox) => inbox.markAllRead());

  Future<void> dismiss(String id) => _apply((inbox) => inbox.dismiss(id));

  Future<void> clear() => _apply((_) => const NotificationInbox());

  Future<void> forgetDocuments(Iterable<String> paths) =>
      _apply((inbox) => inbox.forgetDocuments(paths));

  Future<String?> noticeAppVersion(String version) async {
    if (version.isEmpty) return null;
    final versions = ref.read(lastAppVersionRepositoryProvider);
    final previous = await versions.load();
    if (previous == version) return null;
    await versions.save(version);
    if (previous == null) return null;
    await post(AppUpdated(version: version));
    return previous;
  }

  Future<void> _apply(
    NotificationInbox Function(NotificationInbox inbox) change,
  ) async {
    await future;
    final current = state.requireValue;
    final next = change(current);
    if (identical(next, current)) return;
    state = AsyncData(next);
    await ref.read(notificationsRepositoryProvider).save(next);
  }
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsNotifier, NotificationInbox>(
      NotificationsNotifier.new,
    );

final hasUnreadNotificationsProvider = Provider<bool>(
  (ref) => ref.watch(notificationsProvider).value?.hasUnread ?? false,
);
