import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../tasks/domain/reminder_recipient.dart';
import '../../../data/local/tables/family_members_table.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../data/local/database.dart';
import '../../../data/providers.dart';
import '../../family/providers/family_providers.dart';

/// The signed-in account's uid; null when signed out.
final signedInUidProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).valueOrNull?.uid;
});

/// Whose reminders this phone keeps (V2.2): the signed-in account's own
/// profile — or, in an all-local family nobody is signed in to, the family
/// Owner's. **Never the acting profile**: Kareem switching into Omar's
/// profile to look at his chores must not start (or cancel) Omar's
/// reminders on Kareem's phone. Scheduling reminders for several profiles
/// on a shared family device would be an explicit option (and V3's child
/// devices have their own).
final reminderOwnerProvider = Provider<FamilyMember?>((ref) {
  // Removed from the family (read-only copy): this phone reminds nobody.
  if (ref.watch(familyReadOnlyProvider)) return null;
  if (ref.watch(signedInUidProvider) != null) return ref.watch(authenticatedMemberProvider);
  final members = ref.watch(familyMembersProvider).valueOrNull ?? const <FamilyMember>[];
  return members.where((m) => m.role == FamilyRole.owner).firstOrNull;
});

/// Whose **task** reminders this phone keeps (family assigned reminders):
/// the member linked to the signed-in account — never the acting profile.
/// Unknown while sign-in or the family is still loading; nobody when a
/// cloud-linked family has no one signed in here; everyone in a family
/// kept only on this phone. See `resolveReminderPerson`.
final taskReminderPersonProvider = Provider<ReminderPerson>((ref) {
  // Removed from the family (read-only copy): no task reminders here — the
  // change of person makes the reconciler cancel every one (RootScaffold).
  if (ref.watch(familyReadOnlyProvider)) return const PersonNone();
  final auth = ref.watch(authStateProvider);
  final members = ref.watch(familyMembersProvider);
  final profile = ref.watch(familyProfileStreamProvider);
  return resolveReminderPerson(
    authLoaded: auth.hasValue || auth.hasError,
    familyLoaded: members.hasValue && (profile.hasValue || profile.hasError),
    signedInUid: auth.valueOrNull?.uid,
    members: members.valueOrNull ?? const <FamilyMember>[],
    familyLinkedToCloud: profile.valueOrNull?.familyId != null,
  );
});

/// This phone's reminder choices — [reminderOwnerProvider]'s.
final phoneReminderPreferencesProvider = Provider<ReminderPreferences>((ref) {
  return ref.watch(reminderPreferencesProvider(ref.watch(reminderOwnerProvider)?.id));
});
