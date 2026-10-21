import 'parse_context.dart';

/// What kind of task the text describes. Maps onto the existing
/// `TaskCategory` when saved (see `SmartTaskForm.category`).
enum SmartTaskKind { general, call, shopping, appointment, payment }

/// Broad parts of the day. Used to turn "5" into 05:00 or 17:00, and on
/// their own ("in the morning", `الصبح`) to mean "a time is still needed".
enum PartOfDay { morning, noon, afternoon, evening, night }

enum RecurrenceKind { daily, weekly, monthly, unsupported }

/// A repeat the text asked for. **Phase 1 never saves it**: the
/// confirmation asks the person to acknowledge that only a one-time task
/// is saved.
class RecognizedRecurrence {
  const RecognizedRecurrence(this.kind, {this.weekday, this.dayOfMonth, required this.phrase});
  final RecurrenceKind kind;

  /// 1 = Monday … 7 = Sunday, for weekly repeats on a named day.
  final int? weekday;

  /// For monthly repeats on a stated day ("on the 5th", `يوم ٥`).
  final int? dayOfMonth;

  /// The words that expressed it, as typed.
  final String phrase;

  @override
  bool operator ==(Object other) =>
      other is RecognizedRecurrence &&
      other.kind == kind &&
      other.weekday == weekday &&
      other.dayOfMonth == dayOfMonth;

  @override
  int get hashCode => Object.hash(kind, weekday, dayOfMonth);

  @override
  String toString() => 'Recurrence($kind, weekday: $weekday, day: $dayOfMonth)';
}

enum SpanKind { action, date, time, reminder, recurrence, phone, priority }

/// Same order and names as the task model's priority, which the parser
/// doesn't import (it stays pure Dart).
enum SmartPriority { low, normal, high, urgent }

/// A part of the original text the parser understood.
class RecognizedSpan {
  const RecognizedSpan(this.kind, this.start, this.end);
  final SpanKind kind;
  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      other is RecognizedSpan && other.kind == kind && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(kind, start, end);

  @override
  String toString() => 'Span($kind, $start-$end)';
}

enum SmartIssueType {
  // ── Blocking: confirmation stays disabled until resolved ──
  /// An hour 1–12 with no am/pm or part of day: `timeCandidates` holds both.
  ambiguousTime,

  /// "Remind me at 7" with no am/pm: `reminderTimeCandidates` holds both.
  ambiguousReminderTime,

  /// A part of the day ("in the morning", `الصبح`) but no hour.
  partOfDayOnly,

  /// "next week", `الأسبوع الجاي` — no particular day.
  vagueDate,

  /// The date (or date and time) is in the past.
  pastDate,

  /// A day that doesn't exist (31/11).
  invalidDate,

  /// Two different dates in one text.
  conflictingDates,

  /// Two different times in one text.
  conflictingTimes,

  /// "15 minutes before" with no time to count back from.
  reminderWithoutTime,

  /// The wall time doesn't exist on that day (clocks jump forward).
  nonexistentLocalTime,

  /// The wall time happens twice that day (clocks go back): which one.
  repeatedLocalTime,

  /// A repeat was recognised; Phase 1 saves one-time tasks only, so the
  /// person must acknowledge that the repeat isn't saved.
  recurrenceNotSaved,

  /// An event needs a start time (there are no all-day events).
  eventNeedsStartTime,

  /// The end time is not after the start time.
  endBeforeStart,

  // ── Warnings: shown, never block ──
  /// A phone number was found; it stays in the title (the Call action
  /// comes in a later phase).
  callActionNotYetAvailable,
}

class SmartIssue {
  const SmartIssue(this.type);
  final SmartIssueType type;

  bool get blocking => switch (type) {
        SmartIssueType.callActionNotYetAvailable => false,
        _ => true,
      };

  @override
  bool operator ==(Object other) => other is SmartIssue && other.type == type;

  @override
  int get hashCode => type.hashCode;

  @override
  String toString() => 'Issue($type)';
}

/// What the parser understood. Every field is a suggestion the person can
/// change in the confirmation before anything is saved.
class SmartTaskDraft {
  const SmartTaskDraft({
    required this.originalText,
    required this.kind,
    required this.title,
    this.date,
    this.dateIsExplicit = false,
    this.suggestedDateIfPast,
    this.timeMinutes,
    this.timeCandidates = const [],
    this.partOfDay,
    this.reminderOffsetMinutes,
    this.reminderTimeMinutes,
    this.reminderTimeCandidates = const [],
    this.recurrence,
    this.phone,
    this.priority = SmartPriority.normal,
    this.suggestsEvent = false,
    this.issues = const [],
    this.spans = const [],
  });

  /// The text exactly as typed or dictated.
  final String originalText;
  final SmartTaskKind kind;

  /// The original text minus the date, time, reminder and repeat words.
  final String title;

  final LocalDate? date;

  /// False when the date was inferred from a time alone ("at 5 pm" → today
  /// if still ahead, else tomorrow) or from a repeat.
  final bool dateIsExplicit;

  /// For a past day/month with no year: the same day next year, offered
  /// (never applied) by the confirmation.
  final LocalDate? suggestedDateIfPast;

  /// Minutes since midnight; null when no time, or when it's ambiguous.
  final int? timeMinutes;

  /// Both readings of an ambiguous hour, earlier first (e.g. [480, 1200]).
  final List<int> timeCandidates;

  /// A part of the day said without an hour.
  final PartOfDay? partOfDay;

  /// "15 minutes before" → 15.
  final int? reminderOffsetMinutes;

  /// "Remind me at 7 pm" → 1140 (on the task's date).
  final int? reminderTimeMinutes;
  final List<int> reminderTimeCandidates;

  final RecognizedRecurrence? recurrence;

  /// Digits of a phone number found in the text (display only in Phase 1).
  final String? phone;

  /// From words like "urgent", `ضروري`, `مستعجل`, "not urgent".
  final SmartPriority priority;

  /// The text describes something that happens at a time (`تمرين السباحة
  /// الساعة ٥`, "meeting at 3"), not something to do (`حجز السباحة`,
  /// "book the dentist", "call about the meeting"). Only a suggestion: the
  /// confirmation starts as an event and the person can switch back.
  final bool suggestsEvent;

  final List<SmartIssue> issues;
  final List<RecognizedSpan> spans;

  bool has(SmartIssueType type) => issues.any((i) => i.type == type);

  @override
  String toString() => 'SmartTaskDraft(kind: $kind, title: "$title", date: $date '
      '(explicit: $dateIsExplicit), time: $timeMinutes, candidates: $timeCandidates, '
      'part: $partOfDay, reminder: $reminderOffsetMinutes/$reminderTimeMinutes/$reminderTimeCandidates, '
      'recurrence: $recurrence, phone: $phone, issues: $issues)';
}
