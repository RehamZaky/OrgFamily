import 'package:drift/drift.dart';

import 'family_members_table.dart';

enum TaskPriority { low, normal, high, urgent }

enum TaskRecurrence { none, daily, weekly, monthly }

/// How a task's reminder notification time relates to its due date/time —
/// see [Tasks.reminderType]/[Tasks.reminderOffsetMinutes]/[Tasks.reminderAt]
/// and `task_status_calculator.dart`'s `taskReminderNotifyAt`.
enum TaskReminderType { dueTime, offset, custom, none }

enum TaskCategory {
  home,
  shopping,
  finance,
  school,
  car,
  chores,
  family,
  events,
  appointments,
  errands,
  work,
  other,
}

class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  /// Minutes since midnight, only when the user explicitly picked a time —
  /// null means "date only". Distinct from [dueDate] just being midnight,
  /// which would otherwise be ambiguous with a genuinely-chosen midnight
  /// deadline. Kept in sync with [dueDate]'s own time-of-day when set, so
  /// existing date-grouping/sorting code can keep reading [dueDate] as-is;
  /// this only exists for the overdue calculator and UI to tell "due
  /// exactly at 6pm" apart from "due sometime today".
  IntColumn get dueTimeMinutes => integer().nullable()();
  IntColumn get priority =>
      intEnum<TaskPriority>().withDefault(const Constant(1))();
  IntColumn get category =>
      intEnum<TaskCategory>().withDefault(const Constant(11))();
  TextColumn get assigneeId =>
      text().nullable().references(FamilyMembers, #id)();
  /// Who created this task — set once at insert and never touched again,
  /// regardless of who edits, reschedules, or completes it afterward. Used
  /// to decide who's allowed to delete it (see canDeleteTask): the
  /// assignee can complete or reschedule their own task, but shouldn't be
  /// able to make someone else's task disappear entirely.
  TextColumn get createdByMemberId =>
      text().nullable().references(FamilyMembers, #id)();
  /// The signed-in *account* (Firebase uid) that created this task — the
  /// server-verifiable twin of [createdByMemberId] (a profile the phone
  /// picks freely). Set once at insert and never changed, except by the
  /// Owner's one-time backfill of older tasks. Null for a family that
  /// doesn't sync, and for older tasks until the backfill fills them in.
  /// `firestore.rules` checks it on create and uses it for "the creator may
  /// edit/delete" (see docs/security/P0-remediation-plan.md, Option A).
  TextColumn get createdByUid => text().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  /// Who last marked this task done — cleared back to null if it's
  /// un-completed, mirroring [completedAt]. For the family activity feed
  /// ("Ahmed completed Buy groceries"), distinct from [assigneeId] since
  /// completion doesn't require being the assignee.
  TextColumn get completedByMemberId =>
      text().nullable().references(FamilyMembers, #id)();
  IntColumn get recurrence =>
      intEnum<TaskRecurrence>().withDefault(const Constant(0))();
  /// Defaults to [TaskReminderType.dueTime] — an existing task with no
  /// reminder configured (every row from before this column existed)
  /// notifies at its due time, exactly as it always did.
  IntColumn get reminderType =>
      intEnum<TaskReminderType>().withDefault(const Constant(0))();
  /// Only meaningful when [reminderType] is [TaskReminderType.offset]:
  /// minutes before the due moment to notify (15/30/60/1440, ...).
  IntColumn get reminderOffsetMinutes => integer().nullable()();
  /// Only meaningful when [reminderType] is [TaskReminderType.custom]: the
  /// exact moment to notify, independent of the due date entirely.
  DateTimeColumn get reminderAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  /// Soft-delete tombstone for Firestore sync — see `docs/architecture.md`
  /// "Firestore sync". Null means active; sync propagates the tombstone
  /// instead of a hard Firestore delete, since "missing remotely" can't
  /// otherwise be told apart from "never uploaded" during reconciliation.
  /// `deleteTask` sets this instead of removing the row; every `watchAll`/
  /// `getById` filters it out so the UI is unaffected.
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
