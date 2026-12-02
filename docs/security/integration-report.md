# Integration report: security × reminders × voice (final)

Branch **`feature/voice-listening-indicator`** (worktree `D:\wt\mic`), up to `584f937` (older tasks and events fix) plus this report update.
Status: **Firestore rules deployed to `orgfamily-c40ae` (2026-11-28, see section 8; updated 2026-11-29, see section 9); branch pushed to `origin`; not merged into `main`.**
Date: 2026-11-29 (first version 2026-11-16, APK 2012; rules last changed in `584f937`, 2026-11-29).

> ⚠️ **These Firestore rules are live. Every family phone needs build 2022 or newer** (built from the finding D events commit or later). The rules refuse an event without its creator, so a phone on an older build has its new events refused. Mariam's and Reem's phones were not checked (section 6).

## 1. What's in the branch

`main` (`a93cece`) → … → `a028502` (Smart Tasks Phase 2), then:

| Commit | Content |
|---|---|
| `8a26f4d` | Integration: P0 security phases A–E (`D:\wt\sec`), assigned + precise reminders and Overdue Tasks Management (APK 2010 source, `D:\wt\b2010`), Smart add → Edit details fix |
| `29207ef` | Test fix: the shortened read-only message ("No longer a family member.") |
| `e6a08b2` | Sync fix: a waiting change never overwrites a newer cloud version (schema 21) |
| `e91fecb` | Voice input (continuous listening, Arabic, listening bar), "No date" section, translated Today/Tomorrow |
| `7b85dd8` | New tasks cannot be dated in the past (shared `taskDateRange` helper) |
| `c2df976` | Finding A fix (rules + emulator tests) and this report |
| `e2d50e8` | Finding C fix (family doc fields) |
| `1ed94fb` | Finding D, events part: events record their creator (schema 22); only the creator or the Owner changes or deletes an event |
| `584f937` | Rules fix: the Owner can change tasks and events uploaded before creators were recorded (section 9) |
| `6f95bd5` | Review fixes: an edit made during an upload is kept; voice input adds to the text, × removes only the spoken words, a reopened sheet still hears the recognizer (section 10) |
| `d37f93b` | Review fixes: reminders follow events synced from other phones and the person's setting at start-up; a save during a sync update keeps its reminder (section 10) |

`feature/security-p0` and `feature/assigned-reminders` have no commits of their own (both at `a028502`); their work was uncommitted in `D:\wt\sec`, `D:\projects\OrgFamily` and `D:\wt\b2010`/`D:\wt\od`. Audit (2026-11-19): every line those trees add is in this branch or was deliberately replaced later (schema 20 → 21, shortened removal message, Overdue's account-aware checks, the `_applyRemote` hook, the once-only removal notice). Not included, by decision: the 13 unrelated files in `D:\projects\OrgFamily` (docs, avatar, budget, member profile and their strings).

## 2. Conflicts and integration changes (from `8a26f4d`)

| File | Resolution |
|---|---|
| `lib/data/repositories/task_repository.dart` | Constructor takes both the reminder reconciler and the account; security's copy of the old reminder code dropped, since the reconciler replaced it; imports merged |
| `lib/app/root_scaffold.dart` | both sides' teardown kept |
| `lib/data/providers.dart` | both repository arguments kept |
| `lib/l10n/app_en.arb`, `app_ar.arb` | APK 2010's file unchanged + security's new strings appended; key counts verified |
| Generated code (`database.g.dart`, `app_localizations*.dart`) | regenerated |

Integration changes:
1. **Overdue bulk actions follow the task rule** (creator, assignee or Owner, by profile and by account), inside the repository transaction and in the screen's counts; tasks the account may not change are skipped as "not allowed".
2. **Removed member: reminders cancelled** — task, daily chores and event reminders, also at start-up.
3. **Refused upload → restored version updates reminders** (via the sync engine's `onRemoteApplied` hook).
4. **The removal notice shows once**, when a loaded family changes to removed (`removedNoticeDue`).
5. **`removed_at` always means "not a member"**, so the Join row shows.

## 3. Database

- Schema **19 → 20** (security): `tasks.created_by_uid`, `family_profile.removed_at` (local), table `sync_rejections` (local), outbox status `rejected`.
- Schema **20 → 21** (sync fix): table `sync_versions` (local only) — the last cloud version each item adopted.
- Schema **21 → 22** (finding D, events): `events.created_by_uid` (nullable); existing events keep none.
- Every step is guarded (column/table existence checks). Tested: `schema20_migration_test` upgrades real schema 19, 20 and 21 files (each without anything added later) to 22 with data kept. On devices: Kareem's phone 20 → 21 (APK 2013, 2026-11-18) and 21 → 22 (APK 2022, 2026-11-23); Haitham's phone 20 → 22 in one step (APK 2012 → 2022, 2026-11-28). Data kept, no errors on start-up.
- Older tasks get `created_by_uid` from the Owner's phone backfill after it syncs.

## 4. Firestore rules (`firestore.rules`)

The only file `firebase deploy --only firestore:rules` publishes (`firebase.json`: no indexes or storage). Project `orgfamily-c40ae` in `.firebaserc`, `firebase.json`, `google-services.json` and `firebase_options.dart`.

Verified (emulator): only the Owner manages profiles and roles; the "owner" role only for the Owner's account; a linked profile can't be taken over (only the profile an Owner-bound invite names can be claimed); task create/edit/delete/restore by account; `createdByUid` immutable except the Owner's backfill; unknown fields refused for members, tasks, activities, settings, invites and users (field lists match the app's uploads exactly); Money backups and family settings Owner-only.

### Release audit findings (2026-11-19)

| | Finding | Status |
|---|---|---|
| **A** | A removed adult could regain access: make an invite while still a member, claim it after removal and recreate their `joinedUids` grant; or recreate the grant with the old invite they first joined with. | **Fixed (`c2df976`).** A grant needs an invite claimed by this account, for this family, made by **someone else who is still a member**, still valid, and claimed **within the last hour**; nobody may claim their own invite, and a claim must stamp the server's time (`usedAt == request.time`), so the hour can't be stretched with a client-chosen `usedAt`. The claim and the grant stay two separate writes: a grant without a claim, with someone else's claim, after the invite is deleted, or in one batch with the claim is refused. 18 emulator tests (`removed_member_rejoin.test.mjs`) + 1 in `invites.test.mjs`. |
| **B** | An adult can create a task naming another linked account (e.g. the Owner's) as `createdByUid`, if `createdByMemberId` is that account's profile. Grants no extra rights, but the "created by" is wrong. | **Unresolved.** |
| **C** | Any member may add or change fields of the family document other than `ownerUid`/`memberUids`. | **Fixed (`e2d50e8`).** The family doc may hold only `ownerUid`, `memberUids` and `updatedAt` (a timestamp), on create and update, for every member including the Owner. Checked first: the live production doc has exactly these three fields; the app writes them with a plain `.set()`. 9 emulator tests (`family_doc_fields.test.mjs`). |
| **D** | Events, shopping lists, shopping items and responsibilities: any member may write or hard-delete anything (no field, role or creator checks). | **Events: fixed (`1ed94fb`).** The app records the creating account (`createdByUid`, schema 22) and never changes it; the rules require it to be the writer's own account (only the Owner may upload an event with none, made before syncing), keep it and `createdAt` unchangeable, and let **only the Owner or the creator** change an event, mark it deleted or restore it. Every member still views every event. Older events with no recorded creator are the Owner's. Only the app's fields, type and length checks, no hard delete. The app shows a lock note and refuses with a message; the repository refuses too. 15 emulator tests (`events.test.mjs`), 12 app tests (`test/calendar/event_access_test.dart`). **Shopping lists, shopping items and responsibilities: outside the agreed scope, unresolved.** |

Still open after this release (unchanged, documented on purpose): **B**, and finding **D** for shopping lists, shopping items and responsibilities.

Remaining limits after the A fix:
- An Owner who removes an adult **within an hour** of their joining: until that hour ends, that adult can recreate the grant with their joining invite, if it hasn't expired.
- A removed member who knows the code of an **unused** invite made by an active member can join with it, exactly like the person it was meant for (codes are single-use and can't be listed by anyone but their maker).
- If the grant write fails and is retried **more than an hour** after the claim, the joiner needs a new invite (a degraded case, as before).
- Accounts on the family doc's `memberUids` (in practice only the Owner) can't be removed — the array is immutable.

## 5. Validation (on this branch)

| Check | Result |
|---|---|
| Full Flutter suite (2026-11-23, `1ed94fb`) | **978 / 978** |
| Full Flutter suite (2026-12-02, `d37f93b`) | **988 / 988** (978 + 2 stale upload + 3 voice + 5 sync reminders) |
| Firestore rules, emulator (Java 21), re-run 2026-11-28 | **168 / 168**, 28 suites, 0 failed / cancelled / skipped (125 earlier + 19 for finding A + 9 for finding C + 15 for finding D, events) |
| Firestore rules, emulator, at `584f937` (2026-11-29) | **201 / 201**, 35 suites, 0 failed / cancelled / skipped (168 + 33 in `legacy_records.test.mjs`) |
| Mutation checks (each condition removed in turn) | finding A 6 / 6, finding C 3 / 3, finding D events: rules 8 / 8, app 3 / 3 caught |
| `flutter analyze` | 2 findings, both baseline (files unchanged since `a028502`); no new ones |
| Baseline failures | none |

Targeted suites: schema migration 1 · stale upload 5 · refused uploads 14 · all sync 58 · reminders 81 · remove member 2 · removed notice 4 · removed-member reminders 3 · cloud access 19 · invites (Dart) 13 · read-only 2 · task date range 7 · continuous dictation 20.

Publishing scan: no secrets or credentials; phone numbers in tests/docs are made-up sequences; no diagnostic logging (two error logs record only an error code or type).

## 6. APK and versioning

| | |
|---|---|
| Release APK | **APK 2022** (`OrgFamily-events-creator-2022-arm64.apk`), SHA-256 `d5936c399b33bfc25f0655ff3d4beb9b9eedb0fdf38b3438fa7d02c4e6929a60`, 20,415,061 bytes |
| Built from | `1ed94fb` (this report update changes no app code) |
| Package / version | `com.orgfamily.app`, versionCode 2022 (2000 + build number, `--split-per-abi`), versionName 1.0.0 for every build, so Android's app info can't tell builds apart; next build: `--build-number 23` or higher |
| Signing | this computer's **debug keystore**, certificate SHA-256 `cfc91a20b26faf45…`, the same for every build 2003–2022. It's the only key: if lost, the next update requires uninstalling (wiping local data). Back it up. |
| Permissions | 18 |

| Phone | Build | Checked |
|---|---|---|
| Kareem (Owner) | 2022 | adb, 2026-11-23 |
| Haitham | 2022 (from 2012) | adb, 2026-11-28 |
| Mariam | APK 2022 sent by the family | **not verified — intentionally skipped** (decision 2026-11-28) |
| Reem | APK 2022 sent by the family | **not verified — intentionally skipped** (decision 2026-11-28) |

Risk accepted with that decision: if either phone still runs a build older than 2022 when the rules are deployed, its new events are refused (and restored to the family's version), and on a build older than 2012 its task changes too. Fix: install APK 2022 on that phone; nothing else needs to change.

**Every phone must run a build that includes the events change (versionCode 2022 or later, built from the finding D commit or later):** the rules refuse an event without its creator, so an older build's new events are refused. Builds 2012–2021 satisfy only the task rules.

## 7. Device checks

Done:
- [x] Kareem's phone: data, sign-in and sync survive every upgrade (2010 → 2021).
- [x] Adult: read-only note on someone else's task; ticking allowed; Switch profile lists only themself and unlinked profiles; Smart add → Edit details (earlier device tests on Kareem's phone, APK 2012).
- [x] Owner: Overdue Reschedule all / Remove due dates / Delete all on test tasks (2026-11-19).
- [x] Voice input in Arabic, continuous listening (APK 2020, 2026-11-19).
- [x] Event reminder arrives on time (APK 2022, Kareem, 2026-11-23); its text is still English on an Arabic phone (deferred, see below).
- [x] Two-phone tests Kareem + Haitham on APK 2022 (2026-11-28): event creator lock (done by the family).
- [x] Offline conflict, Kareem + Haitham on APK 2022 (2026-11-28): Kareem offline ticks a test task done (older change); Haitham then ticks and unticks it (newer change); Kareem reconnects. Result: both phones show it not done and Cloud sync says up to date, so the older waiting change did not overwrite the newer one. Kareem took a few minutes to show the newer version (upload retry wait after the offline failure).

- [x] After the rules deploy, Kareem's phone (Owner, APK 2022, 2026-11-28): signed in; on opening the app Cloud sync showed **Synced / Up to date** with no "Changes not accepted", so the task-creator backfill's uploads (if any were waiting) were accepted. A test task was added, edited (title, priority) and ticked done; Cloud sync was **Up to date** afterwards with nothing refused, so the new rules accepted all three uploads.
- [x] Assigned reminder, Kareem + Haitham (2026-11-29, tested by the family): Kareem assigned a task to Haitham and only Haitham's phone rang.
- [x] Two-phone sync under the live rules (2026-11-29): Kareem assigned the task "Phone sync test" to Haitham, Haitham completed it, and Kareem's phone showed it done.

Limits of the post-deploy checks:
- The 2026-11-28 checks ran on the **Owner's** phone only. The 2026-11-29 tests added a second phone and one completion by a non-Owner assignee.
- No change that the live rules should refuse was attempted from a phone; refusals are covered by the emulator tests.
- Mariam's and Reem's phones: **intentionally not checked** (section 6).

Open:
- [ ] Owner removes a **test** adult account; the removed phone shows one notice, no reminders ring.
- [ ] Refused-upload recovery (message, "Changes not accepted", family version restored): **not verified on a physical device.** Build 2022 blocks such changes in the app before uploading (the Owner may change everything; an adult sees the lock note), so only an older build would trigger a real refusal. Covered by the 14 refused-upload app tests, passing at `1ed94fb`.

## 8. Deployment (2026-11-28)

| | |
|---|---|
| Backup of the previous production rules | `D:\projects\OrgFamily-releases\rules-backup\firestore.rules.production-before-2026-11-28` (copied from Firebase Console, 350 lines, SHA-256 `af5232a9…`) and `D:\projects\OrgFamily-releases\rules-backup\firestore.rules.production-live-2026-11-28_ruleset-adff4261.rules` (read from the Firebase Rules API just before the deploy; identical to the first apart from line endings). Content = the V2.2 rules of `1ca891e`; ruleset `adff4261-98f5-42ab-ac0e-8bd2b3d763c5`, released 2026-11-23 15:18 UTC. |
| Checks before deploying | `firestore.rules` identical to `1ed94fb`; rules emulator suite 168 / 168 (28 suites, 0 failed / cancelled / skipped); active project `orgfamily-c40ae` |
| Command | `firebase deploy --only firestore:rules --project orgfamily-c40ae` from `D:\wt\mic` (nothing else deployed) |
| Result | **Deploy complete.** Ruleset `5edd10e9-2398-4232-b01d-be5368c96e4f`, released 2026-11-28 11:21 UTC; the live content was read back and is identical to `firestore.rules` at `1ed94fb`. |

Note: the previous production ruleset (`adff4261`) was released on 2026-11-23 although its content was the October V2.2 rules, so the old rules were re-deployed from an older tree that day. Deploy rules only from this branch (or `main` after the merge), or the old rules come back. The ruleset of this section was replaced on 2026-11-29 (section 9).

Next steps (each needs approval): the open device checks above; the pull request into `main`.

Rollback: Firebase Console → Firestore → Rules → history → restore ruleset `adff4261`, or deploy the backup file above. Apps 2012+ (including the events change, which only adds a field the old rules accept) work under the old rules, so a rollback locks nobody out; it only brings back the old weaknesses.

Deferred to a later branch (after the merge): shorter "can't change" messages (task edit, task delete, event; "مالك العائلة" instead of "المالك") with their tests, and translated event reminder texts.

The repository is **public**: this report and the other `docs/security` files describe weaknesses. A, C and D (events) are fixed in the deployed rules; **B** and **D** for shopping lists, shopping items and responsibilities are still live in production.

## 9. Older tasks and events fix (2026-11-29)

**Bug (live from 2026-11-28 to 2026-11-29).** A task or event uploaded before creators were recorded has no `createdByUid` key in the cloud, while the app sends it as null with every upload. The update rules counted adding the empty key as changing the creator, so every change to such a record was refused, **including the Owner's**, and the phone restored the cloud version. Found by code review of the pull request and reproduced in the emulator. It was missed because the device checks used new items and the rules tests did not send a full upload over a record without the key. How many records in the family's data were affected was not counted.

**Fix (`584f937`).** `ownerAddsEmptyCreator`: only the Owner may add the empty key to a record that has none. A recorded creator still cannot be changed, emptied or removed; members gain nothing. Rules only: no new app build.

**Remaining limits.**
- Other members, including the assignee, cannot tick or edit such a task until the Owner has changed it once.
- Changes refused before the fix are not sent again; they have to be made again.

**Deployment.**

| | |
|---|---|
| Before | Ruleset `5edd10e9-2398-4232-b01d-be5368c96e4f`; live content identical to `1ed94fb`. Backup: `D:\projects\OrgFamily-releases\rules-backup\firestore.rules.production-live-2026-11-29_ruleset-5edd10e9.rules` |
| Tests | 201 / 201 on the deployed content |
| Result | Firestore rules only, ruleset `823741bd-932b-4fef-b69c-6bc128bcdeaf`, released 2026-11-29 14:10 UTC; read back identical to `firestore.rules` at `584f937` |
| Device check | Checked on the Owner's phone after the deploy (reported by the family, no problem reported; the item used and the Cloud sync status were not recorded). No second phone or non-Owner check. |

Rollback: restore ruleset `5edd10e9`. This brings the bug back.

## 10. Review fixes in the app (2026-11-29 to 2026-12-02)

Found by code review of the pull request; each was reproduced in a test that fails without the fix.

| Finding | Problem | Fix |
|---|---|---|
| 2 | An edit made while the previous upload of the same item was in flight could be undone: the phone remembered the server version of the upload and dropped the newer edit as stale. Also, "upload" chosen in review could lose to the cloud copy when the phone's clock was behind. | `6f95bd5`: the version is remembered only when the uploaded fields match the cloud copy; "upload" after review remembers the server's version first. |
| 4 | A quick add sheet opened a second time did not hear the recognizer's status or errors (the plugin keeps the listeners of its first start), so the microphone could stay on or not restart. | `6f95bd5`: the listeners are set on every start; Smart add stops dictation first. |
| 3 | A task saved while a sync-started reminder update was running could fail with "transaction was used after being closed", and its reminder was not scheduled. | `d37f93b`: the sync hook runs outside the upload's database transaction. |
| 6 | Events added, moved or deleted on another phone did not change this phone's event reminders; the resync also skipped deleted events. | `d37f93b`: each synced event's reminder is cancelled and rescheduled; the resync cancels deleted events. Sync never asks for notification permission. |
| 9 | After a reboot, event reminders could be rebuilt with the default 15 minutes instead of the person's choice, including "none". | `d37f93b`: the boot check (`boot_detector.dart`) is removed; event reminders are rebuilt on every start once the person's choice is known. |

Also in `6f95bd5` (requested during the device test): speaking again adds to the text instead of replacing it, and an × removes only the spoken words.

Finding 5 (Smart add while listening) was a false alarm: Smart add is hidden while listening.

**Behaviour changes.** Every family phone now rings for every family event, including events made on another phone, using that phone's own setting. A signed-out phone of a cloud family uses the default 15 minutes.

**Builds.**

| | |
|---|---|
| APK 2023 | `OrgFamily-voice-clear-2023-arm64.apk`: voice and lost-edit fixes, before the × change |
| APK 2024 | `OrgFamily-reminders-sync-2024-arm64.apk`, SHA-256 `c0f962024283edc658ee806acff02b6d2571de1a91b33363c90da323a69ecec8`; source `6f95bd5` plus the changes later committed unchanged as `d37f93b`; same signing certificate |
| Kareem | 2024, adb, 2026-11-30; data kept (first install 2026-10-06 unchanged) |
| Haitham | 2024, APK file sent by the family, 2026-11-30; version not read by adb |

**Device checks.**
- [x] Voice: speaking again after stop adds to the text (APK 2023, Kareem, 2026-11-29).
- [x] An event added on Haitham's phone rang on Kareem's phone without a restart (APK 2024, 2026-11-30).
- [x] An event moved on Haitham's phone to 16:30 rang on Kareem's at 16:15 (15 minutes before); the old 16:05 alarm was gone. An event deleted on Haitham's phone did not ring.
- [x] With Kareem's event reminder set to "none", nothing rang; after setting it back, the reminders arrived (2026-12-01 to 2026-12-02, reported by the family).

Limits:
- Not tried on a phone: the × removing only the spoken words, and the lost-edit fix.
- The "none" check did not include a full close and reopen of the app while "none" was set; the start-up case is covered by the tests.
- Mariam's and Reem's phones are on build 2022 or unknown; they get these fixes only with build 2024 or newer.
