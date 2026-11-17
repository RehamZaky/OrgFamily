import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/core/permissions/family_permissions.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/family_members_table.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/data/repositories/task_repository.dart';
import 'package:org_family/data/sync/adapters/task_sync_adapter.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/tasks/domain/task_access.dart';

import '../fakes/fake_notification_service.dart';

/// P0 security (decisions of 2026-11-15): only the creator, the assignee or
/// the Owner may change a task's content; any member may tick it done; the
/// creating account (createdByUid) is recorded, immutable, and backfilled
/// by the Owner. Mirrors firestore_rules_test/security_p0.test.mjs.
void main() {
  const ownerUid = 'owner-uid', adultUid = 'adult-uid', otherUid = 'other-uid';
  const owner = TaskAccount(uid: ownerUid, isOwner: true);
  const adult = TaskAccount(uid: adultUid, isOwner: false);
  const other = TaskAccount(uid: otherUid, isOwner: false);

  Task task({String? createdByMemberId, String? createdByUid, String? assigneeId}) => Task(
        id: 't',
        title: 'T',
        priority: TaskPriority.normal,
        category: TaskCategory.other,
        assigneeId: assigneeId,
        createdByMemberId: createdByMemberId,
        createdByUid: createdByUid,
        isCompleted: false,
        recurrence: TaskRecurrence.none,
        reminderType: TaskReminderType.dueTime,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  group('profileMayEditTask', () {
    final t = task(createdByMemberId: 'm-creator', assigneeId: 'm-assignee');
    test('Owner, creator and assignee may; anyone else may not', () {
      expect(profileMayEditTask(t, FamilyRole.owner, 'm-x'), isTrue);
      expect(profileMayEditTask(t, FamilyRole.adult, 'm-creator'), isTrue);
      expect(profileMayEditTask(t, FamilyRole.adult, 'm-assignee'), isTrue);
      expect(profileMayEditTask(t, FamilyRole.child, 'm-assignee'), isTrue);
      expect(profileMayEditTask(t, FamilyRole.adult, 'm-x'), isFalse);
      expect(profileMayEditTask(t, FamilyRole.adult, null), isFalse);
    });
    test('an older task with no creator profile: only Owner or assignee', () {
      final legacy = task(assigneeId: 'm-assignee');
      expect(profileMayEditTask(legacy, FamilyRole.adult, 'm-x'), isFalse);
      expect(profileMayEditTask(legacy, FamilyRole.adult, 'm-assignee'), isTrue);
    });
  });

  group('accountMayEditTask (mirrors the rules)', () {
    test('no account (family not syncing) → no server check', () {
      expect(accountMayEditTask(task(), null, assigneeLinkedUid: null), isTrue);
    });
    test('Owner account, creating account, assignee account', () {
      final t = task(createdByUid: adultUid);
      expect(accountMayEditTask(t, owner, assigneeLinkedUid: null), isTrue);
      expect(accountMayEditTask(t, adult, assigneeLinkedUid: null), isTrue);
      expect(accountMayEditTask(t, other, assigneeLinkedUid: null), isFalse);
      expect(accountMayEditTask(t, other, assigneeLinkedUid: otherUid), isTrue);
    });
    test('an older task with no creating account: only Owner or assignee', () {
      final legacy = task();
      expect(accountMayEditTask(legacy, adult, assigneeLinkedUid: null), isFalse);
      expect(accountMayEditTask(legacy, owner, assigneeLinkedUid: null), isTrue);
    });
  });

  test('accountMayDeleteTask: Owner or creating account only — not the assignee', () {
    final t = task(createdByUid: adultUid);
    expect(accountMayDeleteTask(t, owner), isTrue);
    expect(accountMayDeleteTask(t, adult), isTrue);
    expect(accountMayDeleteTask(t, other), isFalse);
    expect(accountMayDeleteTask(task(), adult), isFalse, reason: 'legacy');
    expect(accountMayDeleteTask(task(), null), isTrue);
  });

  test('createdByUidFor: keeps a verifiable inherited creator, else the current account', () {
    expect(createdByUidFor(adult), adultUid);
    expect(createdByUidFor(null), isNull);
    expect(createdByUidFor(adult, inherited: ownerUid, creatorLinkedUid: ownerUid), ownerUid);
    expect(createdByUidFor(adult, inherited: adultUid), adultUid);
    expect(createdByUidFor(adult, inherited: ownerUid, creatorLinkedUid: null), adultUid,
        reason: "the server couldn't verify it");
  });

  group('TaskRepository', () {
    late AppDatabase db;
    late TaskRepository repo;
    TaskAccount? account;

    Future<void> addMember(String id, FamilyRole role, {String? linkedUid}) =>
        db.into(db.familyMembers).insert(FamilyMembersCompanion.insert(
              id: id,
              name: id,
              colorValue: 1,
              role: Value(role),
              linkedUid: Value(linkedUid),
            ));
    Future<Task> row(String id) =>
        (db.select(db.tasks)..where((t) => t.id.equals(id))).getSingle();

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      account = null;
      repo = TaskRepository(db, FakeNotificationService(), SyncEngine.inert(db),
          account: () => account);
      await addMember('m-owner', FamilyRole.owner, linkedUid: ownerUid);
      await addMember('m-adult', FamilyRole.adult, linkedUid: adultUid);
      await addMember('m-other', FamilyRole.adult, linkedUid: otherUid);
      await addMember('m-unlinked', FamilyRole.adult);
      await addMember('m-child', FamilyRole.child);
    });
    tearDown(() => db.close());

    test('a new task records the signed-in account; none when not syncing', () async {
      account = adult;
      await repo.addTask(id: 'a', title: 'A', actingRole: FamilyRole.adult, actingMemberId: 'm-adult');
      expect((await row('a')).createdByUid, adultUid);
      account = null;
      await repo.addTask(id: 'b', title: 'B', actingMemberId: 'm-owner');
      expect((await row('b')).createdByUid, isNull);
    });

    test("an adult who is neither creator nor assignee can't edit or reschedule", () async {
      account = owner;
      await repo.addTask(id: 'k', title: "Kareem's", actingMemberId: 'm-owner');
      account = other;
      final t = await row('k');
      await expectLater(
        repo.updateTask(t.copyWith(title: 'x'), actingRole: FamilyRole.adult, actingMemberId: 'm-other'),
        throwsA(isA<FamilyPermissionException>()),
      );
      await expectLater(
        repo.rescheduleToTomorrow('k', actingRole: FamilyRole.adult, actingMemberId: 'm-other'),
        throwsA(isA<FamilyPermissionException>()),
      );
      expect((await row('k')).title, "Kareem's");
    });

    test('the creator, the assignee and the Owner can edit', () async {
      account = adult;
      await repo.addTask(id: 'h', title: 'H', actingRole: FamilyRole.adult, actingMemberId: 'm-adult');
      await repo.updateTask((await row('h')).copyWith(title: 'H2'),
          actingRole: FamilyRole.adult, actingMemberId: 'm-adult');
      expect((await row('h')).title, 'H2');

      account = owner;
      await repo.addTask(id: 'for-other', title: 'For other', assigneeId: 'm-other', actingMemberId: 'm-owner');
      account = other;
      await repo.updateTask((await row('for-other')).copyWith(title: 'Mine'),
          actingRole: FamilyRole.adult, actingMemberId: 'm-other');
      expect((await row('for-other')).title, 'Mine');

      account = owner;
      await repo.updateTask((await row('h')).copyWith(title: 'By owner'), actingMemberId: 'm-owner');
      expect((await row('h')).title, 'By owner');
    });

    test('a profile that may edit is still refused when its account may not (shared phone)', () async {
      account = owner;
      await repo.addTask(id: 'c', title: 'For Omar', assigneeId: 'm-child', actingMemberId: 'm-owner');
      // Haitham's phone, acting as Omar (the assignee): the server sees
      // Haitham's account, which is neither creator, assignee nor Owner.
      account = adult;
      await expectLater(
        repo.rescheduleToTomorrow('c', actingRole: FamilyRole.child, actingMemberId: 'm-child'),
        throwsA(isA<FamilyPermissionException>()),
      );
    });

    test('any member may tick any task done and not done', () async {
      account = owner;
      await repo.addTask(id: 'd', title: 'D', actingMemberId: 'm-owner');
      account = other;
      await repo.setCompleted('d', true, actingRole: FamilyRole.adult, actingMemberId: 'm-other');
      expect((await row('d')).isCompleted, isTrue);
      await repo.setCompleted('d', false, actingRole: FamilyRole.adult, actingMemberId: 'm-other');
      expect((await row('d')).isCompleted, isFalse);
    });

    test('an edit never changes createdByUid', () async {
      account = adult;
      await repo.addTask(id: 'e', title: 'E', actingRole: FamilyRole.adult, actingMemberId: 'm-adult');
      final t = await row('e');
      await repo.updateTask(t.copyWith(title: 'E2', createdByUid: const Value(otherUid)),
          actingRole: FamilyRole.adult, actingMemberId: 'm-adult');
      expect((await row('e')).createdByUid, adultUid);
    });

    test('delete: creator or Owner only, by account as well as profile', () async {
      account = adult;
      await repo.addTask(id: 'f', title: 'F', actingRole: FamilyRole.adult, actingMemberId: 'm-adult');
      account = other;
      // Same profile (a switched profile on another phone), wrong account.
      await expectLater(
        repo.deleteTask('f', actingRole: FamilyRole.adult, actingMemberId: 'm-adult'),
        throwsA(isA<FamilyPermissionException>()),
      );
      account = adult;
      await repo.deleteTask('f', actingRole: FamilyRole.adult, actingMemberId: 'm-adult');
      expect((await row('f')).deletedAt, isNotNull);
    });

    test("a series' next occurrence keeps its creator when someone else completes it", () async {
      account = owner;
      await repo.addTask(
          id: 'w', title: 'Weekly', dueDate: DateTime(2026, 11, 20), recurrence: TaskRecurrence.weekly,
          actingMemberId: 'm-owner');
      account = adult;
      await repo.setCompleted('w', true, actingRole: FamilyRole.adult, actingMemberId: 'm-adult');
      final next = (await db.select(db.tasks).get()).firstWhere((t) => t.id != 'w');
      expect(next.createdByMemberId, 'm-owner');
      expect(next.createdByUid, ownerUid);
    });

    test("…but not when the server couldn't verify it (creator profile not linked)", () async {
      account = owner;
      await repo.addTask(
          id: 'w2', title: 'Weekly', dueDate: DateTime(2026, 11, 20), recurrence: TaskRecurrence.weekly,
          actingMemberId: 'm-unlinked');
      account = adult;
      await repo.setCompleted('w2', true, actingRole: FamilyRole.adult, actingMemberId: 'm-adult');
      final next = (await db.select(db.tasks).get()).firstWhere((t) => t.id != 'w2');
      expect(next.createdByUid, adultUid);
    });

    group('backfillCreators', () {
      setUp(() async {
        // Older tasks: made before createdByUid existed.
        account = null;
        await repo.addTask(id: 'l-adult', title: 'L1', actingMemberId: 'm-adult');
        await repo.addTask(id: 'l-unlinked', title: 'L2', actingMemberId: 'm-unlinked');
        await repo.addTask(id: 'l-none', title: 'L3');
      });

      test("the Owner fills in each task's creator profile's linked account", () async {
        account = owner;
        expect(await repo.backfillCreators(), 1);
        expect((await row('l-adult')).createdByUid, adultUid);
        expect((await row('l-unlinked')).createdByUid, isNull);
        expect((await row('l-none')).createdByUid, isNull);
        expect(await repo.backfillCreators(), 0, reason: 'safe to repeat');
      });

      test('nobody but the Owner runs it', () async {
        account = adult;
        expect(await repo.backfillCreators(), 0);
        account = null;
        expect(await repo.backfillCreators(), 0);
        expect((await row('l-adult')).createdByUid, isNull);
      });
    });
  });

  test('sync uploads and applies createdByUid', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final adapter = TaskSyncAdapter(db);
    final fields = adapter.toFirestoreFields(task(createdByUid: adultUid));
    expect(fields['createdByUid'], adultUid);
    await adapter.applyRemoteUpsert('t', fields, DateTime(2026, 2));
    expect((await adapter.getLocalById('t'))!.createdByUid, adultUid);
  });
}
