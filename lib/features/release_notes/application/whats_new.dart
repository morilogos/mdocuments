import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_version.dart';
import '../data/pending_release_notes_store.dart';
import '../data/release_notes.dart';
import '../data/release_notes_repository.dart';

final releaseNotesRepositoryProvider = Provider<ReleaseNotesRepository>(
  (ref) => const ReleaseNotesRepository(),
);

final pendingReleaseNotesStoreProvider = Provider<PendingReleaseNotesStore>(
  (ref) => const PendingReleaseNotesStore(),
);

final releaseHistoryProvider = FutureProvider<ReleaseHistory>(
  (ref) => ref.watch(releaseNotesRepositoryProvider).load(),
);

final whatsNewProvider = Provider<WhatsNew>(
  (ref) => WhatsNew(
    store: ref.watch(pendingReleaseNotesStoreProvider),
    history: () => ref.read(releaseHistoryProvider.future),
  ),
);

class WhatsNew {
  const WhatsNew({required this._store, required this._history});

  final PendingReleaseNotesStore _store;
  final Future<ReleaseHistory> Function() _history;

  Future<void> noticeUpdate(String from) async {
    final version = AppVersion.tryParse(from);
    if (version == null) return;
    final pending = AppVersion.tryParse(await _store.load());
    if (pending != null && pending <= version) return;
    await _store.save('$version');
  }

  Future<List<ReleaseNotes>> takePending(String current) async {
    final since = AppVersion.tryParse(await _store.load());
    if (since == null) return const [];
    await _store.clear();
    final until = AppVersion.tryParse(current);
    if (until == null) return const [];
    return (await _history()).between(since, until);
  }
}
