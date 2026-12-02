/// The dates a task's due-date picker offers.
///
/// - A **new** task can't be dated in the past: it would be overdue the
///   moment it's created (raised on the family phones, 2026-11-19).
/// - An **existing** task may keep or be given a past date (to correct
///   it), up to a year back — or further, if its date already is.
///
/// [initial] always lies within [first]..[last], which the date picker
/// requires (it fails otherwise).
typedef TaskDateRange = ({DateTime first, DateTime initial, DateTime last});

TaskDateRange taskDateRange({
  required bool isNewTask,
  DateTime? current,
  DateTime? now,
}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final last = DateTime(today.year + 3, today.month, today.day);
  var first = isNewTask
      ? today
      : DateTime(today.year - 1, today.month, today.day);
  if (!isNewTask && current != null && current.isBefore(first)) {
    first = DateTime(current.year, current.month, current.day);
  }
  var initial = current ?? today;
  if (initial.isBefore(first)) initial = first;
  if (initial.isAfter(last)) initial = last;
  return (first: first, initial: initial, last: last);
}
