import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

final class ReadMarkTexts {
  const ReadMarkTexts._({
    required this.markAction,
    required this.unmarkAction,
    required this.marked,
    required this.unmarked,
    required this.finished,
    required this.label,
  });

  factory ReadMarkTexts.of(DocumentType type, AppLocalizations l10n) =>
      switch (type) {
        DocumentType.video => ReadMarkTexts._(
          markAction: l10n.videoMarkWatched,
          unmarkAction: l10n.videoMarkUnwatched,
          marked: l10n.videoMarkedWatched,
          unmarked: l10n.videoMarkedUnwatched,
          finished: l10n.videoFinished,
          label: l10n.videoWatchedLabel,
        ),
        DocumentType.audio => ReadMarkTexts._(
          markAction: l10n.audioMarkListened,
          unmarkAction: l10n.audioMarkUnlistened,
          marked: l10n.audioMarkedListened,
          unmarked: l10n.audioMarkedUnlistened,
          finished: l10n.audioFinished,
          label: l10n.audioListenedLabel,
        ),
        _ => ReadMarkTexts._(
          markAction: l10n.markAsReadAction,
          unmarkAction: l10n.markAsUnreadAction,
          marked: l10n.documentMarkedRead,
          unmarked: l10n.documentMarkedUnread,
          finished: l10n.documentFinished,
          label: l10n.documentReadLabel,
        ),
      };

  final String markAction;
  final String unmarkAction;
  final String marked;
  final String unmarked;
  final String finished;
  final String label;

  String action({required bool read}) => read ? unmarkAction : markAction;

  String toggled({required bool read}) => read ? marked : unmarked;
}
