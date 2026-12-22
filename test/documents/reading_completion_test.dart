import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/storage/document_keys.dart';
import 'package:reader_documents/features/documents/application/controllers/reading_completion.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/book/book.dart';
import 'package:reader_documents/features/documents/data/book/book_back_matter.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _Completion {
  _Completion() {
    completion = ReadingCompletion(
      onFinished: () => finished++,
      clock: () => now,
    );
  }

  late final ReadingCompletion completion;
  var finished = 0;
  var now = DateTime(2026);

  void pages(List<int> pages, {int count = 10}) {
    for (final page in pages) {
      completion.onPage(page, count);
    }
  }
}

void main() {
  group('ReadingCompletion', () {
    test('finishes once when reading reaches the last page', () {
      final reader = _Completion()..pages([8, 9, 10, 9, 10]);

      expect(reader.finished, 1);
    });

    test('ignores jumps to the end and books opened at the end', () {
      expect((_Completion()..pages([2, 10])).finished, 0);
      expect((_Completion()..pages([2, 9, 10])).finished, 0);
      expect((_Completion()..pages([10])).finished, 0);
      expect((_Completion()..pages([1, 2], count: 2)).finished, 0);
    });

    test('ignores movement right after a navigation jump', () {
      final reader = _Completion();
      reader.completion
        ..onScroll(0.10, atEnd: false)
        ..onJump()
        ..onScroll(0.90, atEnd: false)
        ..onScroll(0.93, atEnd: false)
        ..onScroll(0.96, atEnd: true);
      expect(reader.finished, 0);

      reader.now = reader.now.add(const Duration(seconds: 2));
      reader.completion
        ..onScroll(0.90, atEnd: false)
        ..onScroll(0.93, atEnd: false)
        ..onScroll(0.96, atEnd: true);
      expect(reader.finished, 1);
    });

    test('finishes when scrolling brings the end of the text on screen', () {
      final reader = _Completion();
      reader.completion
        ..onScroll(0.80, atEnd: false)
        ..onScroll(0.84, atEnd: false)
        ..onScroll(0.86, atEnd: true);
      expect(reader.finished, 1);

      final jumper = _Completion();
      jumper.completion
        ..onScroll(0.2, atEnd: false)
        ..onScroll(0.99, atEnd: false)
        ..onScroll(1, atEnd: true);
      expect(jumper.finished, 0);
    });
  });

  test('back matter starts at the Project Gutenberg end marker', () {
    const blocks = [
      BookParagraph([BookText('The end.')]),
      BookParagraph([
        BookText('*** END OF THE PROJECT GUTENBERG EBOOK ALICE ***'),
      ]),
      BookParagraph([BookText('License')]),
    ];

    expect(BookBackMatter.startOf(blocks), 1);
    expect(BookBackMatter.startOf(blocks.take(1).toList()), 1);
  });

  group('read marks', () {
    late ProviderContainer container;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      DocumentKeys.useRoot(null);
      container = ProviderContainer();
    });
    tearDown(() => container.dispose());

    test('a manual decision wins over finishing the document', () async {
      final marks = container.read(readMarksProvider.notifier);

      expect(await marks.finish('/a.pdf'), isTrue);
      expect(container.read(isReadProvider('/a.pdf')), isTrue);

      await marks.mark('/a.pdf', read: false);
      expect(await marks.finish('/a.pdf'), isFalse);
      expect(container.read(isReadProvider('/a.pdf')), isFalse);
    });

    test('undoing an automatic mark forgets it', () async {
      final marks = container.read(readMarksProvider.notifier);
      await marks.finish('/a.pdf');

      await marks.restore('/a.pdf', null);

      expect(container.read(isReadProvider('/a.pdf')), isFalse);
      expect(await marks.finish('/a.pdf'), isTrue);
    });
  });
}
