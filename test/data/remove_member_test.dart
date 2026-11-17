import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/family_members_table.dart';
import 'package:org_family/data/repositories/cloud_membership_repository.dart';
import 'package:org_family/data/repositories/family_repository.dart';
import 'package:org_family/data/sync/sync_engine.dart';

/// P0: the Owner removes a member who has an account — their access grant
/// goes first, then the profile (soft-deleted and unlinked).
void main() {
  test('revoke deletes only that account\'s joinedUids grant', () async {
    final fs = FakeFirebaseFirestore();
    await fs.doc('families/fam-1/joinedUids/mariam').set({'inviteCode': 'A'});
    await fs.doc('families/fam-1/joinedUids/haitham').set({'inviteCode': 'B'});
    await CloudMembershipRepository(fs).revoke('fam-1', 'mariam');
    expect((await fs.doc('families/fam-1/joinedUids/mariam').get()).exists, isFalse);
    expect((await fs.doc('families/fam-1/joinedUids/haitham').get()).exists, isTrue);
  });

  test('deleting a member also unlinks their account', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.familyMembers).insert(FamilyMembersCompanion.insert(
          id: 'm-mariam', name: 'Mariam', colorValue: 1,
          role: const Value(FamilyRole.adult), linkedUid: const Value('mariam')));
    await FamilyRepository(db, SyncEngine.inert(db)).deleteMember('m-mariam');
    final row = await db.select(db.familyMembers).getSingle();
    expect(row.deletedAt, isNotNull);
    expect(row.linkedUid, isNull);
  });
}
