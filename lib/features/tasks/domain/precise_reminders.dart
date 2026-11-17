/// Precise (exact-alarm) reminders — docs/architecture/exact-alarm-reminders.md.
library;

/// What a reading of the phone's precise-alarm capability calls for.
enum PreciseReminderStep {
  /// Same as the mode reminders were last rebuilt in: nothing to do.
  none,

  /// First reading on this install (nothing recorded yet): remember it.
  /// Not treated as a change — start-up's normal passes (the task
  /// reconciler's full pass, the daily reminder re-plan) already schedule
  /// in the current mode.
  record,

  /// Access was granted or revoked since the last reading: remember it and
  /// rebuild every future task, event and daily reminder in the new mode.
  reschedule,
}

/// [lastKnown]: the capability last recorded on this install (null = never).
PreciseReminderStep preciseReminderStep({required bool? lastKnown, required bool now}) {
  if (lastKnown == null) return PreciseReminderStep.record;
  return now == lastKnown ? PreciseReminderStep.none : PreciseReminderStep.reschedule;
}

/// Applies [preciseReminderStep]: records the new value before
/// re-scheduling (so a second reading during the rebuild sees no change)
/// and returns whether it re-scheduled. Never asks for any permission.
Future<bool> applyPreciseReminderChanges({
  required bool now,
  required bool? lastKnown,
  required void Function(bool) remember,
  required Future<void> Function() rescheduleAll,
}) async {
  switch (preciseReminderStep(lastKnown: lastKnown, now: now)) {
    case PreciseReminderStep.none:
      return false;
    case PreciseReminderStep.record:
      remember(now);
      return false;
    case PreciseReminderStep.reschedule:
      remember(now);
      await rescheduleAll();
      return true;
  }
}

/// Whether *My reminders* offers **Enable precise reminders**: only when the
/// phone can tell (Android), precise access is off, and this phone has
/// upcoming reminders that would ring here ([hasUpcomingReminders] — not
/// missed, completed or past ones). Nothing is requested until it's tapped.
bool showPreciseRemindersCard({required bool? exactAllowed, required bool hasUpcomingReminders}) =>
    exactAllowed == false && hasUpcomingReminders;
