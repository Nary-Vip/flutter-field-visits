# Field Visits

Field Visits is an offline-first phone app for agents visiting shops. Log the shop name, outcome, and an optional note. The home screen shows today's visits and their sync status. Saved visits survive an app restart.

## Run locally

**Requires Flutter 3.50 or newer (Dart 3.14).** The Android build was verified with Flutter 3.50.0 and Dart 3.14.0.

Set up Flutter and an Android device or emulator. For iOS, set up Xcode on macOS. [Flutter setup guide](https://docs.flutter.dev/install)

Run this command from the repository root.

```sh
flutter run
```

The generated Drift database code is included in the repository, so the app can run from a fresh checkout without a separate generation step.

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
| Automated tests | All 26 tests passed. Coverage was 94.6% of handwritten Dart lines (457/483), excluding generated Drift code. |
| Clean checkout | A fresh clone of `8076d50` built and launched with `flutter run` on an Android 16 Pixel 9 emulator. |
| Offline save and restart | Two visits saved in airplane mode stayed pending and were still present after a force-stop and reopen. |
| Automatic recovery | Both offline visits synced when airplane mode was turned off, without tapping **Sync now**. |
| Simulated failure | A new visit showed **Retrying** with the switch on and synced on the retry timer after the switch was turned off. |

The offline and retry checks exercised the running app through its Android UI on the isolated emulator. These checks and the clean checkout ran before the last two fixes (the send timeout and the list refresh after midnight), which are covered by automated tests. iOS build and device verification are pending.

The POCO F5 profile run used an earlier build, before the UI polish. The list scrolled through 200 visits while the fake endpoint accepted 64 visits. One of 1,752 frames exceeded 16 ms on either the UI or raster thread. The 95th-percentile build and raster times were 2.1 ms and 12.2 ms, respectively. The slowest measured thread time was 31.8 ms. The final UI has no new physical-device frame timings.

## Development notes

OpenAI Codex helped implement, refactor, test, and profile the app. Claude helped draft the plan, reviewed the code, and made the final fixes and cleanup: the send timeout, the midnight refresh, error logging, and removing unneeded widget wrappers. The original plan gained `drift_dev` and `build_runner` as development tools and Flutter's standalone `material_ui` package for the screens. The final layout places screens under `lib/views/visits`, shared UI under `lib/common`, and the Cubit, validators, and sync logic under `lib/core`. The UI uses bundled DM Sans with its included [font license](assets/fonts/DM-Sans-OFL.txt).

**One thing I'd change.** Sync runs while the app is open. I'd add background sync with WorkManager on Android and BGTaskScheduler on iOS.

**What's next.** Connect a real API, handle visits the server permanently rejects, and add editing.
