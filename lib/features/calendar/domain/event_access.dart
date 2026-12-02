import '../../../data/local/database.dart';
import '../../tasks/domain/task_access.dart';

/// Who may change or delete (mark deleted / restore) an event: the Owner
/// account or the account that created it. Every member may view events.
/// Mirrors the events rules in firestore.rules (release audit finding D,
/// 2026-11-23). An event with no [Event.createdByUid] (made before
/// creators were recorded) is the Owner's to change.
///
/// [account] null means the family doesn't sync, so no server checks
/// apply and only the profile rules (manageCalendar) do.
bool accountMayChangeEvent(Event event, TaskAccount? account) {
  if (account == null || account.isOwner) return true;
  return event.createdByUid != null && event.createdByUid == account.uid;
}
