import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/notifications/notification_service.dart';
import '../../core/permissions/family_permissions.dart';
import '../../features/tasks/domain/overdue_bulk.dart';
import '../../features/tasks/domain/task_access.dart';
import '../../features/tasks/domain/task_status_calculator.dart';
import '../../features/tasks/domain/reminder_reconciler.dart';
import '../local/database.dart';
import '../local/tables/family_members_table.dart';
import '../local/tables/sync_outbox_table.dart';
import '../local/tables/tasks_table.dart';
import '../activity/activity_log.dart';
import '../sync/sync_engine.dart';

class TaskRepository {
  TaskRepository(
    this._db,
    NotificationService notifications,
    this._sync, {
    ActivityLog? activity,
    ReminderReconciler? reminders,
    TaskAccount? Function()? account,
  })  : _activity = activity,
        _reminders = reminders ?? ReminderReconciler(_db, notifications),
        _account = account ?? (() => null);

  final AppDatabase _db;
  final SyncEngine _sync;
  final ActivityLog? _activity;

  /// Owns this phone's task reminders (who gets them, scheduling,
  /// cancelling). Without one, every task reminds this phone — a family
  /// kept only on this phone, and tests.
  final ReminderReconciler _reminders;

  /// The signed-in account the server will see for this phone's writes, or
  /// null when the family doesn't sync — see [TaskAccount].
  final TaskAccount? Function() _account;

  Future<String?> _linkedUidOf(String? memberId) async {
    if (memberId == null) return null;
    final m = await (_db.select(_db.familyMembers)..where((t) => t.id.equals(memberId)))
        .getSingleOrNull();
    return m?.linkedUid;
  }

  /// Throws unless the acting profile and the signed-in account may change
  /// [task]'s content — see [canEditTask].
  Future<void> _checkEdit(Task task, FamilyRole actingRole, String? actingMemberId) async {
    final ok = canEditTask(
      task,
      role: actingRole,
      actingMemberId: actingMemberId,
      account: _account(),
      assigneeLinkedUid: await _linkedUidOf(task.assigneeId),
    );
    if (!ok) throw FamilyPermissionException(FamilyAction.editAnyTask, actingRole);
  }

  /// The Owner's one-time fill-in of [Task.createdByUid] on older tasks:
  /// the account linked to each task's creator profile, exactly what the
  /// rules' `isOwnerBackfill` accepts. Tasks whose creator has no linked
  /// account stay without one (Owner/assignee-only). Only runs for the
  /// Owner's account; safe to repeat. Returns how many tasks were filled.
  Future<int> backfillCreators() async {
    final account = _account();
    if (account == null || !account.isOwner) return 0;
    final members = await _db.select(_db.familyMembers).get();
    final linked = {for (final m in members) if (m.linkedUid != null) m.id: m.linkedUid!};
    final legacy = await (_db.select(_db.tasks)
          ..where((t) => t.createdByUid.isNull() & t.createdByMemberId.isNotNull()))
        .get();
    var filled = 0;
    await _db.transaction(() async {
      for (final t in legacy) {
        final uid = linked[t.createdByMemberId];
        if (uid == null) continue;
        await (_db.update(_db.tasks)..where((r) => r.id.equals(t.id))).write(
          TasksCompanion(createdByUid: Value(uid), updatedAt: Value(DateTime.now())),
        );
        await _sync.enqueueUpsert(db: _db, type: SyncEntityType.task, entityId: t.id);
        filled++;
      }
    });
    return filled;
  }

  Future<Task?> getById(String id) {
    return (_db.select(_db.tasks)..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
        .getSingleOrNull();
  }

  /// Re-schedules every incomplete, dated task's reminders from current DB
  /// state. Called after detecting a reboot (see [hasRebootedSinceLastCheck]
  /// in boot_detector.dart) as a correctness backstop on top of the native
  /// BOOT_COMPLETED replay, which replays a snapshot rather than live data.
  Future<void> resyncReminders() => _reminders.reconcileAll();

  Stream<List<Task>> watchAll() {
    return (_db.select(_db.tasks)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm.asc(t.isCompleted),
            (t) => OrderingTerm.asc(t.dueDate),
          ]))
        .watch();
  }

  Stream<List<Task>> watchToday() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return (_db.select(_db.tasks)
          ..where((t) =>
              t.deletedAt.isNull() &
              t.isCompleted.equals(false) &
              t.dueDate.isBiggerOrEqualValue(startOfDay) &
              t.dueDate.isSmallerThanValue(endOfDay))
          ..orderBy([(t) => OrderingTerm.asc(t.priority)]))
        .watch();
  }

  Future<void> addTask({
    required String id,
    required String title,
    String? description,
    DateTime? dueDate,
    int? dueTimeMinutes,
    TaskPriority priority = TaskPriority.normal,
    TaskCategory category = TaskCategory.other,
    String? assigneeId,
    TaskRecurrence recurrence = TaskRecurrence.none,
    TaskReminderType reminderType = TaskReminderType.dueTime,
    int? reminderOffsetMinutes,
    DateTime? reminderAt,
    FamilyRole actingRole = FamilyRole.owner,
    String? actingMemberId,
    bool recordActivity = true,
    String? inheritedCreatedByUid,
  }) async {
    if (!canPerform(actingRole, FamilyAction.createTask)) {
      throw FamilyPermissionException(FamilyAction.createTask, actingRole);
    }
    final createdByUid = createdByUidFor(
      _account(),
      inherited: inheritedCreatedByUid,
      creatorLinkedUid:
          inheritedCreatedByUid == null ? null : await _linkedUidOf(actingMemberId),
    );
    await _db.transaction(() async {
      await _db.into(_db.tasks).insert(
            TasksCompanion.insert(
              id: id,
              title: title,
              description: Value(description),
              dueDate: Value(dueDate),
              dueTimeMinutes: Value(dueTimeMinutes),
              priority: Value(priority),
              category: Value(category),
              assigneeId: Value(assigneeId),
              recurrence: Value(recurrence),
              reminderType: Value(reminderType),
              reminderOffsetMinutes: Value(reminderOffsetMinutes),
              reminderAt: Value(reminderAt),
              createdByMemberId: Value(actingMemberId),
              createdByUid: Value(createdByUid),
            ),
          );
      await _sync.enqueueUpsert(db: _db, type: SyncEntityType.task, entityId: id);
      if (recordActivity) {
        await _activity.maybeRecord(_db,
            type: ActivityTypes.taskCreated,
            entityType: SyncEntityType.task.name,
            entityId: id,
            metadata: {'title': title, 'assigneeId': assigneeId});
      }
    });
    await _reminders.reconcileTask(id, userAction: true);
  }

  Future<void> updateTask(
    Task task, {
    FamilyRole actingRole = FamilyRole.owner,
    String? actingMemberId,
  }) async {
    final existing = await getById(task.id);
    final requiredAction = existing == null
        ? FamilyAction.editAnyTask
        : taskUpdateAction(existing, task, actingMemberId);
    if (!canPerform(actingRole, requiredAction)) {
      throw FamilyPermissionException(requiredAction, actingRole);
    }
    if (existing != null) await _checkEdit(existing, actingRole, actingMemberId);
    await _db.transaction(() async {
      // createdByUid is immutable here (only the Owner's backfill sets it).
      await _db.update(_db.tasks).replace(task.copyWith(
            updatedAt: DateTime.now(),
            createdByUid: Value(existing?.createdByUid ?? task.createdByUid),
          ));
      await _sync.enqueueUpsert(db: _db, type: SyncEntityType.task, entityId: task.id);
      if (existing != null &&
          task.assigneeId != null &&
          task.assigneeId != existing.assigneeId) {
        await _activity.maybeRecord(_db,
            type: ActivityTypes.taskAssigned,
            entityType: SyncEntityType.task.name,
            entityId: task.id,
            metadata: {'title': task.title, 'assigneeId': task.assigneeId});
      }
    });
    await _reminders.reconcileTask(task.id, userAction: true);
  }

  Future<void> setCompleted(
    String id,
    bool isCompleted, {
    FamilyRole actingRole = FamilyRole.owner,
    String? actingMemberId,
  }) async {
    final task = await (_db.select(_db.tasks)
          ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (task != null) {
      final isOwnTask = actingMemberId != null && task.assigneeId == actingMemberId;
      final action =
          isOwnTask ? FamilyAction.completeOwnTask : FamilyAction.completeAnyTask;
      if (!canPerform(actingRole, action)) {
        throw FamilyPermissionException(action, actingRole);
      }
    }
    await _db.transaction(() async {
      await (_db.update(_db.tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(
          isCompleted: Value(isCompleted),
          completedAt: Value(isCompleted ? DateTime.now() : null),
          completedByMemberId: Value(isCompleted ? actingMemberId : null),
          updatedAt: Value(DateTime.now()),
        ),
      );
      await _sync.enqueueUpsert(db: _db, type: SyncEntityType.task, entityId: id);
      if (isCompleted && task != null && !task.isCompleted) {
        await _activity.maybeRecord(_db,
            type: ActivityTypes.taskCompleted,
            entityType: SyncEntityType.task.name,
            entityId: id,
            metadata: {'title': task.title, 'assigneeId': task.assigneeId},
            onceId: ActivityLog.taskCompletionId(id));
      }
    });
    if (task == null) return;
    if (isCompleted) {
      await _reminders.reconcileTask(id, userAction: true);
      if (task.recurrence != TaskRecurrence.none) {
        // The new occurrence continues the same recurring series, so it
        // keeps the series' original creator — not whoever happened to
        // complete this particular instance. A relative reminder (at the
        // due time, or an offset before it) still makes sense for the next
        // occurrence; a custom absolute moment doesn't, so that downgrades
        // to the due time rather than carrying over a timestamp from the
        // instance that just completed.
        await addTask(
          id: const Uuid().v4(),
          title: task.title,
          description: task.description,
          dueDate: _nextOccurrence(task.dueDate ?? DateTime.now(), task.recurrence),
          dueTimeMinutes: task.dueTimeMinutes,
          priority: task.priority,
          category: task.category,
          assigneeId: task.assigneeId,
          recurrence: task.recurrence,
          reminderType: task.reminderType == TaskReminderType.custom
              ? TaskReminderType.dueTime
              : task.reminderType,
          reminderOffsetMinutes: task.reminderOffsetMinutes,
          actingMemberId: task.createdByMemberId,
          inheritedCreatedByUid: task.createdByUid,
          // The next occurrence of a series isn't a new family action.
          recordActivity: false,
        );
      }
    } else {
      await _reminders.reconcileTask(id, userAction: true);
    }
  }

  /// The "Tomorrow" quick-recovery action for an overdue task: moves the
  /// due date forward without touching its time-of-day (or lack of one),
  /// so a task that was due "at 6 PM" is now due tomorrow at 6 PM rather
  /// than losing its scheduled time.
  Future<void> rescheduleToTomorrow(
    String id, {
    FamilyRole actingRole = FamilyRole.owner,
    String? actingMemberId,
  }) async {
    final task = await getById(id);
    if (task == null) return;
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    await updateTask(
      task.copyWith(dueDate: Value(DateTime(tomorrow.year, tomorrow.month, tomorrow.day))),
      actingRole: actingRole,
      actingMemberId: actingMemberId,
    );
  }

  /// *Reschedule all* (Overdue section): moves each of [ids] that is still
  /// overdue and that the acting member may move — see [overdueSkipReason].
  /// Only the due date/time change, plus the reminder setting when
  /// [OverdueReschedule.switchPassedFixedReminders] was explicitly chosen.
  /// A repeating task moves just this occurrence. Throws [ArgumentError]
  /// (nothing saved) if a task would still be overdue at the new time.
  Future<OverdueBulkResult> rescheduleOverdue(
    List<String> ids,
    OverdueReschedule to, {
    FamilyRole actingRole = FamilyRole.owner,
    String? actingMemberId,
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    var kept = 0;
    return _bulkOverdue(
      OverdueBulkAction.reschedule,
      ids,
      actingRole: actingRole,
      actingMemberId: actingMemberId,
      now: at,
      write: (task, stamp) async {
        if (!rescheduledDeadline(task, to).isAfter(at)) {
          throw ArgumentError('A rescheduled task would still be overdue');
        }
        final updated = rescheduledTask(task, to, role: actingRole, now: at);
        if (to.switchPassedFixedReminders &&
            hasPassedFixedReminder(task, at) &&
            updated.reminderType == task.reminderType) {
          kept++;
        }
        await _db.update(_db.tasks).replace(updated.copyWith(updatedAt: stamp));
      },
      remindersKept: () => kept,
    );
  }

  /// *Remove due dates*: each of [ids] still overdue (and not repeating)
  /// stays an open task in the active list, without a date — every other
  /// field kept. Undated tasks have no reminder, so theirs is cancelled.
  Future<OverdueBulkResult> clearOverdueDueDates(
    List<String> ids, {
    FamilyRole actingRole = FamilyRole.owner,
    String? actingMemberId,
    DateTime? now,
  }) =>
      _bulkOverdue(
        OverdueBulkAction.removeDueDates,
        ids,
        actingRole: actingRole,
        actingMemberId: actingMemberId,
        now: now ?? DateTime.now(),
        write: (task, stamp) =>
            _db.update(_db.tasks).replace(undatedTask(task).copyWith(updatedAt: stamp)),
      );

  /// *Delete all*: soft-deletes (like [deleteTask]) each of [ids] still
  /// overdue, not repeating, and that the acting member may delete.
  Future<OverdueBulkResult> deleteOverdue(
    List<String> ids, {
    FamilyRole actingRole = FamilyRole.owner,
    String? actingMemberId,
    DateTime? now,
  }) =>
      _bulkOverdue(
        OverdueBulkAction.delete,
        ids,
        actingRole: actingRole,
        actingMemberId: actingMemberId,
        now: now ?? DateTime.now(),
        write: (task, stamp) => (_db.update(_db.tasks)..where((t) => t.id.equals(task.id)))
            .write(TasksCompanion(deletedAt: Value(stamp), updatedAt: Value(stamp))),
      );

  bool _bulkRunning = false;

  /// Shared by the three overdue bulk actions. One at a time: a second call
  /// while one runs is ignored (a double tap). Inside one transaction it
  /// re-reads every task and re-checks it with [overdueSkipReason] — state
  /// and permission as they are now, not as the screen showed them — then
  /// writes each change with its sync outbox row: all or nothing. A change
  /// made on another phone that hasn't synced here yet can't be seen.
  /// Reminders are updated after the commit; if that fails the changes stay
  /// saved and [OverdueBulkResult.remindersFailed] says so.
  Future<OverdueBulkResult> _bulkOverdue(
    OverdueBulkAction action,
    List<String> ids, {
    required FamilyRole actingRole,
    required String? actingMemberId,
    required DateTime now,
    required Future<void> Function(Task task, DateTime stamp) write,
    int Function()? remindersKept,
  }) async {
    if (_bulkRunning) return const OverdueBulkResult.busy();
    _bulkRunning = true;
    try {
      final wanted = ids.toSet();
      final changed = <String>[];
      final skipped = <OverdueSkip, int>{};
      await _db.transaction(() async {
        final byId = {
          for (final t in await (_db.select(_db.tasks)..where((t) => t.id.isIn(wanted))).get()) t.id: t,
        };
        final stamp = DateTime.now();
        final account = _account();
        final linkedUids = {
          for (final m in await _db.select(_db.familyMembers).get())
            if (m.linkedUid != null) m.id: m.linkedUid!,
        };
        for (final id in wanted) {
          final task = byId[id];
          final skip = task == null
              ? OverdueSkip.notOverdue
              : overdueSkipReason(action, task,
                  role: actingRole,
                  memberId: actingMemberId,
                  now: now,
                  account: account,
                  linkedUids: linkedUids);
          if (skip != null) {
            skipped[skip] = (skipped[skip] ?? 0) + 1;
            continue;
          }
          await write(task!, stamp);
          await _sync.enqueueUpsert(db: _db, type: SyncEntityType.task, entityId: id);
          changed.add(id);
        }
      });
      var remindersFailed = false;
      for (final id in changed) {
        try {
          await _reminders.reconcileTask(id);
        } catch (_) {
          remindersFailed = true;
        }
      }
      return OverdueBulkResult(
        changed: changed,
        skipped: skipped,
        remindersFailed: remindersFailed,
        remindersKept: remindersKept?.call() ?? 0,
      );
    } finally {
      _bulkRunning = false;
    }
  }

  DateTime _nextOccurrence(DateTime from, TaskRecurrence recurrence) {
    return switch (recurrence) {
      TaskRecurrence.daily => from.add(const Duration(days: 1)),
      TaskRecurrence.weekly => from.add(const Duration(days: 7)),
      TaskRecurrence.monthly =>
        DateTime(from.year, from.month + 1, from.day, from.hour, from.minute),
      TaskRecurrence.none => from,
    };
  }

  Future<void> deleteTask(
    String id, {
    FamilyRole actingRole = FamilyRole.owner,
    String? actingMemberId,
  }) async {
    final task = await getById(id);
    if (task != null &&
        (!canDeleteTask(task, actingRole, actingMemberId) ||
            !accountMayDeleteTask(task, _account()))) {
      throw FamilyPermissionException(FamilyAction.deleteTask, actingRole);
    }
    // Soft-delete (see tasks_table.dart's deletedAt doc comment) rather than
    // a hard DELETE, so the tombstone can propagate through Firestore sync.
    final now = DateTime.now();
    await _db.transaction(() async {
      await (_db.update(_db.tasks)..where((t) => t.id.equals(id)))
          .write(TasksCompanion(deletedAt: Value(now), updatedAt: Value(now)));
      await _sync.enqueueUpsert(db: _db, type: SyncEntityType.task, entityId: id);
    });
    await _reminders.reconcileTask(id, userAction: true);
  }
}
