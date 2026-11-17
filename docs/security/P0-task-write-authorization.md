# P0 security issue — task writes are not authorized server-side

Status: **open** · Priority: **P0, must be fixed before public release** ·
Recorded: 2026-10-28 (found during the Overdue Tasks Management review).
Not part of any feature branch. Fixing it needs its own design and review.

## Problem

`firestore.rules`, `families/{familyId}/tasks/{taskId}`:

```
allow read, write: if isFamilyMember(familyId);
```

Any signed-in member of a family can create, edit or soft-delete **any**
task document of that family. The family permission rules exist only in
the app (`lib/core/permissions/family_permissions.dart`, `canDeleteTask`
in `task_status_calculator.dart`, enforced by `TaskRepository`):

- Only Owner and Adult may edit a task. A Child may only complete a task
  assigned to them or change its date.
- Only the Owner or the task's creator may delete it.
- `createdByMemberId` is set once and never changes.

A modified client, or any direct Firestore write with a member's token,
bypasses all of these. That includes changing `createdByMemberId` so that
the "creator may delete" rule can be used, and setting `deletedAt` on other
people's tasks. The same pattern applies to `events`, `shoppingLists`,
`shoppingItems` and `responsibilities` (lines 262–284), which should be
reviewed in the same pass.

## Constraints for the fix

- Children have no accounts of their own yet, so a request can't be
  identified as a Child's. Rules can only distinguish signed-in members by
  `request.auth.uid`, using `linkedUid` → member → role.
- The sync engine writes whole task documents, including tombstones, and
  must keep working offline and during conflict resolution.
- Any rules change needs emulator tests and a staged rollout. Do not change
  rules inside a feature branch.

## Not affected by Overdue Tasks Management

The overdue bulk actions use the same app-side checks as single edits and
deletes, inside `TaskRepository`. They don't widen this gap, and they don't
close it either.
