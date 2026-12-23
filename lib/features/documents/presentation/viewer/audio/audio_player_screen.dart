import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/audio/audio_playback.dart';
import 'package:reader_documents/features/documents/application/audio_providers.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/audio/audio_info.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/video/video_host.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../actions/document_commands.dart';
import '../../actions/document_sharing.dart';
import '../common/document_info_sheet.dart';
import '../common/media_clock.dart';
import 'audio_controls.dart';
import 'audio_cover.dart';
import 'audio_error_view.dart';
import 'audio_loading_skeleton.dart';
import 'audio_menu_sheet.dart';
import 'audio_style.dart';

class AudioPlayerScreen extends ConsumerStatefulWidget {
  const AudioPlayerScreen({
    required this.file,
    this.onReady,
    this.onLoadFailed,
    super.key,
  });

  final DocumentFile file;
  final VoidCallback? onReady;
  final VoidCallback? onLoadFailed;

  @override
  ConsumerState<AudioPlayerScreen> createState() => _AudioPlayerScreenState();
}

class _AudioPlayerScreenState extends ConsumerState<AudioPlayerScreen> {
  late final AudioPlayback _playback;
  late final StreamSubscription<DocumentFile> _finished;

  DocumentFile get _file => widget.file;

  @override
  void initState() {
    super.initState();
    _playback = ref.read(audioPlaybackProvider);
    _finished = _playback.finishedTracks.listen(_onFinished);
    unawaited(_start());
  }

  Future<void> _start() async {
    await _playback.open(_file);
    if (!mounted) return;
    if (_playback.plays(_file) && _playback.failed) {
      widget.onLoadFailed?.call();
    } else {
      widget.onReady?.call();
    }
  }

  void _onFinished(DocumentFile file) {
    if (mounted && file.path == _file.path) {
      DocumentCommands.showFinished(context, ref, file);
    }
  }

  void _close() => Navigator.of(context).maybePop();

  Future<void> _openMenu() async {
    final listened =
        ref.read(readMarksProvider.notifier).markOf(_file.path)?.read ?? false;
    final action = await AudioMenuSheet.show(
      context: context,
      playback: _playback,
      listened: listened,
    );
    if (!mounted || action == null) return;
    switch (action) {
      case AudioMenuAction.toggleListened:
        await DocumentCommands.toggleRead(context, ref, _file);
      case AudioMenuAction.share:
        await DocumentSharing.share(context, _file);
      case AudioMenuAction.info:
        await _showInfo();
    }
  }

  Future<void> _showInfo() {
    final info = ref.read(audioInfoProvider(_file.path)).value;
    return DocumentInfoSheet.show(
      context: context,
      file: _file,
      title: info?.title ?? _file.name,
      format: [
        _file.formatLabel,
        if (_playback.duration > Duration.zero) _playback.duration.clock,
        ?info?.credits,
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
      icon: AppIcons.audioOff,
      title: Text(AppLocalizations.of(context)!.audioNoPlayerApp),
    );
  }

  @override
  void dispose() {
    unawaited(_finished.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final info = ref.watch(audioInfoProvider(_file.path)).value;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: palette.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: ColoredBox(
        color: palette.paper,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _playback,
            builder: (context, _) {
              final current = _playback.plays(_file);
              final failed = current && _playback.failed;
              final ready = current && _playback.ready;
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    AudioHeader(
                      file: _file,
                      duration: ready ? _playback.duration : info?.duration,
                      onBack: _close,
                      onMore: ready ? _openMenu : null,
                    ),
                    Expanded(
                      child: failed
                          ? AudioErrorView(
                              onOpenExternally: _openExternally,
                              onBack: _close,
                            )
                          : _buildPlayer(context, info, ready: ready),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPlayer(
    BuildContext context,
    AudioInfo? info, {
    required bool ready,
  }) {
    final locale = Localizations.localeOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.xl),
          Expanded(
            child: _AudioArtwork(file: _file, loading: !ready),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (info == null && !ready)
            const AudioTitleSkeleton()
          else
            _AudioTitle(
              title: info?.title ?? _file.name,
              credits: info?.credits,
            ),
          const SizedBox(height: AppSpacing.xl),
          if (ready)
            AudioTimeline(playback: _playback)
          else
            const AudioTimelineSkeleton(),
          const SizedBox(height: AppSpacing.md),
          AudioTransport(
            playing: ready && _playback.playing,
            speed: _playback.speed.label(locale),
            onToggle: ready
                ? _playback.togglePlay
                : (_playback.plays(_file) ? null : _start),
            onSeekBack: ready
                ? () => _playback.seekBy(-AudioPlayback.seekStep)
                : null,
            onSeekForward: ready
                ? () => _playback.seekBy(AudioPlayback.seekStep)
                : null,
            onSpeed: ready
                ? () => AudioMenuSheet.showSpeed(
                    context: context,
                    playback: _playback,
                  )
                : null,
            onShare: () => DocumentSharing.share(context, _file),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _AudioArtwork extends StatelessWidget {
  const _AudioArtwork({required this.file, required this.loading});

  static const _maxSide = 360.0;

  final DocumentFile file;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final cover = AudioCover(file: file, borderRadius: tokens.radii.lg);
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = [
          constraints.maxWidth,
          constraints.maxHeight,
          _maxSide,
        ].reduce(math.min);
        return Center(
          child: Container(
            width: side,
            height: side,
            decoration: BoxDecoration(
              borderRadius: tokens.radii.lg,
              boxShadow: tokens.elevation.pop,
            ),
            child: loading ? AppPulse(child: cover) : cover,
          ),
        );
      },
    );
  }
}

class _AudioTitle extends StatelessWidget {
  const _AudioTitle({required this.title, required this.credits});

  final String title;
  final String? credits;

  @override
  Widget build(BuildContext context) {
    final credits = this.credits;
    return Column(
      spacing: AppSpacing.xs,
      children: [
        AppText(
          title,
          variant: AppTextVariant.title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (credits != null)
          AppText(
            credits,
            variant: AppTextVariant.body,
            color: context.tokens.palette.ink2,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}
