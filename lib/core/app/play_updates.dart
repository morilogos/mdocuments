import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/notifications/application/notifications_notifier.dart';
import 'package:reader_documents/features/notifications/data/notification_event.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import 'play_update_channel.dart';
import 'play_update_installer.dart';

/// Connects the Android Play update flow to the app's install notification.
class PlayUpdates extends ConsumerStatefulWidget {
  const PlayUpdates({super.key});

  @override
  ConsumerState<PlayUpdates> createState() => _PlayUpdatesState();
}

class _PlayUpdatesState extends ConsumerState<PlayUpdates> {
  static const _channel = PlayUpdateChannel();

  late final AppLifecycleListener _lifecycle;
  bool _checking = false;
  bool _installing = false;
  bool _readyNoticeShown = false;

  bool get _isForeground =>
      mounted &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    _channel.onDownloaded(_onReady);
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _readyNoticeShown = false;
        unawaited(_check());
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_check()));
  }

  Future<void> _check() async {
    if (!_isForeground || _checking) return;
    _checking = true;
    try {
      if (await _channel.check()) _onReady();
    } finally {
      _checking = false;
    }
  }

  void _onReady() {
    unawaited(
      ref.read(notificationsProvider.notifier).post(const AppUpdateReady()),
    );
    _showReadyToast();
  }

  void _showReadyToast() {
    if (!_isForeground || _readyNoticeShown || _installing) return;
    _readyNoticeShown = true;
    final l10n = AppLocalizations.of(context)!;
    AppToast.show(
      context: context,
      title: Text(l10n.playUpdateReady),
      visibleFor: const Duration(seconds: 20),
      action: AppToastAction(
        label: l10n.playUpdateInstall,
        onPressed: () => unawaited(_install()),
      ),
    );
  }

  Future<void> _install() async {
    if (!_isForeground || _installing) return;
    _installing = true;
    try {
      await PlayUpdateInstaller.install(context);
    } finally {
      _installing = false;
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _channel.onDownloaded(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
