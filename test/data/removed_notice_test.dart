import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/providers.dart';

/// The "removed from the family" notice appears once — when a loaded family
/// changes to removed — never on every start; reminders are cleaned up
/// every time the phone is (newly) seen in the removed state.
void main() {
  FamilyProfileData p({DateTime? removedAt}) =>
      FamilyProfileData(id: 1, familyId: 'fam-1', updatedAt: DateTime(2026), removedAt: removedAt);
  final at = DateTime(2026, 11, 16, 10);

  test('while using the app, the account is removed: notice and cleanup', () {
    expect(removedNoticeDue(p(), p(removedAt: at)), isTrue);
    expect(removedCleanupDue(p(), p(removedAt: at)), isTrue);
  });

  test('app start on an already-removed phone: cleanup, but no notice again', () {
    expect(removedNoticeDue(null, p(removedAt: at)), isFalse);
    expect(removedCleanupDue(null, p(removedAt: at)), isTrue);
  });

  test('later updates of the same removed family: neither again', () {
    expect(removedNoticeDue(p(removedAt: at), p(removedAt: at)), isFalse);
    expect(removedCleanupDue(p(removedAt: at), p(removedAt: at)), isFalse);
  });

  test('a normal family: neither', () {
    expect(removedNoticeDue(null, p()), isFalse);
    expect(removedNoticeDue(p(), p()), isFalse);
    expect(removedCleanupDue(p(), p()), isFalse);
  });
}
