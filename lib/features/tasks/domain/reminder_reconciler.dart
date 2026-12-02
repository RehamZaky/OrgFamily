import 'dart:async';

import '../../../core/notifications/notification_service.dart';
import '../../../core/utils/date_format_x.dart';
import '../../../data/local/database.dart';
import '../../../data/local/tables/family_members_table.dart';
import '../../smart_tasks/call/call_task.dart';
import 'reminder_recipient.dart';
import 'task_status_calculator.dart';

/// The one owner of task reminders on this phone (see
/// docs/architecture/family-assigned-task-reminders.md).
///
/// For each task it works out the **desired state** — a reminder here only
/// when [taskRecipient] says this phone's person gets it, the task is open
/// and its reminder time is still ahead — and schedules (by the task's
/// fixed notification id, so never twice) or cancels to match.
///
/// - Reads the database and talks to the notification plugin only: it never
///   writes a task or queues a sync upload, so it can't cause a sync loop.
/// - Runs one reconciliation at a time, in order.
/// - While this phone's person is unknown (start-up), it changes nothing.
class ReminderReconciler {
  ReminderReconciler(this._db, this._notifications, {ReminderPerson Function()? person})
      : _person = person ?? (() => const PersonAllLocal());

  final AppDatabase _db;
  final NotificationService _notifications;
  final ReminderPerson Function() _person;

  final _queue = <Future<void> Function()>[];
  bool _draining = false;

  /// Runs [work] after every earlier reconciliation has finished — a plain
  /// work queue drained in order, so a full pass and a single-task update
  /// can never interleave.
  Future<T> _serial<T>(Future<T> Function() work) {
    final done = Completer<T>();
    _queue.add(() async {
      try {
        done.complete(await work());
      } catch (e, s) {
        done.completeError(e, s);
      }
    });
    if (!_draining) _drain();
    return done.future;
  }

  Future<void> _drain() async {
    _draining = true;
    try {
      while (_queue.isNotEmpty) {
        await _queue.removeAt(0)();
      }
    } finally {
      _draining = false;
    }
  }

  /// Brings one task's reminder on this phone in line with its current
  /// state — after a local save, a change arriving by sync, completion,
  /// reassignment or deletion. [userAction]: the person's own save on this
  /// phone, which may ask for notification permission (sync never does).
  Future<void> reconcileTask(String taskId, {bool userAction = false}) => _serial(() async {
        final person = _person();
        if (person is PersonUnknown) return;
        final task = await (_db.select(_db.tasks)..where((t) => t.id.equals(taskId))).getSingleOrNull();
        final members = await _membersById();
        if (task == null || !remindsOnThisPhone(task, members, person)) {
          await _cancel(taskId);
          return;
        }
        await _apply(task, members, person, askPermission: userAction);
      });

  /// Every task, plus a sweep: any reminder the plugin still holds for a
  /// task that shouldn't ring here (another account's, an older app
  /// version's, a deleted task's) is cancelled. Returns how many task
  /// reminders this phone now has scheduled (0 while the person is unknown).
  Future<int> reconcileAll() => _serial(() async {
        final person = _person();
        if (person is PersonUnknown) return 0;
        final tasks = await _db.select(_db.tasks).get();
        final members = await _membersById();
        final wanted = <String>{};
        for (final t in tasks) {
          if (!remindsOnThisPhone(t, members, person)) {
            await _cancel(t.id);
            continue;
          }
          if (await _apply(t, members, person, askPermission: false)) wanted.add(t.id);
        }
        for (final id in await _notifications.pendingTaskReminderIds()) {
          if (!wanted.contains(id)) await _cancel(id);
        }
        return wanted.length;
      });

  /// How many open tasks with a reminder still ahead belong to this phone's
  /// person (for the one-time "notifications are off" prompt).
  Future<int> countOwnUpcoming({DateTime? now}) async {
    final person = _person();
    if (person is PersonUnknown || person is PersonNone) return 0;
    final at = now ?? DateTime.now();
    final tasks = await (_db.select(_db.tasks)..where((t) => t.deletedAt.isNull())).get();
    final members = await _membersById();
    return tasks.where((t) {
      if (!remindsOnThisPhone(t, members, person)) return false;
      final when = taskNotificationAt(TaskReminderInput.fromTask(t));
      return when != null && when.isAfter(at);
    }).length;
  }

  Future<Map<String, FamilyMember>> _membersById() async {
    final members = await _db.select(_db.familyMembers).get();
    return {for (final m in members) m.id: m};
  }

  Future<void> _cancel(String taskId) async {
    await _notifications.cancelTaskReminder(taskId);
    // Cleans up follow-ups an older app version scheduled.
    await _notifications.cancelTaskOverdueFollowup(taskId);
  }

  /// Schedules [task]'s reminder (replacing any earlier one). False when it
  /// has no reminder time at all. A time already past is passed on too:
  /// `NotificationService` never schedules one (missed reminders are listed
  /// in *My reminders*, never fired late).
  Future<bool> _apply(
    Task task,
    Map<String, FamilyMember> members,
    ReminderPerson person, {
    required bool askPermission,
  }) async {
    await _cancel(task.id);
    final at = taskNotificationAt(TaskReminderInput.fromTask(task));
    if (at == null) return false;
    final isCall = CallTask.isCallTask(task.title, task.description);
    await _notifications.scheduleTaskReminder(
      taskId: task.id,
      title: CallTask.reminderTitle(task.title, isCall: isCall),
      body: _body(task, members, person),
      dueDate: at,
      callAction: isCall,
      askPermission: askPermission,
    );
    return true;
  }

  /// "Due at 6:00 PM • Assigned to you" — "you" being this phone's person.
  static String _body(Task task, Map<String, FamilyMember> members, ReminderPerson person) {
    final minutes = task.dueTimeMinutes;
    final due = minutes == null ? 'Due today' : 'Due at ${minutes.timeOfDayLabel}';
    final assignee = task.assigneeId == null ? null : members[task.assigneeId];
    if (assignee == null) return due;
    final me = switch (person) {
      PersonMember(:final memberId) => memberId,
      // A phone-only family: "you" is the Owner, as before.
      PersonAllLocal() => members.values.where((m) => m.role == FamilyRole.owner).firstOrNull?.id,
      _ => null,
    };
    final who = assignee.id == me ? 'you' : assignee.name;
    return '$due • Assigned to $who';
  }
}
