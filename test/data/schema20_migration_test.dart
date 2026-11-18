import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/data/local/database.dart';

/// Schema 19 → 20 (P0 security): tasks gain created_by_uid; existing rows
/// keep their data with no creator account until the Owner's backfill.
void main() {
  test('upgrading a schema 19 database adds tasks.created_by_uid and keeps rows', () async {
    final dir = await Directory.systemTemp.createTemp('of_mig20');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');

    // Build a real v19 file: create at the current schema, then remove the
    // new column and stamp the old version.
    var db = AppDatabase.forTesting(NativeDatabase(file));
    await db.customStatement(
        "INSERT INTO tasks (id, title, created_by_member_id) VALUES ('t1', 'Old task', 'm-owner')");
    await db.customStatement('ALTER TABLE tasks DROP COLUMN created_by_uid');
    await db.customStatement('ALTER TABLE family_profile DROP COLUMN removed_at');
    await db.customStatement("INSERT INTO family_profile (id, family_id) VALUES (1, 'fam-1')");
    await db.customStatement('PRAGMA user_version = 19');
    await db.close();

    db = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(db.close);
    final row = await (db.select(db.tasks)..where((t) => t.id.equals('t1'))).getSingle();
    expect(row.title, 'Old task');
    expect(row.createdByMemberId, 'm-owner');
    expect(row.createdByUid, isNull);
    final profile = await db.select(db.familyProfile).getSingle();
    expect(profile.familyId, 'fam-1');
    expect(profile.removedAt, isNull);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.first, 21);
    // Schema 21: last adopted cloud version per item, empty after upgrade.
    expect(await db.select(db.syncVersions).get(), isEmpty);
  });
}
