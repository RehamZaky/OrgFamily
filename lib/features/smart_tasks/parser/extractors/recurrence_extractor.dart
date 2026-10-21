import '../parse_state.dart';
import '../smart_task_draft.dart';

class RecurrenceMatch {
  const RecurrenceMatch(this.length, this.kind, {this.weekday, this.dayOfMonth});
  final int length;
  final RecurrenceKind kind;
  final int? weekday;
  final int? dayOfMonth;
}

/// "on the 5th", "on day 5", "يوم ٥", "في ٥" after a monthly repeat →
/// (day, length).
(int, int)? _dayOfMonthSpec(ParseState s, int j) {
  var k = j;
  if (k < s.length && s.free(k) && (s[k].text == 'on' || s[k].text == 'في')) k++;
  if (k < s.length && s.free(k) && (s[k].text == 'the' || s[k].text == 'day' || s[k].text == 'يوم')) k++;
  final d = s.number(k);
  if (d == null || d < 1 || d > 31) return null;
  k++;
  k += s.match(s.lex.ordinalSuffixes, k);
  return (d, k - j);
}

/// Tries to read a repeat starting at token [i] (without claiming it).
/// Anything V1 can't save as daily / weekly / monthly-on-a-day ("every 2
/// weeks", "yearly", `كل يومين`, "weekdays") is still recognised — as
/// [RecurrenceKind.unsupported] — so it's never silently dropped.
RecurrenceMatch? matchRecurrence(ParseState s, int i) {
  final lex = s.lex;
  int n;

  if ((n = s.match(lex.unsupportedRepeats, i)) > 0) {
    return RecurrenceMatch(n, RecurrenceKind.unsupported);
  }

  final lead = s.match(lex.recurrenceLeads, i);
  if (lead > 0) {
    var j = i + lead;
    // every other …, every second …
    if ((n = s.match(lex.other, j)) > 0) {
      var k = j + n;
      if (k < s.length && s.free(k)) k++;
      return RecurrenceMatch(k - i, RecurrenceKind.unsupported);
    }
    // every 2 weeks / كل ٣ أيام
    final count = s.number(j);
    if (count != null) {
      final unit = s.matchMap(lex.durationUnits, j + 1);
      if (unit != null) {
        if (count == 1) {
          j += 1; // "every 1 week" = every week; fall through to the unit below
        } else {
          return RecurrenceMatch(lead + 1 + unit.$2, RecurrenceKind.unsupported);
        }
      }
    }
    // [يوم] WEEKDAY — "every Monday", "كل اتنين", "كل يوم اتنين".
    var k = j;
    final dayWord = s.match(lex.dayWord, k);
    final afterDayWord = s.matchMap(lex.weekdays, k + dayWord) ?? s.matchMap(lex.weekdaysBare, k + dayWord);
    if (afterDayWord != null) {
      return RecurrenceMatch(k + dayWord + afterDayWord.$2 - i, RecurrenceKind.weekly,
          weekday: afterDayWord.$1);
    }
    if ((n = s.match(lex.weekdayWord, k)) > 0) return RecurrenceMatch(k + n - i, RecurrenceKind.unsupported);
    if ((n = s.match(lex.dayUnit, k)) > 0) return RecurrenceMatch(k + n - i, RecurrenceKind.daily);
    if ((n = s.match(lex.weekUnit, k)) > 0) return RecurrenceMatch(k + n - i, RecurrenceKind.weekly);
    if ((n = s.match(lex.monthUnit, k)) > 0) {
      k += n;
      final day = _dayOfMonthSpec(s, k);
      return RecurrenceMatch(k + (day?.$2 ?? 0) - i, RecurrenceKind.monthly, dayOfMonth: day?.$1);
    }
    if ((n = s.match(lex.yearUnit, k)) > 0) return RecurrenceMatch(k + n - i, RecurrenceKind.unsupported);
    return null;
  }

  if ((n = s.match(lex.daily, i)) > 0) return RecurrenceMatch(n, RecurrenceKind.daily);
  if ((n = s.match(lex.weekly, i)) > 0) return RecurrenceMatch(n, RecurrenceKind.weekly);
  if ((n = s.match(lex.monthly, i)) > 0) {
    final day = _dayOfMonthSpec(s, i + n);
    return RecurrenceMatch(n + (day?.$2 ?? 0), RecurrenceKind.monthly, dayOfMonth: day?.$1);
  }
  return null;
}
