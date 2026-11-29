import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';
// The failure registry, to clear simulated failures (not exported).
// ignore: implementation_imports
import 'package:mock_exceptions/src/mock_exceptions.dart' show expectations;
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/responsibilities_table.dart';
import 'package:org_family/data/local/tables/sync_outbox_table.dart';
import 'package:org_family/data/sync/adapters/responsibility_sync_adapter.dart';
import 'package:org_family/data/sync/sync_engine.dart';

/// Found on the family phones (2026-11-18): Haitham ticked Kareem's chore at
/// 07:31; Kareem's phone, signed back in at 07:44, uploaded its older copy
/// and the tick was lost on every phone. An upload is stamped with the
/// server's time, so whoever uploaded last won. Now whoever changed it last
/// wins: a waiting change never overwrites a newer cloud version.
void main() {
  const familyId = 'fam-1';
  const id = 'organize';
  late AppDatabase db;
  late FakeFirebaseFirestore firestore;
  late SyncEngine engine;

  DocumentReference<Map<String, dynamic>> cloudDoc() =>
      firestore.doc('families/$familyId/responsibilities/$id');

  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  Responsibility chore({DateTime? doneOn, required DateTime updatedAt}) => Responsibility(
        id: id,
        memberId: 'm-kareem',
        title: 'Organize the family',
        recurrence: ResponsibilityRecurrence.daily,
        lastCompletedDate: doneOn,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: updatedAt,
      );

  /// Another phone's version in the cloud, stamped [at].
  Future<void> cloudHas(Responsibility r, DateTime at) async {
    final fields = ResponsibilitySyncAdapter(db).toFirestoreFields(r);
    await cloudDoc().set({...fields, 'updatedAt': Timestamp.fromDate(at)});
  }

  /// This phone's change, made at [at], waiting to upload.
  /// In one transaction, as the repositories do.
  Future<void> queuedHere(Responsibility r) => db.transaction(() async {
        // toCompanion(false): an untick (null date) must clear the old date.
        await db.into(db.responsibilities).insertOnConflictUpdate(r.toCompanion(false));
        await db.into(db.syncOutbox).insert(SyncOutboxCompanion.insert(
              familyId: familyId,
              entityType: SyncEntityType.responsibility,
              entityId: id,
              operation: SyncOperation.upsert,
              originUid: const Value('kareem'),
            ));
      });

  Future<Responsibility> local() =>
      (db.select(db.responsibilities)..where((r) => r.id.equals(id))).getSingle();
  Future<DateTime?> cloudDoneOn() async =>
      ((await cloudDoc().get()).data()?['lastCompletedDate'] as Timestamp?)?.toDate();

  final sunday = DateTime(2026, 11, 15, 12, 31);
  final tickedAt = DateTime(2026, 11, 18, 7, 31);

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    firestore = FakeFirebaseFirestore();
    engine = SyncEngine(db, firestore, [ResponsibilitySyncAdapter(db)]);
    await db.into(db.familyMembers).insert(
        FamilyMembersCompanion.insert(id: 'm-kareem', name: 'Kareem', colorValue: 0));
    await db.into(db.familyProfile).insertOnConflictUpdate(FamilyProfileCompanion.insert(
          id: const Value(1),
          familyId: const Value(familyId),
          initialCloudMigrationCompletedAt: Value(DateTime(2024)),
        ));
  });

  tearDown(() async {
    expectations.clear();
    engine.stop();
    await db.close();
  });

  test("Haitham's newer tick survives Kareem's phone uploading its older copy", () async {
    await cloudHas(chore(doneOn: tickedAt, updatedAt: tickedAt), tickedAt);
    await queuedHere(chore(doneOn: sunday, updatedAt: sunday));

    engine.start(familyId, 'kareem');
    await engine.drainNow();
    await settle();

    expect(await cloudDoneOn(), tickedAt, reason: 'the cloud keeps the tick');
    expect((await local()).lastCompletedDate, tickedAt, reason: "Kareem's phone shows it done");
    expect(await db.select(db.syncOutbox).get(), isEmpty, reason: 'the stale change is dropped');
  });

  test('a change made after the cloud version still uploads', () async {
    await cloudHas(chore(doneOn: sunday, updatedAt: sunday), sunday);
    await queuedHere(chore(doneOn: tickedAt, updatedAt: tickedAt));

    engine.start(familyId, 'kareem');
    await engine.drainNow();
    await settle();

    expect(await cloudDoneOn(), tickedAt);
    expect(await db.select(db.syncOutbox).get(), isEmpty);
  });

  test('a new item (nothing in the cloud yet) uploads', () async {
    await queuedHere(chore(doneOn: tickedAt, updatedAt: tickedAt));

    engine.start(familyId, 'kareem');
    await engine.drainNow();
    await settle();

    expect(await cloudDoneOn(), tickedAt);
  });

  test("a phone whose clock is behind still uploads its own next edit", () async {
    engine.start(familyId, 'kareem');
    await settle();
    // First tick uploads; the server stamps it with its own (later) time.
    await queuedHere(chore(doneOn: tickedAt, updatedAt: tickedAt));
    await engine.drainNow();
    await settle();
    // Untick right after, but this phone's clock says hours earlier than
    // the server's stamp: still its own latest change — never dropped.
    final clockBehind = DateTime(2026, 1, 1);
    await queuedHere(chore(doneOn: null, updatedAt: clockBehind));
    await engine.drainNow();
    await settle();

    expect(await cloudDoneOn(), isNull, reason: 'the untick reached the cloud');
    expect(await db.select(db.syncOutbox).get(), isEmpty);
  });

  test('an edit made while the previous upload is in flight is not undone', () async {
    final adapter = _EditDuringUpload(db);
    engine = SyncEngine(db, firestore, [adapter]);
    engine.start(familyId, 'kareem');
    await settle();
    await queuedHere(chore(doneOn: sunday, updatedAt: sunday));
    // The untick lands after the upload has read the ticked copy. Its time
    // is before the server's stamp on that upload.
    adapter.duringUpload = () => queuedHere(chore(doneOn: null, updatedAt: tickedAt));

    await engine.drainNow();
    await settle();
    await engine.drainNow();
    await settle();

    expect((await local()).lastCompletedDate, isNull, reason: 'the newer edit stays on the phone');
    expect(await cloudDoneOn(), isNull, reason: 'and reaches the cloud');
    expect(await db.select(db.syncOutbox).get(), isEmpty);
  });

  test('"upload" after review wins even when the phone clock is behind', () async {
    final ahead = DateTime(2030); // the server's stamp, later than the phone's "now"
    engine.start(familyId, 'kareem');
    await settle();
    await queuedHere(chore(doneOn: sunday, updatedAt: sunday));
    await db.update(db.syncOutbox).write(
        const SyncOutboxCompanion(status: Value(SyncOutboxStatus.held)));
    // Another phone's version, awaiting the member's decision here.
    await cloudHas(chore(doneOn: tickedAt, updatedAt: tickedAt), ahead);
    await settle();
    expect((await local()).lastCompletedDate, sunday, reason: 'the held change is still here');

    await engine.resolveReview({(SyncEntityType.responsibility, id): ReviewChoice.upload});
    await engine.drainNow();
    await settle();

    expect(await cloudDoneOn(), sunday, reason: 'the member chose the version on this phone');
    expect(await db.select(db.syncOutbox).get(), isEmpty);
  });

  test("can't read the cloud: nothing is written, the change waits and retries", () async {
    await cloudHas(chore(doneOn: tickedAt, updatedAt: tickedAt), tickedAt);
    whenCalling(Invocation.method(#get, null))
        .on(cloudDoc())
        .thenThrow(FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'));
    await queuedHere(chore(doneOn: sunday, updatedAt: sunday));

    engine.start(familyId, 'kareem');
    await engine.drainNow();
    await settle();

    expect((await db.select(db.syncOutbox).get()).single.status, SyncOutboxStatus.retrying);
    expectations.clear();
    expect(await cloudDoneOn(), tickedAt, reason: 'never overwritten blind');
  });
}

/// Runs [duringUpload] once, just after the push has read the copy it is
/// about to upload — a change made while that upload is in flight.
class _EditDuringUpload extends ResponsibilitySyncAdapter {
  _EditDuringUpload(super.db);
  Future<void> Function()? duringUpload;
  int _reads = 0;

  @override
  Future<Responsibility?> getLocalById(String id) async {
    final row = await super.getLocalById(id);
    // The push reads twice: before the cloud check, then the copy it sends.
    final edit = duringUpload;
    if (edit != null && ++_reads == 2) {
      duringUpload = null;
      await edit();
    }
    return row;
  }
}
