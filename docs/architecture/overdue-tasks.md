# Overdue tasks management

Status: implemented, not device-tested. No schema, Firestore rules or sync
protocol changes.

## What the user sees

The Overdue section on the Tasks screen (Today and All tabs; Upcoming and
Completed never contain overdue tasks) starts **collapsed**, showing how
many overdue tasks are in view. Tapping the header shows or hides them; the
choice lasts while the screen is open.

**Manage (⋯)** on the header offers, in this order:

1. **Reschedule all** — a new day (tomorrow by default), keeping each
   task's own time or setting one time for all.
2. **Remove due dates** — the tasks stay open in the normal task list,
   without a date.
3. *(divider)* **Delete all** — after a confirmation stating how many will
   be deleted.

Each item shows how many tasks it would change for the person acting;
an item with 0 is disabled. Dialogs say how many tasks are kept and why
(repeating, or not allowed). A message afterwards states what happened.

## Scope: what each action may touch

Only the overdue tasks **in view** — the current tab, search and filters —
and of those only the ones that pass `overdueSkipReason`
(`lib/features/tasks/domain/overdue_bulk.dart`):

| | Reschedule all | Remove due dates | Delete all |
|---|---|---|---|
| Still overdue, open, not deleted | required | required | required |
| Repeating task | this occurrence only | kept | kept |
| Permission | own task: `rescheduleOwnTask`; else `editAnyTask` | same | `canDeleteTask` (Owner or creator) |

Repeating tasks are excluded from Remove due dates and Delete all because
the next occurrence is only created when one is completed: removing the
date or deleting the occurrence would quietly end the series.

## Fields

Reschedule changes only `dueDate`/`dueTimeMinutes` (date stored at local
midnight, as the task form does). Remove due dates clears only those two.
Delete sets the `deletedAt` tombstone, like a single delete. Title, notes
(and so the Call action), assignee, creator, priority, category,
recurrence and reminder settings are kept.

**Fixed-time reminders** (`TaskReminderType.custom`) whose moment has
passed would not ring after a reschedule. They are changed to "at due
time" only if the person ticks that option in the dialog, and only where
they may make a full edit (`editAnyTask`) — a Child's stays as it was and
the result says so. Relative reminders (at due time, minutes before) move
with the task. An undated task never reminds; its saved setting is used
again if it gets a date.

Reschedule refuses a moment at which any task would still be overdue
(the dialog disables Confirm; the repository throws and saves nothing).

## Enforcement and consistency

`TaskRepository.rescheduleOverdue` / `clearOverdueDueDates` /
`deleteOverdue` share `_bulkOverdue`:

- **Authorization in the repository**: every task is re-checked with the
  acting role and member, whatever the UI showed.
- **Inside one Drift transaction**: tasks are re-read and re-checked, then
  each change and its sync outbox row are written — all or nothing.
  A task completed, deleted or moved since the list was drawn is skipped
  and counted. Changes made on another phone that have **not yet synced
  to this one cannot be detected** here; sync merges them afterwards as
  for any edit.
- **One at a time**: a second call while one runs returns
  `alreadyRunning` and changes nothing (double tap); the UI also disables
  the menu while busy. A repeat afterwards finds nothing overdue.
- **Reminders after the commit**: each changed task is reconciled
  (`ReminderReconciler.reconcileTask`). A failure there does not undo the
  saved changes; the result reports `remindersFailed` and the next full
  pass at start-up puts reminders right.
- **Sync**: one outbox upsert per changed task through the normal
  `SyncEngine.enqueueUpsert`; offline they wait (held/pending) and upload
  later. No new activity-feed entries (single edits/deletes add none).

## Firestore rules limitation

`families/{id}/tasks/{taskId}` allows any family member to write
(`firestore.rules`). Role permissions (Child limits, delete by creator or
Owner) are enforced in the app only, as for every task change today.
Tightening the rules is out of scope and needs its own review.

## Tests

`test/tasks/overdue_bulk_test.dart` (rules and repository: counts per
role, fields kept, Call kept, recurring, fixed reminders incl. Child,
rollback, stale data, double tap, offline outbox, reminder failure) and
`test/tasks/overdue_section_test.dart` (collapsed by default, counts,
menu order, each flow, tabs, search scope, Child, Arabic RTL and plurals).
