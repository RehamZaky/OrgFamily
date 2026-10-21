import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/features/smart_tasks/parser/parse_context.dart';
import 'package:org_family/features/smart_tasks/parser/smart_task_draft.dart';
import 'package:org_family/features/smart_tasks/parser/smart_task_parser.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Reference clock for every golden case: **Tuesday 20 October 2026,
/// 10:00, Africa/Cairo**. Injected — the parser never reads the device
/// clock or zone.
late tz.Location cairo;
ParseContext refContext({int y = 2026, int m = 10, int d = 20, int h = 10, int min = 0}) =>
    ParseContext(now: tz.TZDateTime(cairo, y, m, d, h, min));

void setUpZones() {
  tzdata.initializeTimeZones();
  cairo = tz.getLocation('Africa/Cairo');
}

const _parser = SmartTaskParser();

LocalDate dt(int y, int m, int d) => LocalDate(y, m, d);
int hm(int h, [int m = 0]) => h * 60 + m;

/// One golden case. Only the fields given are checked; [issues] (when
/// given) must match the full set exactly.
class G {
  const G(
    this.input, {
    this.kind,
    this.title,
    this.date,
    this.noDate = false,
    this.time,
    this.noTime = false,
    this.candidates,
    this.part,
    this.before,
    this.reminderAt,
    this.reminderCandidates,
    this.recurrence,
    this.weekday,
    this.dayOfMonth,
    this.noRecurrence = false,
    this.phone,
    this.priority,
    this.event,
    this.issues,
    this.context,
  });

  final String input;
  final SmartTaskKind? kind;
  final String? title;
  final LocalDate? date;
  final bool noDate;
  final int? time;
  final bool noTime;
  final List<int>? candidates;
  final PartOfDay? part;
  final int? before;
  final int? reminderAt;
  final List<int>? reminderCandidates;
  final RecurrenceKind? recurrence;
  final int? weekday;
  final int? dayOfMonth;
  final bool noRecurrence;
  final String? phone;
  final SmartPriority? priority;
  final bool? event;
  final Set<SmartIssueType>? issues;
  final ParseContext? context;
}

void runGolden(String group, List<G> cases) {
  setUpAll(setUpZones);
  for (final c in cases) {
    test('$group: ${c.input}', () {
      final d = _parser.parse(c.input, c.context ?? refContext());
      final why = d.toString();
      if (c.kind != null) expect(d.kind, c.kind, reason: why);
      if (c.title != null) expect(d.title, c.title, reason: why);
      if (c.date != null) expect(d.date, c.date, reason: why);
      if (c.noDate) expect(d.date, isNull, reason: why);
      if (c.time != null) expect(d.timeMinutes, c.time, reason: why);
      if (c.noTime) {
        expect(d.timeMinutes, isNull, reason: why);
        expect(d.timeCandidates, isEmpty, reason: why);
      }
      if (c.candidates != null) {
        expect(d.timeMinutes, isNull, reason: why);
        expect(d.timeCandidates, c.candidates, reason: why);
      }
      if (c.part != null) expect(d.partOfDay, c.part, reason: why);
      if (c.before != null) expect(d.reminderOffsetMinutes, c.before, reason: why);
      if (c.reminderAt != null) expect(d.reminderTimeMinutes, c.reminderAt, reason: why);
      if (c.reminderCandidates != null) expect(d.reminderTimeCandidates, c.reminderCandidates, reason: why);
      if (c.recurrence != null) expect(d.recurrence?.kind, c.recurrence, reason: why);
      if (c.weekday != null) expect(d.recurrence?.weekday, c.weekday, reason: why);
      if (c.dayOfMonth != null) expect(d.recurrence?.dayOfMonth, c.dayOfMonth, reason: why);
      if (c.noRecurrence) expect(d.recurrence, isNull, reason: why);
      if (c.phone != null) expect(d.phone, c.phone, reason: why);
      if (c.priority != null) expect(d.priority, c.priority, reason: why);
      if (c.event != null) expect(d.suggestsEvent, c.event, reason: why);
      if (c.issues != null) expect(d.issues.map((i) => i.type).toSet(), c.issues, reason: why);
    });
  }
}
