import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/documents/application/continue_reading_tile.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../../application/documents_providers.dart';
import 'continue_reading_cover.dart';

String continueReadingTileTitle(String? savedTitle, String fileName) =>
    savedTitle?.trim().isNotEmpty == true ? savedTitle! : fileName;

class ContinueReadingTilePublisher extends ConsumerStatefulWidget {
  const ContinueReadingTilePublisher({super.key});

  @override
  ConsumerState<ContinueReadingTilePublisher> createState() =>
      _ContinueReadingTilePublisherState();
}

class _ContinueReadingTilePublisherState
    extends ConsumerState<ContinueReadingTilePublisher> {
  final _covers = _CoverCache();
  ContinueReadingSnapshot? _published;
  var _started = false;

  @override
  Widget build(BuildContext context) {
    final recent = ref.watch(mostRecentDocumentProvider);
    if (!recent.hasValue) return const SizedBox.shrink();

    final file = recent.value;
    final snapshot = file == null ? null : _snapshotOf(file);
    if (!_started || snapshot != _published) {
      _started = true;
      _published = snapshot;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(_publish(file)),
      );
    }

    return const SizedBox.shrink();
  }

  ContinueReadingSnapshot _snapshotOf(DocumentFile file) =>
      ContinueReadingSnapshot(
        path: file.path,
        title: continueReadingTileTitle(
          ref.watch(documentTitleProvider(file.path)),
          file.name,
        ),
        format: file.formatLabel,
        page: ref.watch(lastReadingProgressPageProvider(file.path)).value,
        pageCount: ref.watch(pageCountProvider(file.path)).value,
        fraction: ref.watch(readingFractionProvider(file.path)),
      );

  Future<void> _publish(DocumentFile? file) async {
    if (!ContinueReadingTile.supported) return;
    final snapshot = _published;
    if (file == null || snapshot == null) {
      await ContinueReadingTile.update(null);
      return;
    }
    if (_covers.holds(file)) {
      await ContinueReadingTile.update(snapshot.withCover(_covers.path));
      return;
    }
    await ContinueReadingTile.update(snapshot);
    final coverPath = await _covers.resolve(file);
    final latest = _published;
    if (!mounted || coverPath == null || latest?.path != file.path) return;
    await ContinueReadingTile.update(latest!.withCover(coverPath));
  }
}

final class _CoverCache {
  static const _renderer = ContinueReadingCover();

  DocumentFile? _file;
  String? path;

  bool holds(DocumentFile file) {
    final current = _file;
    return current != null &&
        current.path == file.path &&
        current.modifiedAt == file.modifiedAt;
  }

  Future<String?> resolve(DocumentFile file) async {
    _file = file;
    path = null;
    final rendered = await _renderer.render(file);
    if (!holds(file)) return null;
    return path = rendered;
  }
}
