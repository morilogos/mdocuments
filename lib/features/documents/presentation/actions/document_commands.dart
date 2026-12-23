import 'read_mark_texts.dart';

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:reader_documents/core/navigation/app_nav_tab.dart';
import 'package:reader_documents/core/navigation/navigation_providers.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/notifications/application/notifications_notifier.dart';
import 'package:reader_documents/features/notifications/data/notification_event.dart';
import 'package:reader_documents/features/notifications/presentation/notification_texts.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/documents_providers.dart';
import '../../data/archive/zip_archive_format.dart';
import '../../data/doc/doc_text.dart';
import '../../data/fb2/fb2_reader.dart';
import '../../data/mobi/mobi_problem.dart';
import '../../data/image/image_import_validator.dart';
import '../../data/models/document_file.dart';
import '../../data/models/document_origin.dart';
import '../../data/models/document_removal.dart';
import '../../data/utf8_document_text.dart';
import '../archive/archive_import_sheet.dart';
import '../favorites/favorites_screen.dart';
import '../format/document_format_registry.dart';
import 'document_removal_dialog.dart';

abstract final class DocumentCommands {
  static Future<void> openFavorites(BuildContext context) =>
      Navigator.of(context)
          .push(AppPageRoute<void>(builder: (_) => const FavoritesScreen()));

  /// Shared favorite toggle — used by document cards and the viewer toolbar,
  /// so both confirm the change with the same toast.
  static Future<void> toggleFavorite(
    BuildContext context,
    WidgetRef ref,
    DocumentFile file,
  ) async {
    final favorites = ref.read(favoritesProvider.notifier);
    final favorite = await favorites.toggle(file.path);
    if (!context.mounted) return;

    final l10n = AppLocalizations.of(context)!;
    AppToast.show(
      context: context,
      icon: AppIcons.star,
      title: Text(favorite ? l10n.addedToFavorites : l10n.removedFromFavorites),
      action: AppToastAction(
        label: l10n.undo,
        onPressed: () => favorites.toggle(file.path),
      ),
    );
  }

  static Future<void> toggleRead(
    BuildContext context,
    WidgetRef ref,
    DocumentFile file,
  ) async {
    final marks = ref.read(readMarksProvider.notifier);
    final previous = marks.markOf(file.path);
    final read = !(previous?.read ?? false);
    await marks.mark(file.path, read: read);
    if (!context.mounted) return;

    final texts = ReadMarkTexts.of(file.type, AppLocalizations.of(context)!);
    _showReadToast(
      context,
      title: texts.toggled(read: read),
      onUndo: () => marks.restore(file.path, previous),
    );
  }

  static Future<void> finishReading(
    BuildContext context,
    WidgetRef ref,
    DocumentFile file,
  ) async {
    final marks = ref.read(readMarksProvider.notifier);
    if (!await marks.finish(file.path) || !context.mounted) return;
    showFinished(context, ref, file);
  }

  static void showFinished(
    BuildContext context,
    WidgetRef ref,
    DocumentFile file,
  ) => _showReadToast(
    context,
    title: ReadMarkTexts.of(file.type, AppLocalizations.of(context)!).finished,
    onUndo: () => ref.read(readMarksProvider.notifier).restore(file.path, null),
  );

  static void _showReadToast(
    BuildContext context, {
    required String title,
    required VoidCallback onUndo,
  }) => AppToast.show(
    context: context,
    icon: AppIcons.bookCheck,
    title: Text(title),
    action: AppToastAction(
      label: AppLocalizations.of(context)!.undo,
      onPressed: onUndo,
    ),
  );

  static Future<void> importDocument(
    BuildContext context,
    WidgetRef ref, {
    bool showAllFiles = false,
  }) async {
    final file = await _pickAndImport(context, ref, showAllFiles: showAllFiles);
    if (file == null) return;
    await ref
        .read(notificationsProvider.notifier)
        .post(DocumentImported(path: file.path, name: file.name));
  }

  /// Imports a picked document and immediately opens it, unlike the regular
  /// import used by the FAB and side menu, which only adds it to Documents.
  static Future<void> importAndOpen(BuildContext context, WidgetRef ref) async {
    final file = await _pickAndImport(context, ref);
    if (file == null || !context.mounted) return;
    await open(context, file);
  }

  static Future<DocumentFile?> _pickAndImport(
    BuildContext context,
    WidgetRef ref, {
    bool showAllFiles = false,
  }) async {
    final device = ref.read(deviceDocumentsProvider);
    final picked = await device.pick(showAllFiles: showAllFiles);
    if (picked == null) return null;
    if (ZipArchiveFormat.matches(picked.path)) {
      if (context.mounted) {
        await ArchiveImportFlow.start(
          context,
          picked.path,
          origin: picked.origin,
        );
      }
      return null;
    }
    final file = context.mounted
        ? await importSelectedFile(
            context,
            ref,
            picked.path,
            origin: picked.origin,
          )
        : null;
    final uri = picked.origin.originalUri;
    if (file == null && uri != null) await device.forgetOriginal(uri);
    return file;
  }

  static Future<DocumentFile?> importSelectedFile(
    BuildContext context,
    WidgetRef ref,
    String path, {
    DocumentOrigin origin = const DocumentOrigin.device(),
  }) async {
    if (!DocumentType.fromPath(path).isSupported) {
      _reportImportFailure(
        context,
        ref,
        path,
        DocumentImportFailure.unsupportedFormat,
      );
      return null;
    }
    try {
      return await ref
          .read(documentsProvider.notifier)
          .import(path, origin: origin, consumeSource: true);
    } on Exception catch (error) {
      final failure = switch (error) {
        InvalidUtf8DocumentText() => DocumentImportFailure.invalidText,
        UnreadableDocDocument() => DocumentImportFailure.unreadableDoc,
        UnreadableFb2Document() => DocumentImportFailure.unreadableFb2,
        UnreadableMobiDocument(:final problem) => switch (problem) {
          MobiProblem.damaged => DocumentImportFailure.unreadableMobi,
          MobiProblem.protected => DocumentImportFailure.protectedMobi,
          MobiProblem.unsupportedKf8 => DocumentImportFailure.unsupportedMobi,
        },
        UnreadableImageDocument() => DocumentImportFailure.unreadableImage,
        _ => null,
      };
      if (failure == null) rethrow;
      if (context.mounted) _reportImportFailure(context, ref, path, failure);
      return null;
    }
  }

  static void _reportImportFailure(
    BuildContext context,
    WidgetRef ref,
    String path,
    DocumentImportFailure failure,
  ) {
    AppToast.show(
      context: context,
      title: Text(failure.message(AppLocalizations.of(context)!)),
      variant: AppToastVariant.destructive,
    );
    unawaited(
      ref
          .read(notificationsProvider.notifier)
          .post(DocumentImportFailed(name: p.basename(path), failure: failure)),
    );
  }

  /// Sets the library filter to just [tag] and switches to the Documents
  /// tab — Home's "browse by tag" chips land here instead of duplicating
  /// filter/navigation logic in a widget.
  static void browseByTag(WidgetRef ref, String tag) {
    ref.read(documentFilterProvider.notifier).state = ref
        .read(documentFilterProvider)
        .withTag(tag);
    ref.read(currentNavDestinationProvider.notifier).state =
        AppNavDestination.documents;
  }

  static Future<void> open(
    BuildContext context,
    DocumentFile file, {
    Route<void> Function(DocumentFile file)? routeBuilder,
  }) async {
    final providers = ProviderScope.containerOf(context, listen: false);
    await providers.read(recentlyOpenedProvider.notifier).markOpened(file.path);
    await providers.read(documentArrivalsProvider.notifier).markSeen(file.path);
    if (!context.mounted) return;

    if (!file.type.isSupported) {
      AppToast.show(
        context: context,
        title: Text(AppLocalizations.of(context)!.viewerComingSoon),
        description: Text(file.name),
      );
      return;
    }

    Navigator.of(context).push(
      routeBuilder?.call(file) ??
          AppPageRoute<void>(
            builder: (context) => DocumentFormatRegistry.screenFor(file),
          ),
    );
  }

  static Future<DocumentRemoval?> confirmDelete(
    BuildContext context,
    DocumentFile file,
  ) => DocumentRemovalDialog.show(context, [file]);

  static Future<void> remove(
    BuildContext context,
    WidgetRef ref,
    DocumentRemoval removal,
  ) async {
    final result = await ref.read(documentsProvider.notifier).remove(removal);
    if (!result.failedToDeleteOriginals || !context.mounted) return;
    AppToast.show(
      context: context,
      title: Text(
        AppLocalizations.of(context)!.originalsNotDeleted(result.keptOriginals),
      ),
      variant: AppToastVariant.destructive,
    );
  }

  static Future<void> toggleFavoriteMany(
    BuildContext context,
    WidgetRef ref,
    Iterable<String> paths,
  ) async {
    final list = paths.toList();
    if (list.isEmpty) return;

    final favorites = ref.read(favoritesProvider).value ?? const <String>{};
    final notifier = ref.read(favoritesProvider.notifier);
    final before = {...list.where(favorites.contains)};
    final favorite = before.length != list.length;
    await notifier.setMany(list, favorite);
    if (!context.mounted) return;

    final l10n = AppLocalizations.of(context)!;
    AppToast.show(
      context: context,
      icon: AppIcons.star,
      title: Text(
        favorite
            ? l10n.favoritesAddedCount(list.length)
            : l10n.favoritesRemovedCount(list.length),
      ),
      action: AppToastAction(
        label: l10n.undo,
        onPressed: () async {
          await notifier.setMany(before, true);
          await notifier.setMany(
            list.where((path) => !before.contains(path)),
            false,
          );
        },
      ),
    );
  }

  static Future<void> resetProgress(
    BuildContext context,
    WidgetRef ref,
    DocumentFile file,
  ) => resetProgressMany(context, ref, [file.path]);

  static Future<void> resetProgressMany(
    BuildContext context,
    WidgetRef ref,
    Iterable<String> paths,
  ) async {
    final list = paths.toSet().toList();
    if (list.isEmpty) return;

    final pages = ref.read(readingProgressRepositoryProvider);
    final offsets = ref.read(readingOffsetRepositoryProvider);
    for (final path in list) {
      await pages.clear(path);
      await offsets.clear(path);
      ref
        ..invalidate(lastReadingProgressPageProvider(path))
        ..invalidate(lastReadingOffsetProvider(path))
        ..invalidate(readingFractionProvider(path));
    }
    if (!context.mounted) return;

    final l10n = AppLocalizations.of(context)!;
    AppToast.show(
      context: context,
      icon: AppIcons.rotateCw,
      title: Text(
        list.length == 1
            ? l10n.readingProgressReset
            : l10n.readingProgressResetCount(list.length),
      ),
    );
  }

  static Future<void> deleteSelection(
    BuildContext context,
    WidgetRef ref,
    Iterable<DocumentFile> files, {
    required VoidCallback onDone,
  }) async {
    final removal = await DocumentRemovalDialog.show(context, files);
    if (removal == null || !context.mounted) return;

    await remove(context, ref, removal);
    onDone();
  }
}
