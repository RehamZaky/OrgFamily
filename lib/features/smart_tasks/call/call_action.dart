import '../../../data/local/database.dart';
import '../../../data/providers.dart';
import 'call_task.dart';

/// What a tap on a reminder's **Call** action should do. The notification
/// may be stale (scheduled hours ago, the app since closed), so the task is
/// reloaded and checked first.
sealed class CallActionDecision {
  const CallActionDecision();
}

/// The task was deleted (or never existed on this phone).
class CallTaskGone extends CallActionDecision {
  const CallTaskGone();
}

/// The signed-in account has been refused by this family (its grant was
/// revoked, or it never had one): nothing of the family's is opened.
class CallNotAllowed extends CallActionDecision {
  const CallNotAllowed();
}

/// The task exists but is no longer a call task: open it instead.
class CallOpenTask extends CallActionDecision {
  const CallOpenTask(this.task);
  final Task task;
}

/// Open the dialer: with the number, empty when [numbers] is empty, or
/// after the person picks one when there are several.
class CallDial extends CallActionDecision {
  const CallDial(this.numbers);
  final List<String> numbers;
}

/// Decides the Call action for [taskId]. [loadTask] reads the live task
/// (deleted tasks come back null); [access] is this account's standing with
/// the family. A family kept only on this phone (`CloudAccess.none`) and a
/// verified member are both allowed — the local data is theirs.
Future<CallActionDecision> decideCallAction({
  required String taskId,
  required Future<Task?> Function(String id) loadTask,
  required CloudAccess access,
}) async {
  if (access == CloudAccess.notMember) return const CallNotAllowed();
  final task = await loadTask(taskId);
  if (task == null || task.deletedAt != null) return const CallTaskGone();
  if (!CallTask.isCallTask(task.title, task.description)) return CallOpenTask(task);
  return CallDial(CallTask.numbersToDial(task.title, task.description));
}
