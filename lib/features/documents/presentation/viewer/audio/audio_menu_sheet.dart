import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/audio/audio_playback.dart';
import 'package:reader_documents/features/documents/application/audio/audio_speed.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../actions/read_mark_texts.dart';
import 'audio_style.dart';

enum AudioMenuAction { toggleListened, share, info }

abstract final class AudioMenuSheet {
  static Future<AudioMenuAction?> show({
    required BuildContext context,
    required AudioPlayback playback,
    required bool listened,
  }) => AppSheet.showContent<AudioMenuAction>(
    context: context,
    builder: (context, _) =>
        _AudioMenuView(playback: playback, listened: listened),
  );

  static Future<void> showSpeed({
    required BuildContext context,
    required AudioPlayback playback,
  }) => AppSheet.showContent<void>(
    context: context,
    builder: (context, _) => Padding(
      padding: EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      child: AudioSpeedPicker(playback: playback),
    ),
  );
}

class _AudioMenuView extends StatelessWidget {
  const _AudioMenuView({required this.playback, required this.listened});

  final AudioPlayback playback;
  final bool listened;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    void choose(AudioMenuAction action) => Navigator.of(context).pop(action);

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
          AudioSpeedPicker(playback: playback),
          AppList(
            framed: false,
            items: [
              AppListItem(
                title: ReadMarkTexts.of(
                  DocumentType.audio,
                  l10n,
                ).action(read: listened),
                leading: AppIcons.headphones,
                onTap: () => choose(AudioMenuAction.toggleListened),
              ),
              AppListItem(
                title: l10n.pdfMenuShare,
                leading: AppIcons.share2,
                onTap: () => choose(AudioMenuAction.share),
              ),
              AppListItem(
                title: l10n.videoFileInfo,
                leading: AppIcons.info,
                onTap: () => choose(AudioMenuAction.info),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AudioSpeedPicker extends StatelessWidget {
  const AudioSpeedPicker({required this.playback, super.key});

  final AudioPlayback playback;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return ListenableBuilder(
      listenable: playback,
      builder: (context, _) => AppChipBar(
        children: [
          for (final speed in AudioSpeed.values)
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
