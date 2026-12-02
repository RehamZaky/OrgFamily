import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/sync_outbox_table.dart';

/// Upgrading real older database files to the current schema (22):
/// - 19 → 20 (P0 security): tasks.created_by_uid, family_profile.removed_at;
/// - 20 → 21 (sync fix): the sync_versions table;
/// - 21 → 22 (release audit finding D): events.created_by_uid.
/// Each file lacks everything added after its version, so every step that
/// applies to it really runs. Existing rows keep their data; new columns
/// start empty (no creator account until known).
void main() {
  for (final from in [19, 20, 21]) {
    test('a schema $from database upgrades to 22 and keeps its rows', () async {
      final dir = await Directory.systemTemp.createTemp('of_mig$from');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/db.sqlite');

      // Build a real old file: create at the current schema, then remove
      // what later versions added and stamp the old version.
      var db = AppDatabase.forTesting(NativeDatabase(file));
      await db.customStatement(
          "INSERT INTO tasks (id, title, created_by_member_id) VALUES ('t1', 'Old task', 'm-owner')");
      await db.customStatement(
          "INSERT INTO events (id, title, start_at) VALUES ('e1', 'Old event', 1795000000)");
      await db.customStatement("INSERT INTO family_profile (id, family_id) VALUES (1, 'fam-1')");
      await db.customStatement('ALTER TABLE events DROP COLUMN created_by_uid');
      if (from < 21) await db.customStatement('DROP TABLE sync_versions');
      if (from < 20) {
        await db.customStatement('ALTER TABLE tasks DROP COLUMN created_by_uid');
        await db.customStatement('ALTER TABLE family_profile DROP COLUMN removed_at');
      }
      await db.customStatement('PRAGMA user_version = $from');
      await db.close();

      db = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(db.close);
      final task = await (db.select(db.tasks)..where((t) => t.id.equals('t1'))).getSingle();
      expect(task.title, 'Old task');
      expect(task.createdByMemberId, 'm-owner');
      expect(task.createdByUid, isNull);
      final event = await (db.select(db.events)..where((e) => e.id.equals('e1'))).getSingle();
      expect(event.title, 'Old event');
      expect(event.createdByUid, isNull, reason: 'an older event has no recorded creator');
      final profile = await db.select(db.familyProfile).getSingle();
      expect(profile.familyId, 'fam-1');
      expect(profile.removedAt, isNull);
      expect(await db.select(db.syncVersions).get(), isEmpty);
      await db.into(db.syncVersions).insert(SyncVersionsCompanion.insert(
          entityType: SyncEntityType.event, entityId: 'e1', cloudUpdatedAtMicros: 1));
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.data.values.first, 22);
    });
  }
}
