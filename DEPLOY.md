# Deploy: Google Play CI/CD

Status: MDocuments is registered in Play Console. Build 7 was uploaded by
hand, and GitHub Actions uploaded build 8 as an internal testing draft.

## Decisions already made

- The visible version comes from the latest `v*` git tag, which
  semantic-release creates from the commit messages on `main`. GitHub
  Actions assigns the Android build number for Play uploads.
- Release track: closed testing first. Personal developer accounts created
  after November 2023 must run a closed test (at least 12 testers for 14 days
  in a row) before Play grants production access; until then CI uploads to
  the `alpha` (closed testing) track.
- Release builds come from `main`. There is no long-lived release branch.

## Already done

- Brand name: **MDocuments**. `applicationId`/`namespace` set to
  `uz.freyzan.mdocumentsmanager` (Android + iOS bundle id kept in sync).
  See the commit that moved `MainActivity.kt` and updated
  `build.gradle.kts` / `Info.plist` / `project.pbxproj`.
  The app was renamed from MDocumentsManager to MDocuments before the first
  Play upload; the package keeps the old name on purpose. Users never see
  it, and a Play package name can never change once the app is created.
- App icon redesigned 2026-12-23 (stack of sheets with an M, designed in
  Claude Design on the MDM Monochrome system) and generated with
  `flutter_launcher_icons` (adaptive icon for Android + full iOS set) from
  `assets/icon/icon.png` and `assets/icon/icon_foreground.png`; the
  splash glyphs and `assets/icon/launch_logo.png` use the same artwork.
- Store listing kept as code in `metadata/android/` (title, short/full
  description for en-US and ru-RU, icon, feature graphic, screenshots) and
  synced to Play by `.github/workflows/play-listing.yml` on merge to `main`;
  see `metadata/README.md`.
- Privacy policy page written: a React SPA in `web/privacy-policy/`
  (en/ru/uz, strings in `src/locales/`), last revised 2026-11-30:
  discloses the Library tab's requests to the Internet Archive/arXiv, the "open selected text in…"
  actions and Android backup, matching `DATA_SAFETY.md`.
- Data Safety form answer key written: `DATA_SAFETY.md` (one data type:
  in-app search history, ephemeral, because of the Library tab).
- Privacy policy contact email filled in (`web/privacy-policy/src/locales/`):
  freyzan2006@gmail.com.
- Phone screenshots retaken 2026-12-23 on the emulator (720×1440, en-US
  and ru-RU sets of 8): `metadata/android/<lang>/images/phoneScreenshots/`.
  Demo content only: public-domain books and audiobooks (LibriVox) and
  self-written DOCX notes; no personal files.
- Feature graphic redrawn 2026-12-23 in Claude Design: the icon split
  between the Graphite and Paper themes, the name, a format line and
  format chips, IBM Plex Sans + JetBrains Mono:
  `metadata/android/images/featureGraphic.png` (1024×500, RGB PNG, no alpha).
- GitHub Pages source is **GitHub Actions**: `.github/workflows/pages.yml`
  builds `web/privacy-policy/` and deploys it on push to `main`. Do not
  switch it back to "Deploy from a branch": there is no `docs/` folder, so
  the built-in `pages-build-deployment` job fails on every push. Verified
  live 2026-12-23:
  `https://morilogos.github.io/mdocuments/privacy-policy.html`
  — that's the URL for Play Console's privacy policy field.
- Upload keystore generated: `~/keystores/reader-documents/upload-keystore.jks`
  (alias `upload`, RSA 2048, valid until 2054-02-13, SHA-256 fingerprint
  `B6:9E:1E:27:5C:C8:FD:E8:33:FA:22:E9:F1:D7:05:7B:11:5B:B0:2D:F1:1F:8A:06:EC:C3:EA:0F:F1:FF:00:71`).
  **Back this file up outside this machine — losing it means losing the
  ability to update the app on Play, permanently.** Password is saved
  in your password manager (not repeated here).
- Release signing wired up in `android/app/build.gradle.kts`
  (`signingConfigs.release`, reading `android/key.properties`, which is
  now git-ignored along with `*.jks`/`*.keystore`). Verified: built a
  release APK and confirmed with `apksigner verify` that its signing
  certificate's SHA-256 matches the upload keystore's — it's genuinely
  signed with the upload key, not the debug one.

## Initial Play Console setup

1. Finish Google Play developer account verification.
2. Create the app in [Play Console](https://play.google.com/console): name, package name, store listing (synced from `metadata/android/` by the Play listing workflow), content rating, privacy policy URL (see above), data safety form (use `DATA_SAFETY.md`).
3. Optional: tablet screenshots (not captured — no tablet/emulator on hand this session).
4. Build and upload the **first** release manually through the Play Console UI. Build it with the `Release (Android)` workflow, track `none`, and download the `.aab` from the run's artifacts (or locally: `flutter build appbundle --release`). The Play Developer API cannot create a new app or do this first upload — only update an app that already has at least one release.
5. In Google Cloud Console: enable the **Google Play Android Developer API**, create a service account, download its JSON key.
6. In Play Console → Users and permissions: invite that service account and
   grant it testing-track release permissions for MDocuments.

## GitHub repo secrets to add (Settings → Secrets and variables → Actions)

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 ~/keystores/reader-documents/upload-keystore.jks` output |
| `ANDROID_KEYSTORE_PASSWORD` | the password saved in your password manager |
| `ANDROID_KEY_ALIAS` | `upload` |
| `ANDROID_KEY_PASSWORD` | same as `ANDROID_KEYSTORE_PASSWORD` (keystore and key password were generated identical) |
| `PLAY_SERVICE_ACCOUNT_JSON` | full contents of the service account JSON key from step 5 |

## Versioning

`.github/workflows/semantic-release.yml` runs after successful push CI on
`main`. It reads the conventional commit messages since the last `v*` tag
and picks the next version:

| Commit | Release |
|---|---|
| `fix:`, `perf:`, `refactor:` | patch, `1.2.3` → `1.2.4` |
| `feat:` | minor, `1.2.3` → `1.3.0` |
| `!` after the type or a `BREAKING CHANGE:` footer | major, `1.2.3` → `2.0.0` |
| `docs:`, `chore:`, `test:`, `ci:`, `style:`, `build:` | no release |

When there is something to release, it tags the checked commit `vx.y.z`,
publishes a GitHub Release with the notes, and, if Android build inputs
changed since the previous tag, starts `Release (Android)` with
`track=alpha`, that version, and the exact tagged commit SHA. Nothing is
committed back to `main`, so
the `Protect main` ruleset needs no bypass and no personal token is
involved. The configuration lives in [`.releaserc.json`](.releaserc.json).

The `version:` line in `pubspec.yaml` is only used for local builds and
when no tag exists. Release builds pass the tag's version as
`--build-name`.

### Release notes

Before merging a release, add `assets/release_notes/<x.y.z>.json` for the
version semantic-release will pick: the date and each user-facing change
with an icon and a title and body in en, ru and uz. The app shows it once
after the update and keeps every file in its release history. The Android
build turns the same file into Google Play's "What's new" for `en-US` and
`ru-RU` (`tool/play_whats_new.dart`, 500 characters each: bodies are
dropped from the end when they do not fit). Without the file the release
still ships, with no notes in the app or on Play.

Pull requests are squash-merged, so the PR title becomes the commit
message. `.github/workflows/pr-title.yml` checks that it is a conventional
commit, such as `feat(viewer): grouped actions menu`.

## CI/CD

`.github/workflows/release.yml` (`Release (Android)`) is started by
Semantic Release for every new version with Android changes and releases
that commit to the `alpha` closed testing track.
To publish a tested bundle to production, run `Promote Android to production`
from `main` and enter the `versionCode` of the latest completed `alpha`
release in Play Console. The job waits for approval from the required
reviewer in the GitHub `production` environment, then assigns that same
bundle to production through the Google Play API. It does not rebuild or
upload the bundle. The service account needs production release permission
for MDocuments in Play Console. Testing tracks use the `play-testing`
environment without an approval gate. Promotion refuses an older alpha
bundle, a version already on production, or a production track with a
pending release. Resolve those cases in Play Console first.

Documentation and store metadata changes use a lightweight `check`.
Other changes run static checks, Flutter tests, and Rust tests in
parallel. Changes to Android build inputs also compile a debug Android APK.
Outdated CI runs for the same pull request are cancelled; `main` and
release runs are not cancelled. Tests, workflow files, and desktop or iOS
files can require full CI without changing the Android bundle. The path
rules live in [`classify-changes.sh`](.github/scripts/classify-changes.sh).

For an eligible release, the packaging workflow validates inputs and
secrets in `prepare`, signs and stores the AAB in `build`, then verifies
the downloaded artifact before `publish` uploads it to Play.

Run the workflow manually from the Actions tab to build an artifact
(`track=none`) or choose a testing track and release status. Manual Play
uploads require full successful CI for the selected commit on `main`.
Use `source_sha` to select an earlier tested commit; when a version is
given, its `v*` tag must point to that commit. Play uploads always require
a version tag at the selected commit.
Run CI manually if the automatic run took the lightweight path.
Every run builds and verifies a signed AAB and keeps it as a 30-day
artifact. The Android build jobs cache Flutter, Rust, and Gradle dependencies.

Builds use the `version` input or, when it is empty, the latest `v*`
tag as the version name (`pubspec.yaml` only without tags). Play uploads set
`versionCode` to the release workflow run number plus 5. Run 3 uploaded
build 8, so this continues from the highest code already in Play. Every
new workflow run has a new number. A rerun keeps its original number,
so start a new run if Google Play already accepted that build number.
Production promotion retains the alpha bundle's `versionCode`. Build-only
runs keep the build number from `pubspec.yaml`. Release builds display only
the version name in the app; debug builds also show the build number.
