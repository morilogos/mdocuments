import 'dart:convert';

import 'package:flutter/services.dart';

import 'release_notes.dart';

class ReleaseNotesRepository {
  const ReleaseNotesRepository({this._bundle});

  static const folder = 'assets/release_notes/';

  final AssetBundle? _bundle;

  Future<ReleaseHistory> load() async {
    final bundle = _bundle ?? rootBundle;
    final manifest = await AssetManifest.loadFromAssetBundle(bundle);
    final paths = manifest.listAssets().where(
      (path) => path.startsWith(folder) && path.endsWith('.json'),
    );
    final releases = await Future.wait([
      for (final path in paths)
        bundle
            .loadString(path)
            .then(
              (text) => ReleaseNotes.fromJson(
                jsonDecode(text) as Map<String, Object?>,
              ),
            ),
    ]);
    return ReleaseHistory(releases);
  }
}
