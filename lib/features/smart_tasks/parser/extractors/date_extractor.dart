import '../parse_context.dart';
import '../parse_state.dart';

enum DateSpecKind { relative, weekday, dayOfMonth, absolute, vague }

/// A date as said, before it's resolved against "now" and the time (a
/// bare weekday depends on whether its time is still ahead today).
class DateSpec {
  const DateSpec.relative(this.offsetDays, {this.tonight = false})
      : kind = DateSpecKind.relative, weekday = null, next = false, day = null, month = null,
        year = null;
  const DateSpec.weekday(this.weekday, {required this.next})
      : kind = DateSpecKind.weekday, offsetDays = null, tonight = false, day = null, month = null,
        year = null;
  const DateSpec.dayOfMonth(this.day)
      : kind = DateSpecKind.dayOfMonth, offsetDays = null, tonight = false, weekday = null,
        next = false, month = null, year = null;
  const DateSpec.absolute(this.day, this.month, this.year)
      : kind = DateSpecKind.absolute, offsetDays = null, tonight = false, weekday = null,
        next = false;
  const DateSpec.vague()
      : kind = DateSpecKind.vague, offsetDays = null, tonight = false, weekday = null,
        next = false, day = null, month = null, year = null;

  final DateSpecKind kind;
  final int? offsetDays;
  final bool tonight;
  final int? weekday;
  final bool next;
  final int? day;
  final int? month;

  /// Null when no year was said.
  final int? year;

  @override
  bool operator ==(Object other) =>
      other is DateSpec &&
      other.kind == kind &&
      other.offsetDays == offsetDays &&
      other.weekday == weekday &&
      other.next == next &&
      other.day == day &&
      other.month == month &&
      other.year == year;

  @override
  int get hashCode => Object.hash(kind, offsetDays, weekday, next, day, month, year);
}

class DateMatch {
  const DateMatch(this.length, this.spec);
  final int length;
  final DateSpec spec;
}

final _numericDate = RegExp(r'^(\d{1,2})/(\d{1,2})(?:/(\d{2}|\d{4}))?$');

int _year(String y) => y.length == 2 ? 2000 + int.parse(y) : int.parse(y);

/// "the 5th" followed by "next month" / `الشهر الجاي` (or "this month")
/// is one date, not two.
DateMatch _dayOfMonth(ParseState s, int length, int day, int end) {
  final ctx = s.ctx;
  var n = s.match(s.lex.nextMonth, end);
  if (n > 0) {
    final m = ctx.today.month == 12 ? 1 : ctx.today.month + 1;
    final y = ctx.today.month == 12 ? ctx.today.year + 1 : ctx.today.year;
    return DateMatch(length + n, DateSpec.absolute(day, m, y));
  }
  n = s.match(s.lex.thisMonth, end);
  if (n > 0) return DateMatch(length + n, DateSpec.absolute(day, ctx.today.month, ctx.today.year));
  return DateMatch(length, DateSpec.dayOfMonth(day));
}

/// Tries to read a date starting at token [i] (without claiming it).
DateMatch? matchDate(ParseState s, int i) {
  final lex = s.lex;
  int n;

  if ((n = s.match(lex.vagueDates, i)) > 0) return DateMatch(n, const DateSpec.vague());

  final rel = s.matchMap(lex.relativeDays, i);
  if (rel != null) {
    final tonight = lex.tonight.match(s.tokens, i) == rel.$2;
    return DateMatch(rel.$2, DateSpec.relative(rel.$1, tonight: tonight));
  }

  // "in 3 days", "بعد ٣ أيام", "كمان يومين", "after a week".
  if ((n = s.match(lex.inDays, i)) > 0) {
    final j = i + n;
    final count = s.number(j);
    if (count != null) {
      final unit = s.matchMap(lex.durationUnits, j + 1);
      if (unit != null && unit.$1 >= 1440) {
        return DateMatch(n + 1 + unit.$2, DateSpec.relative(count * unit.$1 ~/ 1440));
      }
    } else {
      final phrase = s.matchMap(lex.durationPhrases, j);
      if (phrase != null && phrase.$1 >= 1440 && phrase.$1 % 1440 == 0) {
        return DateMatch(n + phrase.$2, DateSpec.relative(phrase.$1 ~/ 1440));
      }
    }
  }

  // Weekdays: [this|next] [يوم] WEEKDAY [الجاي|ده].
  {
    var j = i;
    var next = false;
    if ((n = s.match(lex.nextBefore, j)) > 0) {
      next = true;
      j += n;
    } else if ((n = s.match(lex.thisBefore, j)) > 0) {
      j += n;
    }
    // `يوم` before a weekday also admits the bare forms (`يوم اتنين`).
    (int, int)? wd;
    if ((n = s.match(lex.dayWord, j)) > 0 &&
        (s.matchMap(lex.weekdays, j + n) ?? s.matchMap(lex.weekdaysBare, j + n)) != null) {
      j += n;
      wd = s.matchMap(lex.weekdays, j) ?? s.matchMap(lex.weekdaysBare, j);
    } else {
      wd = s.matchMap(lex.weekdays, j);
    }
    if (wd != null) {
      j += wd.$2;
      if ((n = s.match(lex.nextAfter, j)) > 0) {
        next = true;
        j += n;
      } else if ((n = s.match(lex.thisAfter, j)) > 0) {
        j += n;
      }
      return DateMatch(j - i, DateSpec.weekday(wd.$1, next: next));
    }
  }

  // 5/11, 5/11/2026 (day/month — the Egyptian order).
  if (i < s.length && s.free(i)) {
    final m = _numericDate.firstMatch(s[i].text);
    if (m != null) {
      final y = m.group(3);
      return DateMatch(
          1, DateSpec.absolute(int.parse(m.group(1)!), int.parse(m.group(2)!), y == null ? null : _year(y)));
    }
  }

  // N[th] [of] MONTH [YEAR] — "5 Nov", "5th of November", "٥ نوفمبر".
  final day = s.number(i);
  if (day != null && day >= 1 && day <= 31) {
    var j = i + 1;
    j += s.match(lex.ordinalSuffixes, j);
    if (j < s.length && s.free(j) && s[j].text == 'of') j++;
    final month = s.matchMap(lex.months, j);
    if (month != null) {
      j += month.$2;
      int? year;
      final y = s.number(j);
      if (y != null && y >= 2000 && y <= 2100) {
        year = y;
        j++;
      }
      return DateMatch(j - i, DateSpec.absolute(day, month.$1, year));
    }
    // "5th" alone → that day of the month.
    final ord = s.match(lex.ordinalSuffixes, i + 1);
    if (ord > 0) return _dayOfMonth(s, 1 + ord, day, i + 1 + ord);
  }

  // MONTH N[th] [, YEAR] — "Nov 5", "November 5th 2026".
  final month = s.matchMap(lex.months, i);
  if (month != null) {
    var j = i + month.$2;
    final d = s.number(j);
    if (d != null && d >= 1 && d <= 31) {
      j++;
      j += s.match(lex.ordinalSuffixes, j);
      int? year;
      final y = s.number(j);
      if (y != null && y >= 2000 && y <= 2100) {
        year = y;
        j++;
      }
      return DateMatch(j - i, DateSpec.absolute(d, month.$1, year));
    }
  }

  // "the 5th" / "on the 5" and Arabic "يوم ٥" → that day of the month.
  if (i < s.length && s.free(i) && s[i].text == 'the') {
    final d = s.number(i + 1);
    if (d != null && d >= 1 && d <= 31) {
      final len = 2 + s.match(lex.ordinalSuffixes, i + 2);
      return _dayOfMonth(s, len, d, i + len);
    }
  }
  if ((n = s.match(lex.dayWord, i)) > 0) {
    final d = s.number(i + n);
    // `يوم ١٥ مارس` — a full date after `يوم`, not "the 15th".
    final full = d == null ? null : matchDate(s, i + n);
    if (full != null && full.spec.kind == DateSpecKind.absolute) {
      return DateMatch(n + full.length, full.spec);
    }
    if (d != null && d >= 1 && d <= 31 && s.matchMap(lex.durationUnits, i + n + 1) == null) {
      return _dayOfMonth(s, n + 1, d, i + n + 1);
    }
  }
  return null;
}

/// The date [spec] means, given now and (for a bare weekday) the time.
///
/// - Bare weekday: the nearest one; today only if [timeMinutes] (or, with
///   candidates, the later one) is still ahead now; otherwise next week.
/// - "next"/`الجاي` weekday: the first one strictly after today.
/// - Day of month: this month if that day hasn't passed, else the next
///   month that has it (31 skips 30-day months).
/// - Day/month without a year: this year (it may be past — flagged later).
/// Returns null for an impossible date (31/11).
LocalDate? resolveDate(DateSpec spec, ParseContext ctx, {int? timeMinutes, List<int> candidates = const []}) {
  final today = ctx.today;
  switch (spec.kind) {
    case DateSpecKind.vague:
      return null;
    case DateSpecKind.relative:
      return today.addDays(spec.offsetDays!);
    case DateSpecKind.weekday:
      var ahead = (spec.weekday! - today.weekday + 7) % 7;
      if (ahead == 0) {
        final latest = timeMinutes ?? (candidates.isEmpty ? null : candidates.last);
        final stillToday = !spec.next && latest != null && latest > ctx.nowMinutes;
        ahead = stillToday ? 0 : 7;
      }
      return today.addDays(ahead);
    case DateSpecKind.dayOfMonth:
      var y = today.year;
      var m = today.month;
      if (spec.day! < today.day) {
        m++;
      }
      for (var k = 0; k < 13; k++) {
        if (m > 12) {
          m -= 12;
          y++;
        }
        if (LocalDate.isValid(y, m, spec.day!)) return LocalDate(y, m, spec.day!);
        m++;
      }
      return null;
    case DateSpecKind.absolute:
      final y = spec.year ?? today.year;
      if (!LocalDate.isValid(y, spec.month!, spec.day!)) return null;
      return LocalDate(y, spec.month!, spec.day!);
  }
}
