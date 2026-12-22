import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/book/book.dart';
import 'package:reader_documents/features/documents/data/mobi/mobi_book.dart';
import 'package:reader_documents/features/documents/data/mobi/mobi_decompressor.dart';
import 'package:reader_documents/features/documents/data/mobi/mobi_problem.dart';
import 'package:reader_documents/features/documents/data/mobi/mobi_reader.dart';

import 'mobi_fixture.dart';

final _book = MobiFixture(
  coverImage: 0,
  images: [MobiFixture.pixel, MobiFixture.pixel],
  markup:
      '<html><head><guide><reference type="toc" title="Contents" '
      '${MobiFixture.link('toc')} /></guide></head><body>'
      '<p>Title page</p><mbp:pagebreak/>'
      '<<toc>><p>Contents</p>'
      '<p><a ${MobiFixture.link('one')}>The Beginning</a></p>'
      '<p><a ${MobiFixture.link('two')}>The End</a></p><mbp:pagebreak/>'
      '<<one>><h2>The Beginning</h2>'
      '<p>Some <b>bold</b> and <i>italic</i> words'
      '<a ${MobiFixture.link('note')}><sup>[1]</sup></a>.</p>'
      '<p><img recindex="00002" /></p><mbp:pagebreak/>'
      '<<two>><p>Untitled opening line.</p>'
      '<blockquote><p>A quote</p></blockquote><mbp:pagebreak/>'
      '<<note>><p>Footnote body</p>'
      '</body></html>',
);

Book _read(MobiFixture fixture) => MobiBook.read(fixture.build());

Matcher _problem(MobiProblem problem) => throwsA(
  isA<UnreadableMobiDocument>().having((e) => e.problem, 'problem', problem),
);

void main() {
  test('reads metadata, contents, styles, notes and images', () {
    final book = _read(_book);

    expect(book.info.title, 'Test Book');
    expect(book.info.authors, ['Test Author']);
    expect(book.cover, MobiFixture.pixel);
    expect(book.chapters.map((chapter) => chapter.title), [
      'The Beginning',
      'The End',
    ]);

    final titles = book.blocks.whereType<BookTitle>().toList();
    expect(titles.map((title) => title.plainText), [
      'The Beginning',
      'The End',
    ]);
    expect(
      book.blocks.indexOf(titles.last) + 1,
      book.blocks.indexWhere((b) => b.plainText == 'Untitled opening line.'),
    );

    final styled = book.blocks.whereType<BookParagraph>().firstWhere(
      (paragraph) => paragraph.plainText.startsWith('Some'),
    );
    expect(
      styled.inlines
          .whereType<BookText>()
          .where((i) => i.style.strong)
          .single
          .text,
      'bold',
    );
    final note = styled.inlines.whereType<BookNoteRef>().single;
    expect(note.text, '[1]');
    expect(book.notes[note.noteId]!.single.plainText, 'Footnote body');

    final image = book.blocks.whereType<BookImage>().single;
    expect(book.images[image.id], MobiFixture.pixel);
    expect(book.blocks.whereType<BookQuote>().single.plainText, 'A quote');
  });

  test('builds chapters from headings when there is no contents page', () {
    final book = _read(
      const MobiFixture(
        markup:
            '<html><body><h1>Part</h1><p>Intro</p>'
            '<h2>Chapter</h2><p>Text</p><h4>Aside</h4></body></html>',
      ),
    );

    expect(book.chapters.map((c) => (c.title, c.depth)), [
      ('Part', 0),
      ('Chapter', 1),
    ]);
    expect(
      book.blocks.whereType<BookParagraph>().last.role,
      BookParagraphRole.subtitle,
    );
  });

  test('rejects protected, KF8 and damaged files with a reason', () async {
    const markup = '<html><body><p>Text</p></body></html>';
    expect(
      () => _read(const MobiFixture(markup: markup, encryption: 2)),
      _problem(MobiProblem.protected),
    );
    expect(
      () => _read(const MobiFixture(markup: markup, version: 8)),
      _problem(MobiProblem.unsupportedKf8),
    );

    final directory = Directory.systemTemp.createTempSync('mobi_reader');
    addTearDown(() => directory.deleteSync(recursive: true));
    final broken = File('${directory.path}/broken.mobi')
      ..writeAsBytesSync(List.filled(128, 7));
    await expectLater(
      const MobiReader().validate(broken),
      _problem(MobiProblem.damaged),
    );
  });

  test('decompresses PalmDOC literals, space pairs and back references', () {
    final packed = Uint8List.fromList([
      0x61,
      0x62,
      0x63,
      0xE4,
      0x80,
      0x18,
      0x02,
      0x58,
      0x59,
    ]);

    expect(
      String.fromCharCodes(const PalmDocDecompressor().decompress(packed)),
      'abc dc dXY',
    );
  });

  test('decompresses HUFF/CDIC literal and nested phrases', () {
    final decompressor = HuffCdicDecompressor([_huff(), _cdic()]);

    expect(
      String.fromCharCodes(
        decompressor.decompress(Uint8List.fromList([0x00, 0x01, 0x02])),
      ),
      'Hello worldworldworld',
    );
  });
}

Uint8List _huff() {
  final record = ByteData(24 + 256 * 4 + 64 * 4);
  final bytes = record.buffer.asUint8List()
    ..setAll(0, [0x48, 0x55, 0x46, 0x46, 0, 0, 0, 0x18]);
  record
    ..setUint32(8, 24)
    ..setUint32(12, 24 + 256 * 4);
  for (var code = 0; code < 256; code++) {
    record.setUint32(24 + code * 4, (255 << 8) | 0x80 | 8);
  }
  return bytes;
}

Uint8List _cdic() {
  final phrases = List<(List<int>, bool)>.filled(256, (const [], true));
  phrases[255] = ('Hello '.codeUnits, true);
  phrases[254] = ('world'.codeUnits, true);
  phrases[253] = (const [0x01, 0x01], false);
  final table = ByteData(phrases.length * 2);
  final data = BytesBuilder();
  for (final (index, (phrase, literal)) in phrases.indexed) {
    table.setUint16(index * 2, table.lengthInBytes + data.length);
    data
      ..add(
        (ByteData(2)..setUint16(0, phrase.length | (literal ? 0x8000 : 0)))
            .buffer
            .asUint8List(),
      )
      ..add(phrase);
  }
  final header = ByteData(16)
    ..setUint32(8, phrases.length)
    ..setUint32(12, 8);
  return Uint8List.fromList([
    ...header.buffer.asUint8List()
      ..setAll(0, [0x43, 0x44, 0x49, 0x43, 0, 0, 0, 0x10]),
    ...table.buffer.asUint8List(),
    ...data.takeBytes(),
  ]);
}
