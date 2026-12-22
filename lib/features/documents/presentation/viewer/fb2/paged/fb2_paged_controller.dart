import 'package:flutter/widgets.dart';

import '../../common/document_page_spread.dart';
import '../../contract/document_viewer_controller.dart';
import '../fb2_document.dart';
import '../fb2_reading_position.dart';
import 'fb2_page_chain.dart';

final class Fb2PagedController extends DocumentViewerController
    implements DocumentScrollNavigation, DocumentSectionNavigation {
  Fb2PagedController({
    required this.document,
    required Fb2ReadingPosition start,
  }) : chain = Fb2PageChain(document.itemCount) {
    chain.reset(originPage, start);
    pages.addListener(_onScroll);
  }

  static const originPage = 1 << 20;

  final Fb2Document document;
  final Fb2PageChain chain;
  final pages = PageController(initialPage: originPage);
  int _page = originPage;

  int get page => _page;

  @override
  DocumentScrollNavigation get scrollNavigation => this;

  @override
  DocumentSectionNavigation? get sectionNavigation =>
      document.sections.isEmpty ? null : this;

  @override
  double get readProgress {
    if (chain.lastPage == _page) return 1;
    return chain.startOf(_page)?.fractionOf(document.itemCount) ?? 0;
  }

  @override
  bool get canSeekReadingProgress =>
      chain.firstPage == null || chain.firstPage != chain.lastPage;

  @override
  List<DocumentSection> get sections => document.sections;

  @override
  int? get currentSection {
    final start = chain.startOf(_page);
    return start == null ? null : document.chapterAt(start.item);
  }

  @override
  void seekToReadingProgress(double fraction) =>
      restartAt(Fb2ReadingPosition.fromFraction(fraction, document.itemCount));

  @override
  Future<void> goToSection(int index) async {
    if (index < 0 || index >= document.sections.length) return;
    restartAt(
      Fb2ReadingPosition(item: document.itemOfChapter(index), within: 0),
    );
  }

  void restartAt(Fb2ReadingPosition position) {
    chain.reset(_page, position);
    notifyListeners();
  }

  void resolve(int page, Fb2ReadingPosition start, Fb2ReadingPosition end) {
    if (chain.resolve(page, start, end)) notifyListeners();
  }

  Future<void> turn(int step) async {
    final target = _page + step;
    if (!pages.hasClients || !chain.contains(target)) return;
    await pages.animateToPage(
      target,
      duration: PageSwipe.duration,
      curve: Curves.easeOutCubic,
    );
  }

  void _onScroll() {
    final page = pages.page?.round();
    if (page == null || page == _page) return;
    _page = page;
    notifyListeners();
  }

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }
}
