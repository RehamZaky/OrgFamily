# Integration report: security × reminders × voice (final)

Branch **`feature/voice-listening-indicator`** (worktree `D:\wt\mic`), commit `7b85dd8` plus the commit that adds this report and the finding A fix.
Status: **committed locally; not pushed, not merged, Firestore rules not deployed.** Each of those needs separate approval.
Date: 2026-11-19 (first version 2026-11-16, APK 2012).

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
| next commit | Finding C fix (family doc fields) |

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
- Both steps are guarded (column/table existence checks). Tested: `schema20_migration_test` (19 → 21); audit probe 2026-11-19 with real schema 19 and schema 20 files without `sync_versions` → both reach 21 with data kept. On a device: Kareem's phone upgraded 20 → 21 (APK 2013, 2026-11-18).
- Older tasks get `created_by_uid` from the Owner's phone backfill after it syncs.

## 4. Firestore rules (`firestore.rules`)

The only file `firebase deploy --only firestore:rules` publishes (`firebase.json`: no indexes or storage). Project `orgfamily-c40ae` in `.firebaserc`, `firebase.json`, `google-services.json` and `firebase_options.dart`.

Verified (emulator): only the Owner manages profiles and roles; the "owner" role only for the Owner's account; a linked profile can't be taken over (only the profile an Owner-bound invite names can be claimed); task create/edit/delete/restore by account; `createdByUid` immutable except the Owner's backfill; unknown fields refused for members, tasks, activities, settings, invites and users (field lists match the app's uploads exactly); Money backups and family settings Owner-only.

### Release audit findings (2026-11-19)

| | Finding | Status |
|---|---|---|
| **A** | A removed adult could regain access: make an invite while still a member, claim it after removal and recreate their `joinedUids` grant; or recreate the grant with the old invite they first joined with. | **Fixed in this commit.** A grant needs an invite claimed by this account, for this family, made by **someone else who is still a member**, still valid, and claimed **within the last hour**; nobody may claim their own invite, and a claim must stamp the server's time (`usedAt == request.time`), so the hour can't be stretched with a client-chosen `usedAt`. The claim and the grant stay two separate writes: a grant without a claim, with someone else's claim, after the invite is deleted, or in one batch with the claim is refused. 18 emulator tests (`removed_member_rejoin.test.mjs`) + 1 in `invites.test.mjs`. |
| **B** | An adult can create a task naming another linked account (e.g. the Owner's) as `createdByUid`, if `createdByMemberId` is that account's profile. Grants no extra rights, but the "created by" is wrong. | **Unresolved.** |
| **C** | Any member may add or change fields of the family document other than `ownerUid`/`memberUids`. | **Fixed (separate commit after A).** The family doc may hold only `ownerUid`, `memberUids` and `updatedAt` (a timestamp), on create and update, for every member including the Owner. Checked first: the live production doc has exactly these three fields; the app writes them with a plain `.set()`. 9 emulator tests (`family_doc_fields.test.mjs`). |
| **D** | Events, shopping lists, shopping items and responsibilities: any member may write or hard-delete anything (no field, role or creator checks). | **Unresolved** (P5, deferred by decision). |

Remaining limits after the A fix:
- An Owner who removes an adult **within an hour** of their joining: until that hour ends, that adult can recreate the grant with their joining invite, if it hasn't expired.
- A removed member who knows the code of an **unused** invite made by an active member can join with it, exactly like the person it was meant for (codes are single-use and can't be listed by anyone but their maker).
- If the grant write fails and is retried **more than an hour** after the claim, the joiner needs a new invite (a degraded case, as before).
- Accounts on the family doc's `memberUids` (in practice only the Owner) can't be removed — the array is immutable.

## 5. Validation (2026-11-19, on this branch)

| Check | Result |
|---|---|
| Full Flutter suite | **964 / 964** |
| Firestore rules, emulator (Java 21) | **153 / 153** (125 earlier + 19 for finding A + 9 for finding C) |
| Mutation checks (each condition removed in turn) | finding A 6 / 6, finding C 3 / 3 caught |
| `flutter analyze` | 2 findings, both baseline (files unchanged since `a028502`); no new ones |
| Baseline failures | none |

Targeted suites: schema migration 1 · stale upload 5 · refused uploads 14 · all sync 58 · reminders 81 · remove member 2 · removed notice 4 · removed-member reminders 3 · cloud access 19 · invites (Dart) 13 · read-only 2 · task date range 7 · continuous dictation 20.

Publishing scan: no secrets or credentials; phone numbers in tests/docs are made-up sequences; no diagnostic logging (two error logs record only an error code or type).

## 6. APK and versioning

| | |
|---|---|
| Installed on Kareem's phone | **APK 2021** (`OrgFamily-integration-mic-2021-arm64.apk`), SHA-256 `0b1408b154bd1600dba89feb072c45cbf2dc27dcf8f07663614a395ae5e4f00e`, 20,414,349 bytes |
| Built from | `e91fecb`'s code with a 52 dp mic button (the commit has 44 dp); without `7b85dd8` |
| Package / version | `com.orgfamily.app`, versionCode 2021 (2000 + build number, `--split-per-abi`), versionName 1.0.0; next build: `--build-number 22` or higher |
| Signing | this computer's **debug keystore**, certificate SHA-256 `cfc91a20b26faf45…`, the same for every build 2003–2021. It's the only key: if lost, the next update requires uninstalling (wiping local data). Back it up. |
| Permissions | 18 |
| No APK built yet from | `7b85dd8` or this commit (this commit changes no app code) |

Other family phones: a new build installed by the family (2026-11-19); each must be on 2012 or later before the rules are deployed, or their task uploads will be refused.

## 7. Device checks

Done:
- [x] Kareem's phone: data, sign-in and sync survive every upgrade (2010 → 2021).
- [x] Adult: read-only note on someone else's task; ticking allowed; Switch profile lists only themself and unlinked profiles; Smart add → Edit details (earlier device tests on Kareem's phone, APK 2012).
- [x] Owner: Overdue Reschedule all / Remove due dates / Delete all on test tasks (2026-11-19).
- [x] Voice input in Arabic, continuous listening (APK 2020, 2026-11-19).

Open:
- [ ] Assigned reminder: Kareem assigns to Haitham → only Haitham's phone rings.
- [ ] Sync fix: Kareem offline unticks, Haitham ticks, Kareem reconnects → stays done.
- [ ] Owner's phone after syncing: older tasks keep working (backfill ran).
- [ ] Owner removes a **test** adult account; the removed phone shows one notice, no reminders ring.
- [ ] After the rules deploy: a refused change → message, "Changes not accepted", family version restored.

## 8. Next steps (each needs approval)

1. Save the live production rules (Firebase Console → Firestore → Rules) as the rollback.
2. Deploy: `firebase deploy --only firestore:rules --project orgfamily-c40ae` from `D:\wt\mic`, with `firestore.rules` matching the commit.
3. Open the app on the Owner's phone (backfill), then the refused-upload check and a quick add/edit/tick on every phone.
4. Push `feature/voice-listening-indicator`; open the pull request into `main` on GitHub.

Rollback: Firebase Console → Firestore → Rules → history → restore the previous version. Apps 2012+ were tested on the phones under the current production rules, so a rollback locks nobody out; it only brings back the old weaknesses.

The repository is **public**: this report and the other `docs/security` files describe weaknesses that stay live in production until the rules are deployed.
