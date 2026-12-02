/// Overdue tasks management — the rules behind the Overdue section's
/// *Manage* menu (docs/architecture/overdue-tasks.md). Pure, so the screen
/// (eligible counts) and `TaskRepository` (enforcement, inside its
/// transaction) apply exactly the same decisions.
library;

import 'package:drift/drift.dart' show Value;

import '../../../core/permissions/family_permissions.dart';
import '../../../data/local/database.dart';
import '../../../data/local/tables/family_members_table.dart';
import '../../../data/local/tables/tasks_table.dart';
import 'task_access.dart';
import 'task_status_calculator.dart';

enum OverdueBulkAction { reschedule, removeDueDates, delete }

/// Why a task picked for a bulk action is left as it is.
enum OverdueSkip {
  /// Completed, deleted, or no longer overdue (e.g. changed on this phone,
  /// or by sync, since the list was shown).
  notOverdue,

  /// A repeating task: removing its date or deleting it would end the
  /// series (the next occurrence is only created when one is completed).
  recurring,

  /// The acting member isn't allowed to make this change.
  notAllowed,
}

bool _isOwn(Task t, String? memberId) => memberId != null && t.assigneeId == memberId;

/// The permission a date-only change (reschedule, remove due date) needs —
/// the same rule as `taskUpdateAction`: moving your own task's date is the
/// lighter [FamilyAction.rescheduleOwnTask], anything else a full edit.
FamilyAction dateChangeAction(Task t, String? memberId) =>
    _isOwn(t, memberId) ? FamilyAction.rescheduleOwnTask : FamilyAction.editAnyTask;

/// Why [action] would leave [task] alone, or null when it applies.
///
/// Permission is the same as for a single task (P0 security): the role
/// matrix, plus only the task's creator, assignee or the Owner may change
/// its date, and only its creator or the Owner may delete it — by profile
/// and by the signed-in [account] (null when the family doesn't sync).
/// [linkedUids] maps profile ids to their linked accounts.
OverdueSkip? overdueSkipReason(
  OverdueBulkAction action,
  Task task, {
  required FamilyRole role,
  required String? memberId,
  required DateTime now,
  TaskAccount? account,
  Map<String, String> linkedUids = const {},
}) {
  if (task.deletedAt != null || !isTaskOverdue(TaskDeadlineInput.fromTask(task), now)) {
    return OverdueSkip.notOverdue;
  }
  if (action != OverdueBulkAction.reschedule && task.recurrence != TaskRecurrence.none) {
    return OverdueSkip.recurring;
  }
  final allowed = action == OverdueBulkAction.delete
      ? canDeleteTask(task, role, memberId) && accountMayDeleteTask(task, account)
      : canPerform(role, dateChangeAction(task, memberId)) &&
          canEditTask(task,
              role: role,
              actingMemberId: memberId,
              account: account,
              assigneeLinkedUid: linkedUids[task.assigneeId]);
  return allowed ? null : OverdueSkip.notAllowed;
}

/// A reminder at a fixed moment ([TaskReminderType.custom]) that has
/// already passed — it won't ring again after a reschedule unless the
/// person chooses to switch it to the due time.
bool hasPassedFixedReminder(Task t, DateTime now) =>
    t.reminderType == TaskReminderType.custom && !(t.reminderAt?.isAfter(now) ?? false);

/// Changing the reminder setting is a full edit, never part of the lighter
/// "move your own task's date" permission — so a Child can't.
bool canAdjustReminder(FamilyRole role) => canPerform(role, FamilyAction.editAnyTask);

/// What *Reschedule all* was asked to do.
class OverdueReschedule {
  const OverdueReschedule({
    required this.date,
    this.timeMinutes,
    this.switchPassedFixedReminders = false,
  });

  /// The new due day (its time of day is ignored).
  final DateTime date;

  /// Minutes since midnight for every task; null keeps each task's own
  /// time (or its lack of one).
  final int? timeMinutes;

  /// Only when the person explicitly ticked it: a passed fixed-moment
  /// reminder becomes "at due time" (where they're allowed to change it).
  final bool switchPassedFixedReminders;
}

/// The moment [task] would be due after [r] — the overdue cut-off.
DateTime rescheduledDeadline(Task task, OverdueReschedule r) => taskDeadline(TaskDeadlineInput(
      dueDate: DateTime(r.date.year, r.date.month, r.date.day),
      dueTimeMinutes: r.timeMinutes ?? task.dueTimeMinutes,
      isCompleted: false,
    ))!;

/// [task] after [r]: only its due date/time change — and its reminder
/// setting only if [OverdueReschedule.switchPassedFixedReminders] was
/// chosen, the reminder has passed, and [role] may change it.
Task rescheduledTask(Task task, OverdueReschedule r, {required FamilyRole role, required DateTime now}) {
  final switchReminder =
      r.switchPassedFixedReminders && hasPassedFixedReminder(task, now) && canAdjustReminder(role);
  return task.copyWith(
    dueDate: Value(DateTime(r.date.year, r.date.month, r.date.day)),
    dueTimeMinutes: Value(r.timeMinutes ?? task.dueTimeMinutes),
    reminderType: switchReminder ? TaskReminderType.dueTime : null,
    reminderAt: switchReminder ? const Value(null) : const Value.absent(),
  );
}

/// [task] without a due date: still open, still in the active list, every
/// other field kept. Undated tasks never remind, so its reminder setting is
/// left as is and only used again if it gets a date.
Task undatedTask(Task task) => task.copyWith(dueDate: const Value(null), dueTimeMinutes: const Value(null));

/// What the *Manage* menu and its dialogs show for the overdue tasks in
/// view: how many each action would change, and why the rest are kept.
class OverdueBulkCounts {
  OverdueBulkCounts._(this._eligible, this._skips, this.passedFixedReminders, this.passedFixedReminderLocked);

  factory OverdueBulkCounts.of(
    Iterable<Task> tasks, {
    required FamilyRole role,
    required String? memberId,
    required DateTime now,
    TaskAccount? account,
    Map<String, String> linkedUids = const {},
  }) {
    final eligible = {for (final a in OverdueBulkAction.values) a: <Task>[]};
    final skips = {for (final a in OverdueBulkAction.values) a: <OverdueSkip, int>{}};
    var fixed = 0;
    var locked = 0;
    for (final t in tasks) {
      for (final a in OverdueBulkAction.values) {
        final skip = overdueSkipReason(a, t,
            role: role, memberId: memberId, now: now, account: account, linkedUids: linkedUids);
        if (skip == null) {
          eligible[a]!.add(t);
        } else {
          skips[a]![skip] = (skips[a]![skip] ?? 0) + 1;
        }
      }
    }
    for (final t in eligible[OverdueBulkAction.reschedule]!) {
      if (!hasPassedFixedReminder(t, now)) continue;
      canAdjustReminder(role) ? fixed++ : locked++;
    }
    return OverdueBulkCounts._(eligible, skips, fixed, locked);
  }

  final Map<OverdueBulkAction, List<Task>> _eligible;
  final Map<OverdueBulkAction, Map<OverdueSkip, int>> _skips;

  /// Tasks *Reschedule all* would move whose fixed-moment reminder has
  /// passed and that the person may switch to "at due time".
  final int passedFixedReminders;

  /// Same, but the person may not change the reminder (a Child).
  final int passedFixedReminderLocked;

  List<Task> eligible(OverdueBulkAction a) => _eligible[a]!;
  int count(OverdueBulkAction a) => _eligible[a]!.length;
  int skipped(OverdueBulkAction a, OverdueSkip why) => _skips[a]![why] ?? 0;
}

/// What a bulk action did.
class OverdueBulkResult {
  const OverdueBulkResult({
    required this.changed,
    this.skipped = const {},
    this.remindersFailed = false,
    this.alreadyRunning = false,
    this.remindersKept = 0,
  });

  /// Ignored: another bulk action was still running.
  const OverdueBulkResult.busy() : this(changed: const [], alreadyRunning: true);

  /// Ids of the tasks changed (saved and queued for sync).
  final List<String> changed;
  final Map<OverdueSkip, int> skipped;

  /// The changes are saved, but updating this phone's reminders failed —
  /// they're put right on the next full pass (app start).
  final bool remindersFailed;
  final bool alreadyRunning;

  /// Rescheduled tasks whose passed fixed reminder was kept as it was
  /// although switching was asked for (not allowed to change it).
  final int remindersKept;

  int get skippedTotal => skipped.values.fold(0, (a, b) => a + b);
}
