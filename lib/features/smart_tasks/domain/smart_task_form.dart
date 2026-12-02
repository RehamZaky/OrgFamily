import '../../../data/local/tables/events_table.dart';
import '../call/call_task.dart';
import '../../../data/local/tables/tasks_table.dart';
import '../../tasks/domain/default_reminder.dart';
import '../parser/parse_context.dart';
import '../parser/smart_task_draft.dart';
import '../parser/validation.dart';

/// Where the confirmation saves: the task list, or the calendar (one item
/// either way — never both).
enum SmartDestination { task, event }

/// The fields `EventRepository.addEvent` needs. Events have no all-day
/// form and no own reminder (the phone's event reminder setting applies).
class SmartEventSave {
  const SmartEventSave({required this.title, required this.startAt, this.endAt, required this.category});
  final String title;
  final DateTime startAt;
  final DateTime? endAt;
  final EventCategory category;
}

enum ReminderMode {
  /// The phone's "default task reminder" setting, as manual tasks get.
  asDefault,
  none,
  before,
  at,
}

/// The fields `TaskRepository.addTask` needs.
class SmartTaskSave {
  const SmartTaskSave({
    required this.title,
    required this.dueDate,
    required this.dueTimeMinutes,
    required this.category,
    required this.priority,
    this.description,
    required this.reminderType,
    required this.reminderOffsetMinutes,
    required this.reminderAt,
  });
  final String title;
  final DateTime? dueDate;
  final int? dueTimeMinutes;
  final TaskCategory category;
  final TaskPriority priority;

  /// The task's notes: a call task's call line (Phase 2), else null.
  final String? description;
  final TaskReminderType reminderType;
  final int? reminderOffsetMinutes;
  final DateTime? reminderAt;
}

/// The editable state of a Smart Task confirmation. Starts from what the
/// parser understood; every edit re-runs [validate]. Pure Dart, so the
/// rules ("Confirm stays disabled until…") are unit-testable.
///
/// Phase 1 saves a **one-time task only**: a recognised repeat must be
/// acknowledged ([recurrenceAcknowledged]) and is never saved.
class SmartTaskForm {
  SmartTaskForm.fromDraft(SmartTaskDraft d, {required this.id, this.assigneeId, bool eventsAllowed = true})
      : originalText = d.originalText,
        destination = d.suggestsEvent && eventsAllowed ? SmartDestination.event : SmartDestination.task,
        kind = d.kind,
        title = d.title,
        date = d.date,
        suggestedDateIfPast = d.suggestedDateIfPast,
        _dateConflict = d.has(SmartIssueType.conflictingDates),
        _dateVague = d.has(SmartIssueType.vagueDate),
        _dateInvalid = d.has(SmartIssueType.invalidDate),
        timeMinutes = d.timeMinutes,
        timeCandidates = d.timeCandidates,
        _timeConflict = d.has(SmartIssueType.conflictingTimes),
        partOfDay = d.timeMinutes == null && d.timeCandidates.isEmpty ? d.partOfDay : null,
        reminderMode = d.reminderOffsetMinutes != null
            ? ReminderMode.before
            : (d.reminderTimeMinutes != null || d.reminderTimeCandidates.isNotEmpty)
                ? ReminderMode.at
                : ReminderMode.asDefault,
        reminderBefore = d.reminderOffsetMinutes,
        reminderAt = d.reminderTimeMinutes,
        reminderAtCandidates = d.reminderTimeCandidates,
        recurrence = d.recurrence,
        callNumbers = CallTask.extractPhones(d.originalText),
        priority = TaskPriority.values.byName(d.priority.name) {
    if (kind == SmartTaskKind.call && !isEvent) setCall(true);
  }

  /// The new task's id — generated once per confirmation and reused for
  /// every save attempt, so a retry can never create a second task.
  final String id;
  final String originalText;
  SmartTaskKind kind;
  String title;
  String? assigneeId;

  LocalDate? date;
  final LocalDate? suggestedDateIfPast;
  bool _dateConflict;
  bool _dateVague;
  bool _dateInvalid;

  int? timeMinutes;
  List<int> timeCandidates;
  bool _timeConflict;
  PartOfDay? partOfDay;

  /// For a wall time that happens twice (clocks go back): the instant
  /// chosen, in milliseconds since epoch.
  int? dstInstantMs;

  ReminderMode reminderMode;
  int? reminderBefore;
  int? reminderAt;
  List<int> reminderAtCandidates;

  final RecognizedRecurrence? recurrence;
  bool recurrenceAcknowledged = false;

  /// Phone numbers typed in the text (normalised for dialling).
  final List<String> callNumbers;

  /// A call task (Phase 2): saved with a call line in its notes holding
  /// [callNumbers], which move out of the title. Recognised from a call
  /// verb, or chosen in the confirmation. A number alone never sets it.
  bool isCall = false;

  /// Turns call on (numbers move from the title into the call line) or off
  /// (they go back into the title, so nothing typed is lost).
  void setCall(bool on) {
    if (on == isCall) return;
    isCall = on;
    if (callNumbers.isEmpty) return;
    if (on) {
      title = CallTask.withoutPhones(title);
    } else {
      final missing = [
        for (final n in callNumbers)
          if (!CallTask.extractPhones(title).map(CallTask.sameNumberKey).contains(CallTask.sameNumberKey(n))) n,
      ];
      if (missing.isNotEmpty) title = '${title.trim()} ${missing.join(' ')}'.trim();
    }
  }

  /// The notes a call task is saved with; null for other tasks.
  String? callNotes({required String label}) =>
      isCall ? CallTask.withCallLine(null, numbers: callNumbers, label: label) : null;

  TaskPriority priority;

  SmartDestination destination;
  bool get isEvent => destination == SmartDestination.event;

  /// An event's optional end time, on the same day.
  int? endMinutes;

  void setDate(LocalDate d) {
    date = d;
    _dateConflict = false;
    _dateVague = false;
    _dateInvalid = false;
    dstInstantMs = null;
  }

  void setTime(int? minutes) {
    timeMinutes = minutes;
    timeCandidates = const [];
    _timeConflict = false;
    partOfDay = null;
    dstInstantMs = null;
    if (minutes == null && reminderMode == ReminderMode.before) reminderMode = ReminderMode.asDefault;
  }

  void setReminderBefore(int minutes) {
    reminderMode = ReminderMode.before;
    reminderBefore = minutes;
  }

  void setReminderAt(int minutes) {
    reminderMode = ReminderMode.at;
    reminderAt = minutes;
    reminderAtCandidates = const [];
  }

  void setReminderMode(ReminderMode mode) => reminderMode = mode;

  /// The date the task will have: the one set, or — for a time without a
  /// date — today if still ahead, else tomorrow; otherwise today (as the
  /// manual quick-add does), shown explicitly in the confirmation.
  LocalDate effectiveDate(ParseContext ctx) =>
      date ?? (timeMinutes != null ? implicitDateFor(timeMinutes!, ctx) : ctx.today);

  /// The wall time's two instants when it happens twice on that day.
  List<DateTime> repeatedInstants(ParseContext ctx) {
    if (timeMinutes == null) return const [];
    final c = checkLocalTime(ctx.location, effectiveDate(ctx), timeMinutes!);
    return c.status == LocalTimeStatus.repeated ? c.instants : const [];
  }

  List<SmartIssue> validate(ParseContext ctx) {
    final out = <SmartIssueType>[];
    final unresolvedDate = date == null;
    if (_dateConflict && unresolvedDate) out.add(SmartIssueType.conflictingDates);
    if (_dateVague && unresolvedDate) out.add(SmartIssueType.vagueDate);
    if (_dateInvalid && unresolvedDate) out.add(SmartIssueType.invalidDate);
    if (_timeConflict && timeMinutes == null) out.add(SmartIssueType.conflictingTimes);
    if (timeMinutes == null && timeCandidates.isNotEmpty) out.add(SmartIssueType.ambiguousTime);
    if (timeMinutes == null && timeCandidates.isEmpty && partOfDay != null) {
      out.add(SmartIssueType.partOfDayOnly);
    }
    // An event's reminder is the phone's event setting, so the task
    // reminder questions don't apply to it.
    if (!isEvent && reminderMode == ReminderMode.at && reminderAt == null && reminderAtCandidates.isNotEmpty) {
      out.add(SmartIssueType.ambiguousReminderTime);
    }
    // Only once no time is on the way: while AM/PM (or an hour for "in the
    // morning") is still being chosen, that question is the one to answer.
    if (!isEvent &&
        reminderMode == ReminderMode.before &&
        timeMinutes == null &&
        timeCandidates.isEmpty &&
        partOfDay == null) {
      out.add(SmartIssueType.reminderWithoutTime);
    }
    if (isEvent && timeMinutes == null && timeCandidates.isEmpty && partOfDay == null && !_timeConflict) {
      out.add(SmartIssueType.eventNeedsStartTime);
    }
    if (isEvent && endMinutes != null && timeMinutes != null && endMinutes! <= timeMinutes!) {
      out.add(SmartIssueType.endBeforeStart);
    }
    final dateKnown = !(unresolvedDate && (_dateConflict || _dateVague || _dateInvalid));
    if (dateKnown) {
      final eff = effectiveDate(ctx);
      if (isPast(eff, timeMinutes, ctx)) out.add(SmartIssueType.pastDate);
      if (timeMinutes != null) {
        final status = checkLocalTime(ctx.location, eff, timeMinutes!).status;
        if (status == LocalTimeStatus.nonexistent) out.add(SmartIssueType.nonexistentLocalTime);
        if (status == LocalTimeStatus.repeated && dstInstantMs == null) {
          out.add(SmartIssueType.repeatedLocalTime);
        }
      }
    }
    if (recurrence != null && !recurrenceAcknowledged) out.add(SmartIssueType.recurrenceNotSaved);
    return [for (final t in SmartIssueType.values) if (out.contains(t)) SmartIssue(t)];
  }

  bool canSave(ParseContext ctx) =>
      title.trim().isNotEmpty && validate(ctx).every((i) => !i.blocking);

  /// The chosen wall time as an instant (the chosen occurrence when it
  /// happens twice).
  DateTime _startInstant(ParseContext ctx) {
    final ms = dstInstantMs ??
        checkLocalTime(ctx.location, effectiveDate(ctx), timeMinutes!).instants.first.millisecondsSinceEpoch;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// What gets saved as an event. Only valid when [isEvent] and [canSave].
  SmartEventSave toEvent(ParseContext ctx) {
    final eff = effectiveDate(ctx);
    final start = _startInstant(ctx);
    DateTime? end;
    if (endMinutes != null) {
      final c = checkLocalTime(ctx.location, eff, endMinutes!);
      end = c.instants.isEmpty
          ? DateTime(eff.year, eff.month, eff.day, endMinutes! ~/ 60, endMinutes! % 60)
          : DateTime.fromMillisecondsSinceEpoch(c.instants.last.millisecondsSinceEpoch);
    }
    return SmartEventSave(
      title: title.trim(),
      startAt: start,
      endAt: end,
      category: kind == SmartTaskKind.appointment ? EventCategory.appointment : EventCategory.other,
    );
  }

  static TaskCategory categoryFor(SmartTaskKind kind) => switch (kind) {
        SmartTaskKind.shopping => TaskCategory.shopping,
        SmartTaskKind.payment => TaskCategory.finance,
        SmartTaskKind.appointment => TaskCategory.appointments,
        SmartTaskKind.call || SmartTaskKind.general => TaskCategory.other,
      };

  /// What gets saved. Only valid when [canSave]. Recurrence is never part
  /// of it in Phase 1.
  ///
  /// [reminderMode] previews another reminder choice (the sheet shows what
  /// "your setting" would give) without changing the form.
  ///
  /// [callLabel] is the word on a call task's call line ("Call", `اتصال`).
  SmartTaskSave toSave(
    ParseContext ctx, {
    required int? defaultReminderSetting,
    ReminderMode? reminderMode,
    String callLabel = 'Call',
  }) {
    final eff = effectiveDate(ctx);
    final due = timeMinutes != null ? _startInstant(ctx) : DateTime(eff.year, eff.month, eff.day);
    TaskReminderType type;
    int? offset;
    DateTime? at;
    switch (reminderMode ?? this.reminderMode) {
      case ReminderMode.asDefault:
        final d = defaultTaskReminder(defaultReminderSetting, dueTimeMinutes: timeMinutes);
        type = d.type;
        offset = d.offsetMinutes;
      case ReminderMode.none:
        type = TaskReminderType.none;
      case ReminderMode.before:
        type = TaskReminderType.offset;
        offset = reminderBefore;
      case ReminderMode.at:
        type = TaskReminderType.custom;
        at = DateTime(eff.year, eff.month, eff.day, reminderAt! ~/ 60, reminderAt! % 60);
    }
    return SmartTaskSave(
      title: title.trim(),
      dueDate: due,
      dueTimeMinutes: timeMinutes,
      category: categoryFor(kind),
      priority: priority,
      description: callNotes(label: callLabel),
      reminderType: type,
      reminderOffsetMinutes: offset,
      reminderAt: at,
    );
  }
}

/// The reminder chosen in a Smart Task confirmation, for the full task
/// form ("Edit details"); null = the phone's default setting (applied by
/// the form against the due time). A choice that isn't complete yet (an
/// "at" time still to be picked) also falls back to the default.
({TaskReminderType type, int? offsetMinutes, DateTime? at})? smartReminderForEditor(
  SmartTaskForm form, {
  required DateTime date,
}) {
  switch (form.reminderMode) {
    case ReminderMode.asDefault:
      return null;
    case ReminderMode.none:
      return (type: TaskReminderType.none, offsetMinutes: null, at: null);
    case ReminderMode.before:
      final before = form.reminderBefore;
      return before == null ? null : (type: TaskReminderType.offset, offsetMinutes: before, at: null);
    case ReminderMode.at:
      final at = form.reminderAt;
      return at == null
          ? null
          : (type: TaskReminderType.custom, offsetMinutes: null, at: DateTime(date.year, date.month, date.day, at ~/ 60, at % 60));
  }
}
