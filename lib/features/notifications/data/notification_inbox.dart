import 'notification_entry.dart';
import 'notification_event.dart';

class NotificationInbox {
  const NotificationInbox([this.entries = const []]);

  static const capacity = 50;
  static const lifetime = Duration(days: 30);

  final List<NotificationEntry> entries;

  bool get isEmpty => entries.isEmpty;

  bool get hasUnread => entries.any((entry) => !entry.read);

  NotificationInbox post(NotificationEvent event, DateTime now) {
    final same = entries.where(
      (entry) => entry.event.dedupeKey == event.dedupeKey,
    );
    if (same.any((entry) => entry.event == event)) return this;
    final entry = NotificationEntry(
      id: '${now.microsecondsSinceEpoch}-${event.kind}',
      event: event,
      at: now,
    );
    return NotificationInbox(
      [
        entry,
        ...entries.where((other) => other.event.dedupeKey != event.dedupeKey),
      ].take(capacity).toList(),
    );
  }

  NotificationInbox pruned(DateTime now) =>
      _where((entry) => now.difference(entry.at) < lifetime);

  NotificationInbox markRead(String id) => NotificationInbox([
    for (final entry in entries) entry.id == id ? entry.markedRead() : entry,
  ]);

  NotificationInbox markAllRead() =>
      NotificationInbox([for (final entry in entries) entry.markedRead()]);

  NotificationInbox dismiss(String id) => _where((entry) => entry.id != id);

  NotificationInbox forgetDocuments(Iterable<String> paths) {
    final removed = paths.toSet();
    return _where((entry) => !removed.contains(entry.event.documentPath));
  }

  NotificationInbox _where(bool Function(NotificationEntry entry) keep) {
    final kept = entries.where(keep).toList();
    return kept.length == entries.length ? this : NotificationInbox(kept);
  }

  List<Object?> toJson() => [for (final entry in entries) entry.toJson()];

  static NotificationInbox fromJson(Object? json) => NotificationInbox([
    if (json is List)
      for (final item in json) ?NotificationEntry.fromJson(item),
  ]);
}
