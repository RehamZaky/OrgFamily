# P0 security: implementation report (for review)

Branch `feature/security-p0` in worktree `D:\wt\sec`, based on `a028502`.
Status: **implemented and tested; not committed, not built, not installed, rules not deployed.**
Not merged with the reminders work (APK 2010); its source is untouched.
Date: 2026-11-16.

## Decisions applied (2026-11-15)

| # | Decision |
|---|---|
| 1 | The creating account is stored **in the task** (`createdByUid`, Option A). No compatibility layer for older app versions: every family phone is updated before the rules are deployed. |
| 2 | Only the task's **creator, assignee or the Owner** may change its content. **Any member may tick it done / not done.** |
| 3 | 30-day grace window for deleting older tasks: **not implemented** (see "Not done"). |
| 4 | A removed member's phone **keeps a read-only copy**. |
| 5 | The Owner's phone **backfills** the creator of older tasks. |

## What was built

### Tasks (authorization)
- Schema 20: `tasks.createdByUid`; synced; set from the signed-in account on every new task (including while signed in but not syncing).
- One rule shared by the app and the server (`task_access.dart` ↔ `firestore.rules`):
  - edit content: Owner account, creating account, or the account linked to the assignee profile;
  - tick done / not done: any member;
  - delete or restore: Owner or creating account;
  - `createdByUid` never changes, except the Owner's backfill from the creator profile's link.
- A recurring series' next occurrence keeps its creator when the server can verify it.
- Owner's phone backfills older tasks automatically when it syncs as the Owner.
- Screens check first: a task you may not change opens read-only with a 🔒 note; saving, "Tomorrow" and delete explain why.

### Identity
- **Switch profile** (signed in): only your own profile, or a profile with no account that isn't the Owner's. Older saved picks that break this are ignored.
- **Remove from family** (Owner): the account's access grant (`joinedUids/{uid}`) is deleted on the server first; only then is the profile removed and unlinked. Offline → nothing changes, with a message.
- **Removed member's phone**: sync stops (existing), a one-time notice explains it, the family's data stays as a **read-only copy** (`family_profile.removed_at`, local only), and every guarded action is refused with the reason. A new invite ends it.
- Invite-to-profile binding (plan item C) was **not built**: joiners always create their own profile, and the rules already block claiming another one.

### Phase E: when the cloud refuses an upload
| Requirement | How it's met |
|---|---|
| 1. Preserve before restoring | In one transaction: this phone's version (all queued edits by the same account) is saved to `sync_rejections`, then the cloud version is put back. |
| 2. Never silently discard | Every refused change is listed in Settings › Cloud sync ("Changes not accepted"). Records are only ever marked resolved, never deleted. |
| 3. Concurrent cloud edits | The cloud is only **read** (from the server), never written; whatever version the server holds at that moment is restored, so a newer edit made elsewhere is never overwritten. |
| 4. Permanent vs temporary | `permission-denied` → new outbox state `rejected`. Network/server errors keep the existing retry with backoff; other permanent errors keep the existing `failed` state. |
| 5. Never auto-retry unauthorized writes | A `rejected` change is never pushed again — not by drains, not by Retry. Only its recovery (a read) is retried, e.g. when it was offline. |
| 6. Clear explanation, safe options | A message when it happens; the Settings list shows what was entered and what happened ("The family's version is back on this phone" / "Not added to the family. It stays only on this phone"). Options: **Save as my own task** (tasks) and **Dismiss**. |
| Removed account | If the recovery read is refused too, nothing is replaced or recorded: the change stays on the read-only copy, and the membership re-check stops sync. |
| Activity entries | Unsent entries describing a refused change ("Haitham renamed …") are dropped so they never upload as if it happened. |
| Robustness | Recovery is all-or-nothing; any failure leaves the change `rejected` and the rest of the queue keeps going. |

## Test results

| Suite | Result |
|---|---|
| Dart unit + widget tests | **804 / 804** (757 on `a028502` + 47 new or updated) |
| Firestore rules, emulator (`demo-` project) | **123 / 123** |
| `flutter analyze` | 2 findings, both already on `a028502` |
| Mutation checks (code deliberately broken; tests must fail) | **20 / 20 caught**: tasks 4, rules 4, profile switch 2, removal 4, phase E 6 |

Phase E scenarios covered (`test/sync/rejected_write_test.dart`, 13 tests): normal sync unchanged · refused edit preserved and cloud restored · newer cloud edit restored, never an older one · offline at refusal time, no re-push even with Retry, recovery when back online · several edits to one task preserved once · several refused tasks plus an allowed one · refused new item · activity entry dropped · removed account (read refused) · account switch (another account never recovers or pushes it) · temporary failures still retry · other permanent failures unchanged · "Save as my own task" draft.

Other new tests: `test/tasks/task_access_test.dart`, `test/data/schema20_migration_test.dart`, `test/data/task_account_provider_test.dart`, `test/data/remove_member_test.dart`, `test/permission_read_only_test.dart`, additions to `acting_member_test.dart` and `cloud_access_test.dart`, `firestore_rules_test/security_p0.test.mjs`.

Updated expectations (behaviour changed on purpose): `family_schedule_test.dart` (a refused write is now `rejected`, not `failed`), `family_and_content.test.mjs` (a new task must name its creating account).

## Not done / known limits
1. **30-day grace window**: not implemented. With every phone updated and older tasks backfilled, it may not be needed; to be confirmed.
2. **Read-only copy** covers the actions the app guards by permission. A few unguarded edits (e.g. notes) remain possible on that phone; they never upload because sync is off.
3. A child with no account on a parent's phone can't reschedule their own task unless that parent created it or is the Owner (ticking done still works) — a consequence of decision 2.
4. A refused change made by **another account** on a shared phone waits for that account (or the existing review sheet); it's never recovered or pushed by whoever is signed in now.
5. Removed member's reminders: cancelling them belongs to the reminders code (`ReminderReconciler`) and is done at integration.
6. Events, shopping and responsibilities keep their current rules (plan phase P5, separate review).

## Integration and rollout (not started — needs approval at each step)
1. Merge with the reminders work (expected conflicts: `task_repository.dart`, `root_scaffold.dart`, `providers.dart`, `sync_engine.dart`, l10n files) and add the removed-member reminder cancel.
2. One controlled integration build; install on **every** family phone; device checks (edit/tick/delete as Owner, adult, child profile; remove a member; a refused change).
3. Owner's phone syncs once (backfill).
4. Deploy `firestore.rules` (rollback: the previous ruleset).
