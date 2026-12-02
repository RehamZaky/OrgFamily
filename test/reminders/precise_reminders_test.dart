import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/core/notifications/notification_service.dart';
import 'package:org_family/core/preferences/app_preferences.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/family_members_table.dart';
import 'package:org_family/data/local/tables/responsibilities_table.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/family/daily_responsibility_reminders.dart';
import 'package:org_family/features/reminders/my_reminders_screen.dart';
import 'package:org_family/features/reminders/precise_reminders_coordinator.dart';
import 'package:org_family/features/settings/providers/reminder_providers.dart';
import 'package:org_family/features/tasks/domain/precise_reminders.dart';
import 'package:org_family/features/tasks/domain/reminder_recipient.dart';
import 'package:org_family/l10n/app_localizations.dart';

import '../fakes/fake_notification_service.dart';

/// Precise (exact-alarm) reminders — docs/architecture/exact-alarm-reminders.md.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('capability readings', () {
    test('first reading on an install is recorded, not treated as a change', () {
      expect(preciseReminderStep(lastKnown: null, now: false), PreciseReminderStep.record);
      expect(preciseReminderStep(lastKnown: null, now: true), PreciseReminderStep.record);
    });

    test('granted and revoked re-schedule; unchanged does nothing', () {
      expect(preciseReminderStep(lastKnown: false, now: true), PreciseReminderStep.reschedule, reason: 'granted');
      expect(preciseReminderStep(lastKnown: true, now: false), PreciseReminderStep.reschedule, reason: 'revoked');
      expect(preciseReminderStep(lastKnown: false, now: false), PreciseReminderStep.none, reason: 'denied, unchanged');
      expect(preciseReminderStep(lastKnown: true, now: true), PreciseReminderStep.none, reason: 'allowed, unchanged');
    });

    test('apply: records before re-scheduling, and only re-schedules on a change', () async {
      final steps = <String>[];
      Future<bool> run(bool? last, bool now) => applyPreciseReminderChanges(
            now: now,
            lastKnown: last,
            remember: (v) => steps.add('remember $v'),
            rescheduleAll: () async => steps.add('reschedule'),
          );

      expect(await run(null, true), isFalse);
      expect(steps, ['remember true']);
      steps.clear();
      expect(await run(false, true), isTrue);
      expect(steps, ['remember true', 'reschedule']);
      steps.clear();
      expect(await run(true, true), isFalse);
      expect(steps, isEmpty);
    });

    test('the schedule mode follows the capability', () {
      expect(NotificationService.scheduleModeFor(exact: true), AndroidScheduleMode.exactAllowWhileIdle);
      expect(NotificationService.scheduleModeFor(exact: false), AndroidScheduleMode.inexactAllowWhileIdle);
    });

    test('only the exact-alarm permission error counts as a permission error', () {
      expect(NotificationService.isExactAlarmPermissionError(PlatformException(code: 'exact_alarms_not_permitted')),
          isTrue);
      expect(NotificationService.isExactAlarmPermissionError(PlatformException(code: 'invalid_icon')), isFalse);
      expect(NotificationService.isExactAlarmPermissionError(ArgumentError('id')), isFalse);
      expect(NotificationService.isExactAlarmPermissionError(Exception('exact_alarms_not_permitted')), isFalse);
    });

    test('the card needs Android, access off, and upcoming reminders here', () {
      expect(showPreciseRemindersCard(exactAllowed: false, hasUpcomingReminders: true), isTrue);
      expect(showPreciseRemindersCard(exactAllowed: true, hasUpcomingReminders: true), isFalse);
      expect(showPreciseRemindersCard(exactAllowed: null, hasUpcomingReminders: true), isFalse);
      expect(showPreciseRemindersCard(exactAllowed: false, hasUpcomingReminders: false), isFalse);
    });
  });

  group('NotificationService on Android (plugin channel)', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    late _FakePlugin plugin;
    late NotificationService service;
    late int lost;

    setUp(() {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      plugin = _FakePlugin();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, plugin.handle);
      service = NotificationService();
      lost = 0;
      service.onExactAlarmsLost = () => lost++;
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    });

    final tomorrow = DateTime.now().add(const Duration(days: 1));

    Future<void> task(String id) => service.scheduleTaskReminder(
        taskId: id, title: 't', body: 'b', dueDate: tomorrow, askPermission: false);

    test('access on → precise; off → inexact', () async {
      plugin.canExact = true;
      expect(await service.refreshExactAlarmCapability(), isTrue);
      await task('a');
      expect(plugin.calls.single.mode, 'exactAllowWhileIdle');

      plugin.canExact = false;
      expect(await service.refreshExactAlarmCapability(), isTrue);
      expect(await service.refreshExactAlarmCapability(), isFalse, reason: 'unchanged');
      await task('a');
      expect(plugin.calls.last.mode, 'inexactAllowWhileIdle');
      expect(plugin.pending, hasLength(1), reason: 'same id replaced, not added');
    });

    test('refused precise alarm → set inexact, recorded off, app told once; later ones go inexact directly',
        () async {
      plugin.canExact = true;
      await service.refreshExactAlarmCapability();
      // Access turned off since it was read: Android refuses precise alarms.
      plugin.refuseExact = true;
      await task('a');
      expect(plugin.calls.map((c) => c.mode), ['exactAllowWhileIdle', 'inexactAllowWhileIdle']);
      expect(plugin.calls.map((c) => c.id).toSet(), hasLength(1), reason: 'the same notification id');
      expect(plugin.pending.values, ['inexactAllowWhileIdle']);
      expect(service.exactAlarmsAllowed, isFalse);
      expect(lost, 1);

      await task('b');
      expect(plugin.calls.last.mode, 'inexactAllowWhileIdle');
      expect(plugin.calls, hasLength(3), reason: 'no precise attempt any more');
      expect(lost, 1);
      expect(plugin.pending.values.toSet(), {'inexactAllowWhileIdle'});
      expect(plugin.permissionRequests, 0, reason: 'never asks for access');
    });

    test('any other scheduling error is not turned into the inexact fallback', () async {
      plugin.canExact = true;
      await service.refreshExactAlarmCapability();
      plugin.otherError = 'invalid_icon';
      await task('a'); // still best-effort: the save itself isn't failed
      expect(plugin.calls.map((c) => c.mode), ['exactAllowWhileIdle'], reason: 'no silent inexact retry');
      expect(plugin.pending, isEmpty);
      expect(service.exactAlarmsAllowed, isTrue, reason: 'capability unchanged');
      expect(lost, 0);
    });

    test('task, follow-up, event and daily ids never collide; a mode change replaces each one', () async {
      Future<void> scheduleEverything() async {
        // The same uuids for tasks and events: the worst case.
        for (var i = 0; i < 25; i++) {
          final id = 'id-$i';
          await task(id);
          await service.scheduleTaskOverdueFollowup(taskId: id, title: 't', body: 'b', at: tomorrow);
          await service.scheduleEventReminder(
              eventId: id, title: 'e', startAt: tomorrow.add(const Duration(hours: 1)), minutesBefore: 15);
        }
        for (var slot = 0; slot < NotificationService.dailyReminderSlots; slot++) {
          await service.scheduleDailyResponsibilityReminder(slot: slot, title: 'd', body: 'b', at: tomorrow);
        }
      }

      plugin.canExact = true;
      await service.refreshExactAlarmCapability();
      await scheduleEverything();
      const expected = 25 * 3 + NotificationService.dailyReminderSlots;
      expect(plugin.calls, hasLength(expected));
      expect(plugin.pending, hasLength(expected), reason: 'every id distinct');
      expect(plugin.pending.values.toSet(), {'exactAllowWhileIdle'});

      plugin.canExact = false;
      await service.refreshExactAlarmCapability();
      await scheduleEverything();
      expect(plugin.pending, hasLength(expected), reason: 'replaced, no duplicates');
      expect(plugin.pending.values.toSet(), {'inexactAllowWhileIdle'}, reason: 'no stale precise alarm left');
    });
  });

  group('a capability change re-schedules every kind', () {
    late AppDatabase db;
    late FakeNotificationService notifications;
    late AppPreferences prefs;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      notifications = FakeNotificationService();
      prefs = AppPreferences.inMemory();
      final owner = FamilyMember(
        id: 'm-owner',
        name: 'Owner',
        avatarEmoji: '🙂',
        colorValue: 0,
        role: FamilyRole.owner,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
        notificationServiceProvider.overrideWithValue(notifications),
        appPreferencesProvider.overrideWithValue(prefs),
        reminderOwnerProvider.overrideWith((ref) => owner),
        taskReminderPersonProvider.overrideWithValue(const PersonAllLocal()),
      ]);
      container
          .read(reminderPreferencesProvider('m-owner').notifier)
          .set(const ReminderPreferences(taskDefault: 0, eventMinutes: 15, dailyAtMinutes: 23 * 60 + 59));
      final now = DateTime.now();
      final later = DateTime(now.year, now.month, now.day + 2);
      await container.read(taskRepositoryProvider).addTask(
          id: 'task-1', title: 'Task', dueDate: later, dueTimeMinutes: 18 * 60);
      await container.read(eventRepositoryProvider).addEvent(
          id: 'event-1', title: 'Event', startAt: later.add(const Duration(hours: 19)));
      await container.read(responsibilityRepositoryProvider).addResponsibility(
          id: 'r1', memberId: 'm-owner', title: 'Feed the cat', recurrence: ResponsibilityRecurrence.daily);
      await container.read(dailyResponsibilityRemindersProvider).replan();
      await container.read(reminderReconcilerProvider).reconcileAll();
    });

    tearDown(() async {
      await container.read(reminderReconcilerProvider).reconcileAll();
      container.dispose();
      await db.close();
    });

    Future<void> apply({required bool reread}) => container.read(preciseRemindersProvider).apply(reread: reread);
    Set<String> kinds() => notifications.scheduleLog.map((e) => e.kind).toSet();
    ({int tasks, int events, int daily}) counts() => (
          tasks: notifications.taskReminders.length,
          events: notifications.eventReminders.length,
          daily: notifications.dailyReminders.length,
        );

    test('setup has one of each kind', () {
      expect(counts().tasks, 1);
      expect(counts().events, 1);
      expect(counts().daily, greaterThan(0));
    });

    test('first reading: recorded only — no re-schedule', () async {
      for (final allowed in [false, true]) {
        prefs.preciseRemindersLastKnown = null;
        notifications.exactAllowed = allowed;
        notifications.scheduleLog.clear();
        await apply(reread: true);
        expect(notifications.scheduleLog, isEmpty, reason: 'allowed=$allowed');
        expect(prefs.preciseRemindersLastKnown, allowed);
      }
    });

    test('granted → task, event and daily rebuilt precise; same counts; never asks', () async {
      prefs.preciseRemindersLastKnown = false;
      final before = counts();
      notifications.exactAllowed = true;
      notifications.scheduleLog.clear();
      await apply(reread: true);
      expect(kinds(), {'task', 'event', 'daily'});
      expect(notifications.scheduleLog.every((e) => e.exact), isTrue);
      expect(counts(), before, reason: 'replaced, no duplicates');
      expect(prefs.preciseRemindersLastKnown, isTrue);
      expect(notifications.exactPermissionRequests, 0);

      // Unchanged on the next resume: nothing re-scheduled.
      notifications.scheduleLog.clear();
      await apply(reread: true);
      expect(notifications.scheduleLog, isEmpty);
    });

    test('revoked → rebuilt inexact', () async {
      notifications.exactAllowed = true;
      await notifications.refreshExactAlarmCapability();
      prefs.preciseRemindersLastKnown = true;
      final before = counts();
      notifications.exactAllowed = false;
      notifications.scheduleLog.clear();
      await apply(reread: true);
      expect(kinds(), {'task', 'event', 'daily'});
      expect(notifications.scheduleLog.any((e) => e.exact), isFalse);
      expect(counts(), before);
      expect(prefs.preciseRemindersLastKnown, isFalse);
    });

    test('denied and unchanged → nothing re-scheduled', () async {
      prefs.preciseRemindersLastKnown = false;
      notifications.exactAllowed = false;
      notifications.scheduleLog.clear();
      await apply(reread: true);
      await apply(reread: false);
      expect(notifications.scheduleLog, isEmpty);
    });

    test('a refused precise alarm (recorded off by the service) → the rest rebuilt inexact, once', () async {
      notifications.exactAllowed = true;
      await notifications.refreshExactAlarmCapability();
      prefs.preciseRemindersLastKnown = true;
      // What NotificationService does on exact_alarms_not_permitted.
      notifications.exactAllowed = false;
      await notifications.refreshExactAlarmCapability();
      notifications.scheduleLog.clear();
      await apply(reread: false);
      expect(kinds(), {'task', 'event', 'daily'});
      expect(notifications.scheduleLog.any((e) => e.exact), isFalse);
      expect(prefs.preciseRemindersLastKnown, isFalse);
      notifications.scheduleLog.clear();
      await apply(reread: false);
      expect(notifications.scheduleLog, isEmpty, reason: 'no repeat rebuild');
    });
  });

  group('My reminders card', () {
    late AppDatabase db;
    late FakeNotificationService notifications;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      notifications = FakeNotificationService();
      container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
        notificationServiceProvider.overrideWithValue(notifications),
      ]);
      await db.into(db.familyMembers).insert(FamilyMembersCompanion.insert(
            id: 'm-kareem',
            name: 'Kareem',
            colorValue: 0xFF7C4DFF,
            role: const Value(FamilyRole.owner),
          ));
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    final now = DateTime.now();
    Future<void> task(String id, DateTime due, {bool completed = false}) =>
        db.into(db.tasks).insert(TasksCompanion.insert(
              id: id,
              title: id,
              assigneeId: const Value('m-kareem'),
              dueDate: Value(DateTime(due.year, due.month, due.day)),
              dueTimeMinutes: Value(due.hour * 60 + due.minute),
              isCompleted: Value(completed),
            ));

    Future<void> pump(WidgetTester tester) async {
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MyRemindersScreen(),
        ),
      ));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
    }

    Future<void> unmount(WidgetTester tester) => tester.pumpWidget(const SizedBox());
    final card = find.byKey(const Key('preciseRemindersCard'));

    testWidgets('access off + an upcoming reminder → card; asks only when tapped, once', (tester) async {
      await task('Upcoming', DateTime(now.year, now.month, now.day + 1, 18));
      notifications.exactAllowed = false;
      await pump(tester);
      expect(card, findsOneWidget);
      expect(find.textContaining('up to an hour late'), findsOneWidget);
      expect(notifications.exactPermissionRequests, 0, reason: 'never automatic');

      await tester.tap(find.byKey(const Key('enablePreciseReminders')));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
      expect(notifications.exactPermissionRequests, 1);
      await unmount(tester);
    });

    testWidgets('gone once access is on (read again after returning)', (tester) async {
      await task('Upcoming', DateTime(now.year, now.month, now.day + 1, 18));
      notifications.exactAllowed = false;
      await pump(tester);
      expect(card, findsOneWidget);
      notifications.exactAllowed = true;
      await tester.tap(find.byKey(const Key('enablePreciseReminders')));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      await unmount(tester);
    });

    testWidgets('a reminder beyond the 7-day list still counts', (tester) async {
      await task('Far', DateTime(now.year, now.month, now.day + 20, 18));
      notifications.exactAllowed = false;
      await pump(tester);
      expect(card, findsOneWidget);
      await unmount(tester);
    });

    testWidgets('no card: allowed, or only past/missed and completed reminders', (tester) async {
      await task('Missed', now.subtract(const Duration(hours: 3)));
      await task('Done', DateTime(now.year, now.month, now.day + 1, 18), completed: true);
      notifications.exactAllowed = false;
      await pump(tester);
      expect(find.byKey(const Key('remindersMissed')), findsOneWidget, reason: 'the missed one is listed');
      expect(card, findsNothing, reason: 'no upcoming reminder here');
      await unmount(tester);

      await task('Upcoming', DateTime(now.year, now.month, now.day + 1, 18));
      notifications.exactAllowed = true;
      container.invalidate(notificationServiceProvider);
      await pump(tester);
      expect(card, findsNothing, reason: 'already allowed');
      expect(notifications.exactPermissionRequests, 0);
      await unmount(tester);
    });

    testWidgets('no card off Android', (tester) async {
      await task('Upcoming', DateTime(now.year, now.month, now.day + 1, 18));
      notifications.exactAllowed = false;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await pump(tester);
      expect(card, findsNothing);
      await unmount(tester);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}

/// Stands in for the plugin's Android side: records each schedule call and
/// keeps "pending" notifications by id, as AlarmManager would.
class _FakePlugin {
  bool canExact = false;
  bool refuseExact = false;
  String? otherError;
  int permissionRequests = 0;
  final calls = <({int id, String mode})>[];
  final pending = <int, String>{};

  Future<Object?> handle(MethodCall call) async {
    final args = call.arguments;
    switch (call.method) {
      case 'initialize':
        return true;
      case 'canScheduleExactNotifications':
        return canExact;
      case 'requestExactAlarmsPermission':
        permissionRequests++;
        return true;
      case 'zonedSchedule':
        final map = Map<String, Object?>.from(args as Map);
        final id = map['id']! as int;
        final mode = (map['platformSpecifics']! as Map)['scheduleMode']! as String;
        calls.add((id: id, mode: mode));
        final exact = mode != 'inexactAllowWhileIdle' && mode != 'inexact';
        if (otherError != null) throw PlatformException(code: otherError!);
        if (exact && refuseExact) {
          throw PlatformException(code: 'exact_alarms_not_permitted', message: 'Exact alarms are not permitted');
        }
        pending[id] = mode;
        return null;
      case 'cancel':
        pending.remove((args as Map)['id']);
        return null;
      default:
        return null;
    }
  }
}
