# Field Visits

Field Visits is an offline-first phone app for agents visiting shops. Log the shop name, outcome, and an optional note. The home screen shows today's visits and their sync status. Saved visits survive an app restart.

**[Download the Android APK](https://github.com/Nary-Vip/flutter-field-visits/releases/download/v.1.0.2/field-visits-v1.0.2.apk)** (v1.0.2, Android 7.0 or newer), or run it from source as described below.

## Run locally

**Requires Flutter 3.50 or newer (Dart 3.14).** The Android build was verified with Flutter 3.50.0 and Dart 3.14.0.

Set up Flutter and an Android device or emulator. For iOS, set up Xcode on macOS. [Flutter setup guide](https://docs.flutter.dev/install)

Run this command from the repository root.

```sh
flutter run
```

The generated Drift database code is included in the repository, so the app can run from a fresh checkout without a separate generation step.

### Release build

```sh
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

R8 removes unused code and resources, and `--obfuscate` renames Dart identifiers. Keep `build/symbols` to read crash stack traces from that build. The APK is signed with debug keys, so it isn't ready for a store.

## How saving and sync work

The form saves to SQLite and returns to the visit list. The list updates from a live query, and the send runs independently of the save. The fake endpoint runs inside the app and uses the visit UUID to deduplicate repeated sends within an app session.

| Status | Meaning |
| --- | --- |
| Waiting | The visit is saved locally and has no failed send attempts. |
| Retrying | A send failed and the visit is still queued. |
| Synced | The fake endpoint accepted the visit. |

The queue sends the oldest pending visit first. A failure leaves that visit saved and lets the other visits proceed. A send that gets no reply within 30 seconds counts as a failure. Retries start at 2 seconds and double up to 60 seconds. Sync can start after a save, at launch, on resume, when connectivity returns, or from **Sync now**. The pending count includes visits from earlier days.

## Try an offline visit

1. With **Simulate failure** off, enable airplane mode, make sure Wi-Fi is off, and save two visits. Both should remain pending.
2. Force-close and reopen the app. The visits should still be listed. Turn airplane mode off and confirm both become **Synced** automatically.
3. Open the sync menu, turn **Simulate failure** on, and save another visit. It should show **Retrying**. Turn the switch off and wait for the next retry. **Sync now** triggers an immediate attempt.

## Verification

| Check | Result |
| --- | --- |
| Static analysis | `flutter analyze` passed. |
| Automated tests | All 29 tests passed. Coverage was 94.7% of handwritten Dart lines (464/490), excluding generated Drift code. |
| Clean checkout | A fresh clone of `f641054` from GitHub built and launched with `flutter run` on a POCO F5 (Android 15). |
| Offline save and restart | Two visits saved in airplane mode stayed pending and were still present after a force-stop and reopen. |
| Automatic recovery | Both offline visits synced when airplane mode was turned off, without tapping **Sync now**. |
| Simulated failure | A new visit showed **Retrying** with the switch on and synced on the retry timer after the switch was turned off. |

The offline, recovery, and failure checks passed on an Android emulator and again on a POCO F5 (Android 15) with an obfuscated release build. The phone run also covered form validation, a double tap on **Save**, upgrading over an earlier build with saved visits, rotation, and large text. iOS build and device verification are pending.

### Performance

Measured in profile mode on a POCO F5 (Android 15) with 200 visits and simulated swipes, at both display settings. Each range covers two runs.

| Scenario | Display | UI thread p95 | Raster thread p95 | Frames over 16.7 ms |
| --- | --- | --- | --- | --- |
| Scrolling | 60 Hz | 3.6-3.7 ms | 2.4-2.5 ms | 0 of 2,852 |
| Scrolling during sync | 60 Hz | 4.0-4.1 ms | 2.4-2.5 ms | 0 of 2,910 |
| Scrolling during offline retries | 60 Hz | 3.6-3.7 ms | 2.5-2.6 ms | 0 of 2,893 |
| Opening and closing the form | 60 Hz | 2.5 ms | 4.7 ms | 1 of 1,187 |
| Scrolling | 120 Hz | 1.8-1.9 ms | 10.9-11.2 ms | 3 of 5,241 |
| Scrolling during sync | 120 Hz | 2.1-2.4 ms | 10.8-11.1 ms | 5 of 5,295 |
| Scrolling during offline retries | 120 Hz | 1.9-2.0 ms | 11.0-11.1 ms | 4 of 5,294 |
| Opening and closing the form | 120 Hz | 1.4-1.7 ms | 10.5-11.2 ms | 3 of 2,200 |

At 60 Hz, scrolling missed one display refresh in 8,655 frames. At 120 Hz the app does not hold a steady 120 fps: about 10% of refreshes were missed while scrolling. A plain text list missed about 5% in the same test, so part of that comes from the phone and Flutter rather than this app.

Cold start of the release build took 338-564 ms over five launches. The test code was kept out of this repository. Low-end phones and typing with the keyboard open were not measured.

## Development notes

OpenAI Codex helped implement, refactor, test, and profile the app. Claude helped draft the plan, reviewed the code, and made the final fixes and cleanup: the send timeout, the midnight refresh, error logging, clearing form errors, keeping Save above the keyboard, the app icon, release build settings, and removing unneeded widget wrappers. The original plan gained `drift_dev` and `build_runner` as development tools and Flutter's standalone `material_ui` package for the screens. The final layout places screens under `lib/views/visits`, shared UI under `lib/common`, and the Cubit, validators, and sync logic under `lib/core`. The UI uses bundled DM Sans with its included [font license](assets/fonts/DM-Sans-OFL.txt).

**One thing I'd change.** Sync runs while the app is open. I'd add background sync with WorkManager on Android and BGTaskScheduler on iOS.

**What's next.** Connect a real API, handle visits the server permanently rejects, and add editing.
