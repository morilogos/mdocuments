import 'app_version.dart';

enum ReleaseIcon {
  video,
  book,
  image,
  bookCheck,
  trophy,
  zap,
  wrench,
  columns,
  menu,
  palette,
  sparkles,
  headphones,
  archive,
  download,
}

final class LocalizedText {
  const LocalizedText(this._texts);

  factory LocalizedText.fromJson(Object? json) =>
      LocalizedText(Map<String, String>.from(json! as Map));

  static const fallback = 'en';

  final Map<String, String> _texts;

  Iterable<String> get languages => _texts.keys;

  String of(String language) => _texts[language] ?? _texts[fallback] ?? '';
}

final class ReleaseChange {
  const ReleaseChange({
    required this.icon,
    required this.title,
    required this.body,
  });

  factory ReleaseChange.fromJson(Map<String, Object?> json) => ReleaseChange(
    icon: ReleaseIcon.values.byName(json['icon']! as String),
    title: LocalizedText.fromJson(json['title']),
    body: LocalizedText.fromJson(json['body']),
  );

  final ReleaseIcon icon;
  final LocalizedText title;
  final LocalizedText body;
}

final class ReleaseNotes {
  const ReleaseNotes({
    required this.version,
    required this.date,
    required this.changes,
  });

  factory ReleaseNotes.fromJson(Map<String, Object?> json) => ReleaseNotes(
    version: AppVersion.parse(json['version']! as String),
    date: DateTime.parse(json['date']! as String),
    changes: [
      for (final change in json['changes']! as List)
        ReleaseChange.fromJson(change as Map<String, Object?>),
    ],
  );

  final AppVersion version;
  final DateTime date;
  final List<ReleaseChange> changes;
}

final class ReleaseHistory {
  ReleaseHistory(Iterable<ReleaseNotes> releases)
    : releases = List.unmodifiable(
        releases.toList()..sort((a, b) => b.version.compareTo(a.version)),
      );

  final List<ReleaseNotes> releases;

  ReleaseNotes? get latest => releases.firstOrNull;

  ReleaseNotes? of(AppVersion version) =>
      releases.where((release) => release.version == version).firstOrNull;

  List<ReleaseNotes> between(AppVersion since, AppVersion until) => [
    for (final release in releases)
      if (release.version > since && release.version <= until) release,
  ];
}
