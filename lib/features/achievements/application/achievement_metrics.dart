import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';

import '../data/achievement_tally_repository.dart';
import 'achievement_tally_notifier.dart';

abstract final class AchievementMetrics {
  static final readDocuments = FutureProvider<int>((ref) async {
    final marks = await ref.watch(readMarksProvider.future);
    return marks.values.where((mark) => mark.read).length;
  });

  static final largestReadDocument = FutureProvider<int>((ref) async {
    final marks = await ref.watch(readMarksProvider.future);
    final readPaths = [
      for (final MapEntry(key: path, value: mark) in marks.entries)
        if (mark.read) path,
    ];
    final pageCounts = await Future.wait([
      for (final path in readPaths) ref.watch(pageCountProvider(path).future),
    ]);
    return pageCounts.nonNulls.fold<int>(0, max);
  });

  static final readFormats = FutureProvider<int>((ref) async {
    final documents = await ref.watch(documentsProvider.future);
    final marks = await ref.watch(readMarksProvider.future);
    return {
      for (final file in documents)
        if (marks[file.path]?.read ?? false) file.type,
    }.length;
  });

  static final libraryDocuments = FutureProvider<int>(
    (ref) async => (await ref.watch(documentsProvider.future)).length,
  );

  static final highlights = FutureProvider<int>((ref) async {
    final stored = await ref.watch(highlightsRepositoryProvider).loadAll();
    return stored.values.fold<int>(0, (sum, list) => sum + list.length);
  });

  static final tags = FutureProvider<int>(
    (ref) async => (await ref.watch(tagDefinitionsProvider.future)).length,
  );

  static final tally = FutureProvider.family<int, AchievementEvent>(
    (ref, event) async =>
        (await ref.watch(achievementTallyProvider.future))[event] ?? 0,
  );
}
