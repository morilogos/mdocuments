import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/notifications/application/notifications_notifier.dart';
import 'package:reader_documents/features/notifications/data/notification_event.dart';
import 'package:reader_documents/features/notifications/data/notification_inbox.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime(2026, 12, 20, 12);

const _war = LibraryDocumentDownloaded(path: '/docs/war.pdf', name: 'War');
const _report = DocumentImported(path: '/docs/report.pdf', name: 'report.pdf');

void main() {
  group('NotificationInbox', () {
    test('a repeated event keeps its entry and read state', () {
      final inbox = const NotificationInbox()
          .post(const AppUpdateReady(), _now)
          .markAllRead()
          .post(const AppUpdateReady(), _now.add(const Duration(hours: 1)));

      expect(inbox.entries, hasLength(1));
      expect(inbox.hasUnread, isFalse);
    });

    test('an installed update replaces the ready-to-install entry', () {
      final inbox = const NotificationInbox()
          .post(const AppUpdateReady(), _now)
          .post(const AppUpdated(version: '1.0.8'), _now);

      expect(inbox.entries.single.event, const AppUpdated(version: '1.0.8'));
    });

    test('keeps the newest entries within capacity and lifetime', () {
      var inbox = const NotificationInbox();
      for (var i = 0; i < NotificationInbox.capacity + 5; i++) {
        inbox = inbox.post(
          DocumentImported(path: '/docs/$i.pdf', name: '$i.pdf'),
          _now.add(Duration(minutes: i)),
        );
      }
      expect(inbox.entries, hasLength(NotificationInbox.capacity));
      expect(inbox.entries.first.event.documentPath, '/docs/54.pdf');

      final later = _now.add(
        NotificationInbox.lifetime + const Duration(days: 1),
      );
      expect(inbox.pruned(later).isEmpty, isTrue);
    });

    test('forgets entries about removed documents', () {
      final inbox = const NotificationInbox()
          .post(_war, _now)
          .post(_report, _now)
          .post(const AppUpdateReady(), _now)
          .forgetDocuments(['/docs/war.pdf']);

      expect(inbox.entries.map((entry) => entry.event), [
        const AppUpdateReady(),
        _report,
      ]);
    });

    test('survives a JSON round trip', () {
      final inbox = const NotificationInbox()
          .post(_war, _now)
          .post(
            const DocumentImportFailed(
              name: 'scan.heic',
              failure: DocumentImportFailure.unsupportedFormat,
            ),
            _now,
          )
          .markAllRead()
          .post(const AppUpdated(version: '1.0.8'), _now);

      final restored = NotificationInbox.fromJson(inbox.toJson());

      expect(
        restored.entries.map((entry) => (entry.event, entry.read, entry.at)),
        inbox.entries.map((entry) => (entry.event, entry.read, entry.at)),
      );
    });
  });

  group('NotificationsNotifier', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('persists posts and read state across restarts', () async {
      final first = ProviderContainer();
      await first.read(notificationsProvider.notifier).post(_war);
      expect(first.read(hasUnreadNotificationsProvider), isTrue);
      first.dispose();

      final second = ProviderContainer();
      addTearDown(second.dispose);
      final inbox = await second.read(notificationsProvider.future);
      expect(inbox.entries.single.event, _war);

      await second.read(notificationsProvider.notifier).markAllRead();
      expect(second.read(hasUnreadNotificationsProvider), isFalse);
    });

    test('announces a new app version only after an update', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifications = container.read(notificationsProvider.notifier);

      expect(await notifications.noticeAppVersion('1.0.7'), isNull);
      expect(await notifications.noticeAppVersion('1.0.7'), isNull);
      expect(
        (await container.read(notificationsProvider.future)).isEmpty,
        isTrue,
      );

      expect(await notifications.noticeAppVersion('1.0.8'), '1.0.7');
      expect(
        container.read(notificationsProvider).requireValue.entries.single.event,
        const AppUpdated(version: '1.0.8'),
      );
    });
  });
}
