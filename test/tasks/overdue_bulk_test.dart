import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/family_members_table.dart';
import 'package:org_family/data/local/tables/sync_outbox_table.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/data/repositories/task_repository.dart';
import 'package:org_family/data/sync/adapters/task_sync_adapter.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/tasks/domain/overdue_bulk.dart';
import 'package:org_family/features/tasks/domain/task_access.dart';

import '../fakes/fake_notification_service.dart';

/// Overdue tasks management (docs/architecture/overdue-tasks.md): the
/// rules, and the repository's bulk actions — permissions, recurring
/// tasks, untouched fields, reminders, the sync outbox, stale data and
/// double taps.
void main() {
  late AppDatabase db;
  late FakeNotificationService notifications;
  late TaskRepository repo;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  final lastWeek = DateTime(now.year, now.month, now.day - 7);
  final tomorrow = DateTime(now.year, now.month, now.day + 1);

  // Owner, an adult, a child.
  const owner = 'm-owner', adult = 'm-adult', child = 'm-child';

  Future<void> member(String id, FamilyRole role) => db.into(db.familyMembers).insert(
        FamilyMembersCompanion.insert(id: id, name: id, colorValue: 0, role: Value(role)),
      );

  /// A task inserted as it would arrive (no outbox row, no reminder yet).
  Future<void> task(
    String id, {
    DateTime? due,
    int? time,
    String? assignee,
    String? createdBy = owner,
    TaskRecurrence recurrence = TaskRecurrence.none,
    TaskReminderType reminderType = TaskReminderType.dueTime,
    int? offset,
    DateTime? reminderAt,
    bool completed = false,
    String title = 'Task',
    String? notes,
  }) =>
      db.into(db.tasks).insert(TasksCompanion.insert(
            id: id,
            title: '$title $id',
            description: Value(notes),
            dueDate: Value(due ?? yesterday),
            dueTimeMinutes: Value(time),
            assigneeId: Value(assignee),
            createdByMemberId: Value(createdBy),
            recurrence: Value(recurrence),
            reminderType: Value(reminderType),
            reminderOffsetMinutes: Value(offset),
            reminderAt: Value(reminderAt),
            isCompleted: Value(completed),
            priority: const Value(TaskPriority.high),
            category: const Value(TaskCategory.finance),
          ));

  Future<Task> row(String id) => (db.select(db.tasks)..where((t) => t.id.equals(id))).getSingle();
  Future<List<SyncOutboxData>> outbox() => db.select(db.syncOutbox).get();

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    notifications = FakeNotificationService();
    repo = TaskRepository(db, notifications, SyncEngine.inert(db));
    await member(owner, FamilyRole.owner);
    await member(adult, FamilyRole.adult);
    await member(child, FamilyRole.child);
  });

  tearDown(() => db.close());

  group('eligible counts', () {
    Future<OverdueBulkCounts> counts(FamilyRole role, String memberId) async =>
        OverdueBulkCounts.of(await db.select(db.tasks).get(), role: role, memberId: memberId, now: now);

    setUp(() async {
      await task('mine', assignee: child, createdBy: owner); // child's own, made by owner
      await task('child-made', assignee: child, createdBy: child);
      await task('others', assignee: adult, createdBy: adult);
      await task('weekly', assignee: child, recurrence: TaskRecurrence.weekly);
      await task('done', completed: true);
      await task('future', due: tomorrow);
      await task('today-dateonly', due: today); // due by end of today: not overdue
    });

    test('owner: every overdue task, minus repeating ones for dates/delete', () async {
      final c = await counts(FamilyRole.owner, owner);
      expect(c.count(OverdueBulkAction.reschedule), 4);
      expect(c.count(OverdueBulkAction.removeDueDates), 3);
      expect(c.count(OverdueBulkAction.delete), 3);
      expect(c.skipped(OverdueBulkAction.delete, OverdueSkip.recurring), 1);
      expect(c.skipped(OverdueBulkAction.reschedule, OverdueSkip.notOverdue), 3);
    });

    // P0 security (2026-11-15): only the task's creator, its assignee or
    // the Owner may change it — an adult no longer edits every task.
    test('adult: changes only tasks they created or are assigned, deletes only what they created', () async {
      final c = await counts(FamilyRole.adult, adult);
      expect([for (final t in c.eligible(OverdueBulkAction.reschedule)) t.id], ['others']);
      expect(c.skipped(OverdueBulkAction.reschedule, OverdueSkip.notAllowed), 3);
      expect([for (final t in c.eligible(OverdueBulkAction.removeDueDates)) t.id], ['others']);
      expect([for (final t in c.eligible(OverdueBulkAction.delete)) t.id], ['others']);
      expect(c.skipped(OverdueBulkAction.delete, OverdueSkip.notAllowed), 2);
    });

    test("P0: the signed-in account must be allowed too, not only the profile", () async {
      const ownerAcc = TaskAccount(uid: 'uid-owner', isOwner: true);
      const otherAcc = TaskAccount(uid: 'uid-other', isOwner: false);
      final tasks = await db.select(db.tasks).get();
      // The Owner's profile on an account that isn't the Owner's (the server
      // only sees the account): nothing it didn't create can be changed.
      final spoofed = OverdueBulkCounts.of(tasks,
          role: FamilyRole.owner, memberId: owner, now: now, account: otherAcc);
      expect(spoofed.count(OverdueBulkAction.reschedule), 0);
      expect(spoofed.count(OverdueBulkAction.delete), 0);
      final real = OverdueBulkCounts.of(tasks,
          role: FamilyRole.owner, memberId: owner, now: now, account: ownerAcc);
      expect(real.count(OverdueBulkAction.reschedule), 4);
      // The assignee's account may move a task assigned to its profile.
      final assignee = OverdueBulkCounts.of(tasks,
          role: FamilyRole.adult, memberId: adult, now: now, account: otherAcc,
          linkedUids: {adult: 'uid-other'});
      expect([for (final t in assignee.eligible(OverdueBulkAction.reschedule)) t.id], ['others']);
    });

    test('child: moves only their own tasks, deletes only what they created', () async {
      final c = await counts(FamilyRole.child, child);
      expect({for (final t in c.eligible(OverdueBulkAction.reschedule)) t.id}, {'mine', 'child-made', 'weekly'});
      expect({for (final t in c.eligible(OverdueBulkAction.removeDueDates)) t.id}, {'mine', 'child-made'});
      expect({for (final t in c.eligible(OverdueBulkAction.delete)) t.id}, {'child-made'});
      expect(c.skipped(OverdueBulkAction.reschedule, OverdueSkip.notAllowed), 1);
    });
  });

  group('Reschedule all', () {
    test('only the date moves; each task keeps its time and everything else', () async {
      await task('timed', time: 18 * 60, assignee: adult, reminderType: TaskReminderType.offset, offset: 30,
          title: 'Call', notes: 'Call: +201234567890');
      await task('dateonly', due: lastWeek);
      final before = await row('timed');

      final r = await repo.rescheduleOverdue(['timed', 'dateonly'], OverdueReschedule(date: tomorrow), now: now);

      expect(r.changed, ['timed', 'dateonly']);
      final after = await row('timed');
      expect((after.dueDate, after.dueTimeMinutes), (tomorrow, 18 * 60));
      expect(
        after.copyWith(dueDate: Value(before.dueDate), updatedAt: before.updatedAt),
        before,
        reason: 'title, notes (Call), assignee, creator, priority, category, reminder all kept',
      );
      expect(((await row('dateonly')).dueDate, (await row('dateonly')).dueTimeMinutes), (tomorrow, null));
      // Reminders follow: the offset one 30 min before 18:00 tomorrow, with its Call button.
      expect(notifications.taskReminders['timed'], DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 17, 30));
      expect(notifications.callReminders, contains('timed'));
    });

    test('a set time applies to every task', () async {
      await task('a', time: 8 * 60);
      await task('b');
      await repo.rescheduleOverdue(['a', 'b'], OverdueReschedule(date: tomorrow, timeMinutes: 10 * 60), now: now);
      expect([(await row('a')).dueTimeMinutes, (await row('b')).dueTimeMinutes], [600, 600]);
    });

    test('a repeating task moves this occurrence only — no new occurrence, series kept', () async {
      await task('weekly', recurrence: TaskRecurrence.weekly);
      await repo.rescheduleOverdue(['weekly'], OverdueReschedule(date: tomorrow), now: now);
      final rows = await db.select(db.tasks).get();
      expect(rows, hasLength(1));
      expect((rows.single.dueDate, rows.single.recurrence, rows.single.isCompleted),
          (tomorrow, TaskRecurrence.weekly, false));
    });

    test('a passed fixed-time reminder is kept unless switching is chosen', () async {
      final passed = DateTime(yesterday.year, yesterday.month, yesterday.day, 8);
      await task('fixed', reminderType: TaskReminderType.custom, reminderAt: passed);

      await repo.rescheduleOverdue(['fixed'], OverdueReschedule(date: tomorrow), now: now);
      var t = await row('fixed');
      expect((t.reminderType, t.reminderAt), (TaskReminderType.custom, passed));

      await db.update(db.tasks).replace(t.copyWith(dueDate: Value(yesterday)));
      final r = await repo.rescheduleOverdue(
          ['fixed'], OverdueReschedule(date: tomorrow, switchPassedFixedReminders: true), now: now);
      t = await row('fixed');
      expect((t.reminderType, t.reminderAt), (TaskReminderType.dueTime, null));
      expect(r.remindersKept, 0);
    });

    test('a child asking to switch their fixed reminder: date moves, reminder kept', () async {
      final passed = DateTime(yesterday.year, yesterday.month, yesterday.day, 8);
      await task('fixed', assignee: child, reminderType: TaskReminderType.custom, reminderAt: passed);
      final r = await repo.rescheduleOverdue(
        ['fixed'],
        OverdueReschedule(date: tomorrow, switchPassedFixedReminders: true),
        actingRole: FamilyRole.child,
        actingMemberId: child,
        now: now,
      );
      final t = await row('fixed');
      expect(t.dueDate, tomorrow);
      expect((t.reminderType, t.reminderAt), (TaskReminderType.custom, passed));
      expect(r.remindersKept, 1);
    });

    test("a child can't move someone else's task", () async {
      await task('others', assignee: adult);
      await task('mine', assignee: child);
      final r = await repo.rescheduleOverdue(['others', 'mine'], OverdueReschedule(date: tomorrow),
          actingRole: FamilyRole.child, actingMemberId: child, now: now);
      expect(r.changed, ['mine']);
      expect(r.skipped, {OverdueSkip.notAllowed: 1});
      expect((await row('others')).dueDate, yesterday);
    });

    test('a time at which a task would still be overdue saves nothing', () async {
      await task('a');
      await task('b', time: 9 * 60);
      final passedToday = now.hour * 60 + now.minute - 1;
      if (passedToday < 0) return; // just after midnight: no passed time today
      await expectLater(
        repo.rescheduleOverdue(['a', 'b'], OverdueReschedule(date: today, timeMinutes: passedToday), now: now),
        throwsArgumentError,
      );
      expect([(await row('a')).dueDate, (await row('b')).dueDate], [yesterday, yesterday]);
      expect(await outbox(), isEmpty);
    });
  });

  group('Remove due dates', () {
    test('tasks stay open in the active list, undated, everything else kept; reminders cancelled', () async {
      await task('a', time: 18 * 60, assignee: adult, reminderType: TaskReminderType.offset, offset: 15,
          notes: 'Call: +201234567890');
      await repo.rescheduleOverdue(['a'], OverdueReschedule(date: tomorrow), now: now); // schedules a reminder
      await db.update(db.tasks).replace((await row('a')).copyWith(dueDate: Value(yesterday)));
      final before = await row('a');
      expect(notifications.taskReminders, contains('a'));

      final r = await repo.clearOverdueDueDates(['a'], now: now);

      expect(r.changed, ['a']);
      final after = await row('a');
      expect((after.dueDate, after.dueTimeMinutes, after.isCompleted, after.deletedAt), (null, null, false, null));
      expect(after.copyWith(dueDate: Value(before.dueDate), dueTimeMinutes: Value(before.dueTimeMinutes),
          updatedAt: before.updatedAt), before);
      expect(notifications.taskReminders, isNot(contains('a')));
      expect((await repo.watchAll().first).map((t) => t.id), contains('a'));
    });

    test('repeating tasks are kept as they are', () async {
      await task('weekly', recurrence: TaskRecurrence.weekly);
      await task('once');
      final r = await repo.clearOverdueDueDates(['weekly', 'once'], now: now);
      expect(r.changed, ['once']);
      expect(r.skipped, {OverdueSkip.recurring: 1});
      expect((await row('weekly')).dueDate, yesterday);
    });
  });

  group('Delete all', () {
    test('soft-deletes, cancels reminders; repeating and not-allowed ones kept', () async {
      await task('mine', createdBy: adult);
      await task('owners', createdBy: owner);
      await task('weekly', createdBy: adult, recurrence: TaskRecurrence.daily);
      await repo.rescheduleOverdue(['mine'], OverdueReschedule(date: tomorrow), now: now);
      await db.update(db.tasks).replace((await row('mine')).copyWith(dueDate: Value(yesterday)));
      expect(notifications.taskReminders, contains('mine'));

      final r = await repo.deleteOverdue(['mine', 'owners', 'weekly'],
          actingRole: FamilyRole.adult, actingMemberId: adult, now: now);

      expect(r.changed, ['mine']);
      expect(r.skipped, {OverdueSkip.notAllowed: 1, OverdueSkip.recurring: 1});
      expect((await row('mine')).deletedAt, isNotNull);
      expect((await row('owners')).deletedAt, isNull);
      expect((await row('weekly')).deletedAt, isNull);
      expect(notifications.taskReminders, isNot(contains('mine')));
    });
  });

  test('only the tasks asked for (the ones in view) are touched', () async {
    await task('shown');
    await task('filtered-out');
    await repo.deleteOverdue(['shown'], now: now);
    expect((await row('filtered-out')).deletedAt, isNull);
  });

  test('stale list: tasks completed, deleted or moved since are skipped', () async {
    await task('done', completed: true);
    await task('gone');
    await db.update(db.tasks).replace((await row('gone')).copyWith(deletedAt: Value(now)));
    await task('moved', due: tomorrow);
    await task('still');
    final r = await repo.clearOverdueDueDates(['done', 'gone', 'moved', 'still', 'missing'], now: now);
    expect(r.changed, ['still']);
    expect(r.skipped, {OverdueSkip.notOverdue: 4});
    expect((await row('moved')).dueDate, tomorrow);
  });

  test('a double tap runs once; a repeat afterwards changes nothing', () async {
    await task('a');
    await task('b');
    final first = repo.deleteOverdue(['a', 'b'], now: now);
    final second = repo.deleteOverdue(['a', 'b'], now: now);
    expect((await second).alreadyRunning, isTrue);
    expect((await first).changed, ['a', 'b']);
    final again = await repo.deleteOverdue(['a', 'b'], now: now);
    expect(again.changed, isEmpty);
  });

  group('sync', () {
    const familyId = 'fam-1';

    setUp(() async {
      // Linked to the cloud but not syncing now (offline): changes wait.
      await db.into(db.familyProfile).insertOnConflictUpdate(FamilyProfileCompanion.insert(
            id: const Value(1),
            familyId: const Value(familyId),
            initialCloudMigrationCompletedAt: Value(DateTime(2024)),
          ));
      repo = TaskRepository(db, notifications, SyncEngine(db, FakeFirebaseFirestore(), [TaskSyncAdapter(db)]));
    });

    test('offline: one queued upsert per changed task, none for skipped ones', () async {
      await task('a');
      await task('b');
      await task('weekly', recurrence: TaskRecurrence.weekly);
      await repo.deleteOverdue(['a', 'b', 'weekly'], now: now);
      final rows = await outbox();
      expect(rows.map((r) => r.entityId).toSet(), {'a', 'b'});
      expect(rows.every((r) => r.entityType == SyncEntityType.task && r.operation == SyncOperation.upsert), isTrue);
      expect(rows.every((r) => r.status == SyncOutboxStatus.held), isTrue);
    });

    test('nothing saved, nothing queued when a write fails part-way', () async {
      // Today, keeping times: 'a' (date-only, due by tonight) is written
      // first, then 'b' (due at 00:00 — already passed) fails.
      await task('a');
      await task('b', time: 0);
      await expectLater(
        repo.rescheduleOverdue(['a', 'b'], OverdueReschedule(date: today), now: now),
        throwsArgumentError,
      );
      expect((await row('a')).dueDate, yesterday, reason: 'rolled back');
      expect(await outbox(), isEmpty);
    });
  });

  test('reminders failing after the save: changes kept, failure reported', () async {
    final failing = _FailingNotifications();
    repo = TaskRepository(db, failing, SyncEngine.inert(db));
    await task('a');
    final r = await repo.rescheduleOverdue(['a'], OverdueReschedule(date: tomorrow), now: now);
    expect(r.changed, ['a']);
    expect(r.remindersFailed, isTrue);
    expect((await row('a')).dueDate, tomorrow);
  });
}

class _FailingNotifications extends FakeNotificationService {
  @override
  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required String body,
    required DateTime dueDate,
    bool callAction = false,
    bool askPermission = true,
  }) =>
      Future.error(StateError('plugin failed'));
}
