import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/family_members_table.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/family/providers/family_providers.dart';
import 'package:org_family/features/settings/providers/reminder_providers.dart';
import 'package:org_family/features/tasks/domain/reminder_recipient.dart';
import 'package:org_family/features/tasks/domain/reminder_reconciler.dart';

import '../fakes/fake_notification_service.dart';

class _FakeUser implements User {
  _FakeUser(this.uid);

  @override
  final String uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Integration (security × reminders): a member the Owner removed keeps a
/// read-only copy, and this phone stops reminding them of anything — task
/// reminders, event reminders and the daily chores reminder.
void main() {
  const uid = 'uid-haitham';
  final haitham = FamilyMember(
    id: 'm-haitham',
    name: 'Haitham',
    avatarEmoji: '🙂',
    colorValue: 0,
    role: FamilyRole.adult,
    linkedUid: uid,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  late AppDatabase db;
  late FakeNotificationService notifications;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    notifications = FakeNotificationService();
  });
  tearDown(() => db.close());

  Future<ProviderContainer> phone({required bool removed}) async {
    final c = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
      notificationServiceProvider.overrideWithValue(notifications),
      authStateProvider.overrideWith((ref) => Stream.value(_FakeUser(uid))),
      familyMembersProvider.overrideWith((ref) => Stream.value([haitham])),
      familyProfileStreamProvider.overrideWith((ref) => Stream.value(FamilyProfileData(
            id: 1,
            familyId: 'fam-1',
            ownerUid: 'uid-kareem',
            updatedAt: DateTime(2026),
            removedAt: removed ? DateTime(2026, 11, 16) : null,
          ))),
    ]);
    addTearDown(c.dispose);
    c.listen(taskReminderPersonProvider, (_, _) {});
    c.listen(reminderOwnerProvider, (_, _) {});
    await c.read(authStateProvider.future);
    await c.read(familyMembersProvider.future);
    await c.read(familyProfileStreamProvider.future);
    return c;
  }

  test('a member: reminds Haitham; removed: reminds nobody', () async {
    final member = await phone(removed: false);
    expect(member.read(taskReminderPersonProvider), const PersonMember('m-haitham'));
    expect(member.read(reminderOwnerProvider)?.id, 'm-haitham');

    final removed = await phone(removed: true);
    expect(removed.read(taskReminderPersonProvider), const PersonNone());
    expect(removed.read(reminderOwnerProvider), isNull, reason: 'daily chores reminder off');
  });

  test("removed: every task reminder is cancelled, including Haitham's own", () async {
    await db.into(db.familyMembers).insert(FamilyMembersCompanion.insert(
        id: 'm-haitham', name: 'Haitham', colorValue: 0,
        role: const Value(FamilyRole.adult), linkedUid: const Value(uid)));
    await db.into(db.tasks).insert(TasksCompanion.insert(
          id: 't1',
          title: 'Pay the bills',
          assigneeId: const Value('m-haitham'),
          dueDate: Value(DateTime.now().add(const Duration(days: 2))),
        ));
    ReminderPerson person = const PersonMember('m-haitham');
    final reconciler = ReminderReconciler(db, notifications, person: () => person);
    await reconciler.reconcileAll();
    expect(notifications.taskReminders.keys, contains('t1'));

    person = (await phone(removed: true)).read(taskReminderPersonProvider);
    await reconciler.reconcileAll();
    expect(notifications.taskReminders, isEmpty);
  });

  test('removed: event reminders are cancelled on resync (the setting reads as none)', () async {
    await db.into(db.events).insert(EventsCompanion.insert(
          id: 'e1',
          title: 'School meeting',
          startAt: DateTime.now().add(const Duration(days: 1)),
        ));
    final member = await phone(removed: false);
    await member.read(eventRepositoryProvider).resyncReminders();
    expect(notifications.eventReminders.keys, contains('e1'));

    final removed = await phone(removed: true);
    await removed.read(eventRepositoryProvider).resyncReminders();
    expect(notifications.eventReminders, isEmpty);
  });
}
