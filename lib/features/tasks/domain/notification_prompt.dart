import 'reminder_recipient.dart';

/// Whether to show the one-time "notifications are off" prompt (family
/// assigned reminders): only in the foreground, only for a signed-in
/// person with task reminders that should ring on this phone, only when
/// notifications are off, and only once per person per phone.
///
/// The checks run cheapest first; [ownUpcomingCount] and
/// [notificationsEnabled] are only asked when still needed.
Future<bool> shouldPromptForNotifications({
  required bool inForeground,
  required ReminderPerson person,
  required bool Function(String memberId) alreadyShown,
  required Future<int> Function() ownUpcomingCount,
  required Future<bool?> Function() notificationsEnabled,
}) async {
  if (!inForeground) return false;
  if (person is! PersonMember) return false;
  if (alreadyShown(person.memberId)) return false;
  if (await ownUpcomingCount() == 0) return false;
  return await notificationsEnabled() == false;
}
