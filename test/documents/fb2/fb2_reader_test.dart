import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/book/book.dart';
import 'package:reader_documents/features/documents/data/fb2/fb2_parser.dart';
import 'package:reader_documents/features/documents/data/book/book_preview_store.dart';
import 'package:reader_documents/features/documents/data/fb2/fb2_reader.dart';
import 'package:reader_documents/features/documents/data/fb2/fb2_text_decoder.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

const _cover = [1, 2, 3, 4];

String _book({String encoding = 'utf-8'}) =>
    '''<?xml version="1.0" encoding="$encoding"?>
<FictionBook xmlns="http://www.gribuser.ru/xml/fictionbook/2.0" xmlns:l="http://www.w3.org/1999/xlink">
  <description>
    <title-info>
      <author><first-name>Михаил</first-name><last-name>Булгаков</last-name></author>
      <book-title>Мастер и Маргарита</book-title>
      <annotation><p>Роман о <emphasis>дьяволе</emphasis>.</p></annotation>
      <coverpage><image l:href="#cover.jpg"/></coverpage>
      <lang>ru</lang>
      <sequence name="Собрание" number="3"/>
    </title-info>
  </description>
  <body>
    <title><p>Мастер и Маргарита</p></title>
    <section>
      <title><p>Часть первая</p></title>
      <section>
        <title><p>Глава 1</p><p>Никогда не разговаривайте</p></title>
        <epigraph><p>…Так кто ж ты?</p><text-author>Гёте</text-author></epigraph>
        <p>Однажды  весною<a l:href="#n1" type="note">1</a>.</p>
        <poem><stanza><v>Строка один</v><v>Строка два</v></stanza></poem>
      </section>
    </section>
  </body>
  <body name="notes">
    <section id="n1"><title><p>1</p></title><p>Патриаршие пруды.</p></section>
  </body>
  <binary id="cover.jpg" content-type="image/jpeg">${base64.encode(_cover)}</binary>
</FictionBook>''';

Uint8List _cp1251(String text) => Uint8List.fromList([
  for (final rune in text.runes)
    rune < 0x80
        ? rune
        : rune >= 0x0410 && rune <= 0x044F
        ? rune - 0x0410 + 0xC0
        : rune == 0x0401
        ? 0xA8
        : rune == 0x0451
        ? 0xB8
        : rune == 0x2026
        ? 0x85
        : 0x3F,
]);

void main() {
  test('reads the book info, chapters, notes and cover', () {
    final book = Fb2Parser.parse(_book());

    expect(book.info.title, 'Мастер и Маргарита');
    expect(book.info.authors, ['Михаил Булгаков']);
    expect(book.info.sequence, 'Собрание · 3');
    expect(book.cover, _cover);
    expect(
      [for (final c in book.chapters) (c.title, c.depth)],
      [('Часть первая', 1), ('Глава 1 Никогда не разговаривайте', 2)],
    );
    final paragraph = book.blocks.whereType<BookParagraph>().first;
    expect(paragraph.plainText, 'Однажды весною1.');
    expect(paragraph.inlines.whereType<BookNoteRef>().single.noteId, 'n1');
    expect(
      (book.notes['n1']!.single as BookParagraph).plainText,
      'Патриаршие пруды.',
    );
    final quotes = book.blocks.whereType<BookQuote>().toList();
    expect(quotes.map((quote) => quote.kind), [
      BookQuoteKind.epigraph,
      BookQuoteKind.poem,
    ]);
  });

  test('decodes windows-1251 and zipped books', () {
    expect(DocumentType.fromPath('/books/Book.FB2.zip'), DocumentType.fb2);
    expect(DocumentType.fromPath('/books/book.fb2'), DocumentType.fb2);

    final cp1251 = _cp1251(_book(encoding: 'windows-1251'));
    expect(
      Fb2Parser.parse(Fb2TextDecoder.decode(cp1251)).info.title,
      'Мастер и Маргарита',
    );

    final archive = Archive()
      ..addFile(ArchiveFile.bytes('book.fb2', utf8.encode(_book())));
    final zipped = Uint8List.fromList(ZipEncoder().encodeBytes(archive));
    expect(Fb2Parser.parse(Fb2TextDecoder.decode(zipped)).info.authors, [
      'Михаил Булгаков',
    ]);
  });

  test('extracts the cover without parsing the whole book', () async {
    final dir = await Directory.systemTemp.createTemp('fb2');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/book.fb2')..writeAsStringSync(_book());

    expect(await const Fb2Reader().readCover(file.path), _cover);
    await const Fb2Reader().validate(file);
    final broken = File('${dir.path}/broken.fb2')..writeAsStringSync('<html/>');
    await expectLater(
      const Fb2Reader().validate(broken),
      throwsA(isA<UnreadableFb2Document>()),
    );
  });

  test('keeps covers and excerpts on disk after the first read', () async {
    final dir = await Directory.systemTemp.createTemp('fb2');
    addTearDown(() => dir.delete(recursive: true));
    final store = BookPreviewStore(
      directory: () async => Directory('${dir.path}/previews'),
    );
    final book = File('${dir.path}/book.fb2')..writeAsStringSync(_book());
    final plain = File('${dir.path}/plain.fb2')
      ..writeAsStringSync(
        _book().replaceAll(RegExp('<coverpage>.*</coverpage>'), ''),
      );

    expect(await store.cover(book.path), _cover);
    expect(await store.cover(plain.path), isNull);
    final excerpt = await store.excerpt(plain.path, 200);
    expect(excerpt, contains('Мастер и Маргарита'));

    final cached = Directory('${dir.path}/previews').listSync();
    expect(cached, hasLength(3));
    final coverFile = cached.whereType<File>().singleWhere(
      (file) => file.lengthSync() > 0 && file.path.endsWith('.cover'),
    );
    coverFile.writeAsBytesSync([9, 9]);
    expect(await store.cover(book.path), [9, 9]);

    book.setLastModifiedSync(DateTime(2020));
    expect(await store.cover(book.path), _cover);
    expect(await store.excerpt(plain.path, 200), excerpt);
  });
}
