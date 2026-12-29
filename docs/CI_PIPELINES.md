# CI Pipelines

Four GitHub Actions workflows exist under `.github/workflows/`: CI on every push/PR, a manual **pre-release** (test APK on GitHub), and two manual **Store** workflows (upload to Play, then promote — which also publishes the GitHub release). They are **not identical** to each other and none is a single generic "lint → test → build" pipeline — read the actual YAML before assuming behavior, this page is a map, not a substitute.

## `Development - Android.yml` ("Android CI - Development")

Triggers: push/PR to `main`.

- **`build` job**: `flutter pub get`, then `flutter pub get` in every `packages/*` (the root `flutter analyze` resolves each package through its own `.dart_tool`, so `caravella_gms_foss`'s `camera`/`zxing2` would otherwise be undefined imports) → `flutter analyze` → guard scripts (`validate_package_boundaries.sh`, `validate_accessibility.sh --skip-tests`, `validate_design_tokens.sh`) → `flutter test --coverage` → **coverage floor** (`./check_coverage.sh coverage/lcov.info 59 '^lib/l10n/'`: line coverage of `lib/`, generated localizations excluded, may not drop below 59%; it was 60.2% when the floor was set) → `flutter pub get && flutter test --coverage` in every `packages/*` → coverage floors for `caravella_core` (46%, was 47.1%) and `caravella_core_ui` (58%, was 59.4%) → upload of `coverage/lcov.info` as the `coverage-report` artifact → **F-Droid (FOSS) variant guard** (`./build_variant.sh fdroid-lock --check` — fails if `pubspec.fdroid.lock` is out of date, run `./build_variant.sh fdroid-lock` and commit it after any dependency change —, `./build_variant.sh foss`, `flutter analyze`, `./build_variant.sh check` — fails if a non-free Google artifact reaches the release classpath — then `./build_variant.sh gms`; see [caravella_gms](PACKAGE_CARAVELLA_GMS.md)) → build a **signed staging APK**:
  ```bash
  flutter build apk --flavor staging --release \
    --dart-define=FLAVOR=staging \
    --dart-define=ENABLE_TALKER_SCREEN=true \
    --dart-define=ENABLE_PLAY_UPDATES=true \
    --dart-define=ENABLE_BLUETOOTH_SYNC=true \
    --dart-define=ENABLE_GOOGLE_DRIVE_SYNC=true \
    --dart-define=ENABLE_ANDROID_WIDGET=true \
    --dart-define=UNSPLASH_ACCESS_KEY=$UNSPLASH_ACCESS_KEY
  ```
  then the **native unit tests** (`cd android && ./gradlew :app:testStagingDebugUnitTest`: `android/app/src/test`, App Functions on Robolectric and the widget formatting). This is the sequence AGENTS.md means by "match this locally before pushing" — reproduce it with `flutter pub get && flutter analyze && flutter test` before opening a PR.

Publishing a release on GitHub no longer builds anything or bumps `pubspec.yaml` (an older `release` job did both, which is where the bot-authored "Bump version" commits and the `v1.9.x-dev` pre-releases come from). The version is bumped by hand as part of preparing a release (`.claude/skills/plan-create-release`).

## `Pre-release - Android.yml` ("Android CI - Pre-release")

Manually triggered with input `target_branch`. A test build for sideloading; **nothing goes to Google Play** and `pubspec.yaml` isn't touched.

- Tag `v<version>-rc.<n>`: `<version>` from `pubspec.yaml`, `<n>` one past the highest existing `rc` tag of that version (`v2.0.2-rc.1`, `-rc.2`, …). Fails if the tag `v<version>` already exists (that version was released) — bump the version first.
- The APK is built with `--build-name=<version>-rc.<n>`, so the app shows which test build it is (Settings › Info and Android's app info read `2.0.3-rc.30-staging` — the flavor's `versionNameSuffix` is appended). The version code stays the one in `pubspec.yaml`.
- First the **main flows on an emulator** (job `e2e`, the reusable [`e2e.yml`](#e2eyml-android-ci---main-flows-emulator)); the rest runs only when they pass.
- Runs `flutter analyze`, the package boundary guard, `flutter test` and every package's tests, then builds the **signed staging APK** with the same flags as the CI `build` job (Talker screen on, widget on). Staging installs next to the Play app (`io.caravella.egm.staging`, "Caravella - Staging", own data).
- Publishes a GitHub **pre-release** (never marked Latest) on the built commit with `io_caravella_egm-staging-<version>-rc.<n>.apk` + `.sha256`, and notes from `CHANGELOG.md` `[Unreleased]` (via [`.github/scripts/release_notes.py`](../.github/scripts/release_notes.py)) plus a compare link to the previous rc, or to the last store release for `rc.1`. It fails if `[Unreleased]` is empty.

## `e2e.yml` ("Android CI - Main flows (emulator)")

The app's main flows on a real Android build, from a fresh install: `integration_test/app_flow_test.dart` (welcome screen → group wizard with two people → an expense from Home's + → the group page and Balances / Settle up → the expense's amount changed, then deleted). It runs `flutter test integration_test --flavor dev --dart-define=FLAVOR=dev` on an API 34 `google_apis` x86_64 emulator (`reactivecircus/android-emulator-runner`, KVM enabled on the runner), in about 10-15 minutes, so it is **not part of every PR's CI**:

- called by `Pre-release - Android.yml` before each rc (`workflow_call`, with the rc's branch), which publishes only when it passes;
- on pull requests that change `integration_test/` or this workflow, and by hand (`workflow_dispatch`).

The texts are the English ones, so the device must be in English. Locally, on a running emulator (its dev-flavor data is wiped first): `adb shell pm clear io.caravella.egm.dev && flutter test integration_test --flavor dev --dart-define=FLAVOR=dev`. The test gives `FlutterError.onError` back to the test after `app.main()`: the app's own handler would swallow a failed expectation and leave the run hanging.

## `Store - Android.yml` ("Android CI - Store")

Manually triggered (`workflow_dispatch`) with inputs `target_branch` and `track` (`internal`/`alpha`/`beta`/`production`).

Steps: checkout → validate track → `flutter pub get` (root, then every `packages/*`) → `flutter analyze` → `flutter test` → build a **signed prod App Bundle**:
```bash
flutter build appbundle --flavor prod --release \
  --dart-define=FLAVOR=prod \
  --dart-define=ENABLE_PLAY_UPDATES=true \
  --dart-define=ENABLE_BLUETOOTH_SYNC=true \
  --dart-define=ENABLE_GOOGLE_DRIVE_SYNC=true \
  --dart-define=ENABLE_ANDROID_WIDGET=true \
  --dart-define=UNSPLASH_ACCESS_KEY=$UNSPLASH_ACCESS_KEY
```
→ generates a SHA256 checksum → uploads the artifact → **uploads directly to Google Play** via `r0adkll/upload-google-play@v1` → prepares a **draft GitHub release** `v<version>` on the built commit, with a **prod APK** built from the same commit and flags (`io_caravella_egm-<version>.apk` + `.sha256`) and notes from the `CHANGELOG.md` section `[<version>]` (falling back to `[Unreleased]`, with a warning, if the changelog isn't finalized yet). A draft is not public and creates no tag until it's published; re-running the workflow for the same version replaces it, and it leaves an already published release alone.

Both GitHub releases, pre-release and store, have **two APKs**: `…-arm64.apk` (about 60 MB, only the arm64 libraries) and the universal one (about 155 MB, three ABIs, the name it always had). The small one is a second `flutter build apk --target-platform android-arm64 -P apkAbi=arm64-v8a`: the `apkAbi` property in `android/app/build.gradle.kts` leaves the other ABIs' libraries out, also those of ML Kit. Not `--split-per-abi`, whose higher versionCode would keep that APK from being replaced by the universal one.

The APK is signed with the upload key, while Play delivers the app re-signed with the Play App Signing key, so it can't update an install that came from Play — the release notes say so.

The upload authenticates as the service account in the `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` secret (`play-deploy@elegant-obelisk-472510-g8.iam.gserviceaccount.com`, Google Play Android Developer API enabled in its Cloud project). That account must be a Play Console user (**Users and permissions**) with app permissions on *Caravella* to release to testing tracks and production; without them the step fails with `The caller does not have permission`, which is why every run before 2.0.0 stopped at the upload.

Besides the AAB, the Store workflow uploads an `io_caravella_egm-<version>-mapping` artifact (R8 `mapping.txt` + `native-debug-symbols.zip`, kept 90 days). Play already gets both from inside the AAB but never lets you download them again, so this copy is what you use to retrace obfuscated class names that Play Console shows in recommendations or crash reports.

## `Store - Promote.yml` ("Android CI - Store Promote")

Manually triggered with inputs `target_branch`, `track` (default `production`), `rollout` (user fraction, `1` = full), `promote_release` (off = listing-only update, track untouched), `update_listing` and `dry_run`. It builds nothing: it promotes the version code already uploaded by `Store - Android.yml` (read from `pubspec.yaml` on `target_branch`), in one Play edit via [`.github/scripts/play_publish.py`](../.github/scripts/play_publish.py):
- sets the track's release to that version code, with release notes from `store/changelog/release-notes-<version>.xml` (one `<locale>` block per language, ≤500 chars each);
- replaces each existing store listing's **title, short and full description** with the first ("App Name", ≤30 chars), "Short Description" (≤80) and "Full Description" (≤4000) sections of `store/metadata/listing_<lang>.md`, and its **feature graphic** with `store/assets/feature-graphic/<lang>.png` (1024×500) when that file exists. With `titles_only` (and `promote_release` off) it changes just the titles, leaving descriptions and images as they are on Play. Regional variants share one file (`es-ES`/`es-419`/`es-US` → `listing_es.md`, `pt-BR`/`pt-PT` → `listing_pt.md`).

Phone screenshots are replaced the same way from `store/screenshots/<lang>/*.jpg` (sorted by file name, max 8; `es-*`/`pt-*` variants share a folder). They are framed marketing shots (1080×1920, localized caption on brand teal, phone frame) rendered from `store/screenshots/frame.html?lang=<lang>&i=<0-7>` around the raw captures in `store/screenshots/raw/`. To refresh them: install the prod build on an emulator (AAB from the Store run artifact → `bundletool build-apks --connected-device`), restore the demo backup produced by `store/screenshots/demo/make_demo.py` (Settings → Data management → Restore), turn off *Protect screen*, enable status-bar demo mode, capture each screen with `adb exec-out screencap -p` (`demo/adb_ui.py` taps UI nodes by label), then re-render `frame.html` for every language at a 1080×1920 viewport and export as JPEG. `frame.html` draws the raw captures on a 1280×2856 canvas: on a 1080×2400 emulator use `adb shell wm size 1280x2856` + `wm density 500` and gesture navigation (`cmd overlay enable-exclusive --category com.android.internal.systemui.navbar.gestural`). Its `fixQr` step paints over the emulator-only warning under the QR code (2.4 Invite sheet: rows 2178–2262 on `raw/04-qr.png`) — re-measure it whenever that capture changes. Without the release keystore, a local `flutter build apk --flavor prod --release` can be `zipalign`ed and signed with `~/.android/debug.keystore` (`apksigner`) for the emulator, after uninstalling a store-signed install. Since 2.4 the demo data gives Bruges, Ski and Chicago a color instead of a photo, and Norway's photo is set in the app (group settings › General › Background › From gallery, `/sdcard/Pictures/fjord.jpg`): a photo pushed into `Android/data` by adb isn't readable by the app. `make_demo.py` dates everything relative to its `NOW`; when the demo data is older than today, shifting the dates in the app's SQLite database (`run-as` copy of `databases/expense_groups.db`, millisecond columns `groups.start_date/end_date/timestamp`, `expenses.date`) keeps "today" populated; on an emulator without Play services `adb root` then `adb shell date MMDDhhmmYYYY.ss` (with `settings put global auto_time 0`) sets the clock, e.g. to 14:00 so Home says "Good afternoon". Status-bar demo mode also takes `network -e wifi show -e level 4 -e fully true` (no "!" on the Wi-Fi icon) and `notifications -e visible false`. Copy every language's set to `fastlane/metadata/android/{en-US,it-IT,es-ES,pt-BR,zh-CN}/images/phoneScreenshots/` (named `1.jpg`…`8.jpg`) for F-Droid.

Foldable screenshots (Play asks for 3 since the 2027 foldable requirements, #909: unfolded 1:1, unfolded 4:3, folded portrait 10:16; each side 960–3,840 px) live in `store/screenshots/<lang>/fold/01-03.jpg`, a subfolder so `play_publish.py` doesn't send them as phone screenshots; they are uploaded by hand in Play Console (Store listing › Foldable screenshots). They are rendered from `store/screenshots/frame-fold.html?lang=<lang>&i=<0-2>` at the page's own size (2160×2160, 2880×2160, 1350×2160) around `raw/fold-home.png` (Home unfolded), `raw/fold-stats.png` (Statistics, unfolded in landscape) and `raw/fold-add.png` (new expense on the outer screen), e.g. `agent-browser set viewport 2880 2160 && agent-browser open "file://$PWD/store/screenshots/frame-fold.html?lang=it&i=1" && agent-browser screenshot it-2.png`, then exported as JPEG. The raws come from a dev profile build (no debug banner) on a Pixel 9 Pro Fold AVD (`avdmanager create avd -d pixel_9_pro_fold`, API 36 Google APIs), with the same demo backup, clock and status-bar demo mode as above; `adb emu fold`/`unfold` and `adb emu rotate` switch screens, and `screencap -d <display id>` (from `dumpsys SurfaceFlinger --display-id`) picks the inner or outer one. Norway's photo can also be written straight into the app's files with `adb exec-in run-as io.caravella.egm.dev sh -c 'mkdir -p files/demo && cat > files/demo/norway.jpg'`, the path the demo backup points to.

The feature graphics are rendered from `store/assets/feature-graphic/feature-graphic.html` (brand teal, Montserrat, logo and two app screenshots; `?lang=en|it|es|pt|zh|fr|de` picks the copy): open it in a 1024×500 viewport and screenshot it, e.g. `agent-browser set viewport 1024 500 && agent-browser open "file://$PWD/store/assets/feature-graphic/feature-graphic.html?lang=it" && agent-browser screenshot store/assets/feature-graphic/it.png`.

Release notes go only to languages that already have a Play store listing. A `listing_<lang>.md` for a language Play doesn't have yet (with `update_listing` on, `titles_only` off) adds that listing, with the Play locale from `NEW_LISTING_LOCALES` in the script (`fr` → `fr-FR`, `de` → `de-DE`); without `store/screenshots/<lang>/` it shows Play's default-language screenshots. French and German (2026-12) are listing-only: the app itself isn't translated yet, and their descriptions say which languages it speaks. `dry_run` validates the edit and discards it. Updating the listing additionally needs the service account's **Manage store presence** app permission in Play Console; with release permissions only, `validate`/`commit` fail with `The caller does not have permission`.

When `track=production`, `promote_release` is on and it isn't a `dry_run`, it then **publishes the draft GitHub release** `v<version>` (creating the tag on the commit the Store run built) and marks it Latest, after refreshing its notes from `CHANGELOG.md` `[<version>]`. If there's no draft, the step fails after Play has already been promoted — run `Store - Android.yml` for that version, then promote again (Play accepts re-promoting the same version code). So GitHub's releases list mirrors what is in production on Play, plus `-rc` pre-releases for testing.

Typical release: optionally `Pre-release - Android.yml` for testers → prepare the release (version bump, changelogs, store notes) → `Store - Android.yml` with `track=internal`, test → this workflow with `track=production`.

## Hotfix releases (X.Y.Z+1)

`main` is always where the next version is built, so there is no long-lived release branch. A hotfix branch is created only when one is needed, from the release tag:

1. `git switch -c release/2.4.x v2.4.0`, push it, then open the fix as a PR **into `release/2.4.x`**. The development workflow runs on it as usual.
2. On that branch, bump `pubspec.yaml` to `2.4.1+<next build number>` and add a `[2.4.1]` section to `CHANGELOG.md`, with the matching release notes and fastlane changelogs (`<build>.txt` plus the per-ABI `1/2/4<build>.txt`).
3. Optionally run Pre-release with `target_branch=release/2.4.x`. Then run Store (`track=internal`) and Store Promote (`track=production`) with `target_branch=release/2.4.x`. Promote tags `v2.4.1` on the commit it built.
4. Cherry-pick the fix (not the version bump) into `main` with its own PR, and add the `[2.4.1]` CHANGELOG section there too, so the next version's notes start after it.
5. Point the fdroiddata recipe at the new tag; F-Droid's `UpdateCheckMode: Tags` picks it up anyway once the app is in.

Version codes are assigned when a release is made: the hotfix takes the next free build number, and the next feature release takes the one after it.

## Things the workflows have in common

- Flutter is pinned to a specific stable version (check the `flutter-version:` key in each workflow file for the current pin — it's bumped periodically and this page won't track it).
- The Flutter SDK and pub packages come from the Actions cache (`subosito/flutter-action` with `cache: true`), and the three build workflows install the Android NDK before building with the local composite action `.github/actions/android-ndk`: it reads the version pinned in `android/app/build.gradle.kts` (`ndkVersion`), restores it from the Actions cache, or installs it with `sdkmanager` (3 attempts). Left to Gradle, one failed NDK download (`InstallFailedException: … ndk;…`) failed the whole run. Pre-release and Store check out `target_branch` first, so that branch must contain the action.
- **`ENABLE_ANDROID_WIDGET` is `true` in every CI build** since 2.7: the `staging` builds (`Development - Android.yml`'s `build` job and `Pre-release - Android.yml`) and the `prod` ones (`Store - Android.yml`'s App Bundle and GitHub-release APK). It matches the default on both sides (`android/app/build.gradle.kts` and `AppConfig`), so F-Droid, which passes no flag, has the widget too — see [Build Variants § Android home widget](BUILD_VARIANTS.md#android-home-widget).
- No workflow ever builds an F-Droid APK; the FOSS variant is only analyzed and dependency-checked (see the `build` job above). The APK itself is only built by F-Droid's own build server — see [F-Droid Submission](FDROID_SUBMISSION.md).
- Right after `flutter pub get`, the three build workflows run `.github/scripts/prefetch_sqlite3.sh`. The `sqlite3` package's build hook downloads prebuilt SQLite from the sqlite3.dart GitHub release (Linux x64 for `flutter test`, the Android ABIs for `flutter build`). It doesn't check the HTTP status, so when GitHub's CDN answers a runner with an error page, the hook fails with "Hash of downloaded file … expected …". The script fetches those files with retries until their sha256 matches the package's `asset_hashes.dart`, and puts them where the hook reuses them (`.dart_tool/hooks_runner/shared/sqlite3/build/download-<hash prefix>/`) in every package whose `pubspec.lock` has sqlite3. With no good download it only warns, and the hook tries on its own.
- The build workflows all pass `ENABLE_BLUETOOTH_SYNC=true` (redundant with its default, kept explicit for parity with `ENABLE_PLAY_UPDATES`) and `ENABLE_GOOGLE_DRIVE_SYNC=true` — the staging APK and prod App Bundle CI produces both ship with the real Google Drive cloud channel reachable. This requires OAuth clients registered in Google Cloud Console for `io.caravella.egm.staging` and `io.caravella.egm` against the matching signing certificate's SHA-1 — the release (upload) keystore for the staging APK and the GitHub Release prod APK, and additionally the **Play App Signing** key for `io.caravella.egm`, since Google Play re-signs the App Bundle with its own key before delivering it — or Google Sign-In will fail with `DEVELOPER_ERROR` in these builds — see the [setup guide](GOOGLE_DRIVE_SYNC_SETUP.md).

## See also

- [Build Variants & Flavors](BUILD_VARIANTS.md) — what each dart-define flag actually does
- [F-Droid Submission](FDROID_SUBMISSION.md)
- [Google Drive Sync Setup Guide](GOOGLE_DRIVE_SYNC_SETUP.md) — required before `ENABLE_GOOGLE_DRIVE_SYNC=true` builds can actually sign in
- Root `AGENTS.md` — local command reference
