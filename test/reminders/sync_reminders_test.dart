import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/app/app.dart';
import 'package:org_family/core/preferences/app_preferences.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/family_members_table.dart';
import 'package:org_family/data/local/tables/sync_outbox_table.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/sync/adapters/task_sync_adapter.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/family/providers/family_providers.dart';
import 'package:org_family/features/tasks/domain/reminder_reconciler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_notification_service.dart';

/// Notification plugin calls take a moment on a real phone.
class _SlowNotifications extends FakeNotificationService {
  @override
  Future<void> cancelTaskReminder(String taskId) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await super.cancelTaskReminder(taskId);
  }
}

Future<void> _settle() async {
  for (var i = 0; i < 40; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  test('a save made while a sync-started reminder update runs still gets its reminder', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final engine = SyncEngine(db, FakeFirebaseFirestore(), [TaskSyncAdapter(db)]);
    addTearDown(engine.stop);
    final notifications = _SlowNotifications();
    final reconciler = ReminderReconciler(db, notifications);
    final started = Completer<void>();
    engine.onRemoteApplied = (type, id) {
      unawaited(reconciler.reconcileTask(id));
      if (!started.isCompleted) started.complete();
    };
    await db.into(db.familyProfile).insertOnConflictUpdate(FamilyProfileCompanion.insert(
        id: const Value(1),
        familyId: const Value('fam-1'),
        initialCloudMigrationCompletedAt: Value(DateTime(2024))));
    engine.start('fam-1', 'u1');
    await _settle();

    final day = DateTime.now().add(const Duration(days: 3));
    Future<void> insert(String id) => db.into(db.tasks).insert(TasksCompanion.insert(
        id: id,
        title: id,
        dueDate: Value(DateTime(day.year, day.month, day.day)),
        dueTimeMinutes: const Value(600),
        reminderType: const Value(TaskReminderType.dueTime)));

    await db.transaction(() async {
      await insert('synced');
      await db.into(db.syncOutbox).insert(SyncOutboxCompanion.insert(
          familyId: 'fam-1',
          entityType: SyncEntityType.task,
          entityId: 'synced',
          operation: SyncOperation.upsert,
          originUid: const Value('u1')));
    });
    await insert('saved');
    final drain = engine.drainNow();
    await started.future;
    await Future<void>.delayed(const Duration(milliseconds: 100));

    await reconciler.reconcileTask('saved', userAction: true);
    await drain;
    await _settle();

    expect(notifications.taskReminders.keys, containsAll(['synced', 'saved']));
  });

  group('event reminders on this phone', () {
    late AppDatabase db;
    late ProviderContainer container;
    late FakeNotificationService notifications;
    final start = DateTime.now().add(const Duration(days: 2));

    Future<void> event(String id, DateTime at, {DateTime? deletedAt}) =>
        db.into(db.events).insertOnConflictUpdate(EventsCompanion.insert(
            id: id, title: id, startAt: at, deletedAt: Value(deletedAt)));

    /// The app on a phone whose Owner chose [minutes] (-1: no reminder).
    Future<void> pumpApp(WidgetTester tester, int minutes, {bool loadedFirst = false}) async {
      SharedPreferences.setMockInitialValues({'reminders.m-owner.event': minutes});
      final prefs = await tester.runAsync(AppPreferences.load);
      db = AppDatabase.forTesting(NativeDatabase.memory());
      notifications = FakeNotificationService();
      await db.into(db.familyMembers).insert(FamilyMembersCompanion.insert(
          id: 'm-owner', name: 'Owner', colorValue: 0, role: const Value(FamilyRole.owner)));
      await event('dentist', start);
      container = ProviderContainer(overrides: [
        appPreferencesProvider.overrideWithValue(prefs!),
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
        notificationServiceProvider.overrideWithValue(notifications),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      ]);
      if (loadedFirst) {
        // The family is already loaded when the app shell appears, and a
        // reminder from before carries the default 15 minutes.
        container.listen(familyMembersProvider, (_, _) {});
        await tester.pump(const Duration(milliseconds: 100));
        notifications.eventReminders['dentist'] = 15;
      }
      await tester.pumpWidget(
          UncontrolledProviderScope(container: container, child: const OrgFamilyApp()));
      await tester.pumpAndSettle();
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.pump(const Duration(seconds: 1));
      await db.close();
    }

    Future<void> synced(WidgetTester tester, String id) async {
      container.read(syncEngineProvider).onRemoteApplied!(SyncEntityType.event, id);
      await tester.pumpAndSettle();
    }

    final windows = TargetPlatformVariant.only(TargetPlatform.windows);

    for (final (minutes, expected) in [
      (15, {'dentist': 15}),
      (60, {'dentist': 60}),
      (-1, <String, int>{}),
    ]) {
      testWidgets('start-up uses the person\'s choice ($minutes)', (tester) async {
        await pumpApp(tester, minutes, loadedFirst: true);
        expect(notifications.eventReminders, expected);
        expect(notifications.eventPermissionAsks, 0);
        await close(tester);
      }, variant: windows);
    }

    testWidgets('an event added, moved or deleted on another phone updates here', (tester) async {
      await pumpApp(tester, 60);
      await event('swim', start);
      await synced(tester, 'swim');
      expect(notifications.eventReminders['swim'], 60, reason: 'added elsewhere');

      final later = start.add(const Duration(days: 1));
      await event('swim', later);
      await synced(tester, 'swim');
      expect(
        notifications.eventReminderTimes['swim']!.difference(later).inMinutes,
        -60,
        reason: 'moved elsewhere',
      );

      await event('swim', later, deletedAt: DateTime.now());
      await synced(tester, 'swim');
      expect(notifications.eventReminders.containsKey('swim'), isFalse, reason: 'deleted elsewhere');
      expect(notifications.eventReminders['dentist'], 60, reason: 'others untouched');
      expect(notifications.eventPermissionAsks, 0, reason: 'sync never asks');
      await close(tester);
    }, variant: windows);
  });
}
