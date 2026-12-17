# Field Visits: build plan

Handover for Codex. This file is self-contained: it holds the requirements, decisions, phases and working rules.

## 1. Goal

A field agent visits small shops all day and logs each visit on their phone. Half the time there is no signal. Build the app they use: log a visit, see today's visits, and trust that nothing is lost when the network drops.

**Required**
- Two screens: today's visits, and a form to log one (shop name, outcome, note).
- Visits are saved on the phone and survive an app restart.
- Each visit shows whether it has synced. Sync goes to a fake endpoint and retries on failure.
- It runs with one command, has tests, and has a README.

**Optional items we are doing**
- Tests for the sync and retry logic.
- A short screen recording linked from the README (recorded by the user).

**Out of scope: do not build**
- Shop photos, login, a real backend.
- Editing or deleting visits, or a history screen for past days.
- Sync while the app is closed.
- Restoring a half-filled form after the app is killed.
- Special handling for visits the server permanently rejects.

The brief suggests about an hour, so prefer the simplest thing that meets this plan.

## 2. Working rules

1. Work on **one phase at a time** (section 8).
2. Before writing code for a phase, propose a short plan and wait for approval. Point out anything here that looks wrong or over-engineered.
3. End each phase with `flutter analyze` and `flutter test`, report the real results, summarise the changed files and what to test by hand, then **stop for review**.
4. Do not commit until the user says so. Then make one commit per phase, using the title given in section 8.
   - The user is the only author, through the git identity already set in the repo. If none is set, ask; do not invent one.
   - Use a single short title line: no description, no `Co-Authored-By`, no AI attribution.
5. Ask before adding a package that is not listed here, or widening the scope.
6. Put no secrets, personal data or employer code in the repo. It will be public.

## 3. Stack

| Need | Choice |
|---|---|
| UI | Flutter, Material 3 |
| State | Cubit, from `flutter_bloc` |
| Storage | `drift` and `drift_flutter` |
| IDs | `uuid` |
| Network signal | `connectivity_plus` |
| Tests | `flutter_test`, `fake_async`; hand-written fakes |

- Do not use freezed, get_it, go_router, event-based Bloc classes or use-case classes.
- Use `Navigator.push` for the one route.
- Commit generated files (`*.g.dart`) so that a clean clone needs only `flutter run`.

## 4. Structure

```
lib/
  main.dart                 creates the dependencies and starts the app
  data/
    database.dart           Drift table and database
    visit_repository.dart   the only code that reads or writes visits
  sync/
    visit_api.dart          the endpoint interface
    fake_visit_api.dart     the local stub
    sync_service.dart       triggers, single-run guard, retry timer
  visits/
    cubit/
      visits_cubit.dart     today's visits and the unsynced count
      visits_state.dart
    view/
      visits_page.dart
      log_visit_page.dart   StatefulWidget, no cubit
    widgets/
test/                       mirrors lib/
```

## 5. Data

| Field | Type | Notes |
|---|---|---|
| `id` | text, primary key | UUID created on the phone; also prevents duplicates on the server |
| `shopName` | text | trimmed, required, up to 80 characters |
| `outcome` | enum stored as text | order placed, follow-up, no order, shop closed |
| `note` | text | optional, up to 500 characters |
| `visitedAt` | date-time | set on save, stored in UTC, shown in local time |
| `syncedAt` | date-time, nullable | null means not synced |
| `attempts` | integer, default 0 | failed sync attempts |

**Status is derived, never stored**
- **Synced:** `syncedAt` is set.
- **Waiting:** `syncedAt` is null and `attempts` is 0.
- **Retrying:** `syncedAt` is null and `attempts` is above 0.

There is no saved "syncing" status, because it would get stuck if the app were killed mid-sync.

**Repository**
- Add a visit.
- Watch visits for a given local day, newest first.
- Watch the unsynced count across **all** days.
- Get all unsynced visits, oldest first.
- Mark a visit synced, or record a failed attempt.

"Today" runs from local midnight to the next local midnight. Build both with `DateTime(year, month, day)` rather than adding 24 hours, so clock changes are handled. Recalculate the day when the app resumes.

## 6. Sync

**Save flow:** form → SQLite → the list updates from its live query → sync starts. Saving never waits for the network, and a sync failure never removes or hides a visit.

**Fake endpoint**

There is no real server and no HTTP call. A Dart class inside the app plays the server's part:

```dart
abstract interface class VisitApi {
  /// Completes when the server has the visit. Throws if sending fails.
  Future<void> sendVisit(Visit visit);
}
```

- `SyncService` knows only `VisitApi`, so a real HTTP version can replace the fake later without changing the sync code. Tests pass in their own fake.
- `FakeVisitApi` implements it: it waits briefly, then succeeds.
- It fails when the phone has no connection, or when the "Simulate failure" switch is on.
- It treats a repeated `id` as the same visit, so a retry never creates a duplicate.

**Triggers:** visit saved, app start, app resume, connection regained, "Sync now", and the retry timer.

**Rules**
- Only one sync run is active at a time. A trigger during a run causes one more run afterwards, so a visit added mid-sync is still sent.
- Visits are sent one by one. One failure does not stop the others.
- If anything failed, schedule a retry after 2s, 4s, 8s and so on, up to 60s.
- Reset the delay after a fully successful run, a regained connection or "Sync now".
- Keep only one retry timer, and cancel it on dispose.
- `connectivity_plus` is only a hint. The result of the send decides whether a visit is synced.

## 7. Screens

**Today's visits**
- Each row shows shop name, outcome, time, note (if any) and sync status. Status uses an icon and text, not color alone.
- A banner such as "3 visits waiting to sync" has a "Sync now" button and counts all days, so older unsynced visits stay visible.
- Include loading, empty and error states.
- The "Simulate failure" switch sits in the app bar menu.
- A button opens the form.

**Log a visit**
- Shop name and outcome are required; note is optional. Show errors beside the fields.
- Disable Save while saving, so a double tap cannot create two visits.
- On success, return to the list. If saving fails, show an error and keep what was typed.

**Performance**
- Use `ListView.builder`, a stable key per visit and `const` widgets.
- Rebuild the banner separately from the list.
- Let `drift_flutter` run the database off the UI thread.

## 8. Phases

### Phase 0: create the app
- Run `flutter create` in this folder for Android and iOS, keeping this file.
- Remove the counter demo, its test and the template comments. Leave a minimal app that opens to an empty "Today's visits" screen.
- Set the app name and lints, and check `.gitignore`. Add no feature code or packages from section 3.
- **Test:** one small widget test that the app opens to the empty screen.
- **Commit:** `Create Flutter app`

### Phase 1: storage
- Add the table, the database and the repository.
- **Tests**
  - A visit survives closing and reopening a file-based database.
  - The "today" query is correct just before and just after midnight.
  - The unsynced count includes earlier days.
- **Commit:** `Add visit storage`

### Phase 2: screens
- Build the list, the form, validation, all states and the cubit. New visits show as Waiting.
- **Tests**
  - An empty shop name or a missing outcome blocks saving.
  - A saved visit appears in the list as Waiting.
  - A failed save keeps the typed text.
- **Performance:** check scrolling with 200 visits (section 9).
- **Commit:** `Add visit list and form`

### Phase 3: sync
- Build the fake endpoint, the sync service, all triggers, the banner, "Sync now" and the failure switch.
- **Tests**
  - A failed visit stays saved, shows Retrying and succeeds on a later try.
  - If the server stores a visit but the reply is lost, the retry creates no duplicate.
  - Two simultaneous triggers send a visit once.
  - A visit added mid-sync is sent.
  - One failure does not block the others.
  - The retry delay grows, caps at 60s and resets.
- **Performance:** repeat the scroll check while a sync is running.
- **Commit:** `Add visit sync with retry`

### Phase 4: checks and README
- Do the manual checks in section 9, fix what they show, and write the README (section 10).
- **Commit:** `Add README`

If time runs short, cut `connectivity_plus` first. The switch and the retry timer still show the full flow.

## 9. Checks

**Automated:** use an in-memory database except for the restart test. Use fake time for retry tests, with no real delays.

**By hand**
1. Turn on airplane mode and log two visits. Both show as unsynced.
2. Force-close and reopen the app. Both visits are still there.
3. Turn airplane mode off. Both become Synced without any action.
4. Turn on "Simulate failure" and log a visit. It shows Retrying.
5. Turn the switch off. The visit syncs on the next retry.
6. Clone the repo into a new folder and run `flutter run`.

**Performance**
- Run `flutter run --profile` on a real phone with about 200 visits.
- Aim for frames under 16 ms while scrolling, including during a sync.
- Test data must not ship in the normal app.
- Report only measured numbers, with the device name. If something was not measured, say so.

## 10. README contents

- What the app does, and how to run it with one command.
- How saving, syncing and retrying work, in a few lines.
- How to see a failure and a retry.
- What was tested, by tests and by hand, with real results.
- Which AI tools were used and for what, including what was changed in the original plan.
- **One thing I'd change:** sync only runs while the app is open. Add background sync with WorkManager on Android and BGTaskScheduler on iOS.
- What's next: a real API, handling permanently rejected visits, and editing visits.
- A link to the screen recording, if there is one.
- If unfinished, where it stopped.

## 11. First task for Codex

Read this file and propose a plan for **phase 0 only**: the `flutter create` command, what will be removed and what will remain. List anything you disagree with. Do not write code until it is approved.
