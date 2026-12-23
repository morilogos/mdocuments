import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/presentation/actions/shared_document_files.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

void main() {
  test('a Drive document path is replaced by the native copy', () async {
    final files = SharedDocumentFiles(
      copyIncoming: () async => const ['/cache/picked/1/Slides.ppt'],
      exists: (_) => false,
    );
    final media = [
      SharedMediaFile(
        path: '/document/acc=1;doc=encoded=abc',
        type: SharedMediaType.text,
        mimeType: 'text/plain',
      ),
    ];

    final resolved = await files.resolve(media);

    expect(resolved.single.path, '/cache/picked/1/Slides.ppt');
    expect(resolved.single.type, SharedMediaType.file);
  });

  test('readable supported files skip the native copy', () async {
    var copied = false;
    final files = SharedDocumentFiles(
      copyIncoming: () async {
        copied = true;
        return const ['/cache/other.pdf'];
      },
      exists: {'/cache/report.pdf'}.contains,
    );
    final media = [
      SharedMediaFile(path: '/cache/report.pdf', type: SharedMediaType.file),
    ];

    expect(await files.resolve(media), same(media));
    expect(copied, isFalse);
  });

  test('shared text stays as is when nothing can be copied', () async {
    final files = SharedDocumentFiles(copyIncoming: () async => const []);
    final media = [
      SharedMediaFile(path: 'Shared words', type: SharedMediaType.text),
    ];

    expect(await files.resolve(media), same(media));
  });
}
