import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/core/notifications/notification_router.dart';
import 'package:org_family/core/notifications/notification_service.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/repositories/task_repository.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/smart_tasks/call/call_action.dart';

import '../fakes/fake_notification_service.dart';

/// Smart Tasks Phase 2: the Call action on task reminders — which taps go
/// where, duplicates, the Android action definition, which reminders get
/// it, and the checks on a possibly stale reminder. Automated (no device).
void main() {
  group('tap routing', () {
    late DateTime now;
    late NotificationRouter router;
    late List<String> opened;
    late List<String> called;

    setUp(() {
      now = DateTime(2026, 10, 22, 17);
      router = NotificationRouter(clock: () => now);
      opened = [];
      called = [];
      router
        ..onOpen = ((type, id) => opened.add('$type:$id'))
        ..onCall = called.add;
    });

    test('body tap opens the task; Call starts a call, never opens it', () {
      router.route(notificationId: 7, payload: 'task:t1', actionId: null);
      expect(opened, ['task:t1']);
      expect(called, isEmpty);
      router.route(notificationId: 7, payload: 'task:t1', actionId: callNotificationActionId);
      expect(opened, ['task:t1']);
      expect(called, ['t1']);
    });

    test('event and responsibility taps are unchanged; a Call on a non-task is ignored', () {
      router.route(notificationId: 9, payload: 'event:e1', actionId: null);
      router.route(notificationId: 9, payload: 'event:e1', actionId: callNotificationActionId);
      router.route(notificationId: 3, payload: 'responsibilities:today', actionId: null);
      expect(opened, ['event:e1', 'responsibilities:today']);
      expect(called, isEmpty);
    });

    test('the same Call twice within 5 s is handled once (launch details + live callback, double tap)', () {
      // Terminated: the app's launch details carry the response…
      router.route(notificationId: 7, payload: 'task:t1', actionId: callNotificationActionId);
      // …and the plugin may deliver it again through the live callback.
      now = now.add(const Duration(milliseconds: 300));
      router.route(notificationId: 7, payload: 'task:t1', actionId: callNotificationActionId);
      now = now.add(const Duration(seconds: 2));
      router.route(notificationId: 7, payload: 'task:t1', actionId: callNotificationActionId);
      expect(called, ['t1']);
      // A later reminder of the same task is a new tap.
      now = now.add(const Duration(seconds: 6));
      router.route(notificationId: 7, payload: 'task:t1', actionId: callNotificationActionId);
      expect(called, ['t1', 't1']);
    });

    test("two different tasks' Calls are both handled", () {
      router.route(notificationId: 7, payload: 'task:t1', actionId: callNotificationActionId);
      router.route(notificationId: 8, payload: 'task:t2', actionId: callNotificationActionId);
      expect(called, ['t1', 't2']);
    });

    test('cold start: a Call delivered before the app shell is ready is kept and handled exactly once',
        () {
      // Seen on a real phone: the plugin delivers the tap through the live
      // callback while main() is still initialising (no handler yet), then
      // again as launch details right after the first frame.
      final cold = NotificationRouter(clock: () => now);
      final calls = <String>[];
      cold.route(notificationId: 7, payload: 'task:t1', actionId: callNotificationActionId); // live, too early
      expect(calls, isEmpty);
      cold.onCall = calls.add; // app shell registers after the first frame
      expect(calls, ['t1'], reason: 'the early tap is not lost');
      now = now.add(const Duration(milliseconds: 150));
      cold.route(notificationId: 7, payload: 'task:t1', actionId: callNotificationActionId); // launch details
      expect(calls, ['t1'], reason: 'the second copy is a duplicate');
      cold.onCall = calls.add; // re-registering doesn't replay it
      expect(calls, ['t1']);
    });

    test('a pending Call expires: an unrelated later hand-over never dials', () {
      final cold = NotificationRouter(clock: () => now);
      final calls = <String>[];
      cold.route(notificationId: 7, payload: 'task:t1', actionId: callNotificationActionId);
      now = now.add(const Duration(seconds: 31));
      cold.onCall = calls.add;
      expect(calls, isEmpty, reason: 'older than 30 s: dropped, not dialled');
      cold.onCall = calls.add;
      expect(calls, isEmpty, reason: 'and gone for good');
    });

    test('an ordinary launch (no notification) never starts a call', () {
      final cold = NotificationRouter(clock: () => now);
      final calls = <String>[];
      cold.onCall = calls.add;
      cold.route(notificationId: null, payload: null, actionId: null);
      cold.route(notificationId: 7, payload: 'task:t1', actionId: null); // a body tap
      expect(calls, isEmpty);
    });

    test('malformed payloads are ignored', () {
      router.route(notificationId: 1, payload: null, actionId: callNotificationActionId);
      router.route(notificationId: 1, payload: 'garbage', actionId: null);
      expect(opened, isEmpty);
      expect(called, isEmpty);
    });
  });

  group('Android action definition', () {
    test('a call task reminder has one Call action that opens the app and clears the notification', () {
      final d = NotificationService.androidDetails(callLabel: 'اتصال');
      expect(d.actions, hasLength(1));
      final a = d.actions!.single;
      expect((a.id, a.title, a.showsUserInterface, a.cancelNotification),
          (callNotificationActionId, 'اتصال', true, true));
    });

    test('other reminders have no actions', () {
      expect(NotificationService.androidDetails().actions, isNull);
    });
  });

  group('which reminders get Call', () {
    late AppDatabase db;
    late FakeNotificationService notifications;
    late TaskRepository repo;
    final tomorrow = DateTime.now().add(const Duration(days: 1));

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      notifications = FakeNotificationService();
      repo = TaskRepository(db, notifications, SyncEngine.inert(db));
    });
    tearDown(() => db.close());

    Future<void> add(String id, String title, {String? notes}) => repo.addTask(
          id: id,
          title: title,
          description: notes,
          dueDate: DateTime(tomorrow.year, tomorrow.month, tomorrow.day),
          dueTimeMinutes: 17 * 60,
        );

    test('call verb or call line: yes; a number alone: no', () async {
      await add('a', 'Call Ahmed');
      await add('b', 'Ahmed', notes: 'papers\n📞 Call');
      await add('c', 'Pay the plumber 01001234567');
      await add('d', 'كلم ماما');
      expect(notifications.taskReminders.keys, containsAll(['a', 'b', 'c', 'd']));
      expect(notifications.callReminders, {'a', 'b', 'd'});
    });

    test('adding or removing the call line reschedules with or without Call', () async {
      await add('x', 'Ahmed');
      expect(notifications.callReminders, isEmpty);
      final t = (await repo.getById('x'))!;
      await repo.updateTask(t.copyWith(description: const Value('📞 Call: 0100 123 4567')));
      expect(notifications.callReminders, {'x'});
      await repo.updateTask((await repo.getById('x'))!.copyWith(description: const Value(null)));
      expect(notifications.callReminders, isEmpty);
    });

    test('call reminders read "📞 …"; others are unchanged; the task title is not touched', () async {
      await add('a', 'Call Ahmed');
      await add('b', 'Ahmed', notes: 'papers\n📞 Call');
      await add('c', 'Pay the plumber 01001234567');
      await add('d', '📞 Call mom');
      expect(notifications.taskReminderTitles, {
        'a': '📞 Call Ahmed',
        'b': '📞 Ahmed',
        'c': 'Pay the plumber 01001234567',
        'd': '📞 Call mom',
      });
      expect((await repo.getById('a'))!.title, 'Call Ahmed', reason: 'stored title unchanged');
      // Rescheduling (an edit) never adds a second 📞.
      await repo.updateTask((await repo.getById('a'))!.copyWith(dueTimeMinutes: const Value(18 * 60)));
      expect(notifications.taskReminderTitles['a'], '📞 Call Ahmed');
      // No longer a call: back to the plain title.
      await repo.updateTask((await repo.getById('b'))!.copyWith(description: const Value('papers')));
      expect(notifications.taskReminderTitles['b'], 'Ahmed');
    });

    test('a restart resync keeps Call on call tasks', () async {
      await add('a', 'Call Ahmed');
      notifications.callReminders.clear();
      await repo.resyncReminders();
      expect(notifications.callReminders, {'a'});
    });
  });

  group('a Call tap on a possibly stale reminder', () {
    late AppDatabase db;
    late TaskRepository repo;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      repo = TaskRepository(db, FakeNotificationService(), SyncEngine.inert(db));
      await repo.addTask(id: 'call', title: 'Call Ahmed', description: '📞 Call: 0100 123 4567');
      await repo.addTask(id: 'empty', title: 'Call the plumber');
      await repo.addTask(id: 'two', title: 'Call 0122 765 4321', description: '📞 Call: 0100 123 4567');
      await repo.addTask(id: 'plain', title: 'Buy milk');
    });
    tearDown(() => db.close());

    Future<CallActionDecision> decide(String id, {CloudAccess access = CloudAccess.member}) =>
        decideCallAction(taskId: id, loadTask: repo.getById, access: access);

    test('a call task with a number: dial it', () async {
      final d = await decide('call');
      expect(d, isA<CallDial>().having((d) => d.numbers, 'numbers', ['01001234567']));
    });

    test('no number: an empty dialer', () async {
      expect(await decide('empty'), isA<CallDial>().having((d) => d.numbers, 'numbers', isEmpty));
    });

    test('several numbers: all offered (the picker chooses, never a silent first)', () async {
      expect(await decide('two'),
          isA<CallDial>().having((d) => d.numbers, 'numbers', ['01001234567', '01227654321']));
    });

    test('deleted task: gone, nothing dialled', () async {
      await repo.deleteTask('call');
      expect(await decide('call'), isA<CallTaskGone>());
      expect(await decide('never-existed'), isA<CallTaskGone>());
    });

    test('no longer a call task: open it instead', () async {
      expect(await decide('plain'), isA<CallOpenTask>());
    });

    test('an account the family refused: nothing is opened', () async {
      expect(await decide('call', access: CloudAccess.notMember), isA<CallNotAllowed>());
    });

    test('a family kept only on this phone, or still confirming: allowed', () async {
      expect(await decide('call', access: CloudAccess.none), isA<CallDial>());
      expect(await decide('call', access: CloudAccess.awaitingOwner), isA<CallDial>());
    });
  });
}
