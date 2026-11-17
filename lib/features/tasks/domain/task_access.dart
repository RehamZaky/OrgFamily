import '../../../data/local/database.dart';
import '../../../data/local/tables/family_members_table.dart';

/// The signed-in account as the server sees it — the only identity
/// `firestore.rules` can check. Null when the family doesn't sync (no
/// server is involved, so only the profile rules apply).
class TaskAccount {
  const TaskAccount({required this.uid, required this.isOwner});

  final String uid;

  /// Whether [uid] is the family's `ownerUid` (immutable server-side).
  final bool isOwner;
}

/// Who may change a task's content (title, notes, dates, assignee,
/// reminders, priority…): the Owner, the task's creator, or its assignee.
/// Ticking it done/not done is NOT an edit — any member may do that, subject
/// to the role matrix (see TaskRepository.setCompleted). Decided 2026-11-15,
/// docs/security/P0-remediation-plan.md.
///
/// Two halves, both required:
/// - [profileMayEditTask]: the profile the app is acting as.
/// - [accountMayEditTask]: the signed-in account, mirroring the rules.
bool canEditTask(
  Task task, {
  required FamilyRole role,
  required String? actingMemberId,
  required TaskAccount? account,
  required String? assigneeLinkedUid,
}) =>
    profileMayEditTask(task, role, actingMemberId) &&
    accountMayEditTask(task, account, assigneeLinkedUid: assigneeLinkedUid);

bool profileMayEditTask(Task task, FamilyRole role, String? actingMemberId) {
  if (role == FamilyRole.owner) return true;
  if (actingMemberId == null) return false;
  return task.createdByMemberId == actingMemberId || task.assigneeId == actingMemberId;
}

/// Mirrors the tasks `allow update` rule for content changes. An older task
/// with no [Task.createdByUid] (not backfilled) is editable only by the
/// Owner or its assignee's account.
bool accountMayEditTask(Task task, TaskAccount? account, {required String? assigneeLinkedUid}) {
  if (account == null || account.isOwner) return true;
  if (task.createdByUid != null && task.createdByUid == account.uid) return true;
  return assigneeLinkedUid != null && assigneeLinkedUid == account.uid;
}

/// Mirrors the rules' delete check (setting or clearing `deletedAt`): the
/// Owner account or the creating account. Combined with the profile check
/// `canDeleteTask` in task_status_calculator.dart.
bool accountMayDeleteTask(Task task, TaskAccount? account) {
  if (account == null || account.isOwner) return true;
  return task.createdByUid != null && task.createdByUid == account.uid;
}

/// The creating account to record on a new task. [inherited] is a recurring
/// series' creator, kept for the next occurrence when the server can verify
/// it — the current account, or the account linked to the task's creator
/// profile ([creatorLinkedUid]); otherwise the current account.
String? createdByUidFor(TaskAccount? account, {String? inherited, String? creatorLinkedUid}) {
  if (account == null) return inherited;
  if (inherited != null && (inherited == account.uid || inherited == creatorLinkedUid)) {
    return inherited;
  }
  return account.uid;
}
