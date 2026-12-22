import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/controllers/video_playback_controller.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../actions/read_mark_texts.dart';
import 'video_style.dart';

enum VideoMenuAction { rotate, toggleWatched, share, info }

abstract final class VideoMenuSheet {
  static Future<VideoMenuAction?> show({
    required BuildContext context,
    required VideoPlaybackController playback,
    required bool watched,
  }) => AppSheet.showContent<VideoMenuAction>(
    context: context,
    builder: (context, _) =>
        _VideoMenuView(playback: playback, watched: watched),
  );

  static Future<void> showSpeed({
    required BuildContext context,
    required VideoPlaybackController playback,
  }) => AppSheet.showContent<void>(
    context: context,
    builder: (context, _) => Padding(
      padding: EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      child: VideoSpeedPicker(playback: playback),
    ),
  );
}

class _VideoMenuView extends StatelessWidget {
  const _VideoMenuView({required this.playback, required this.watched});

  final VideoPlaybackController playback;
  final bool watched;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    void choose(VideoMenuAction action) => Navigator.of(context).pop(action);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                AppText(l10n.videoSpeed, variant: AppTextVariant.title),
                AppText(l10n.videoSpeedNote, variant: AppTextVariant.caption),
              ],
            ),
          ),
          VideoSpeedPicker(playback: playback),
          AppList(
            framed: false,
            items: [
              AppListItem(
                title: l10n.videoRotate,
                leading: AppIcons.rotateScreen,
                onTap: () => choose(VideoMenuAction.rotate),
              ),
              AppListItem(
                title: ReadMarkTexts.of(
                  DocumentType.video,
                  l10n,
                ).action(read: watched),
                leading: AppIcons.eye,
                onTap: () => choose(VideoMenuAction.toggleWatched),
              ),
              AppListItem(
                title: l10n.pdfMenuShare,
                leading: AppIcons.share2,
                onTap: () => choose(VideoMenuAction.share),
              ),
              AppListItem(
                title: l10n.videoFileInfo,
                leading: AppIcons.info,
                onTap: () => choose(VideoMenuAction.info),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class VideoSpeedPicker extends StatelessWidget {
  const VideoSpeedPicker({required this.playback, super.key});

  final VideoPlaybackController playback;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return ListenableBuilder(
      listenable: playback,
      builder: (context, _) => AppChipBar(
        children: [
          for (final speed in VideoSpeed.values)
            AppChip(
              label: speed.label(locale),
              selected: speed == playback.speed,
              onPressed: () => playback.setSpeed(speed),
            ),
        ],
      ),
    );
  }
}
