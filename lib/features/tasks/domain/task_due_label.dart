import '../../../core/utils/date_format_x.dart';
import '../../../data/local/database.dart';

/// A task's due label for lists and details: "Today • 6:00 PM".
///
/// The time comes from the task's separate due time (`dueTimeMinutes`) —
/// never from the clock part of `dueDate`, which the task form stores as
/// midnight (so it used to read "12:00 AM"). A date-only task shows the day
/// alone. Null when the task has no due date.
String? taskDueLabel(Task task) {
  final date = task.dueDate;
  if (date == null) return null;
  final minutes = task.dueTimeMinutes;
  return minutes == null ? date.relativeDay : '${date.relativeDay} • ${minutes.timeOfDayLabel}';
}
