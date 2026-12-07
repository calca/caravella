# Performance checks

Run them before a release with changes to Home, the group page, storage or startup, and compare with the numbers below. They use the **dev** flavor (`io.caravella.egm.dev`), a separate app: the store app and its data are never touched.

## Frame times (`perf_test.dart`)

Profile mode, on an emulator or a phone (screen on and unlocked for the whole run):

```sh
flutter drive --profile --no-dds --keep-app-running \
  --flavor dev --dart-define=FLAVOR=dev \
  --driver=tool/perf/perf_driver.dart --target=tool/perf/perf_test.dart \
  -d <device>
```

- The **first** run fills the dev app ("Perf 1000": 1,000 expenses, a monthly budget, pinned; 23 groups of 40 in the palette's colors) and stops. The **second** run measures: open the group, scroll the expenses, open Statistics and scroll, then scroll the Groups page (`groups_page`: a card per group, each with its frosted type chip). Results in `build/integration_response_data.json` (`average_frame_build_time_millis`, `90th_percentile_…`, `worst_…`, and the same for the rasterizer).
- **Always pass `--keep-app-running`.** Without it `flutter drive` stops the app at the end and tries to uninstall `io.caravella.egm` — the store app's id, not the dev one — which on a phone would remove Caravella and its data.
- `--no-dds`: without it `watchPerformance` can't reach the VM service.
- The test finds the Statistics section in the device's language.
- On an emulator the rasterizer runs on an emulated GPU: only the build (UI thread) times mean something there.

## Cold start (`cold_start.sh`)

```sh
flutter build apk --profile --flavor dev --dart-define=FLAVOR=dev
tool/perf/cold_start.sh <device> build/app/outputs/flutter-apk/app-dev-profile.apk 6
```

Time to Home ready (the launch splash stays until Home has its groups). Run it with the data from the first `perf_test` run, and alternate the builds you compare (before/after) to even out the device's drift.

**Build the APK after the last `flutter drive`, or copy it aside before.** `flutter drive` writes its own build, with `perf_test.dart` as the entry point, to the same `app-dev-profile.apk`: started on its own it shows "Test finished.", not Home, and its start time means nothing. Check that the app opens on Home before measuring.

## Reference (2026-12-07, 2.6 before rc)

Emulator API 36 arm64 (Caravella_API36), the same data (24 groups, 1,920 expenses), 2.5.2 and main (734294ca) built in profile on the same emulator. The 2.6 build was installed over the 2.5.2 data (database v13 → v19). Build (UI thread) times only:

| Action | 2.5.2 avg / p99 / worst | 2.6 avg / p99 / worst |
|---|---|---|
| Open the group | 1.5 / 16.6 / 16.6 ms | 1.1–1.5 / 12–14 / 12–14 ms |
| Scroll the expenses | 0.7 / 12.3 / 33 ms | 0.7 / 11–13 / 25–28 ms |
| Statistics + scroll | 1.1 / 21 / 59 ms | 0.8–1.1 / 15–24 / 22–50 ms |
| Groups page | 0.4 / 3.0 / 7.1 ms | 0.4 / 1.8–2.3 / 4.1–5.5 ms |

The 2.6 figures are its second and third runs. The first run after the upgrade had one 80 ms frame opening the group: the first start after the database upgrade.

Cold start to Home (median of 10): 2.5.2 1,662 ms, 2.6 1,473 and 1,497 ms (two series), each APK built after the `flutter drive` runs. The emulator is noisy here (single starts from 1.4 to 2.8 s). These numbers come from a different emulator than the API 34 ones below: compare like with like.

Balances with "for whom" (#733: shares scaled by the lcm of the split sizes): 1,000 expenses among 12 people, half of them for only some, `computeSettlements` + `outstandingBalances` take about 1.2 ms, the same as with every expense for everyone (host test, JIT).

## Reference (2026-11-19, 2.5 rc.17)

Emulator API 34 arm64, the data above (#767):

| Action | Build avg / p99 / worst |
|---|---|
| Open the group | 1.5 / 20 / 20 ms |
| Scroll the expenses | 0.5 / 4.3 / 26 ms |
| Statistics + scroll | 0.8 / 20 / 43 ms |

Cold start: median 849 ms (823–984, 12 runs); 914 ms before #770.

Samsung Galaxy S25 (Android 16, 120 Hz), same data:

| Action | Frames | Build avg / p99 / worst | Raster avg / p99 / worst |
|---|---|---|---|
| Open the group | 49 | 0.7 / 15 / 15 ms | 1.0 / 6.6 / 6.6 ms |
| Scroll the expenses | 1,117 | 0.6 / 6.4 / 43 ms | 1.5 / 3.7 / 9.8 ms |
| Statistics + scroll | 401 | 0.8 / 3.5 / 41 ms | 1.7 / 4.3 / 32 ms |

The few frames over budget are single builds of ~40 ms (a new week section while scrolling, the first Statistics frame).

Groups page on the S25 (24 groups, `groups_page`): raster avg 1.9 ms, p90 1.8, p99 6.7, 7 frames over budget of 664. With a frosted type chip on every card it was 5.6 / 9.0 / 30.5 ms and 19 over budget: the blur stays on Home's single card.
