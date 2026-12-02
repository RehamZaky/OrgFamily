import '../../../data/local/database.dart';
import '../../../data/local/tables/family_members_table.dart';

/// Who this phone reminds about tasks — its **person** (see
/// docs/architecture/family-assigned-task-reminders.md). Always the member
/// linked to the signed-in account, never the acting/switched profile.
sealed class ReminderPerson {
  const ReminderPerson();
}

/// Not known yet (sign-in or the family still loading at start-up):
/// reminders are left exactly as they are until it is.
class PersonUnknown extends ReminderPerson {
  const PersonUnknown();
  @override
  bool operator ==(Object other) => other is PersonUnknown;
  @override
  int get hashCode => 1;
}

/// A cloud-linked family with nobody signed in here (or an account with no
/// profile in this family): this phone rings for no task.
class PersonNone extends ReminderPerson {
  const PersonNone();
  @override
  bool operator ==(Object other) => other is PersonNone;
  @override
  int get hashCode => 2;
}

/// A family kept only on this phone (no account linked anywhere): every
/// task rings here, as before.
class PersonAllLocal extends ReminderPerson {
  const PersonAllLocal();
  @override
  bool operator ==(Object other) => other is PersonAllLocal;
  @override
  int get hashCode => 3;
}

/// The member linked to the account signed in on this phone.
class PersonMember extends ReminderPerson {
  const PersonMember(this.memberId);
  final String memberId;
  @override
  bool operator ==(Object other) => other is PersonMember && other.memberId == memberId;
  @override
  int get hashCode => memberId.hashCode;
}

/// Why a task's reminder goes where it goes.
enum RecipientKind {
  /// The assignee, who has their own linked account.
  assignee,

  /// The creator — the task is unassigned, or assigned to a child without
  /// a linked account (falls back to the family Owner when the creator
  /// has no linked account either).
  creator,

  /// Assigned to an adult whose profile isn't linked to an account:
  /// **nobody** is reminded (no silent fallback) and *My reminders* warns.
  unlinkedAdult,

  /// No reminder: completed, deleted, or no one linked to send it to.
  nobody,
}

class TaskRecipient {
  const TaskRecipient(this.kind, [this.memberId]);
  final RecipientKind kind;

  /// The member reminded ([RecipientKind.assignee]/[RecipientKind.creator]),
  /// or the unlinked assignee ([RecipientKind.unlinkedAdult]).
  final String? memberId;

  @override
  bool operator ==(Object other) => other is TaskRecipient && other.kind == kind && other.memberId == memberId;
  @override
  int get hashCode => Object.hash(kind, memberId);
  @override
  String toString() => 'TaskRecipient($kind, $memberId)';
}

/// The one rule for whose phone reminds about [task] — used by the
/// scheduler and by *My reminders*, so what's listed is what rings.
///
/// - assignee with a linked account (any role — a V3 child with their own
///   device included) → the assignee;
/// - assignee who is a Child without a linked account → the creator;
/// - assignee who is an adult without a linked account → nobody, flagged;
/// - unassigned (or an assignee no longer in the family) → the creator.
///
/// "The creator" means `createdByMemberId` when that profile is linked,
/// else the family Owner when linked (tasks from before authorship was
/// recorded, or created while switched to another profile), else nobody.
TaskRecipient taskRecipient(Task task, Map<String, FamilyMember> membersById) {
  if (task.deletedAt != null || task.isCompleted) return const TaskRecipient(RecipientKind.nobody);
  final assignee = task.assigneeId == null ? null : membersById[task.assigneeId];
  if (assignee != null && assignee.deletedAt == null) {
    if (assignee.linkedUid != null) return TaskRecipient(RecipientKind.assignee, assignee.id);
    if (assignee.role != FamilyRole.child) return TaskRecipient(RecipientKind.unlinkedAdult, assignee.id);
  }
  final creatorId = _linkedCreator(task, membersById);
  return creatorId == null
      ? const TaskRecipient(RecipientKind.nobody)
      : TaskRecipient(RecipientKind.creator, creatorId);
}

String? _linkedCreator(Task task, Map<String, FamilyMember> membersById) {
  final creator = task.createdByMemberId == null ? null : membersById[task.createdByMemberId];
  if (creator != null && creator.deletedAt == null && creator.linkedUid != null) return creator.id;
  for (final m in membersById.values) {
    if (m.role == FamilyRole.owner && m.deletedAt == null && m.linkedUid != null) return m.id;
  }
  return null;
}

/// Whether [task]'s reminder belongs on this phone. False while [person]
/// is unknown — callers leave reminders untouched in that case.
bool remindsOnThisPhone(Task task, Map<String, FamilyMember> membersById, ReminderPerson person) {
  if (task.deletedAt != null || task.isCompleted) return false;
  return switch (person) {
    PersonAllLocal() => true,
    PersonMember(:final memberId) => () {
        final r = taskRecipient(task, membersById);
        return (r.kind == RecipientKind.assignee || r.kind == RecipientKind.creator) && r.memberId == memberId;
      }(),
    PersonNone() || PersonUnknown() => false,
  };
}

/// Works out this phone's person from the sign-in state and the family's
/// members. [authLoaded]/[familyLoaded] false → [PersonUnknown].
ReminderPerson resolveReminderPerson({
  required bool authLoaded,
  required bool familyLoaded,
  required String? signedInUid,
  required Iterable<FamilyMember> members,
  required bool familyLinkedToCloud,
}) {
  if (!authLoaded || !familyLoaded) return const PersonUnknown();
  final live = members.where((m) => m.deletedAt == null);
  final anyLinked = live.any((m) => m.linkedUid != null);
  if (!familyLinkedToCloud && !anyLinked) return const PersonAllLocal();
  if (signedInUid == null) return const PersonNone();
  final me = live.where((m) => m.linkedUid == signedInUid).firstOrNull;
  return me == null ? const PersonNone() : PersonMember(me.id);
}
