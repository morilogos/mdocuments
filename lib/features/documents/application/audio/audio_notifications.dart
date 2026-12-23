import 'dart:async';
import 'dart:ui';

import 'package:audio_service/audio_service.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'audio_remote.dart';
import 'audio_snapshot.dart';

abstract interface class AudioNotifications {
  void publish(AudioSnapshot snapshot);

  void clear();
}

final class SystemAudioNotifications implements AudioNotifications {
  SystemAudioNotifications(this._remote);

  static const _channelId = 'uz.freyzan.mdocumentsmanager.audio';
  static const _icon = 'drawable/ic_audio_notification';
  static const _step = Duration(seconds: 10);

  final AudioRemote _remote;
  Future<_PlaybackHandler?>? _handler;
  String? _shownPath;

  @override
  void publish(AudioSnapshot snapshot) => unawaited(_publish(snapshot));

  @override
  void clear() => unawaited(_clear());

  Future<void> _publish(AudioSnapshot snapshot) async {
    final handler = await (_handler ??= _start());
    if (handler == null) return;
    final track = snapshot.track;
    if (_shownPath != track.path) {
      _shownPath = track.path;
      final cover = track.coverPath;
      handler.mediaItem.add(
        MediaItem(
          id: track.path,
          title: track.title,
          artist: track.info?.artist,
          album: track.info?.album,
          duration: snapshot.duration,
          artUri: cover == null ? null : Uri.file(cover),
        ),
      );
    }
    handler.playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.rewind,
          if (snapshot.playing) MediaControl.pause else MediaControl.play,
          MediaControl.fastForward,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.rewind,
          MediaAction.fastForward,
          MediaAction.stop,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: AudioProcessingState.ready,
        playing: snapshot.playing,
        updatePosition: snapshot.position,
        speed: snapshot.speed,
      ),
    );
  }

  Future<void> _clear() async {
    final handler = await _handler;
    if (handler == null) return;
    _shownPath = null;
    handler.playbackState.add(
      PlaybackState(processingState: AudioProcessingState.idle),
    );
    handler.mediaItem.add(null);
  }

  Future<_PlaybackHandler?> _start() async {
    try {
      return await AudioService.init(
        builder: () => _PlaybackHandler(_remote, _step),
        config: AudioServiceConfig(
          androidNotificationChannelId: _channelId,
          androidNotificationChannelName: _channelName(),
          androidNotificationIcon: _icon,
          fastForwardInterval: _step,
          rewindInterval: _step,
        ),
      );
    } on Object {
      return null;
    }
  }

  String _channelName() {
    final locale = PlatformDispatcher.instance.locale;
    final supported = AppLocalizations.supportedLocales.any(
      (candidate) => candidate.languageCode == locale.languageCode,
    );
    return lookupAppLocalizations(
      supported ? Locale(locale.languageCode) : const Locale('en'),
    ).audioNotificationChannel;
  }
}

final class _PlaybackHandler extends BaseAudioHandler {
  _PlaybackHandler(this._remote, this._step);

  final AudioRemote _remote;
  final Duration _step;

  @override
  Future<void> play() => _remote.play();

  @override
  Future<void> pause() => _remote.pause();

  @override
  Future<void> seek(Duration position) => _remote.seekTo(position);

  @override
  Future<void> rewind() => _remote.seekBy(-_step);

  @override
  Future<void> fastForward() => _remote.seekBy(_step);

  @override
  Future<void> stop() => _remote.stop();
}
