import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/features/tasks/domain/task_access.dart';

class _FakeUser implements User {
  _FakeUser(this.uid);

  @override
  final String uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The account recorded on (and checked for) task writes follows sign-in,
/// not whether sync is running: changes made while signed in but not
/// syncing are uploaded later as that account.
void main() {
  Future<TaskAccount?> accountFor({String? uid, String? ownerUid}) async {
    final c = ProviderContainer(overrides: [
      authStateProvider.overrideWith((ref) => Stream.value(uid == null ? null : _FakeUser(uid))),
      familyProfileStreamProvider.overrideWith((ref) => Stream.value(FamilyProfileData(
            id: 1, familyId: ownerUid == null ? null : 'fam-1', ownerUid: ownerUid, updatedAt: DateTime(2026)))),
    ]);
    addTearDown(c.dispose);
    await c.read(authStateProvider.future);
    await c.read(familyProfileStreamProvider.future);
    return c.read(taskAccountProvider);
  }

  test('signed in on a cloud family → that account, Owner or not (sync running or not)', () async {
    final owner = await accountFor(uid: 'o', ownerUid: 'o');
    expect(owner?.uid, 'o');
    expect(owner?.isOwner, isTrue);
    final adult = await accountFor(uid: 'a', ownerUid: 'o');
    expect(adult?.uid, 'a');
    expect(adult?.isOwner, isFalse);
  });

  test('a family never in the cloud, or signed out → no account', () async {
    expect(await accountFor(uid: 'a'), isNull);
    expect(await accountFor(ownerUid: 'o'), isNull);
  });
}
