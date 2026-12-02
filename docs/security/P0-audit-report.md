# P0 Firestore security audit: member profiles and tasks

Date: 2026-10-28.
Scope: `firestore.rules`, member profiles, invitations, family membership, tasks, the sync outbox, and the app's permission model.
Status: **proposal only.** Production rules are unchanged, and nothing is deployed or committed.

Evidence was produced on the Firebase Emulator with a `demo-` project id (never `orgfamily-c40ae`):

| Rules under test | Tests | Pass | Fail |
|---|---|---|---|
| Production (`a028502`) | 116 | 95 | **21**: every attack test, i.e. each attack works today |
| Proposed | 116 | **116** | 0 |

The 116 tests are the 79 existing ones plus 37 new ones in `firestore_rules_test/security_p0.test.mjs`. All 79 existing tests pass under the proposed rules.

## Answer to the core question

The server only ever knows the signed-in **account** (`request.auth.uid`). Two kinds of permission follow from that.

- **Per-account permissions can be enforced now**, with the current model of one account per adult:
  - who is the Owner (`families/{id}.ownerUid`, which is immutable);
  - who may manage member profiles, roles and links;
  - who may delete a task (Owner or the account that created it);
  - which fields must never change;
  - revoking a removed adult.
- **Child permissions cannot be enforced** by the server, and today not even by the app:
  - Children have no accounts. On a shared phone, a child acts through a parent's account, so the server sees the parent.
  - The app's **Switch profile** sheet is unprotected and lists every profile, including the Owner's.
  - Enforcing child limits needs a different trusted identity: either each child with their own Firebase account on their own device (V3), or a backend (Cloud Functions) that checks a child credential before writing.
  - A PIN on profile switching would only be a client-side guard.

## 1. Findings, by severity

**F1 · Critical: any family member can rewrite any member profile, including role and linkedUid.**
`members/{id}` allows any write by a family member. A modified client, or the normal app after switching to the Owner profile (see F2), can:
- give its own profile the `owner` role, which is Owner rights in the app on that phone;
- demote the real Owner;
- set the Owner's or another adult's `linkedUid` to its own account, taking over that profile;
- soft-delete or hard-delete profiles.

`linkedUid` also anchors the activity log's "acting member" check (`isAllowedActingMember`), so a takeover lets an attacker write activity entries under that person's name.
Server-side data protected by `ownerUid` (family settings, Money backups) stays safe.

**F2 · High: the normal app lets an adult act as the Owner.**
The drawer's **Switch profile** lists all profiles and has no protection (`app_drawer.dart:33`). An adult on their own phone can switch to the Owner and then use every Owner action. Under today's rules those uploads succeed. No modified client is needed.

**F3 · High: an invited adult can claim any unlinked profile.**
After joining, the "which of these are you?" screen (`LinkMemberScreen`) offers every unlinked adult or owner profile. The rules accept any `linkedUid` write. Invitations aren't tied to a profile.

**F4 · High: task deletion and creator fields aren't protected.**
- Any member can soft-delete or restore any task, or hard-delete it. A hard delete bypasses tombstones, so other phones keep or re-upload their copy and the data diverges.
- `createdByMemberId` is a profile chosen on the phone (possibly a child's) and can be rewritten. So the app's rule "only the creator or Owner may delete" has nothing trustworthy to rely on.

**F5 · Medium: a removed adult keeps access forever.**
`joinedUids/{uid}` can never be deleted and `memberUids` is immutable. Removing an adult's profile doesn't revoke their account's read/write access.

**F6 · Medium: no shape validation on profiles or tasks.**
Any fields and types are accepted.

**F7 · Medium, follow-up: the same open pattern applies elsewhere.**
`events`, `shoppingLists`, `shoppingItems` and `responsibilities` are also writable by any member. They aren't in this pass and need the same treatment in phase 2.

**F8 · Design: child permissions can't be server-enforced** with the shared-account model, as explained above.

## 2. Proposed rules (diff: `firestore-rules-proposed.diff`)

**Member profiles**
- **Only the Owner account** (`ownerUid`) adds, edits, re-roles and soft-deletes profiles.
  - Even the Owner can't link a profile to another account; a link can only be kept, removed, or set to the Owner's own account.
  - The `owner` role is only valid on a profile linked to `ownerUid` (or not linked yet).
  - A child profile is never linked to an account.
- **Any other member account** may only:
  1. create its own new **adult** profile linked to itself (today's join flow);
  2. claim the single unlinked adult profile its invite was **bound** to. Nothing else may change in the same write.
  3. edit cosmetic fields of its own profile. Role, link, `createdAt` and `deletedAt` can't change.
- No hard deletes. Only the known fields are allowed, with types checked.

**Invites**
- New optional field `memberId`. Only the Owner may bind an invite to a profile. Unbound invites work as today.

**joinedUids**
- The Owner may delete another account's `joinedUids` entry, which revokes that adult. Nobody else can.

**Tasks**
- **`createdByUid`** (new field) is the creating *account*.
  - On create it must be the caller's own uid, or absent. Absent means a legacy task, which is what older app versions write.
  - It can never change afterwards, except by a verified Owner backfill (see section 5).
- `createdByMemberId` and `createdAt` can never change.
- **Setting or clearing `deletedAt`** (delete or restore) requires the Owner account or the creating account. A legacy task can be deleted by the Owner only.
- **All other edits stay open** to any member account: title, dates, assignee, completion, reschedule, remove due date. The server can't tell a child's action from the parent's, so it doesn't pretend to.
- No hard deletes. Only the known fields are allowed.
- **Bulk overdue actions can't bypass this.** They queue one upload per task, and each upload is judged on its own. A batch containing one forbidden delete is refused as a whole (tested).

**Cost**
- Each write to a task or profile now costs 1–4 extra document reads in rule checks, well under Firestore's limit of 10 per write.

## 3. Emulator tests (`security_p0.test.mjs`, 37 tests)

| Area | Attacks refused | Legitimate flows that still pass |
|---|---|---|
| Profiles | Adult self-promotes to Owner; demotes or edits others; takes over Owner's `linkedUid`; claims an arbitrary unlinked profile; claims a child or changes role while claiming; creates a profile as owner, as child, or linked to someone else; unlinks, relinks or deletes own profile; Owner hands the Owner role or a link to another account; hard delete; unknown fields; stranger and signed-out access; an adult binding an invite | Owner adds, edits, re-roles, soft-deletes, unlinks; new Owner links self at sign-up; joining adult creates own profile; adult claims their bound profile; adult edits own name and emoji; every member reads profiles (second-device recovery) |
| Removed member | Revoked adult can no longer read or write tasks or profiles; adults can't revoke anyone | Owner revokes a joined adult |
| Tasks | Forged creator on create; changing `createdByUid`, `createdByMemberId` or `createdAt` (even by the Owner); deleting or restoring another account's task; adult deleting a legacy task; claiming a legacy task; an old app's full upload dropping `createdByUid`; hard delete; unknown fields; a bulk batch with one forbidden delete; stranger access | New-app create (own uid) and old-app create (none); full sync upload with edit, assign, reschedule and complete; Remove due dates and Reschedule all; creator deletes own; Owner deletes any, including legacy; old app editing a legacy task; Owner backfill, after which the creator may delete; identical retry upload |

Logs: `emulator-run-production-rules.txt` (21 attacks succeed) and `emulator-run-proposed-rules.txt` (116/116).

## 4. Required Flutter and sync-engine changes (before any rules deploy)

1. **Store `createdByUid` on tasks.**
   - This needs a Drift column, schema 19 → 20. The schema change is justified: the app needs the value locally to show "delete" only when the server will accept it, and the sync engine must re-upload it unchanged with every full-document upload.
   - Set it on insert to the signed-in uid. It stays null when signed out, or when the task was created before linking.
   - `TaskSyncAdapter` reads and writes it. No update path ever changes it.
   - The next occurrence of a repeating task is created with the completing account's uid (the server requires the uploader's uid).
2. **Make delete permission account-based.**
   - `canDeleteTask` = the signed-in account is `ownerUid`, or it equals `createdByUid`. A legacy task is the Owner's only.
   - Keep the profile-based child checks as user-experience guards.
   - Overdue **Delete all** counts follow the same rule, so the counts match what the server accepts.
3. **Profile switcher.** List only this account's own profile and profiles with no account (children). Never the Owner's or another adult's. This closes F2 in the normal app.
4. **Member management by account.**
   - Owner actions (add, edit, role, remove) require the signed-in account to be `ownerUid`, not merely the picked profile.
   - The join flow keeps creating the adult's own profile.
   - `LinkMemberScreen`, for a joined adult, offers only the profile their invite was bound to. For the Owner's own first link, it works as today.
5. **Invitations.** Optional "invite for <unlinked adult profile>" (writes `memberId`), Owner only.
6. **Removing an adult.** The Owner's "Remove from family" soft-deletes the profile, unlinks it, and deletes `joinedUids/{uid}`.
7. **Rejected uploads.**
   - On `permission-denied` for a task or profile upload, the app would do what it already does for activity entries: adopt the stored cloud copy (revert the local change), drop the queued upload, and show "This change isn't allowed".
   - Today the row is just marked failed and the phone keeps a local version the cloud will never have.
   - Membership is still re-checked, as today.
8. **Uploads reviewed for another account** (outbox `originUid` ≠ uploader). Before uploading a task this account didn't create, clear `createdByUid` (it becomes legacy) rather than send another account's uid, which the server refuses.

## 5. Legacy data and offline migration

- **Legacy tasks (no `createdByUid`)** stay fully editable and completable. Only the Owner can delete them.
  - **Optional backfill:** after updating, the Owner's app sets `createdByUid` to the account linked to each task's `createdByMemberId` profile. The rules verify that link.
  - Caveat: this trusts the historical `createdByMemberId`, which anyone could have edited before the new rules. Skip the backfill if that's not acceptable.
- **Pre-deploy data check** (read-only, run by the Owner). List any:
  - profile with role `owner` that isn't linked to `ownerUid`;
  - linked child profile;
  - two profiles linked to the same account;
  - profile or task with extra fields.

  Fix these with the updated app first. Otherwise later writes to those documents would be refused (reads are unaffected).
- **Offline queued writes.**
  - Anything queued before the rules change that the new rules refuse is rejected on reconnect.
  - Updated app: reverted to the cloud copy with a message.
  - Old app: marked failed in Settings, and the local copy differs from the cloud until refreshed.
- **Devices reconnecting after a long time on an old version** would have their uploads of new-style tasks refused, because an old app's full upload drops `createdByUid`. Hence the rollout order below.

## 6. App versions affected by the proposed rules

All current builds, up to and including 2010:

| What the old app does | Result under the new rules |
|---|---|
| Edits a new-style task (one with `createdByUid`) | **Refused.** Its full upload drops the field. |
| Deletes a legacy task from an adult account | **Refused** (Owner only). |
| Adult's phone switched to the Owner profile edits a profile or role | **Refused.** Intended. |
| Joined adult claims an unbound unlinked profile | **Refused.** Intended. |
| Creating tasks (as legacy), editing, completing, joining, creating unbound invites, second-device recovery | Unaffected |

## 7. Rollout and rollback

1. **Client first.** Ship app version N with section 4 under today's permissive rules. It is fully compatible with them. Install N on **every** family device and confirm each one's versionCode. There is no remote minimum-version gate yet.
2. **Data.** Owner runs the read-only data check, fixes anything listed, and optionally runs the backfill.
3. **Rules.** Merge the reviewed rules and emulator tests. Deploy with `firebase deploy --only firestore:rules` **after separate approval**. Tag the previous rules first.
4. **Verify on devices.** Owner and adult phones: create, edit, complete, delete own; a delete on another account's task is refused cleanly; join with a bound invite; second-device sign-in; revoke a test adult.
5. **Rollback:** redeploy the tagged previous rules, which takes effect in seconds. No data migration needs undoing: `createdByUid` and `memberId` are ignored by the old rules, and app version N works under both.

**Phase 2** (separate review): events, shopping lists and items, responsibilities (F7); a remote minimum-version gate; child accounts (V3) for enforceable child permissions.
