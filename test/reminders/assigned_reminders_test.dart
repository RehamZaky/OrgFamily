import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/family_members_table.dart';
import 'package:org_family/data/local/tables/sync_outbox_table.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/data/repositories/task_repository.dart';
import 'package:org_family/data/sync/adapters/task_sync_adapter.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/reminders/planned_reminders.dart';
import 'package:org_family/features/tasks/domain/notification_prompt.dart';
import 'package:org_family/features/tasks/domain/reminder_reconciler.dart';
import 'package:org_family/features/tasks/domain/reminder_recipient.dart';
import 'package:org_family/l10n/app_localizations.dart';

import '../fakes/fake_notification_service.dart';

/// Family assigned task reminders: whose phone reminds about a task, the
/// reconciler that keeps each phone's reminders in line, and two phones
/// syncing through one (fake) cloud.
///
/// Family: Kareem (owner, signed in on his phone), Haitham (adult, signed
/// in on his own phone), Reem (adult, no account), Omar (child, no account).

const familyId = 'fam-1';
const kareem = 'm-kareem', haitham = 'm-haitham', reem = 'm-reem', omar = 'm-omar';

FamilyMember member(String id, FamilyRole role, {String? uid, DateTime? deletedAt}) => FamilyMember(
      id: id,
      name: id.substring(2),
      avatarEmoji: '🙂',
      colorValue: 0,
      role: role,
      linkedUid: uid,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      deletedAt: deletedAt,
    );

final family = {
  kareem: member(kareem, FamilyRole.owner, uid: 'uid-k'),
  haitham: member(haitham, FamilyRole.adult, uid: 'uid-h'),
  reem: member(reem, FamilyRole.adult),
  omar: member(omar, FamilyRole.child),
};

Task task(String id, {String? assignee, String? creator = kareem, bool done = false, DateTime? deleted}) => Task(
      id: id,
      title: id,
      dueDate: DateTime(2030, 1, 1),
      dueTimeMinutes: 18 * 60,
      priority: TaskPriority.normal,
      category: TaskCategory.other,
      assigneeId: assignee,
      createdByMemberId: creator,
      isCompleted: done,
      recurrence: TaskRecurrence.none,
      reminderType: TaskReminderType.dueTime,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      deletedAt: deleted,
    );

DateTime tomorrowAt(int hour) {
  final n = DateTime.now().add(const Duration(days: 1));
  return DateTime(n.year, n.month, n.day, hour);
}

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 120));

/// One phone: its own database, notifications, sync engine and reconciler,
/// all wired as in the app (the sync hook reconciles incoming tasks).
class Phone {
  Phone(FakeFirebaseFirestore cloud, this.person) {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    notifications = FakeNotificationService();
    engine = SyncEngine(db, cloud, [TaskSyncAdapter(db)]);
    reminders = ReminderReconciler(db, notifications, person: () => person);
    engine.onRemoteApplied = (type, id) {
      if (type == SyncEntityType.task) reminders.reconcileTask(id);
    };
    tasks = TaskRepository(db, notifications, engine, reminders: reminders);
  }

  late final AppDatabase db;
  late final FakeNotificationService notifications;
  late final SyncEngine engine;
  late final ReminderReconciler reminders;
  late final TaskRepository tasks;
  ReminderPerson person;

  Set<String> get scheduled => notifications.taskReminders.keys.toSet();

  Future<void> join(String uid) async {
    await db.into(db.familyProfile).insertOnConflictUpdate(FamilyProfileCompanion.insert(
          id: const Value(1),
          familyId: const Value(familyId),
          initialCloudMigrationCompletedAt: Value(DateTime(2024)),
        ));
    for (final m in family.values) {
      await db.into(db.familyMembers).insert(FamilyMembersCompanion.insert(
            id: m.id,
            name: m.name,
            colorValue: 0,
            role: Value(m.role),
            linkedUid: Value(m.linkedUid),
          ));
    }
    engine.start(familyId, uid);
    await settle();
  }

  /// Stops syncing and lets any in-flight sync or reconcile work finish
  /// before closing the database (closing under it crashes the test run).
  Future<void> close() async {
    engine.stop();
    await settle();
    await reminders.reconcileAll(); // waits for the queue to drain
    await db.close();
  }
}

void main() {
  group('the rule: whose phone reminds', () {
    TaskRecipient of(Task t, [Map<String, FamilyMember>? members]) => taskRecipient(t, members ?? family);

    test('assigned to an adult with a linked account → that adult', () {
      expect(of(task('t', assignee: haitham)), const TaskRecipient(RecipientKind.assignee, haitham));
    });

    test('assigned to a child without an account → the creator', () {
      expect(of(task('t', assignee: omar)), const TaskRecipient(RecipientKind.creator, kareem));
    });

    test('a child WITH a linked account (V3 device) → the child directly', () {
      final m = {...family, omar: member(omar, FamilyRole.child, uid: 'uid-o')};
      expect(of(task('t', assignee: omar), m), const TaskRecipient(RecipientKind.assignee, omar));
    });

    test('assigned to an adult without a linked account → nobody, flagged (no silent fallback)', () {
      expect(of(task('t', assignee: reem)), const TaskRecipient(RecipientKind.unlinkedAdult, reem));
    });

    test('unassigned → the creator', () {
      expect(of(task('t', creator: haitham)), const TaskRecipient(RecipientKind.creator, haitham));
    });

    test('creator without an account (made while switched to them) → the linked Owner; none linked → nobody', () {
      expect(of(task('t', creator: reem)), const TaskRecipient(RecipientKind.creator, kareem));
      expect(of(task('t', creator: null)), const TaskRecipient(RecipientKind.creator, kareem));
      final noneLinked = {reem: family[reem]!, omar: family[omar]!};
      expect(of(task('t', creator: reem), noneLinked), const TaskRecipient(RecipientKind.nobody));
    });

    test('assignee no longer in the family → treated as unassigned', () {
      final m = {...family, haitham: member(haitham, FamilyRole.adult, uid: 'uid-h', deletedAt: DateTime(2026))};
      expect(of(task('t', assignee: haitham), m), const TaskRecipient(RecipientKind.creator, kareem));
    });

    test('completed or deleted → nobody', () {
      expect(of(task('t', assignee: haitham, done: true)).kind, RecipientKind.nobody);
      expect(of(task('t', assignee: haitham, deleted: DateTime(2026))).kind, RecipientKind.nobody);
    });

    test('this phone: only its person, never the acting profile; all-local rings for everything', () {
      final t = task('t', assignee: haitham);
      expect(remindsOnThisPhone(t, family, const PersonMember(haitham)), isTrue);
      expect(remindsOnThisPhone(t, family, const PersonMember(kareem)), isFalse);
      expect(remindsOnThisPhone(t, family, const PersonNone()), isFalse);
      expect(remindsOnThisPhone(t, family, const PersonUnknown()), isFalse);
      expect(remindsOnThisPhone(t, family, const PersonAllLocal()), isTrue);
    });
  });

  group("resolving this phone's person", () {
    ReminderPerson resolve({bool auth = true, bool fam = true, String? uid, bool cloud = true, Map<String, FamilyMember>? m}) =>
        resolveReminderPerson(
          authLoaded: auth,
          familyLoaded: fam,
          signedInUid: uid,
          members: (m ?? family).values,
          familyLinkedToCloud: cloud,
        );

    test('still loading → unknown (nothing is touched)', () {
      expect(resolve(auth: false, uid: 'uid-h'), const PersonUnknown());
      expect(resolve(fam: false, uid: 'uid-h'), const PersonUnknown());
    });

    test('signed in → the linked member', () {
      expect(resolve(uid: 'uid-h'), const PersonMember(haitham));
    });

    test('cloud family, signed out → nobody (never the Owner)', () {
      expect(resolve(uid: null), const PersonNone());
    });

    test('an account with no profile in this family → nobody', () {
      expect(resolve(uid: 'uid-stranger'), const PersonNone());
    });

    test('a family kept only on this phone → every task rings here', () {
      expect(resolve(uid: null, cloud: false, m: {reem: family[reem]!, omar: family[omar]!}), const PersonAllLocal());
    });
  });

  group('one phone: the reconciler', () {
    late Phone k;
    setUp(() async {
      k = Phone(FakeFirebaseFirestore(), const PersonMember(kareem));
      await k.join('uid-k');
    });
    tearDown(() => k.close());

    Future<void> add(String id, {String? assignee, String? notes}) =>
        k.tasks.addTask(id: id, title: id, description: notes, dueDate: tomorrowAt(0), dueTimeMinutes: 18 * 60,
            assigneeId: assignee, actingMemberId: kareem);

    test("Kareem's phone: his own, unassigned and his child's tasks — not Haitham's or Reem's", () async {
      await add('mine', assignee: kareem);
      await add('family');
      await add('child', assignee: omar);
      await add('haitham', assignee: haitham);
      await add('reem', assignee: reem);
      expect(k.scheduled, {'mine', 'family', 'child'});
    });

    test('a local save may ask for permission; nothing else does', () async {
      await add('mine');
      expect(k.notifications.permissionAskingSchedules, 1);
      await k.reminders.reconcileAll();
      await k.reminders.reconcileTask('mine');
      expect(k.notifications.permissionAskingSchedules, 1, reason: 'full passes and sync never ask');
      expect(k.notifications.silentSchedules, greaterThan(0));
      expect(k.notifications.exactPermissionRequests, 0, reason: 'precise access is never asked for');
    });

    test('reconciling never writes a task or queues a sync upload (no loops)', () async {
      await add('mine');
      await settle();
      final outbox = (await k.db.select(k.db.syncOutbox).get()).length;
      final updated = (await k.tasks.getById('mine'))!.updatedAt;
      for (var i = 0; i < 3; i++) {
        await k.reminders.reconcileAll();
        await k.reminders.reconcileTask('mine');
      }
      expect((await k.db.select(k.db.syncOutbox).get()).length, outbox);
      expect((await k.tasks.getById('mine'))!.updatedAt, updated);
    });

    test('the same change reconciled again and again → still exactly one reminder', () async {
      await add('mine');
      await Future.wait([for (var i = 0; i < 5; i++) k.reminders.reconcileTask('mine')]);
      await k.reminders.reconcileAll();
      expect(k.scheduled, {'mine'});
    });

    test('concurrent full and single passes run in order and agree', () async {
      await add('a');
      await add('b', assignee: haitham);
      await Future.wait([
        k.reminders.reconcileAll(),
        k.reminders.reconcileTask('a'),
        k.reminders.reconcileTask('b'),
        k.reminders.reconcileAll(),
      ]);
      expect(k.scheduled, {'a'});
    });

    test('person unknown → nothing changes', () async {
      await add('mine');
      k.person = const PersonUnknown();
      k.notifications.strayPendingTaskIds.add('someone-elses');
      expect(await k.reminders.reconcileAll(), 0);
      await k.reminders.reconcileTask('mine');
      expect(k.scheduled, {'mine'});
      expect(k.notifications.strayPendingTaskIds, {'someone-elses'});
    });

    test('a full pass cancels orphans: an earlier account\'s or a vanished task\'s reminder', () async {
      await add('mine');
      k.notifications.strayPendingTaskIds.addAll({'old-account-task', 'purged-task'});
      expect(await k.reminders.reconcileAll(), 1);
      expect(k.notifications.strayPendingTaskIds, isEmpty);
      expect(k.scheduled, {'mine'});
    });

    test('account change on the same phone: the old person\'s reminders go, the new one\'s come', () async {
      await add('mine', assignee: kareem);
      await add('haitham', assignee: haitham);
      expect(k.scheduled, {'mine'});
      k.person = const PersonMember(haitham); // Haitham signs in on this phone
      await k.reminders.reconcileAll();
      expect(k.scheduled, {'haitham'});
      k.person = const PersonNone(); // signed out
      await k.reminders.reconcileAll();
      expect(k.scheduled, isEmpty);
    });

    test('complete, delete, reassign, edit on this phone keep it in line', () async {
      await add('t', assignee: kareem);
      await k.tasks.setCompleted('t', true, actingMemberId: kareem);
      expect(k.scheduled, isEmpty);
      await k.tasks.setCompleted('t', false, actingMemberId: kareem);
      expect(k.scheduled, {'t'});
      await k.tasks.updateTask((await k.tasks.getById('t'))!.copyWith(assigneeId: const Value(haitham)));
      expect(k.scheduled, isEmpty, reason: "reassigned to Haitham: not Kareem's any more");
      await k.tasks.updateTask((await k.tasks.getById('t'))!.copyWith(assigneeId: const Value(kareem)));
      expect(k.scheduled, {'t'});
      await k.tasks.deleteTask('t');
      expect(k.scheduled, isEmpty);
    });

    test('call tasks keep 📞 and the Call action on the recipient\'s phone', () async {
      await add('Call the bank', assignee: kareem);
      expect(k.notifications.taskReminderTitles['Call the bank'], '📞 Call the bank');
      expect(k.notifications.callReminders, {'Call the bank'});
    });

    test('countOwnUpcoming: only this person\'s reminders still ahead', () async {
      await add('mine');
      await add('haitham', assignee: haitham);
      expect(await k.reminders.countOwnUpcoming(), 1);
    });
  });

  group('two phones, one family cloud', () {
    late FakeFirebaseFirestore cloud;
    late Phone k, h;

    setUp(() async {
      cloud = FakeFirebaseFirestore();
      k = Phone(cloud, const PersonMember(kareem));
      h = Phone(cloud, const PersonMember(haitham));
      await k.join('uid-k');
      await h.join('uid-h');
    });
    tearDown(() async {
      await k.close();
      await h.close();
    });

    Future<void> kareemAdds(String id, {String? assignee}) async {
      await k.tasks.addTask(id: id, title: id, dueDate: tomorrowAt(0), dueTimeMinutes: 18 * 60,
          assigneeId: assignee, actingMemberId: kareem);
      await settle();
    }

    test("Kareem assigns to Haitham → Haitham's phone reminds, Kareem's doesn't", () async {
      await kareemAdds('t', assignee: haitham);
      expect(k.scheduled, isEmpty);
      expect(h.scheduled, {'t'});
      expect(h.notifications.silentSchedules, 1, reason: 'synced: no permission dialog');
      expect(h.notifications.permissionAskingSchedules, 0);
    });

    test("Haitham's reminder text says 'you'", () async {
      await kareemAdds('t', assignee: haitham);
      expect(h.notifications.taskReminderTitles['t'], 't');
      final body = await _bodyOf(h, 't');
      expect(body, contains('Assigned to you'));
    });

    test('reassign Haitham → Kareem: Haitham cancels, Kareem schedules', () async {
      await kareemAdds('t', assignee: haitham);
      await k.tasks.updateTask((await k.tasks.getById('t'))!.copyWith(assigneeId: const Value(kareem)));
      await settle();
      expect(h.scheduled, isEmpty);
      expect(k.scheduled, {'t'});
    });

    test("completed on Kareem's phone → Haitham's reminder cancelled", () async {
      await kareemAdds('t', assignee: haitham);
      await k.tasks.setCompleted('t', true, actingMemberId: kareem);
      await settle();
      expect(h.scheduled, isEmpty);
    });

    test("deleted on Kareem's phone (tombstone) → Haitham's reminder cancelled", () async {
      await kareemAdds('t', assignee: haitham);
      await k.tasks.deleteTask('t');
      await settle();
      expect(h.scheduled, isEmpty);
    });

    test("time changed on Kareem's phone → rescheduled once on Haitham's", () async {
      await kareemAdds('t', assignee: haitham);
      final before = h.notifications.taskReminders['t'];
      await k.tasks.updateTask((await k.tasks.getById('t'))!.copyWith(dueTimeMinutes: const Value(20 * 60)));
      await settle();
      expect(h.scheduled, {'t'});
      expect(h.notifications.taskReminders['t'], isNot(before));
      expect(h.notifications.taskReminders['t']!.hour, 20);
    });

    test('unassigned and child tasks remind the creator only', () async {
      await kareemAdds('family');
      await kareemAdds('child', assignee: omar);
      expect(k.scheduled, {'family', 'child'});
      expect(h.scheduled, isEmpty);
    });

    test('a task for Reem (no account) rings nowhere — and is flagged', () async {
      await kareemAdds('reem', assignee: reem);
      expect(k.scheduled, isEmpty);
      expect(h.scheduled, isEmpty);
    });

    test('recurring: the next occurrence made on Kareem\'s phone reminds Haitham', () async {
      await k.tasks.addTask(id: 'daily', title: 'daily', dueDate: tomorrowAt(0), dueTimeMinutes: 18 * 60,
          assigneeId: haitham, recurrence: TaskRecurrence.daily, actingMemberId: kareem);
      await settle();
      await k.tasks.setCompleted('daily', true, actingMemberId: kareem);
      await settle();
      expect(k.scheduled, isEmpty);
      expect(h.scheduled, hasLength(1));
      expect(h.scheduled.single, isNot('daily'), reason: 'the new occurrence, not the completed one');
    });

    test('each task rings on exactly one phone', () async {
      for (final (id, who) in [('a', haitham), ('b', kareem), ('c', null), ('d', omar), ('e', reem)]) {
        await kareemAdds(id, assignee: who);
      }
      expect(k.scheduled.intersection(h.scheduled), isEmpty);
      expect(k.scheduled.union(h.scheduled), {'a', 'b', 'c', 'd'});
      // Sync and full passes never ask for precise access on either phone.
      await k.reminders.reconcileAll();
      await h.reminders.reconcileAll();
      expect(k.notifications.exactPermissionRequests + h.notifications.exactPermissionRequests, 0);
    });
  });

  group('My reminders', () {
    late AppLocalizations l10n;
    setUpAll(() async => l10n = await AppLocalizations.delegate.load(const Locale('en')));

    PhoneReminderInputs inputs(List<Task> tasks, ReminderPerson person) => PhoneReminderInputs(
          ownerId: person is PersonMember ? person.memberId : null,
          tasks: tasks,
          events: const [],
          eventMembers: const {},
          eventMinutesBefore: null,
          dailyAtMinutes: null,
          ownerResponsibilities: const [],
          schoolDays: const {},
          person: person,
          members: family,
        );

    Task at(String id, DateTime when, {String? assignee}) =>
        task(id, assignee: assignee).copyWith(dueDate: Value(DateTime(when.year, when.month, when.day)),
            dueTimeMinutes: Value(when.hour * 60 + when.minute));

    test("lists exactly this phone's task reminders", () {
      final now = DateTime(2026, 10, 25, 9);
      final tasks = [
        at('h', DateTime(2026, 10, 25, 18), assignee: haitham),
        at('k', DateTime(2026, 10, 25, 19), assignee: kareem),
        at('u', DateTime(2026, 10, 25, 20)),
      ];
      final onHaitham = planPhoneReminders(inputs(tasks, const PersonMember(haitham)), now: now, l10n: l10n);
      expect([for (final r in onHaitham) r.entityId], ['h']);
      expect(onHaitham.single.isMine, isTrue);
      final onKareem = planPhoneReminders(inputs(tasks, const PersonMember(kareem)), now: now, l10n: l10n);
      expect([for (final r in onKareem) r.entityId], ['k', 'u']);
    });

    test('missed: due before this phone caught up — listed, newest first, last 7 days only', () {
      final now = DateTime(2026, 10, 25, 9);
      final tasks = [
        at('2h ago', DateTime(2026, 10, 25, 7), assignee: haitham),
        at('yesterday', DateTime(2026, 10, 24, 18), assignee: haitham),
        at('last month', DateTime(2026, 9, 20, 18), assignee: haitham),
        at('ahead', DateTime(2026, 10, 25, 18), assignee: haitham),
        at('kareems', DateTime(2026, 10, 25, 7), assignee: kareem),
        task('done', assignee: haitham, done: true).copyWith(dueDate: Value(DateTime(2026, 10, 25))),
      ];
      final missed = missedTaskReminders(inputs(tasks, const PersonMember(haitham)), now: now);
      expect([for (final r in missed) r.entityId], ['2h ago', 'yesterday']);
    });

    test('unlinked adults with reminded tasks are named; none for a phone-only family', () {
      final tasks = [task('r', assignee: reem), task('o', assignee: omar), task('h', assignee: haitham)];
      expect(unlinkedAssigneeNames(inputs(tasks, const PersonMember(kareem))), ['reem']);
      expect(unlinkedAssigneeNames(inputs(tasks, const PersonAllLocal())), isEmpty);
      expect(unlinkedAssigneeNames(inputs([task('r', assignee: reem, done: true)], const PersonMember(kareem))), isEmpty);
    });
  });

  group('the one-time notifications prompt', () {
    Future<bool> decide({
      bool foreground = true,
      ReminderPerson person = const PersonMember(haitham),
      Set<String> shown = const {},
      int upcoming = 2,
      bool? enabled = false,
    }) =>
        shouldPromptForNotifications(
          inForeground: foreground,
          person: person,
          alreadyShown: shown.contains,
          ownUpcomingCount: () async => upcoming,
          notificationsEnabled: () async => enabled,
        );

    test('shown when this person has reminders here and notifications are off', () async {
      expect(await decide(), isTrue);
    });

    test('never in the background, never twice for the same person on this phone', () async {
      expect(await decide(foreground: false), isFalse);
      expect(await decide(shown: {haitham}), isFalse);
      expect(await decide(shown: {kareem}), isTrue, reason: 'a different person on this phone still gets one');
    });

    test('not when there is nothing to remind, notifications are on, or the person is unknown/none', () async {
      expect(await decide(upcoming: 0), isFalse);
      expect(await decide(enabled: true), isFalse);
      expect(await decide(enabled: null), isFalse);
      expect(await decide(person: const PersonUnknown()), isFalse);
      expect(await decide(person: const PersonNone()), isFalse);
      expect(await decide(person: const PersonAllLocal()), isFalse);
    });
  });
}

/// The body a phone's notification service was given for [taskId].
Future<String?> _bodyOf(Phone p, String taskId) async => p.notifications.taskReminderBodies[taskId];
