import 'package:flutter/foundation.dart';
import 'package:reader_documents/features/achievements/data/achievement.dart';

enum DocumentImportFailure {
  unsupportedFormat,
  invalidText,
  unreadableDoc,
  unreadableFb2,
  unreadableMobi,
  protectedMobi,
  unsupportedMobi,
  unreadableImage,
}

sealed class NotificationEvent {
  const NotificationEvent();

  static const _appUpdateKey = 'app-update';

  String get kind;

  String get dedupeKey;

  String? get documentPath => null;

  Map<String, Object?> get params;

  Map<String, Object?> toJson() => {'kind': kind, ...params};

  static NotificationEvent? fromJson(Map<String, Object?> json) {
    String text(String key) => json[key]! as String;
    return switch (json['kind']) {
      LibraryDocumentDownloaded.kindName => LibraryDocumentDownloaded(
        path: text('path'),
        name: text('name'),
      ),
      DocumentImported.kindName => DocumentImported(
        path: text('path'),
        name: text('name'),
      ),
      DocumentImportFailed.kindName => DocumentImportFailed(
        name: text('name'),
        failure: DocumentImportFailure.values.byName(text('failure')),
      ),
      DocumentConverted.kindName => DocumentConverted(
        path: text('path'),
        name: text('name'),
      ),
      AchievementUnlocked.kindName => AchievementUnlocked.fromJson(json),
      AppUpdateReady.kindName => const AppUpdateReady(),
      AppUpdated.kindName => AppUpdated(version: text('version')),
      _ => null,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is NotificationEvent &&
      other.kind == kind &&
      mapEquals(other.params, params);

  @override
  int get hashCode => Object.hash(kind, Object.hashAll(params.values));
}

sealed class DocumentNotificationEvent extends NotificationEvent {
  const DocumentNotificationEvent({required this.path, required this.name});

  final String path;
  final String name;

  @override
  String get dedupeKey => '$kind:$path';

  @override
  String get documentPath => path;

  @override
  Map<String, Object?> get params => {'path': path, 'name': name};
}

final class LibraryDocumentDownloaded extends DocumentNotificationEvent {
  const LibraryDocumentDownloaded({required super.path, required super.name});

  static const kindName = 'libraryDownloaded';

  @override
  String get kind => kindName;
}

final class DocumentImported extends DocumentNotificationEvent {
  const DocumentImported({required super.path, required super.name});

  static const kindName = 'documentImported';

  @override
  String get kind => kindName;
}

final class DocumentConverted extends DocumentNotificationEvent {
  const DocumentConverted({required super.path, required super.name});

  static const kindName = 'documentConverted';

  @override
  String get kind => kindName;
}

final class DocumentImportFailed extends NotificationEvent {
  const DocumentImportFailed({required this.name, required this.failure});

  static const kindName = 'importFailed';

  final String name;
  final DocumentImportFailure failure;

  @override
  String get kind => kindName;

  @override
  String get dedupeKey => '$kind:$name';

  @override
  Map<String, Object?> get params => {'name': name, 'failure': failure.name};
}

final class AchievementUnlocked extends NotificationEvent {
  const AchievementUnlocked({required this.achievement, required this.rank});

  static const kindName = 'achievementUnlocked';

  static AchievementUnlocked? fromJson(Map<String, Object?> json) {
    final achievement = AchievementId.values.asNameMap()[json['achievement']];
    final rank = AchievementRank.values.asNameMap()[json['rank']];
    if (achievement == null || rank == null) return null;
    return AchievementUnlocked(achievement: achievement, rank: rank);
  }

  final AchievementId achievement;
  final AchievementRank rank;

  @override
  String get kind => kindName;

  @override
  String get dedupeKey => '$kind:${achievement.name}:${rank.name}';

  @override
  Map<String, Object?> get params => {
    'achievement': achievement.name,
    'rank': rank.name,
  };
}

final class AppUpdateReady extends NotificationEvent {
  const AppUpdateReady();

  static const kindName = 'updateReady';

  @override
  String get kind => kindName;

  @override
  String get dedupeKey => NotificationEvent._appUpdateKey;

  @override
  Map<String, Object?> get params => const {};
}

final class AppUpdated extends NotificationEvent {
  const AppUpdated({required this.version});

  static const kindName = 'appUpdated';

  final String version;

  @override
  String get kind => kindName;

  @override
  String get dedupeKey => NotificationEvent._appUpdateKey;

  @override
  Map<String, Object?> get params => {'version': version};
}
