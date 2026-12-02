# P0 remediation plan: identity, tasks, then everything else

Status: **plan for review.** Nothing is implemented, deployed or committed.
Builds on `P0-audit-report.md` (same folder) and replaces its rollout section.
Production rules are unchanged.

## Principles

1. **Trust only the server's view of identity.** That is:
   - the account (`request.auth.uid`);
   - the Owner, from `families/{id}.ownerUid` (immutable);
   - membership, from `memberUids` and `joinedUids/{uid}`;
   - invites, which the rules already constrain;
   - after phase 3, profile links (`members/*.linkedUid`).

   Never the phone's chosen profile (`actingMemberProvider`), `createdByMemberId`, `completedByMemberId` or anything else the phone picks freely.
2. **Old phones keep working.** Each enforcement step refuses only what the app was never meant to allow. Old phones may get some refusals, and each one is listed below with what the user sees.
3. **Additive before restrictive.** New collections and fields that phones can use go live before any rule starts refusing writes.
4. **A refused change is never silently lost, and never retried forever.**

## Answers to the review points

### 1–2. Member identity, and relying only on trusted data

| Decision | Trusted source | Client-chosen source no longer trusted |
|---|---|---|
| Is this account the Owner? | `families/{id}.ownerUid` | the picked profile's `role` |
| Is this account a member? | `memberUids`, `joinedUids/{uid}` | a local profile with `linkedUid` |
| Which profile is this account? | `members/{id}.linkedUid`, protected from phase 3 | the picked profile |
| May this account claim profile X? | `joinedUids/{uid}.inviteCode` → `invites/{code}.memberId`, set only by the Owner | the "which of these are you?" list |
| Who created task T? | `taskCreators/{T}.uid`, written once by the creating account | `tasks/{T}.createdByMemberId` |
| Is a member removed? | absence of `joinedUids/{uid}`, which only the Owner deletes | the profile's `deletedAt` |

In the app, the picked profile stays only as a convenience: names, "my tasks", and Child limits on a shared phone. Every Owner-only action checks the signed-in account against `ownerUid`.

### 3. Remaining task authorization gap

The proposed rules restrict deleting and restoring. **Every other edit stays open to every member account**:
- title, notes, dates, assignee, priority;
- completing and un-completing;
- the overdue Reschedule all and Remove due dates.

This matches the app's model, where Owner and Adult both have "edit any task". The server can't enforce anything finer for Children.

What stays possible for a member account using a modified app, with the response:

| Residual risk | Phase 4 response |
|---|---|
| Recording that someone else completed a task (`completedByMemberId` = another adult's profile) | Must be the writer's own linked profile, a profile with no account (a child), or null. Same rule activity entries already use. |
| Assigning to a profile that doesn't exist | `assigneeId` must be null or an existing profile |
| Huge or odd fields | Size and type limits on every field |
| Changing `createdByMemberId` or `createdAt` | Immutable |
| Any adult editing any task's content | **Accepted by design.** Narrowing it (only creator, assignee or Owner may edit) is a product change, offered as an option, not proposed. |
| A child's limits on a shared phone | **Not enforceable** without child accounts (V3) or a backend that checks a child credential |

### 4. Creator ownership (`createdByUid`) migration: separate document

The audit's first proposal put `createdByUid` inside the task document. That **breaks old phones**: they upload the whole task document, which drops the field, so every edit an old phone makes to a new task would be refused.

**Revised design:** `families/{id}/taskCreators/{taskId}` = `{uid, createdAt}`. Old phones never touch it, so their full-document task uploads stay valid.

- **New task (updated app):** the app writes the creator document **first**, then the task.
  - Rule: create only with `uid == request.auth.uid`, and only while `tasks/{taskId}` doesn't exist yet. So nobody can claim an existing task.
  - Task IDs are random UUIDs, so claiming a future task ahead of time is impractical.
  - Never updated or deleted.
- **Offline-created tasks:** the creator record is kept locally (new Drift table `task_creators`) and uploaded before its task.
  - If the upload is made by a different account (the outbox review flow, where the queuing account differs from the uploader), no creator document is written. The task becomes a legacy task.
- **Legacy tasks** (no creator document: everything that exists today, and anything old phones create):
  - Editable and completable by all, as now.
  - Deleting them is the Owner's, except during an Owner-controlled **grace window** (see point 7) when any member may.
  - **Optional Owner backfill:** the Owner creates the creator document for an existing task. The rule verifies the account against the link of the task's `createdByMemberId` profile. Caveat: this trusts the historical `createdByMemberId`, which was editable by anyone until now. The Owner chooses whether to run it.
- **Delete or restore rule** (setting or clearing `tasks.deletedAt`): the Owner account, or `taskCreators/{id}.uid == request.auth.uid`, or the grace window is open.
- **Drift:** schema 19 → 20 adds the `task_creators` table: task id, uid, uploaded flag. It is filled on insert and from sync, and lets the app show "Delete" only where the server will accept it. There is no Drift downgrade path (see "Rollback limitations").

### 5. Rejected-upload recovery

Today a refused upload (`permission-denied`) is marked `failed`. The phone keeps a local version that never reaches the cloud, and later syncs never put it right.

Proposed handling:
1. **Classify.** On `permission-denied`, the membership check runs as today.
   - **Not a member** → the removed-member flow (point 6).
   - **Still a member** → a *rejection*: retrying won't help.
2. **Keep the user's version.** Save a snapshot of the refused local row in a new table, `sync_rejections`: entity, id, JSON snapshot, reason, time, uploading account. The outbox row is removed, so it is **never retried automatically**.
3. **Restore agreement with the cloud.** Re-read the stored cloud document and apply it locally, the existing `_adoptStored` path. If the document doesn't exist in the cloud, remove the local row (the snapshot keeps it).
4. **Tell the user.** "N changes weren't allowed" in Settings → Sync, listing each one. Per item:
   - **Discard**;
   - **Keep as my own copy**: a task becomes a new task created by this account, while a refused profile edit offers only Discard;
   - **Try again**, shown only if the account's role or membership changed since.
5. **Bulk actions.** "Delete all" over 5 tasks with 1 refused gives 4 uploaded and 1 restored with an explanation. Nothing else is undone.
6. **Old phones** can't get this. Theirs stays "failed" in Settings, with a local version the cloud doesn't have, until the phone is updated. When updated, existing `failed` rows with `permission-denied` are moved into `sync_rejections` on first start.

### 6. Removed members (revocation)

Owner: Family → member → **Remove from family**. This soft-deletes the profile, clears its `linkedUid`, then deletes `joinedUids/{uid}`. The last step has to run while the Owner is online.

On the removed adult's phone:

| Part | Behavior |
|---|---|
| Live updates | The next read is refused → re-check → `notMember` → sync stops and updates are cancelled. This is existing `cloudAccessProvider` behavior, kept and tested. |
| Active sync session | Same: `stop()`. The queued retry is cancelled. |
| Local data (Drift) | **Kept, not wiped automatically.** A one-time screen: "You were removed from <family>". Options: **Keep a read-only copy**, which blocks edits that would queue uploads, or **Delete this family's data from this phone**, with a confirmation. The server can't wipe a phone. A removed adult can always keep what was already synced, so this is stated, not promised away. |
| Pending outbox | Becomes `held`, as for "not syncing". Never uploaded. Deleted along with the family data, or kept with the read-only copy. |
| Reminders | All of this family's reminders are cancelled (`ReminderReconciler` with person = none). |
| Re-joining | Needs a new invite. Old invites are single-use. |
| A wrong refusal (rules bug, connection glitch) | The re-check says `member`, so nothing is stopped or wiped. Only a server-confirmed `notMember` starts this flow. |

Owner's phone: the profile shows as removed. The removed account's tasks stay, and their creator document is kept, so the Owner can still delete them.

### 7. When not every phone is updated

Enforcement is split so that each step's effect on **old phones** is known and acceptable, plus an Owner-controlled switch.

- **Security settings document** `families/{id}/security/config`:
  - Owner writes it; members read it. Currently it holds one setting, `legacyTaskDeleteOpenUntil` (a timestamp).
  - While that time is in the future, legacy tasks may be deleted by any member, as today. Old phones' deletes keep working during the changeover.
  - The Owner closes it when they decide, or it expires on its own.
- **Old-phone outcomes per phase:**

| Phase | Old phone does | Outcome |
|---|---|---|
| P1 (new collections and fields only) | anything | unchanged |
| P3 (identity rules) | adult switched to the Owner profile edits profiles or roles | refused (intended); "failed" in Settings |
| P3 | joined adult picks an unbound profile on "which of these are you?" | refused (intended); their link isn't saved in the cloud |
| P3 | joins and creates their own profile; Owner manages profiles | unchanged |
| P4 (task rules) | creates, edits, completes, reschedules tasks; overdue actions except Delete all | unchanged; their new tasks are legacy |
| P4, grace window open | deletes any task | unchanged |
| P4, grace window closed | adult deletes a legacy task or another account's task | refused; "failed" in Settings |

- **Knowing which phones are updated:**
  - The updated app records its version in a new field `appVersion` on its own `users/{uid}` document (P1 allows that field).
  - The Owner's app shows which family accounts haven't reported the new version.
  - This is informative only. Nothing is blocked by version, and old phones simply don't report.
- **Stricter enforcement later** (optional, its own review): refusing old app versions outright needs a version marker in every document. This plan doesn't propose it.

### 8. Events, shopping, responsibilities (audit only; separate review)

| Collection | App rule | Can the server enforce more? | Proposed (phase 5) |
|---|---|---|---|
| `events` | Owner and Adult manage; Child none | Only Child differs → no | Shape and size limits; `memberIds` must name existing profiles; immutable `createdAt`; no hard delete |
| `shoppingLists` | Owner and Adult manage | no | Shape; immutable `createdAt`; no hard delete |
| `shoppingItems` | anyone adds; `deleteItem` has **no permission check** even in the app | Partly | Shape; `addedById` must be own profile, a no-account profile, or null; immutable `createdAt`/`addedById`; no hard delete |
| `responsibilities` | Owner and Adult manage; Child ticks own | Only Child differs → no | Shape; `memberId` must exist; immutable `createdAt`; no hard delete |
| `activities` | already strict | no change | — |

All are low-risk for old phones. They only refuse malformed documents and hard deletes, and the app never makes either.

### 9. Flows that must keep working (each gets an emulator test, plus a device check per phase)

- Owner sign-up and family creation; first link of the Owner's own profile.
- Invite: created by the Owner or an adult; unbound or bound; looked up, claimed, granted (`joinedUids`). The joiner creates their own adult profile, or claims their bound profile.
- Second-device recovery: `users/{uid}` lookup → full download → own profile found by `linkedUid`. No writes are needed.
- Normal sync: full-document uploads of every collection, server-timestamp read-back, retries of the same upload, listener updates, the first full reconciliation after linking.
- The outbox review flow (changes queued under another account): uploads that are allowed still succeed; refused ones go to `sync_rejections`.
- Money backups and family settings: unchanged, still Owner-only.

## Phases

| # | What | Deployed by | Refuses anything that works today? | Rollback |
|---|---|---|---|---|
| **P0** | Preparation: full emulator suite (below); read-only data check in the Owner's app (owner-role mismatches, linked children, duplicate links, unknown fields) run against the Owner's local copy, so no admin credentials are needed | nothing deployed | no | — |
| **P1** | Additive rules: `taskCreators` (create-once, self, task must not exist yet; verified Owner backfill), `security/config` (Owner writes), `joinedUids` deletion by the Owner, invite `memberId` (Owner only), `users/{uid}.appVersion` | rules deploy, after approval | **no** (tested against all current flows) | redeploy previous rules; new documents are simply ignored |
| **P2** | App version N: account-based Owner checks; profile switcher limited to own and no-account profiles; bound-invite linking; Remove from family; creator documents; `sync_rejections` recovery; removed-member flow; `appVersion` report; Owner security screen (grace window, update status, data check, optional backfill) | APK, after approval | no (works under P1 rules) | **forward-fix only** (schema 20) |
| **P3** | Identity enforcement: member-profile rules (audit report section 2) | rules deploy | only the intended refusals in the table under point 7 | redeploy P1 rules; revocations already done stay done |
| **P4** | Task enforcement: delete/restore by Owner, creator, or open grace window; field hardening (point 3); no hard deletes; shape | rules deploy; Owner opens the grace window first | only after the Owner closes the window (old phones' deletes) | redeploy P3 rules |
| **P5** | Events, shopping, responsibilities hygiene (point 8) | separate review | malformed documents and hard deletes only | redeploy P4 rules |
| **P6** | Future: child accounts (V3) for enforceable Child limits; optional minimum-version enforcement | separate design | — | — |

Each rules phase: emulator suite green → review → tag the current production rules → deploy → device checks on the Owner's and an adult's phone → observe for at least a few days.

## Affected files (P1–P4)

**Rules and tests:** `firestore.rules`; `firestore_rules_test/` gets new files `identity.test.mjs`, `task_creators.test.mjs`, `tasks_enforcement.test.mjs`, `compat_old_clients.test.mjs` and `revocation.test.mjs` (and later `content_hygiene.test.mjs`), plus updated `helpers.mjs`. The existing 79 tests are kept.

**App, by area:**

| Area | Files |
|---|---|
| Identity | `lib/core/permissions/family_permissions.dart`, `active_profile_provider.dart`, `permission_ui.dart`; `lib/features/family/providers/family_providers.dart` (`actingMemberProvider`, switcher list); `lib/core/widgets/app_drawer.dart` (switcher); `lib/features/auth/screens/link_member_screen.dart`, `sign_in_screen.dart`, `join_family_confirm_screen.dart`; `lib/features/family/screens/add_member_screen.dart`, `family_screen.dart`, `member_profile_screen.dart` (Remove from family); `lib/data/repositories/family_repository.dart`, `family_invite_repository.dart`; `lib/features/family/screens/invite_family_member_screen.dart` (bind to a profile) |
| Tasks | `lib/data/local/tables/task_creators_table.dart` (new); `lib/data/local/database.dart` (schema 20 migration); `lib/data/repositories/task_repository.dart`; `lib/features/tasks/domain/task_status_calculator.dart` (`canDeleteTask` by account); `lib/features/tasks/domain/overdue_bulk.dart` (Delete all counts); `lib/data/sync/adapters/task_creator_sync_adapter.dart` (new) |
| Sync | `lib/data/sync/sync_engine.dart` (creator before task, rejection handling, held on revocation); `lib/data/sync/outbox_failure_policy.dart`; `lib/data/local/tables/sync_rejections_table.dart` (new); `lib/data/providers.dart` (membership flow); the Settings sync section (rejections list) |
| Owner security screen (new) | grace window, update status, data check, backfill |

## Migration risks

| Risk | Mitigation |
|---|---|
| Existing profile data breaks the new identity rules (e.g. a second "owner"), so later Owner edits are refused | P0 data check, fixed before P3 |
| Old phones' deletes refused once the grace window closes | Owner sees which accounts haven't updated; closes the window when ready; refusals show as "failed", nothing lost on the server |
| Old phones that picked an unbound profile after P3 keep a local link the cloud never got | The app shows "failed"; updating moves it to rejections; the Owner can bind an invite and re-invite |
| Schema 20 can't be undone on a phone | Only shipped after P1 is live and P2 has been reviewed; rollback is forward-fix |
| A rules bug locks out legitimate writes | Emulator suite covers every flow in point 9; phased deploys; previous rules tagged; refusals keep the user's version in `sync_rejections` |
| Extra document reads in rules (cost) | 1–4 reads per profile or task write; small at family scale |
| Revocation partly applied (profile updated, `joinedUids` not deleted because the Owner went offline) | Remove-from-family retries the `joinedUids` delete until it succeeds; shows "Removing…" until then |

## Emulator tests to add

- **Identity:** everything in `security_p0.test.mjs` §P1, plus:
  - bound claim when the invite belongs to a different family;
  - claim after revocation;
  - profile rules when `ownerUid` holds a different account;
  - a second-device restore that only reads.
- **taskCreators:**
  - creating one for an existing task is refused;
  - creating one for another account's uid is refused;
  - updating or deleting one is refused;
  - the Owner's verified backfill is allowed, an unverified one refused;
  - the create-creator-then-task order works;
  - an offline-created task uploaded later works;
  - an upload by a different account (review flow) is legacy.
- **Task enforcement:**
  - delete and restore by creator, Owner and others;
  - legacy tasks with the grace window open and closed;
  - forging `completedByMemberId`;
  - an unknown `assigneeId`;
  - shape and size limits;
  - no hard delete;
  - a bulk batch with one forbidden change.
- **Old phones:** today's exact full-document uploads (fixtures generated from the current adapters) for create, edit, complete, reschedule, delete:
  - pass in P1;
  - pass in P3 except the intended refusals;
  - pass in P4 with the grace window open;
  - only the listed refusals once it is closed.
- **Offline and reconnect:**
  - writes queued before a phase and uploaded after it (same documents, later request time);
  - long-offline devices whose old documents conflict.
- **Revocation:**
  - reads and writes refused right after `joinedUids` is deleted;
  - an invite that is already used can't be used again to re-join;
  - the removed account's `users/{uid}` pointer grants nothing.
- **Account switching:** an upload by account B of a change queued by account A follows B's rights; creator documents aren't written for A.

Device-side behaviour (rejection recovery, the removed-member screen, profile switcher) needs Flutter tests with a fake Firestore that returns `permission-denied`, plus manual checks on two phones per phase.

## Rollback limitations

- **Rules** roll back in seconds. Data written while a phase was live stays:
  - **Revocations aren't undone**: re-invite the person.
  - Creator documents and bound invites remain, and are harmless under older rules.
- **App version N** can't be rolled back to an older APK on a phone. Android refuses a lower versionCode unless the app is uninstalled, which deletes its local data (see the earlier "never flutter run on real phones" incident). App fixes are forward-only. Under any rules version, version N still works.
- **Changes refused** while a phase was live and then discarded by the user are gone. A rules rollback doesn't bring them back. Changes the user kept in `sync_rejections` can be retried after a rollback.
- **Grace window:** reopening it is the Owner's switch. It needs no rules change.

## Review decisions requested

1. Use the separate `taskCreators` document instead of `createdByUid` in the task (recommended, for old-phone compatibility)?
2. Keep "every adult may edit any task's content", plus the phase 4 field hardening? Or change the product so only the creator, assignee or Owner may edit?
3. Default grace window length for legacy-task deletes when P4 goes live (suggest 30 days, closable earlier)?
4. Removed member's phone: is offering "Keep a read-only copy" acceptable, or should the only option be deleting the data?
5. Run the optional Owner backfill of legacy task creators (trusts historical `createdByMemberId`)?

## Review decisions (2026-11-15)

1. Creator storage: **pending** — the user asked for the trade-off between a separate `taskCreators` document and a `createdByUid` field in the task.
2. Editing: **only the task's creator, its assignee and the Owner may edit a task** (product change; replaces "every adult may edit").
3. Grace window for legacy-task deletes: **30 days**.
4. Removed member's phone: **keeps the old data as a read-only copy**.
5. Owner backfill of legacy task creators: **yes, run it**.

### Decision 1 resolved (2026-11-15): Option A — `createdByUid` inside the task

The user chose the field in the task document. Reason: the app is still in a testing environment with no production users, so every test phone can be updated before rules are enforced, and old-phone compatibility is not needed.

Consequences for this plan:
- Drift schema 20 adds `createdByUid`; the sync adapter reads and writes it; new tasks set it from the signed-in account.
- Rules: `createdByUid` must equal `request.auth.uid` on create and is immutable on update.
- The backfill sets `createdByUid` on older tasks (from `createdByMemberId` → member → `linkedUid`), run by the Owner's phone; tasks with no resolvable account stay Owner-only.
- Rollout simplifies to: app build with `createdByUid` → install on **every** test phone → backfill → emulator suite green → deploy rules (with approval). A phone left on an older build would erase `createdByUid` on full-document writes and get its edits refused.
- The `taskCreators` collection and the old-phone compatibility steps are dropped. The 30-day grace window is kept as decided, but it matters less once all phones are updated.
