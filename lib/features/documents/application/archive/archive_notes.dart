import '../../data/models/document_bookmark.dart';
import '../../data/models/document_highlight.dart';

class ArchiveNotesLabels {
  const ArchiveNotesLabels({
    required this.fileName,
    required this.title,
    required this.quotes,
    required this.bookmarks,
    required this.note,
    required this.page,
  });

  final String fileName;
  final String title;
  final String quotes;
  final String bookmarks;
  final String note;
  final String Function(int page) page;
}

class ArchiveDocumentNotes {
  const ArchiveDocumentNotes({
    required this.title,
    required this.highlights,
    required this.bookmarks,
  });

  final String title;
  final List<DocumentHighlight> highlights;
  final List<DocumentBookmark> bookmarks;

  bool get isEmpty => highlights.isEmpty && bookmarks.isEmpty;
}

class ArchiveNotesDigest {
  const ArchiveNotesDigest(this.labels);

  final ArchiveNotesLabels labels;

  String? render(List<ArchiveDocumentNotes> documents) {
    final filled = documents.where((document) => !document.isEmpty).toList();
    if (filled.isEmpty) return null;
    final out = StringBuffer()..writeln('# ${labels.title}');
    for (final document in filled) {
      out
        ..writeln()
        ..writeln('## ${document.title}');
      _quotes(out, document.highlights);
      _bookmarks(out, document.bookmarks);
    }
    return out.toString();
  }

  void _quotes(StringBuffer out, List<DocumentHighlight> highlights) {
    if (highlights.isEmpty) return;
    out
      ..writeln()
      ..writeln('### ${labels.quotes}');
    final sorted = [...highlights]
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    for (final highlight in sorted) {
      out.writeln();
      for (final line in highlight.text.trim().split('\n')) {
        out.writeln('> ${line.trim()}');
      }
      out
        ..writeln()
        ..writeln('— ${labels.page(highlight.pageNumber)}');
      if (highlight.note.trim().isNotEmpty) {
        out
          ..writeln()
          ..writeln('${labels.note}: ${highlight.note.trim()}');
      }
    }
  }

  void _bookmarks(StringBuffer out, List<DocumentBookmark> bookmarks) {
    if (bookmarks.isEmpty) return;
    out
      ..writeln()
      ..writeln('### ${labels.bookmarks}')
      ..writeln();
    final sorted = [...bookmarks]
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    for (final bookmark in sorted) {
      final page = labels.page(bookmark.pageNumber);
      final note = bookmark.note.trim();
      out.writeln(note.isEmpty ? '- $page' : '- $page — $note');
    }
  }
}
