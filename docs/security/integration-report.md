# Integration report: security × reminders (APK 2012)

Branch `feature/integration-security-reminders`, worktree `D:\wt\int`, based on `a028502`.
Status: **built and validated; installed on Kareem's phone 2026-11-16 for device testing; nothing committed, pushed, merged or deployed.**
Date: 2026-11-16.

## 1. What's included

| Source | State | Included |
|---|---|---|
| `a028502` | committed (Smart Tasks Phase 2) | base |
| APK 2010 source, `D:\wt\b2010` | uncommitted: assigned reminders, precise reminders, due-time display fix, Overdue Tasks Management | all of it, unchanged except the conflicts and integration changes below |
| `feature/assigned-reminders`, `D:\projects\OrgFamily` | uncommitted | only the Smart add → "Edit details" fix (3 files + its test), by decision; **not** the 13 unrelated files (docs, avatar, budget, member profile, their strings) |
| `feature/security-p0`, `D:\wt\sec` | uncommitted: P0 phases A–E | all of it |

Overdue: every Overdue file in `D:\wt\od` is identical in APK 2010, so it's all included.
Original trees: unchanged (verified by changed-file counts before and after).

## 2. Conflicts and integration changes

| File | Resolution |
|---|---|
| `lib/data/repositories/task_repository.dart` | Constructor takes both the reminder reconciler and the account; security's copy of the old reminder code (`_reminderBody`, `_updateReminder`) dropped, since the reconciler replaced it; imports merged |
| `lib/app/root_scaffold.dart` | both sides' teardown kept |
| `lib/data/providers.dart` | both repository arguments kept |
| `lib/l10n/app_en.arb`, `app_ar.arb` | APK 2010's file unchanged + security's 20 / 18 new strings appended; key counts verified |
| Generated code (`database.g.dart`, `app_localizations*.dart`) | regenerated |

Integration changes (needed for the two to work together):
1. **Overdue bulk actions follow the new task rule.** Reschedule all / Remove due dates / Delete all now apply the same check as a single task (creator, assignee or Owner, by profile and by account) inside the repository's transaction and in the screen's counts. Tasks the account may not change are skipped as "not allowed" instead of being refused by the server. A removed member's read-only copy blocks them.
2. **Removed member: reminders cancelled.** Read-only phone → task reminder person = nobody (the reconciler cancels every task reminder), daily chores reminder owner = nobody, event reminder setting = none, then a full event resync cancels each one, also at start-up.
3. **Refused upload → restored version updates reminders.** The restore goes through the sync engine's `onRemoteApplied` hook like every other cloud change.
4. **Fix (also present in `D:\wt\sec`, not changed there):** the "removed from the family" notice would have shown on every app start; it now shows once, when an already-loaded family changes to removed (`removedNoticeDue`).
5. **Fix (not in `D:\wt\sec`):** a removed phone could show "awaiting the Owner" instead of "not a member", hiding the Join row; `removed_at` now always means "not a member".

Changed test (intended behaviour change, not a regression): `overdue_bulk_test.dart` "adult: edits any task" → "changes only tasks they created or are assigned", plus a new test for the account half of the rule.

## 3. Database

- Schema **19 → 20** (security only; the reminders work has no schema change).
- `tasks.created_by_uid` (nullable), `family_profile.removed_at` (nullable, local only), new table `sync_rejections` (local only); outbox status `rejected` appended (stored by index).
- Migration is guarded (column/table existence checks), so it's safe to resume. Tested by upgrading a real schema 19 file.
- Older tasks get `created_by_uid` from the Owner's phone backfill after it syncs.

## 4. Validation

| Check | Result |
|---|---|
| Full Flutter suite | **918 / 918** |
| Firestore rules, emulator | **125 / 125** (new: another linked adult's profile; Owner account and member list) |
| `flutter analyze` | 2 findings, both already on `a028502` |
| Mutation checks on integration changes | 6 / 6 caught |
| Baseline failures | none occurred (the known date-dependent `family_insights_test` passed today) |

Targeted suites: schema 20 migration 1 · assigned reminders 41 · precise reminders 21 · remove member 2 · cloud access 15 · removed-member reminders 3 (new) · refused uploads 14 · overdue bulk 20 · overdue section 9 · task access 19 · edit details 6 · read-only 2.

## 5. APK

| | |
|---|---|
| Path | `D:\projects\OrgFamily-releases\OrgFamily-integration-security-reminders-2012-arm64.apk` (copy of `D:\wt\int\build\app\outputs\flutter-apk\app-arm64-v8a-release.apk`) |
| SHA-256 | `f21f3f7c54eeb61758a9c062bb9648a6cbb678142668aaf891a5a3188027e733` (2011 superseded before install, renamed `SUPERSEDED-do-not-install-…`) |
| Size | 20,398,361 bytes |
| Package / version | `com.orgfamily.app`, versionCode **2012**, versionName 1.0.0 |
| Signing certificate SHA-256 | `cfc91a20b26faf45f06f9bb99d4a81dc20620713bd26e784c2e8be21919b6133` (same as APK 2010) |
| ABI | arm64-v8a only |
| Permissions | 18, identical to APK 2010 |
| Database schema | 20 |
| Features present in the compiled code | checked by string: created_by_uid, removed_at, sync_rejections, "Changes not accepted", read-only copy, "Only the task's creator…", "Manage overdue tasks", "Reschedule all", "Missed reminders", "Enable precise reminders", "Turn on reminders?" |

## 6. Device-testing checklist

Before: install on **every** family phone with `adb install -r` (never `flutter run`); confirm data, sign-in and sync survive; rules stay as they are in production during this test.

Upgrade
- [ ] Each phone opens with its data; Settings › Cloud sync is up to date.
- [ ] Owner's phone: after syncing, older tasks keep working (backfill ran; nothing visible changes).

Reminders (from APK 2010)
- [ ] Kareem assigns a task with a reminder to Haitham → only Haitham's phone rings (after he opens the app once).
- [ ] A custom reminder 5 min ahead rings within about a minute (phone locked).
- [ ] My reminders: missed and upcoming lists look right; precise reminders card behaves.

Overdue
- [ ] Owner: Reschedule all / Remove due dates / Delete all on test tasks.
- [ ] Adult: Reschedule all moves only their own / assigned tasks; the rest show "kept — not allowed".

Task permissions (app side; the server rules are still the old ones)
- [ ] Adult opens someone else's task (not assigned to them) → 🔒 read-only note; saving, Tomorrow and delete explain why.
- [ ] Adult ticks someone else's task done and back → allowed.
- [ ] Creator and assignee can edit; only creator or Owner can delete.
- [ ] Smart add → Edit details opens with the understood time and reminder.

Identity
- [ ] Adult's Switch profile lists only themself and profiles without an account (no Owner).
- [ ] Owner removes a test adult account (offline → refused with a message; online → removed).
- [ ] On the removed phone: one notice (not again after restart), read-only refusals, no task/event/daily reminders ring, data still visible.

Refused uploads — only after the new rules are deployed (separate approval), or on the emulator
- [ ] A change the rules refuse → message, Settings "Changes not accepted", family version restored; "Save as my own task" works.

After device testing (each needs approval): commit the integration branch → deploy `firestore.rules` (rollback = the current production ruleset) → re-run the refused-upload checks on devices.
