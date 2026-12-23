import 'package:flutter/widgets.dart';
import 'package:reader_documents/features/documents/data/cbz/cbz_pages.dart';
import 'package:reader_documents/features/documents/data/models/document_outline_node.dart';

import '../contract/document_viewer_controller.dart';
import 'cbz_page_image.dart';

class CbzDocumentController extends DocumentViewerController
    implements DocumentPageNavigation {
  CbzDocumentController({
    required this.path,
    required this.pages,
    required int initialPage,
  }) : current = initialPage,
       pageView = PageController(initialPage: initialPage - 1);

  final String path;
  final List<CbzPage> pages;
  final PageController pageView;
  int current;

  @override
  DocumentPageNavigation get pageNavigation => this;

  @override
  int get currentPage => current;

  @override
  int get pageCount => pages.length;

  @override
  List<DocumentOutlineNode> get outline => const [];

  void onPageChanged(int index) {
    current = index + 1;
    notifyListeners();
  }

  @override
  Future<void> goToPage(int pageNumber) async {
    final index = pageNumber.clamp(1, pageCount) - 1;
    if (pageView.hasClients) pageView.jumpToPage(index);
  }

  @override
  Widget buildPageThumbnail(
    BuildContext context,
    int pageNumber, {
    required bool isCurrent,
  }) => CbzPageImage(
    archivePath: path,
    page: pages[pageNumber.clamp(1, pageCount) - 1],
    thumbnail: true,
  );

  @override
  void dispose() {
    pageView.dispose();
    super.dispose();
  }
}
