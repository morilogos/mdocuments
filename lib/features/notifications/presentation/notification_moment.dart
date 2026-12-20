import 'package:intl/intl.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../data/notification_entry.dart';

class NotificationMoment {
  NotificationMoment(DateTime now)
    : _today = DateTime(now.year, now.month, now.day);

  final DateTime _today;

  bool isToday(DateTime at) => !_day(at).isBefore(_today);

  List<(String, List<NotificationEntry>)> groups(
    List<NotificationEntry> entries,
    AppLocalizations l10n,
  ) => [
    for (final (label, today) in [
      (l10n.notificationsToday, true),
      (l10n.notificationsEarlier, false),
    ])
      if (entries.where((entry) => isToday(entry.at) == today).toList()
          case final group when group.isNotEmpty)
        (label, group),
  ];

  String label(DateTime at, AppLocalizations l10n) {
    if (isToday(at)) return DateFormat.Hm(l10n.localeName).format(at);
    final yesterday = DateTime(_today.year, _today.month, _today.day - 1);
    if (_day(at) == yesterday) return l10n.notificationsYesterday;
    return DateFormat.MMMd(l10n.localeName).format(at);
  }

  static DateTime _day(DateTime at) => DateTime(at.year, at.month, at.day);
}
