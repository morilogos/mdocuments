import 'package:reader_documents/core/storage/json_global_store.dart';

import 'notification_inbox.dart';

class NotificationsRepository extends JsonGlobalStore<NotificationInbox> {
  const NotificationsRepository();

  @override
  String get key => 'notifications.inbox';

  @override
  Object? encode(NotificationInbox value) => value.toJson();

  @override
  NotificationInbox decode(Object? json) => NotificationInbox.fromJson(json);
}
