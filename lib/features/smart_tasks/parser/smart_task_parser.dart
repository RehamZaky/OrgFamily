import 'extractors/date_extractor.dart';
import 'extractors/kind_extractor.dart';
import 'extractors/recurrence_extractor.dart';
import 'extractors/reminder_extractor.dart';
import 'extractors/time_extractor.dart';
import 'lexicon.dart';
import 'normalizer.dart';
import 'parse_context.dart';
import 'parse_state.dart';
import 'smart_task_draft.dart';
import 'validation.dart';

/// Offline, rule-based recognition of a task written or dictated in
/// English or Arabic (including common Egyptian expressions).
///
/// [parse] is a pure function of the text and the [ParseContext]: it never
/// reads the device clock or zone, so the same input always gives the same
/// draft. It doesn't guess: anything ambiguous (an hour without am/pm, a
/// part of the day without an hour, "next week", a time that doesn't exist
/// or happens twice on a clock-change day) becomes an issue for the person
/// to resolve in the confirmation.
class SmartTaskParser {
  const SmartTaskParser();

  SmartTaskDraft parse(String text, ParseContext ctx) => _Run(text, ctx).run();
}

class _Run {
  _Run(this.text, this.ctx) : s = ParseState(text, ctx);

  final String text;
  final ParseContext ctx;
  final ParseState s;

  Lexicon get lex => s.lex;

  SmartTaskDraft run() {
    final issues = <SmartIssueType>{};

    // 1. Repeat — first, so "every month on the 5th" isn't read as a date.
    RecurrenceMatch? recurrence;
    String? recurrencePhrase;
    _scan((i) {
      final m = matchRecurrence(s, i);
      if (m == null) return 0;
      if (recurrence == null) {
        recurrence = m;
        recurrencePhrase = s.original(i, i + m.length);
      }
      s.claim(i, i + m.length, SpanKind.recurrence);
      return m.length;
    });

    // 2. Reminder.
    ReminderMatch? reminder;
    _scan((i) {
      final m = matchReminder(s, i);
      if (m == null) return 0;
      // A reminder with an offset or a time wins over a bare "remind me"
      // (`فكرني اكلم ماما … قبلها بساعة`).
      if (reminder == null || (reminder!.bare && !m.bare)) reminder = m;
      s.claim(i, i + m.length, SpanKind.reminder);
      return m.length;
    });

    // 3. Dates.
    final dateSpecs = <DateSpec>[];
    _scan((i) {
      final m = matchDate(s, i);
      if (m == null) return 0;
      dateSpecs.add(m.spec);
      s.claim(i, i + m.length, SpanKind.date);
      return m.length;
    });

    // 4. Times (and parts of the day).
    final times = <TimeMatch>[];
    _scan((i) {
      final m = matchTime(s, i);
      if (m == null) return 0;
      times.add(m);
      s.claim(i, i + m.length, SpanKind.time);
      return m.length;
    });

    // 5. Priority words — taken out of the title; the highest one wins.
    // "Low" counts only when nothing higher was said.
    final saidPriorities = <SmartPriority>{};
    _scan((i) {
      final m = s.matchMap(lex.priorities, i);
      if (m == null) return 0;
      saidPriorities.add(SmartPriority.values.byName(m.$1));
      s.claim(i, i + m.$2, SpanKind.priority);
      return m.$2;
    });
    final priority = saidPriorities.isEmpty
        ? SmartPriority.normal
        : SmartPriority.values.lastWhere(saidPriorities.contains);

    // 6. Phone (stays in the title) and kind.
    final phone = detectPhone(s);
    final kind = detectKind(s, hasPhone: phone != null);

    // ── Time ──
    PartOfDay? part;
    for (final t in times) {
      if (t.partOnly) part ??= t.partOfDay;
    }
    if (part == null && dateSpecs.any((d) => d.tonight)) part = PartOfDay.night;
    final clock = times.where((t) => !t.partOnly).toList();
    int? time;
    var candidates = <int>[];
    if (clock.isNotEmpty) {
      final first = clock.first;
      final conflicting = clock.skip(1).any((t) =>
          t.minutes != first.minutes || !_sameList(t.candidates, first.candidates));
      if (conflicting) {
        issues.add(SmartIssueType.conflictingTimes);
      } else if (first.minutes != null) {
        time = first.minutes;
      } else {
        // A part of the day said elsewhere settles am/pm: "tomorrow
        // morning at 8", "الصبح الساعة ٨".
        final resolved = part == null ? null : _resolveCandidates(first.candidates, part);
        if (resolved != null) {
          time = resolved;
        } else {
          candidates = first.candidates;
        }
      }
    }

    // ── Date ──
    LocalDate? date;
    var explicit = false;
    LocalDate? suggestedIfPast;
    final distinct = dateSpecs.toSet();
    if (distinct.length > 1) {
      issues.add(SmartIssueType.conflictingDates);
    } else if (distinct.length == 1) {
      final spec = distinct.single;
      explicit = true;
      if (spec.kind == DateSpecKind.vague) {
        issues.add(SmartIssueType.vagueDate);
      } else {
        date = resolveDate(spec, ctx, timeMinutes: time, candidates: candidates);
        if (date == null) {
          issues.add(SmartIssueType.invalidDate);
        } else if (spec.kind == DateSpecKind.absolute && spec.year == null && date.isBefore(ctx.today)) {
          final next = date.year + 1;
          if (LocalDate.isValid(next, date.month, date.day)) {
            suggestedIfPast = LocalDate(next, date.month, date.day);
          }
        }
      }
    } else if (recurrence?.kind == RecurrenceKind.weekly && recurrence!.weekday != null) {
      date = resolveDate(DateSpec.weekday(recurrence!.weekday, next: false), ctx,
          timeMinutes: time, candidates: candidates);
    } else if (recurrence?.kind == RecurrenceKind.monthly && recurrence!.dayOfMonth != null) {
      date = resolveDate(DateSpec.dayOfMonth(recurrence!.dayOfMonth), ctx);
      if (date == null) issues.add(SmartIssueType.invalidDate);
    } else if (time != null) {
      date = implicitDateFor(time, ctx);
    }

    // ── Reminder ──
    int? reminderBefore;
    int? reminderTime;
    var reminderCandidates = <int>[];
    final r = reminder;
    if (r != null) {
      reminderBefore = r.before;
      if (r.time != null) {
        if (r.time!.minutes != null) {
          reminderTime = r.time!.minutes;
        } else {
          reminderCandidates = r.time!.candidates;
        }
      }
    }

    // ── Issues ──
    if (candidates.isNotEmpty) issues.add(SmartIssueType.ambiguousTime);
    if (reminderCandidates.isNotEmpty) issues.add(SmartIssueType.ambiguousReminderTime);
    if (part != null && time == null && candidates.isEmpty && clock.isEmpty) {
      issues.add(SmartIssueType.partOfDayOnly);
    }
    if (reminderBefore != null && time == null && candidates.isEmpty) {
      issues.add(SmartIssueType.reminderWithoutTime);
    }
    if (date != null && isPast(date, time ?? (candidates.isEmpty ? null : candidates.last), ctx)) {
      issues.add(SmartIssueType.pastDate);
    }
    if (date != null && time != null) {
      final status = checkLocalTime(ctx.location, date, time).status;
      if (status == LocalTimeStatus.nonexistent) issues.add(SmartIssueType.nonexistentLocalTime);
      if (status == LocalTimeStatus.repeated) issues.add(SmartIssueType.repeatedLocalTime);
    }
    final rec = recurrence;
    final recognized = rec == null
        ? null
        : RecognizedRecurrence(rec.kind,
            weekday: rec.weekday, dayOfMonth: rec.dayOfMonth, phrase: recurrencePhrase!);
    if (recognized != null) issues.add(SmartIssueType.recurrenceNotSaved);
    if (phone != null) issues.add(SmartIssueType.callActionNotYetAvailable);
    // An event: something that happens at a time, with no action word
    // (booking it, calling, buying, paying make it a task).
    var eventNoun = false;
    var actionWord = false;
    for (var i = 0; i < s.length; i++) {
      if (s.lex.eventNouns.match(s.tokens, i) > 0) eventNoun = true;
      if (s.lex.bookingWords.match(s.tokens, i) > 0) actionWord = true;
      final k = s.lex.kinds.match(s.tokens, i);
      if (k != null && k.$1 != 'appointment') actionWord = true;
    }
    final suggestsEvent =
        eventNoun && !actionWord && (time != null || candidates.isNotEmpty || part != null || clock.isNotEmpty);

    final spans = [...s.spans]..sort((a, b) => a.start.compareTo(b.start));
    return SmartTaskDraft(
      originalText: text,
      kind: kind,
      title: _title(),
      date: date,
      dateIsExplicit: explicit,
      suggestedDateIfPast: suggestedIfPast,
      timeMinutes: time,
      timeCandidates: candidates,
      partOfDay: part,
      reminderOffsetMinutes: reminderBefore,
      reminderTimeMinutes: reminderTime,
      reminderTimeCandidates: reminderCandidates,
      recurrence: recognized,
      phone: phone,
      priority: priority,
      suggestsEvent: suggestsEvent,
      issues: [for (final t in SmartIssueType.values) if (issues.contains(t)) SmartIssue(t)],
      spans: spans,
    );
  }

  /// Runs [step] at every unclaimed position; it returns how many tokens it
  /// consumed (0 = nothing here).
  void _scan(int Function(int i) step) {
    var i = 0;
    while (i < s.length) {
      if (s.claimed[i]) {
        i++;
        continue;
      }
      final n = step(i);
      i += n > 0 ? n : 1;
    }
  }

  static bool _sameList(List<int> a, List<int> b) =>
      a.length == b.length && Iterable.generate(a.length).every((k) => a[k] == b[k]);

  /// Settles an hour's two readings with a part of the day said elsewhere.
  static int? _resolveCandidates(List<int> candidates, PartOfDay part) {
    final morning = candidates.first;
    final hour12 = morning ~/ 60;
    return resolveWithPart(hour12 == 0 ? 12 : hour12, morning % 60, part);
  }

  /// The original text with every claimed word cut out, tidied: spaces
  /// collapsed, and filler words and punctuation trimmed from both ends.
  /// Falls back to the whole text if nothing would remain.
  String _title() {
    final remove = List<bool>.filled(text.length, false);
    for (var k = 0; k < s.length; k++) {
      if (!s.claimed[k]) continue;
      for (var c = s[k].start; c < s[k].end && c < text.length; c++) {
        remove[c] = true;
      }
    }
    final b = StringBuffer();
    for (var c = 0; c < text.length; c++) {
      if (!remove[c]) b.write(text[c]);
    }
    var words = b.toString().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    bool trimmable(String w) {
      final n = Normalizer.text(w.replaceAll(RegExp(r'[,.،؛;:!?\-]'), ''));
      return n.isEmpty || lex.fillers.match([Token(n, 0, 0)], 0) == 1 || _trimWords.contains(n);
    }

    while (words.isNotEmpty && trimmable(words.first)) {
      words = words.sublist(1);
    }
    while (words.isNotEmpty && trimmable(words.last)) {
      words = words.sublist(0, words.length - 1);
    }
    final title = words.join(' ').replaceAll(RegExp(r'[\s,،.;؛]+$'), '').trim();
    return title.isEmpty ? text.trim() : title;
  }

  static const _trimWords = {'to', 'please', 'and', 'then', 'also', 'من فضلك', 'لو سمحت', 'وكمان'};
}
