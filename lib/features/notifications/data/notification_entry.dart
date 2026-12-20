import 'notification_event.dart';

class NotificationEntry {
  const NotificationEntry({
    required this.id,
    required this.event,
    required this.at,
    this.read = false,
  });

  final String id;
  final NotificationEvent event;
  final DateTime at;
  final bool read;

  NotificationEntry markedRead() =>
      read ? this : NotificationEntry(id: id, event: event, at: at, read: true);

  Map<String, Object?> toJson() => {
    'id': id,
    'at': at.toIso8601String(),
    'read': read,
    'event': event.toJson(),
  };

  static NotificationEntry? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final event = NotificationEvent.fromJson(
      Map<String, Object?>.from(json['event']! as Map),
    );
    final at = DateTime.tryParse(json['at'] as String? ?? '');
    if (event == null || at == null) return null;
    return NotificationEntry(
      id: json['id']! as String,
      event: event,
      at: at,
      read: json['read'] == true,
    );
  }
}
