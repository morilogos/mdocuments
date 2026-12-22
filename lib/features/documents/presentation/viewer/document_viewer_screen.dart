import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:reader_documents/features/documents/presentation/list/document_thumbnail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/achievements/application/achievement_metrics.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/controllers/document_page_trail.dart';
import 'package:reader_documents/features/documents/application/controllers/document_bookmarks_controller.dart';
import 'package:reader_documents/features/documents/application/controllers/document_highlights_controller.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/application/controllers/reading_completion.dart';
import 'package:reader_documents/features/documents/application/controllers/reading_progress_controller.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/settings/application/settings_providers.dart';
import 'package:reader_documents/features/settings/data/app_settings.dart';
import 'package:reader_documents/features/settings/presentation/warm_filter_commands.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../actions/document_bookmark_prompt.dart';
import '../actions/document_commands.dart';
import '../actions/document_notes_export.dart';
import '../actions/document_page_capture.dart';
import 'common/document_sections_sheet.dart';
import 'common/document_fast_scroller.dart';
import 'common/document_page_jump_sheet.dart';
import 'common/document_page_return.dart';
import 'common/document_context_menu_content.dart';
import 'common/document_notes.dart';
import 'common/document_error_view.dart';
import 'common/document_loading_banner.dart';
import 'common/document_magnifier.dart';
import 'common/document_password_prompt.dart';
import 'common/document_reading_filter.dart';
import 'common/document_viewer_header_overlay.dart';
import 'common/document_viewer_search_bar.dart';
import 'common/document_reading_strip.dart';
import 'common/document_view_sheet.dart';
import 'common/document_viewer_toolbar.dart';
import 'common/document_viewer_bottom_bar.dart';
import 'common/document_immersive_mode.dart';
import 'common/document_viewer_layout.dart';
import 'common/document_viewer_rail.dart';
import 'common/document_viewer_actions.dart';
import 'common/document_zoom_toggle.dart';
import 'contract/trailed_viewer_controller.dart';
import 'contract/document_text_selection.dart';
import 'contract/document_viewer_controller.dart';
import 'document_password_controller.dart';
import '../format/document_format_registry.dart';
import 'header_visibility_controller.dart';

class DocumentViewerScreen extends ConsumerStatefulWidget {
  const DocumentViewerScreen({
    required this.file,
    this.onReady,
    this.onLoadFailed,
    super.key,
  });

  final DocumentFile file;
  final VoidCallback? onReady;
  final VoidCallback? onLoadFailed;

  @override
  ConsumerState<DocumentViewerScreen> createState() =>
      _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends ConsumerState<DocumentViewerScreen> {
  static const _fastScrollBottomInset = 140.0;

  final _headerVisibility = HeaderVisibilityController();
  final _immersive = DocumentImmersiveMode();
  ReadingProgressController<int>? _pageProgress;
  ReadingProgressController<double>? _scrollProgress;

  ReadingProgressController<num> get _readingProgress =>
      _scrollProgress ?? _pageProgress!;
  late final DocumentHighlightsController _highlights;
  late final DocumentBookmarksController _bookmarks;
  final _password = DocumentPasswordController();

  final _captureKey = GlobalKey();

  final _trail = DocumentPageTrail();
  late final _completion = ReadingCompletion(onFinished: _onFinished);
  final _scrollActivity = DocumentScrollActivity();
  TrailedViewerController? _viewerController;
  // Early page events must not overwrite a legacy DOCX offset being migrated.
  bool _progressTrackingReady = true;
  bool _searchActive = false;
  int _quarterTurns = 0;
  final _searchController = TextEditingController();
  final _passwordController = TextEditingController();

  // Saves finish after the screen is gone, when `ref` is no longer usable; the
  // container outlives the screen.
  late final ProviderContainer _providers;

  @override
  void initState() {
    super.initState();
    _providers = ProviderScope.containerOf(context, listen: false);
    _progressTrackingReady = widget.file.type != DocumentType.docx;
    _highlights = DocumentHighlightsController(
      ref.read(highlightsRepositoryProvider),
      widget.file.path,
    );
    if (widget.file.type.isContinuous) {
      _scrollProgress = ReadingProgressController(
        repository: ref.read(readingOffsetRepositoryProvider),
        defaultPosition: 0.0,
        documentPath: widget.file.path,
        onSaved: _onReadingProgressSaved,
      );
    } else {
      _pageProgress = ReadingProgressController(
        repository: ref.read(readingProgressRepositoryProvider),
        defaultPosition: 1,
        documentPath: widget.file.path,
        onSaved: _onReadingProgressSaved,
      );
    }
    _bookmarks = DocumentBookmarksController(
      ref.read(bookmarksRepositoryProvider),
      widget.file.path,
    );
    _headerVisibility.addListener(_onControllerChanged);
    _readingProgress.addListener(_onControllerChanged);
    _bookmarks.addListener(_onControllerChanged);
    _password.addListener(_onControllerChanged);
    _headerVisibility.scheduleAutoHide();
    _readingProgress.load();
    _highlights
      ..addListener(_onHighlightsChanged)
      ..load();
    _bookmarks.load();
  }

  // The home screen keeps a cached copy of the saved position, and closing a
  // document here is the only moment anything learns the position changed. The
  // write has already landed by the time this fires, so re-reading yields the
  // new value instead of the one it replaced.
  void _onReadingProgressSaved() {
    _providers
      ..invalidate(lastReadingProgressPageProvider(widget.file.path))
      ..invalidate(lastReadingOffsetProvider(widget.file.path));
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _immersive.restore();
    _headerVisibility
      ..removeListener(_onControllerChanged)
      ..dispose();
    _readingProgress
      ..removeListener(_onControllerChanged)
      ..dispose();
    _bookmarks
      ..removeListener(_onControllerChanged)
      ..dispose();
    _viewerController?.removeListener(_onControllerChanged);
    _trail.dispose();
    _scrollActivity.dispose();
    _highlights.dispose();
    _password
      ..removeListener(_onControllerChanged)
      ..dispose();
    _searchController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleViewerReady(DocumentViewerController controller) {
    _viewerController?.removeListener(_onControllerChanged);
    controller.addListener(_onControllerChanged);
    setState(
      () => _viewerController = TrailedViewerController(
        controller,
        _trail,
        onJump: _completion.onJump,
      ),
    );
    widget.onReady?.call();
    final pages = controller.pageNavigation;
    if (pages != null && pages.pageCount > 0) {
      _rememberPageCount(pages.pageCount);
      if (widget.file.type == DocumentType.docx) {
        unawaited(_migrateLegacyDocxOffset(pages.pageCount));
      }
    }
  }

  Future<void> _migrateLegacyDocxOffset(int pageCount) async {
    try {
      final offsets = _providers.read(readingOffsetRepositoryProvider);
      final fraction = await offsets.load(widget.file.path);
      if (fraction == null) return;

      final pages = _providers.read(readingProgressRepositoryProvider);
      if (await pages.load(widget.file.path) == null) {
        final page = (fraction.clamp(0.0, 1.0) * pageCount).ceil().clamp(
          1,
          pageCount,
        );
        await pages.save(widget.file.path, page);
        if (mounted) await _pageProgress?.load();
      }
      await offsets.clear(widget.file.path);
      _providers
        ..invalidate(lastReadingOffsetProvider(widget.file.path))
        ..invalidate(lastReadingProgressPageProvider(widget.file.path))
        ..invalidate(readingFractionProvider(widget.file.path));
    } finally {
      if (mounted) setState(() => _progressTrackingReady = true);
    }
  }

  void _handlePageChanged(int? page) {
    if (_progressTrackingReady) {
      _pageProgress?.onPositionChanged(page);
      _completion.onPage(
        page,
        _viewerController?.pageNavigation?.pageCount ?? 0,
      );
    }
    _trail.onPageChanged(page);
  }

  void _handleReadingFractionChanged(double fraction) {
    _scrollProgress?.onPositionChanged(fraction);
    final scroll = _viewerController?.scrollNavigation;
    if (scroll != null && scroll.canSeekReadingProgress) {
      _completion.onScroll(fraction, atEnd: scroll.showsEnd);
    }
  }

  void _onHighlightsChanged() =>
      _providers.invalidate(AchievementMetrics.highlights);

  void _onFinished() {
    if (!mounted || !widget.file.type.canBeMarkedRead) return;
    unawaited(DocumentCommands.finishReading(context, ref, widget.file));
  }

  void _openPageJump() {
    final controller = _viewerController;
    final pages = controller?.pageNavigation;
    if (controller == null || pages == null) return;
    DocumentPageJumpSheet.show(
      context: context,
      pages: pages,
      bookmarks: _bookmarks.value,
      returnPage: _trail.returnPage,
      onReturn: controller.returnToPrevious,
      onBrowsePages: () => _showNavigator(DocumentNavigatorTab.pages),
    );
  }

  Future<void> _rememberPageCount(int count) async {
    await _providers
        .read(pageCountRepositoryProvider)
        .save(widget.file.path, count);
    _providers.invalidate(pageCountProvider(widget.file.path));
  }

  Future<void> _openSearch() async {
    _headerVisibility.cancelAutoHide();
    setState(() => _searchActive = true);
    await _viewerController?.search?.prepare();
  }

  void _closeSearch() {
    setState(() => _searchActive = false);
    _searchController.clear();
    _viewerController?.search?.resetTextSearch();
    _headerVisibility.scheduleAutoHide();
  }

  void _onMenuOpenChanged(bool open) {
    if (!mounted) return;
    if (open) {
      _headerVisibility.beginInteraction();
    } else {
      _headerVisibility.endInteraction();
    }
  }

  void _rotate() => setState(() => _quarterTurns = _quarterTurns == 0 ? 1 : 0);

  void _toggleWarmFilter() => WarmFilterCommands.toggle(context, ref);

  Future<void> _openViewSheet() async {
    _headerVisibility.beginInteraction();
    await DocumentViewSheet.show(
      context: context,
      controller: _viewerController,
      supportsPageFlow: widget.file.type.supportsPaging,
      onToggleWarmFilter: _toggleWarmFilter,
    );
    _headerVisibility.endInteraction();
  }

  Future<void> _captureScreenshot() =>
      DocumentPageCapture.capture(context, _captureKey, widget.file.name);

  Future<void> _toggleBookmark() async {
    final page = _viewerController?.pageNavigation?.currentPage;
    if (page == null) return;
    final existing = _bookmarks.forPage(page);
    if (existing != null) {
      await _bookmarks.remove(existing.id);
    } else {
      await DocumentBookmarkPrompt.add(
        context: context,
        controller: _bookmarks,
        pageNumber: page,
      );
    }
  }

  void _showNavigator([DocumentNavigatorTab? tab]) {
    final pages = _viewerController?.pageNavigation;
    if (pages == null) return;
    DocumentNavigatorSheet.show(
      context: context,
      controller: pages,
      bookmarks: _bookmarks,
      highlights: _highlights,
      tab: tab,
    );
  }

  Future<void> _showSections() async {
    final sections = _viewerController?.sectionNavigation;
    if (sections == null) return;
    _headerVisibility.beginInteraction();
    await DocumentSectionsSheet.show(context: context, navigation: sections);
    _headerVisibility.endInteraction();
  }

  Future<void> _exportNotes(String documentTitle) => DocumentNotesExport.export(
    l10n: AppLocalizations.of(context)!,
    documentTitle: documentTitle,
    bookmarks: _bookmarks.value,
    highlights: _highlights.value,
  );

  bool _handleBackgroundTap() {
    if (_searchActive) return false;
    _headerVisibility.toggle();
    return true;
  }

  Widget? _buildContextMenu(
    BuildContext context,
    DocumentTextSelection selection,
    VoidCallback dismiss,
  ) {
    if (!DocumentContextMenuContent.hasEntries(selection)) return null;
    return DocumentContextMenuContent(
      selection: selection,
      highlights: _highlights,
      dismiss: dismiss,
      documentTitle:
          ref.read(documentTitleProvider(widget.file.path)) ?? widget.file.name,
    );
  }

  void _resolvePassword(String? password) {
    _passwordController.clear();
    _password.resolve(password);
  }

  bool get _paged =>
      widget.file.type.supportsPaging &&
      ref.watch(settingsProvider).value?.pageFlow == DocumentPageFlow.paged;

  Widget _buildLoadingBanner(DocumentFile file, {required bool paged}) {
    final heroTag = DocumentPageHeroTag.of(file);
    final buildLoading = DocumentFormatRegistry.forType(file.type).buildLoading;
    if (buildLoading != null) return buildLoading(file, heroTag: heroTag);
    return DocumentLoadingBanner(
      type: file.type,
      heroTag: heroTag,
      cover: DocumentThumbnail.of(file),
      paged: paged,
    );
  }

  Widget _buildContent(BuildContext context, DocumentFile file) {
    final paged = _paged;
    if (!_readingProgress.isReady) {
      return _buildLoadingBanner(file, paged: paged);
    }
    return DocumentFormatRegistry.forType(file.type).buildViewer(context, (
      file: file,
      initialPageNumber:
          _viewerController?.pageNavigation?.currentPage ??
          _pageProgress?.initialPosition ??
          1,
      initialReadingFraction:
          _viewerController?.scrollNavigation?.readProgress ??
          _scrollProgress?.initialPosition ??
          0,
      onReadingFractionChanged: _handleReadingFractionChanged,
      highlights: _highlights,
      onPageChanged: _handlePageChanged,
      onReady: _handleViewerReady,
      onBackgroundTap: _handleBackgroundTap,
      passwordProvider: _password.provide,
      buildContextMenu: _buildContextMenu,
      buildMagnifier: (context, content, contentSize) =>
          DocumentMagnifier(content: content, contentSize: contentSize),
      buildErrorBanner:
          (context, {required isPasswordProtected, required onBack}) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) widget.onLoadFailed?.call();
            });
            return DocumentErrorView(
              isPasswordProtected: isPasswordProtected,
              onBack: onBack,
            );
          },
      buildLoadingBanner: (context) => _buildLoadingBanner(file, paged: paged),
      paged: paged,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AppStableInsets(
      child: Stack(
        children: [
          Positioned.fill(
            child: AppRotation(
              quarterTurns: _quarterTurns,
              child: RotatedBox(
                quarterTurns: _quarterTurns,
                child: LayoutBuilder(
                  builder: (context, constraints) => _buildSurface(
                    context,
                    DocumentViewerLayout.of(constraints.biggest),
                  ),
                ),
              ),
            ),
          ),
          if (_password.isPrompting)
            Positioned.fill(
              child: DocumentPasswordPrompt(
                incorrect: _password.incorrect,
                controller: _passwordController,
                onCancel: () => _resolvePassword(null),
                onUnlock: () => _resolvePassword(_passwordController.text),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSurface(BuildContext context, DocumentViewerLayout layout) {
    final file = widget.file;
    final title = ref.watch(documentTitleProvider(file.path)) ?? file.name;
    final viewerController = _viewerController;
    final currentPage = viewerController?.pageNavigation?.currentPage;
    final fastScrollPages = viewerController?.pageNavigation;
    final warmReadingFilter =
        ref.watch(settingsProvider).value?.warmReadingFilter ?? false;
    final barsShown = !_password.isPrompting && !_searchActive;
    _immersive.apply(
      hideSystemBars: layout.isWide && !_headerVisibility.visible,
    );
    final actions = DocumentViewerActions(
      openView: _openViewSheet,
      rotate: _rotate,
      openNavigator: _showNavigator,
      openSections: _showSections,
      openPageJump: _openPageJump,
    );
    final pageReturn = viewerController == null
        ? null
        : DocumentPageReturn(
            trail: _trail,
            onReturn: viewerController.returnToPrevious,
          );

    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            key: _captureKey,
            child: DocumentReadingFilter(
              enabled: warmReadingFilter,
              child: Listener(
                onPointerMove: (event) => _scrollActivity.report(event.delta),
                child: DocumentDoubleTapZoom(
                  zoom: viewerController?.zoomControls,
                  child: KeyedSubtree(
                    key: ValueKey((_quarterTurns, _paged)),
                    child: _buildContent(context, file),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (!_searchActive &&
            !_password.isPrompting &&
            !_paged &&
            !layout.isWide &&
            DocumentFastScroller.suits(fastScrollPages))
          Positioned(
            top: AppHeader.height + AppSpacing.sm,
            bottom: _fastScrollBottomInset,
            right: 0,
            width: DocumentFastScroller.width,
            child: SafeArea(
              left: false,
              right: false,
              child: DocumentFastScroller(
                pages: fastScrollPages!,
                activity: _scrollActivity,
              ),
            ),
          ),
        DocumentViewerHeaderOverlay(
          visible: _headerVisibility.visible,
          topSafeArea: _quarterTurns == 0,
          onInteractionStart: _headerVisibility.beginInteraction,
          onInteractionEnd: _headerVisibility.endInteraction,
          maxWidth: layout.headerWidth,
          child: _searchActive
              ? AppCapsuleSurface(
                  child: DocumentViewerSearchBar(
                    controller: _searchController,
                    session: viewerController?.search,
                    onClose: _closeSearch,
                  ),
                )
              : DocumentViewerToolbar(
                  file: file,
                  title: title,
                  viewerController: viewerController,
                  onSearch: _openSearch,
                  onScreenshot: _captureScreenshot,
                  isBookmarked:
                      currentPage != null &&
                      _bookmarks.isBookmarked(currentPage),
                  onToggleBookmark: _toggleBookmark,
                  onShowPages: () => _showNavigator(DocumentNavigatorTab.pages),
                  onMenuOpenChanged: _onMenuOpenChanged,
                  onExportNotes:
                      DocumentNotesExport.hasContent(
                        _bookmarks.value,
                        _highlights.value,
                      )
                      ? () => _exportNotes(title)
                      : null,
                  notesCount:
                      _bookmarks.value.length + _highlights.value.length,
                ),
        ),
        if (viewerController != null &&
            !_password.isPrompting &&
            !_searchActive)
          DocumentReadingStrip(
            controller: viewerController,
            visible: !_headerVisibility.visible,
            onTap: _headerVisibility.toggle,
          ),
        if (barsShown && layout.isWide)
          DocumentViewerRail(
            visible: _headerVisibility.visible,
            controller: viewerController,
            actions: actions,
            onInteractionStart: _headerVisibility.beginInteraction,
            onInteractionEnd: _headerVisibility.endInteraction,
          ),
        if (barsShown && layout.isWide && pageReturn != null)
          Positioned(
            left: 0,
            bottom: 0,
            width: layout.headerWidth,
            child: AppFade(
              visible: _headerVisibility.visible,
              child: SafeArea(
                right: false,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: pageReturn,
                ),
              ),
            ),
          ),
        if (barsShown && !layout.isWide)
          DocumentViewerHeaderOverlay(
            visible: _headerVisibility.visible,
            topSafeArea: _quarterTurns == 0,
            edge: DocumentViewerBarEdge.bottom,
            onInteractionStart: _headerVisibility.beginInteraction,
            onInteractionEnd: _headerVisibility.endInteraction,
            child: DocumentViewerBottomBar(
              controller: viewerController,
              actions: actions,
              bookmarkPages: [
                for (final bookmark in _bookmarks.value) bookmark.pageNumber,
              ],
              pageReturn: pageReturn,
            ),
          ),
      ],
    );
  }
}
