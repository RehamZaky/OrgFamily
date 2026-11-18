import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';
// The failure registry, to lift a simulated failure mid-test (not exported).
// ignore: implementation_imports
import 'package:mock_exceptions/src/mock_exceptions.dart' show expectations;
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/sync_outbox_table.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/data/sync/adapters/activity_sync_adapter.dart';
import 'package:org_family/data/sync/adapters/task_sync_adapter.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/data/sync/sync_rejections.dart';

/// P0 phase E: a change Firestore refuses for good (permission-denied) is
/// preserved, the family's cloud version is restored without ever being
/// overwritten, and the refused write is never retried automatically.
/// Temporary failures and normal sync behave exactly as before.
void main() {
  const familyId = 'fam-1';
  late AppDatabase db;
  late FakeFirebaseFirestore firestore;
  late SyncEngine engine;
  late List<void> recorded;
  late StreamSubscription<void> sub;
  late int accessDenied;
  late StreamSubscription<void> deniedSub;

  FirebaseException err(String code) => FirebaseException(plugin: 'cloud_firestore', code: code);
  DocumentReference<Map<String, dynamic>> cloudDoc(String id) =>
      firestore.doc('families/$familyId/tasks/$id');
  final setCall = Invocation.method(#set, null);
  final getCall = Invocation.method(#get, null);
  void refuseWrites(String id) => whenCalling(setCall).on(cloudDoc(id)).thenThrow(err('permission-denied'));
  void failReads(String id, String code) => whenCalling(getCall).on(cloudDoc(id)).thenThrow(err(code));
  void allowReads(String id) => expectations[cloudDoc(id)]?.remove(getCall);

  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  Task task(String id, String title, {DateTime? updatedAt}) => Task(
        id: id,
        title: title,
        priority: TaskPriority.normal,
        category: TaskCategory.other,
        isCompleted: false,
        recurrence: TaskRecurrence.none,
        reminderType: TaskReminderType.dueTime,
        createdAt: DateTime(2026),
        updatedAt: updatedAt ?? DateTime(2026, 1, 1),
      );

  /// The family's version in the cloud (what another phone uploaded).
  Future<void> cloudHas(String id, String title, {DateTime? at}) async {
    final fields = TaskSyncAdapter(db).toFirestoreFields(task(id, title));
    await cloudDoc(id).set({...fields, 'updatedAt': Timestamp.fromDate(at ?? DateTime(2026, 1, 1))});
  }

  /// This phone's local edit, queued like TaskRepository does.
  Future<void> editLocally(String id, String title) async {
    await db.transaction(() async {
      await db.into(db.tasks).insertOnConflictUpdate(task(id, title, updatedAt: DateTime(2026, 2, 1)));
      await engine.enqueueUpsert(db: db, type: SyncEntityType.task, entityId: id);
    });
  }

  /// A change the cloud refused, after which this phone lost the connection
  /// before it could read the family's version back: the state a refusal
  /// leaves while recovery has to wait. (Uploads now read the cloud first,
  /// so a phone that can't read never reaches the write at all.)
  Future<void> refusedThenOffline(String id, String title) async {
    await db.into(db.tasks).insertOnConflictUpdate(task(id, title, updatedAt: DateTime(2026, 2, 1)));
    await db.into(db.syncOutbox).insert(SyncOutboxCompanion.insert(
          familyId: familyId,
          entityType: SyncEntityType.task,
          entityId: id,
          operation: SyncOperation.upsert,
          status: const Value(SyncOutboxStatus.rejected),
          originUid: const Value('haitham'),
          attemptCount: const Value(1),
          lastErrorCode: const Value('permission-denied'),
        ));
    failReads(id, 'unavailable');
    await engine.drainNow();
    await settle();
  }

  Future<Task?> local(String id) => (db.select(db.tasks)..where((t) => t.id.equals(id))).getSingleOrNull();
  Future<List<SyncOutboxData>> outbox() => db.select(db.syncOutbox).get();
  Future<List<RejectedChange>> rejections() =>
      SyncRejectionsRepository(db).watchOpen(familyId).first;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    firestore = FakeFirebaseFirestore();
    engine = SyncEngine(db, firestore, [TaskSyncAdapter(db), ActivitySyncAdapter(db)]);
    recorded = [];
    sub = engine.rejectionsRecorded.listen(recorded.add);
    accessDenied = 0;
    deniedSub = engine.accessDenied.listen((_) => accessDenied++);
    await db.into(db.familyProfile).insertOnConflictUpdate(FamilyProfileCompanion.insert(
          id: const Value(1),
          familyId: const Value(familyId),
          initialCloudMigrationCompletedAt: Value(DateTime(2024)),
        ));
    engine.start(familyId, 'haitham');
    await settle();
  });

  tearDown(() async {
    expectations.clear();
    engine.stop();
    await sub.cancel();
    await deniedSub.cancel();
    await db.close();
  });

  test('normal sync is unchanged: uploaded, queue empty, nothing recorded', () async {
    await editLocally('t1', 'Buy milk');
    await settle();
    expect((await cloudDoc('t1').get()).data()?['title'], 'Buy milk');
    expect(await outbox(), isEmpty);
    expect(await rejections(), isEmpty);
    expect(recorded, isEmpty);
  });

  test("a refused edit: the phone's version is kept, the family's version restored", () async {
    await cloudHas('t1', "Kareem's title");
    await settle();
    refuseWrites('t1');
    await editLocally('t1', 'Haitham was here');
    await settle();

    expect((await local('t1'))!.title, "Kareem's title", reason: 'cloud version restored');
    expect((await cloudDoc('t1').get()).data()?['title'], "Kareem's title", reason: 'never overwritten');
    final r = await rejections();
    expect(r, hasLength(1));
    expect(r.single.label, 'Haitham was here', reason: 'nothing silently discarded');
    expect(r.single.row.cloudRestored, isTrue);
    expect(r.single.row.originUid, 'haitham');
    expect(await outbox(), isEmpty);
    expect(recorded, hasLength(1), reason: 'the person is told');
    expect(accessDenied, greaterThan(0), reason: 'membership is re-checked');
  });

  test('integration: restoring the cloud version also updates its reminder (onRemoteApplied)', () async {
    await cloudHas('t1', 'cloud');
    await settle();
    final applied = <String>[];
    engine.onRemoteApplied = (type, id) => applied.add('${type.name}:$id');
    refuseWrites('t1');
    await editLocally('t1', 'mine');
    await settle();
    expect(applied, contains('task:t1'));
  });

  test('a newer cloud edit made elsewhere is what comes back — never an older one', () async {
    await cloudHas('t1', 'v1', at: DateTime(2026, 1, 1));
    await settle();
    await refusedThenOffline('t1', 'mine');
    // Another phone edits after this one's local change.
    expectations[cloudDoc('t1')]?.remove(getCall);
    await cloudHas('t1', 'v2 from Kareem', at: DateTime(2026, 3, 1));
    refuseWrites('t1'); // …this phone still may not
    await engine.drainNow();
    await settle();
    expect((await local('t1'))!.title, 'v2 from Kareem');
    expect((await cloudDoc('t1').get()).data()?['title'], 'v2 from Kareem');
    expect((await rejections()).single.label, 'mine');
  });

  test('offline at refusal time: nothing changes until the cloud can be read; the write is never retried', () async {
    await cloudHas('t1', 'cloud');
    await settle();
    refuseWrites('t1');
    await refusedThenOffline('t1', 'mine');

    var row = (await outbox()).single;
    expect(row.status, SyncOutboxStatus.rejected);
    expect((await local('t1'))!.title, 'mine', reason: 'kept until recovery can finish');
    expect(await rejections(), isEmpty);
    final attempts = row.attemptCount;

    // Neither a drain nor "Retry" pushes it again.
    await engine.retryFailed();
    await engine.drainNow();
    await settle();
    row = (await outbox()).single;
    expect(row.status, SyncOutboxStatus.rejected);
    expect(row.attemptCount, attempts, reason: 'no new upload attempt');

    // Back online: the next drain finishes the recovery (a read only).
    allowReads('t1');
    await engine.drainNow();
    await settle();
    expect(await outbox(), isEmpty);
    expect((await local('t1'))!.title, 'cloud');
    expect((await rejections()).single.label, 'mine');
  });

  test('several queued edits to one task are preserved once, with the latest values', () async {
    await cloudHas('t1', 'cloud');
    await settle();
    refuseWrites('t1');
    await refusedThenOffline('t1', 'first'); // recovery waits, so the next edit queues too
    await editLocally('t1', 'second');
    await settle();
    allowReads('t1');
    await engine.drainNow();
    await settle();
    final r = await rejections();
    expect(r, hasLength(1));
    expect(r.single.label, 'second');
    expect(await outbox(), isEmpty);
  });

  test('several refused tasks: each preserved and restored; an allowed one still uploads', () async {
    await cloudHas('a', 'A cloud');
    await cloudHas('b', 'B cloud');
    await settle();
    refuseWrites('a');
    refuseWrites('b');
    await editLocally('a', 'A mine');
    await editLocally('ok', 'Allowed');
    await editLocally('b', 'B mine');
    await settle();
    expect((await local('a'))!.title, 'A cloud');
    expect((await local('b'))!.title, 'B cloud');
    expect((await rejections()).map((r) => r.label), unorderedEquals(['A mine', 'B mine']));
    expect((await cloudDoc('ok').get()).data()?['title'], 'Allowed');
    expect(await outbox(), isEmpty);
  });

  test('a refused new item stays on this phone only, and is listed', () async {
    refuseWrites('new');
    await editLocally('new', 'Brand new');
    await settle();
    expect((await local('new'))!.title, 'Brand new');
    expect((await cloudDoc('new').get()).exists, isFalse);
    final r = (await rejections()).single;
    expect(r.row.cloudRestored, isFalse);
    expect(await outbox(), isEmpty);
  });

  test("the refused change's activity entry is dropped, never uploaded as if it happened", () async {
    await cloudHas('t1', 'cloud');
    await settle();
    refuseWrites('t1');
    failReads('t1', 'unavailable');
    await editLocally('t1', 'mine');
    await db.transaction(() async {
      await db.into(db.familyActivities).insert(FamilyActivitiesCompanion.insert(
            id: 'act-1',
            type: 'task.updated',
            entityType: SyncEntityType.task.name,
            entityId: 't1',
            createdAt: DateTime(2026, 2, 1),
            updatedAt: DateTime(2026, 2, 1),
          ));
      await engine.enqueueUpsert(db: db, type: SyncEntityType.activity, entityId: 'act-1');
    });
    allowReads('t1');
    await engine.drainNow();
    await settle();
    expect(await db.select(db.familyActivities).get(), isEmpty);
    expect(await outbox(), isEmpty);
    expect((await firestore.collection('families/$familyId/activities').get()).docs, isEmpty);
  });

  test('a removed account (cloud read refused too): nothing is replaced or lost', () async {
    await cloudHas('t1', 'cloud');
    await settle();
    refuseWrites('t1');
    failReads('t1', 'permission-denied');
    await editLocally('t1', 'mine');
    await settle();
    expect((await local('t1'))!.title, 'mine', reason: 'the read-only copy keeps it');
    expect((await outbox()).single.status, SyncOutboxStatus.rejected);
    expect(await rejections(), isEmpty);
    expect(accessDenied, greaterThan(0), reason: 'the app re-checks membership and stops sync');
  });

  test("account switch: another account never recovers or pushes this account's refused change", () async {
    await cloudHas('t1', 'cloud');
    await settle();
    refuseWrites('t1');
    await refusedThenOffline('t1', 'haitham edit');
    expect((await outbox()).single.status, SyncOutboxStatus.rejected);

    engine.start(familyId, 'kareem');
    allowReads('t1');
    expectations[cloudDoc('t1')]?.remove(setCall); // Kareem's writes would be accepted
    await engine.drainNow();
    await settle();
    final row = (await outbox()).single;
    expect(row.originUid, 'haitham');
    expect(row.status, SyncOutboxStatus.rejected);
    expect((await cloudDoc('t1').get()).data()?['title'], 'cloud', reason: 'not uploaded under Kareem');
  });

  test('temporary failures still retry with backoff and record nothing', () async {
    whenCalling(setCall).on(cloudDoc('t1')).thenThrow(err('unavailable'));
    await editLocally('t1', 'mine');
    await settle();
    final row = (await outbox()).single;
    expect(row.status, SyncOutboxStatus.retrying);
    expect(row.nextRetryAt, isNotNull);
    expect(await rejections(), isEmpty);
    expect((await local('t1'))!.title, 'mine');
  });

  test('other permanent failures (not authorization) keep the old "failed" behaviour', () async {
    whenCalling(setCall).on(cloudDoc('t1')).thenThrow(err('invalid-argument'));
    await editLocally('t1', 'mine');
    await settle();
    expect((await outbox()).single.status, SyncOutboxStatus.failed);
    expect(await rejections(), isEmpty);
  });

  test('a refused task can be read back as a draft for "Save as my own task"', () {
    final fields = TaskSyncAdapter(db).toFirestoreFields(
      task('x', ' Pay bills ').copyWith(
        dueDate: Value(DateTime(2026, 11, 20)),
        dueTimeMinutes: const Value(600),
        priority: TaskPriority.high,
        reminderType: TaskReminderType.offset,
        reminderOffsetMinutes: const Value(30),
      ),
    );
    final json = {
      for (final e in fields.entries)
        e.key: e.value is DateTime ? (e.value as DateTime).toIso8601String() : e.value,
    };
    final d = RejectedTaskDraft.from(json);
    expect(d.title, 'Pay bills');
    expect(d.dueDate, DateTime(2026, 11, 20));
    expect(d.dueTimeMinutes, 600);
    expect(d.priority, TaskPriority.high);
    expect(d.reminderType, TaskReminderType.offset);
    expect(d.reminderOffsetMinutes, 30);
  });
}
