import '../../core/notifications/notification_service.dart';
import '../../data/local/database.dart';
import '../../l10n/app_localizations.dart';
import '../family/daily_responsibility_reminders.dart';
import '../tasks/domain/reminder_recipient.dart';
import '../tasks/domain/task_status_calculator.dart';

/// What a planned reminder is for — also what opens when it's tapped.
enum PlannedReminderKind { task, event, responsibilities }

/// One notification this phone has planned (V2.3, My reminders).
class PlannedReminder {
  const PlannedReminder({
    required this.kind,
    required this.entityId,
    required this.title,
    required this.at,
    required this.memberIds,
    required this.isMine,
    this.body,
  });

  final PlannedReminderKind kind;

  /// The task or event id; for the daily responsibilities reminder, its
  /// day's slot (one notification id per slot, see `NotificationService`).
  final String entityId;
  final String title;
  final String? body;
  final DateTime at;

  /// Who it concerns: the task's assignee, the event's members — empty for
  /// an unassigned task or a whole-family event.
  final List<String> memberIds;

  /// Shown under "Mine": the phone owner's own, or the whole family's.
  final bool isMine;
}

/// Everything [planPhoneReminders] needs, read from the database and this
/// phone's settings.
class PhoneReminderInputs {
  const PhoneReminderInputs({
    required this.ownerId,
    required this.tasks,
    required this.events,
    required this.eventMembers,
    required this.eventMinutesBefore,
    required this.dailyAtMinutes,
    required this.ownerResponsibilities,
    required this.schoolDays,
    this.person = const PersonAllLocal(),
    this.members = const {},
  });

  /// The phone's own person — the signed-in adult's linked profile (see
  /// `reminderOwnerProvider`), never the acting profile.
  final String? ownerId;
  final List<Task> tasks;
  final List<Event> events;

  /// Event id → member ids (see `EventRepository.watchAllEventMembers`).
  final Map<String, List<String>> eventMembers;

  /// This phone's "event reminder" setting; null = none.
  final int? eventMinutesBefore;

  /// The owner's daily responsibilities reminder time; null = off.
  final int? dailyAtMinutes;
  final List<Responsibility> ownerResponsibilities;
  final Set<int> schoolDays;

  /// Whose task reminders ring on this phone (family assigned reminders) —
  /// the same rule the scheduler uses, so only those tasks are listed.
  final ReminderPerson person;
  final Map<String, FamilyMember> members;
}

/// The reminders this phone will ring for, from now until the end of the
/// [days]-th day (today counts as the first), soonest first.
///
/// Built from the same rules that schedule them — [taskNotificationAt],
/// [eventNotificationAt] and [planDailyResponsibilityReminders] — over the
/// same records: every task and event in the family (each phone schedules
/// them all), and the owner's daily reminder. A time already past is
/// skipped, as `NotificationService` never schedules one. A notification
/// is addressed by its entity (or slot), so each appears at most once.
List<PlannedReminder> planPhoneReminders(
  PhoneReminderInputs inputs, {
  required DateTime now,
  required AppLocalizations l10n,
  int days = 7,
}) {
  final end = DateTime(now.year, now.month, now.day + days);
  bool inWindow(DateTime? at) => at != null && at.isAfter(now) && at.isBefore(end);
  final owner = inputs.ownerId;
  final byKey = <(PlannedReminderKind, String), PlannedReminder>{};
  void add(PlannedReminder r) => byKey.putIfAbsent((r.kind, r.entityId), () => r);

  for (final t in inputs.tasks) {
    // Only tasks whose reminder belongs on this phone (taskRecipient).
    if (!remindsOnThisPhone(t, inputs.members, inputs.person)) continue;
    final at = taskNotificationAt(TaskReminderInput.fromTask(t));
    if (!inWindow(at)) continue;
    add(PlannedReminder(
      kind: PlannedReminderKind.task,
      entityId: t.id,
      title: t.title,
      at: at!,
      memberIds: [?t.assigneeId],
      // A family kept on one phone rings for everyone's tasks: Mine is the
      // owner's and the unassigned. Otherwise every task listed is this
      // phone's person's.
      isMine: inputs.person is! PersonAllLocal || t.assigneeId == null || t.assigneeId == owner,
    ));
  }

  for (final e in inputs.events) {
    if (e.deletedAt != null) continue;
    final at = eventNotificationAt(e.startAt, inputs.eventMinutesBefore);
    if (!inWindow(at)) continue;
    final members = inputs.eventMembers[e.id] ?? const <String>[];
    add(PlannedReminder(
      kind: PlannedReminderKind.event,
      entityId: e.id,
      title: e.title,
      at: at!,
      memberIds: members,
      // No members = a whole-family event; otherwise one the owner is in.
      isMine: members.isEmpty || members.contains(owner),
    ));
  }

  final dailyAt = inputs.dailyAtMinutes;
  if (owner != null && dailyAt != null) {
    for (final plan in planDailyResponsibilityReminders(
      now: now,
      atMinutes: dailyAt,
      responsibilities: inputs.ownerResponsibilities,
      schoolDays: inputs.schoolDays,
      l10n: l10n,
      days: days,
    )) {
      add(PlannedReminder(
        kind: PlannedReminderKind.responsibilities,
        entityId: '${plan.slot}',
        title: l10n.homeMyResponsibilities,
        body: plan.body,
        at: plan.at,
        memberIds: [owner],
        isMine: true,
      ));
    }
  }

  return byKey.values.toList()
    ..sort((a, b) {
      final byTime = a.at.compareTo(b.at);
      return byTime != 0 ? byTime : a.title.compareTo(b.title);
    });
}

/// Whether this phone has any reminder still ahead that would ring here —
/// the 7-day plan, or a task/event reminder further out. Missed, past,
/// completed and deleted ones don't count (the precise-reminders card).
bool hasUpcomingPhoneReminders(
  PhoneReminderInputs inputs, {
  required DateTime now,
  required AppLocalizations l10n,
}) {
  if (planPhoneReminders(inputs, now: now, l10n: l10n).isNotEmpty) return true;
  bool ahead(DateTime? at) => at != null && at.isAfter(now);
  return inputs.tasks.any((t) =>
          remindsOnThisPhone(t, inputs.members, inputs.person) &&
          ahead(taskNotificationAt(TaskReminderInput.fromTask(t)))) ||
      inputs.events.any((e) => e.deletedAt == null && ahead(eventNotificationAt(e.startAt, inputs.eventMinutesBefore)));
}

/// [reminders] (already in time order) in one group per local day, in
/// order — the screen labels each day Today / Tomorrow / weekday.
List<(DateTime day, List<PlannedReminder> reminders)> groupRemindersByDay(
  List<PlannedReminder> reminders,
) {
  final groups = <(DateTime, List<PlannedReminder>)>[];
  for (final r in reminders) {
    final day = DateTime(r.at.year, r.at.month, r.at.day);
    if (groups.isEmpty || groups.last.$1 != day) groups.add((day, []));
    groups.last.$2.add(r);
  }
  return groups;
}

/// Task reminders this phone's person should have had in the last [days]
/// days whose time passed while the task is still open — e.g. assigned on
/// another phone and synced here too late to ring. Listed in *My
/// reminders*, never fired late. Newest first.
List<PlannedReminder> missedTaskReminders(PhoneReminderInputs inputs, {required DateTime now, int days = 7}) {
  final from = now.subtract(Duration(days: days));
  final out = <PlannedReminder>[
    for (final t in inputs.tasks)
      if (remindsOnThisPhone(t, inputs.members, inputs.person))
        if (taskNotificationAt(TaskReminderInput.fromTask(t)) case final at?)
          if (at.isBefore(now) && !at.isBefore(from))
            PlannedReminder(
              kind: PlannedReminderKind.task,
              entityId: t.id,
              title: t.title,
              at: at,
              memberIds: [?t.assigneeId],
              isMine: true,
            ),
  ];
  out.sort((a, b) => b.at.compareTo(a.at));
  return out;
}

/// Adults with open, reminded tasks assigned to them who have no linked
/// account — their reminders ring on no phone (no silent fallback to the
/// creator). Names, sorted; empty for a family kept on one phone.
List<String> unlinkedAssigneeNames(PhoneReminderInputs inputs) {
  if (inputs.person is PersonAllLocal) return const [];
  final names = <String>{};
  for (final t in inputs.tasks) {
    final r = taskRecipient(t, inputs.members);
    if (r.kind != RecipientKind.unlinkedAdult) continue;
    if (taskNotificationAt(TaskReminderInput.fromTask(t)) == null) continue;
    final name = inputs.members[r.memberId]?.name;
    if (name != null) names.add(name);
  }
  return names.toList()..sort();
}
