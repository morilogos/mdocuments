import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/audio_providers.dart';
import 'package:reader_documents/features/documents/application/controllers/reading_progress_controller.dart';
import 'package:reader_documents/features/documents/application/controllers/video_playback_controller.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/application/video_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/video/video_info.dart';
import 'package:reader_documents/features/documents/data/video/video_preview_store.dart';
import 'package:reader_documents/features/documents/data/video/video_host.dart';
import 'package:reader_documents/l10n/app_localizations.dart';
import 'package:video_player/video_player.dart';

import '../../actions/document_commands.dart';
import '../../actions/document_sharing.dart';
import '../common/document_immersive_mode.dart';
import '../common/document_info_sheet.dart';
import '../header_visibility_controller.dart';
import 'video_controls.dart';
import 'video_error_view.dart';
import 'video_gesture_layer.dart';
import 'video_loading_skeleton.dart';
import 'video_menu_sheet.dart';
import 'video_orientation.dart';
import 'video_style.dart';

class VideoPlayerScreen extends ConsumerStatefulWidget {
  const VideoPlayerScreen({
    required this.file,
    this.onReady,
    this.onLoadFailed,
    super.key,
  });

  final DocumentFile file;
  final VoidCallback? onReady;
  final VoidCallback? onLoadFailed;

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen> {
  static const _chromeHideDelay = Duration(seconds: 3);
  static const _hiddenLineHeight = 2.0;

  final _chrome = HeaderVisibilityController(autoHideDelay: _chromeHideDelay);
  final _immersive = DocumentImmersiveMode();
  final _orientation = VideoOrientation();
  late final ProviderContainer _providers;
  late final VideoPlaybackController _playback;
  VideoInfo? _info;
  Uint8List? _poster;

  DocumentFile get _file => widget.file;

  @override
  void initState() {
    super.initState();
    _providers = ProviderScope.containerOf(context, listen: false);
    _playback = VideoPlaybackController(
      path: _file.path,
      speeds: ref.read(videoSpeedRepositoryProvider),
      onFinished: _onFinished,
      progress: ReadingProgressController(
        repository: ref.read(readingOffsetRepositoryProvider),
        defaultPosition: 0.0,
        documentPath: _file.path,
        onSaved: _onProgressSaved,
      ),
    );
    unawaited(ref.read(audioPlaybackProvider).pause());
    _chrome.addListener(_onChromeChanged);
    _playback.addListener(_revealWhenEnded);
    unawaited(_start());
  }

  Future<void> _start() async {
    final poster = _preparePoster();
    await _playback.load();
    await poster;
    if (!mounted) return;
    if (_playback.failed) {
      widget.onLoadFailed?.call();
      return;
    }
    widget.onReady?.call();
    final size = _playback.value.size;
    final landscape = size.width > size.height;
    if (_info == null || _orientation.landscape != landscape) {
      await _orientation.fit(landscape: landscape);
    }
    _chrome.scheduleAutoHide();
  }

  Future<void> _preparePoster() async {
    final previews = VideoPreviewStore.instance;
    final info = await previews.info(_file.path);
    final poster = await previews.frame(_file.path);
    if (!mounted) return;
    setState(() {
      _info = info;
      _poster = poster;
    });
    if (info != null) await _orientation.fit(landscape: info.isLandscape);
  }

  void _onProgressSaved() =>
      _providers.invalidate(lastReadingOffsetProvider(_file.path));

  void _onFinished() {
    if (mounted) unawaited(DocumentCommands.finishReading(context, ref, _file));
  }

  void _onChromeChanged() {
    _immersive.apply(hideSystemBars: !_chrome.visible);
    if (mounted) setState(() {});
  }

  void _revealWhenEnded() {
    if (_playback.ended) _chrome.pin();
  }

  void _keepChrome() => _chrome.scheduleAutoHide();

  void _close() => Navigator.of(context).maybePop();

  Future<void> _openMenu() async {
    _chrome.beginInteraction();
    final watched =
        ref.read(readMarksProvider.notifier).markOf(_file.path)?.read ?? false;
    final action = await VideoMenuSheet.show(
      context: context,
      playback: _playback,
      watched: watched,
    );
    _chrome.endInteraction();
    if (!mounted || action == null) return;
    switch (action) {
      case VideoMenuAction.rotate:
        await _orientation.rotate();
      case VideoMenuAction.toggleWatched:
        await DocumentCommands.toggleRead(context, ref, _file);
      case VideoMenuAction.share:
        await DocumentSharing.share(context, _file);
      case VideoMenuAction.info:
        await _showInfo();
    }
  }

  Future<void> _openSpeed() async {
    _chrome.beginInteraction();
    await VideoMenuSheet.showSpeed(context: context, playback: _playback);
    _chrome.endInteraction();
  }

  Future<void> _showInfo() {
    final size = _playback.value.size;
    return DocumentInfoSheet.show(
      context: context,
      file: _file,
      title: _file.name,
      format: [
        _file.formatLabel,
        if (!size.isEmpty) '${size.width.round()}×${size.height.round()}',
        _playback.duration.clock,
      ].join(' · '),
    );
  }

  Future<void> _openExternally() async {
    final opened = await const VideoHost().openExternally(
      _file.path,
      _file.mimeType,
    );
    if (opened || !mounted) return;
    AppToast.show(
      context: context,
      icon: AppIcons.videoOff,
      title: Text(AppLocalizations.of(context)!.videoNoPlayerApp),
    );
  }

  @override
  void dispose() {
    _chrome
      ..removeListener(_onChromeChanged)
      ..dispose();
    _playback
      ..removeListener(_revealWhenEnded)
      ..dispose();
    _immersive.restore();
    unawaited(_orientation.restore());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: ColoredBox(
      color: VideoStyle.background,
      child: ListenableBuilder(
        listenable: _playback,
        builder: (context, _) => _playback.failed
            ? SafeArea(
                child: VideoErrorView(
                  onOpenExternally: _openExternally,
                  onBack: _close,
                ),
              )
            : _buildPlayer(context),
      ),
    ),
  );

  Widget _buildPlayer(BuildContext context) {
    final visible = _chrome.visible;
    final motion = context.tokens.motion;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!_playback.started)
          VideoPosterSkeleton(info: _info, frame: _poster),
        if (_playback.ready)
          Center(
            child: AspectRatio(
              aspectRatio: _playback.value.aspectRatio,
              child: VideoPlayer(_playback.player),
            ),
          ),
        if (_playback.ready)
          VideoGestureLayer(
            playback: _playback,
            onTap: _chrome.toggle,
            onSeekStart: _keepChrome,
          ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: IgnorePointer(
              ignoring: !visible,
              child: AnimatedOpacity(
                opacity: visible ? 1 : 0,
                duration: motion.quick,
                child: Column(
                  children: [
                    VideoTopBar(
                      file: _file,
                      duration: _playback.ready
                          ? _playback.duration
                          : _info?.duration,
                      onBack: _close,
                      onMore: _openMenu,
                    ),
                    const Spacer(),
                    if (_playback.ready)
                      VideoBottomBar(
                        playback: _playback,
                        onRotate: _orientation.rotate,
                        onSpeed: _openSpeed,
                        onInteraction: _keepChrome,
                      )
                    else
                      const VideoBottomBarSkeleton(),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (!visible)
          Align(
            alignment: Alignment.bottomLeft,
            child: FractionallySizedBox(
              widthFactor: _playback.fraction,
              child: Container(
                height: _hiddenLineHeight,
                color: VideoStyle.ink,
              ),
            ),
          ),
      ],
    );
  }
}
