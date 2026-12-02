import '../parse_state.dart';
import '../smart_task_draft.dart';

/// A time found at a position. Either an exact [minutes], two
/// [candidates] (an hour 1–12 without am/pm), or only a [partOfDay].
class TimeMatch {
  const TimeMatch(this.length, {this.minutes, this.candidates = const [], this.partOfDay});
  final int length;
  final int? minutes;
  final List<int> candidates;
  final PartOfDay? partOfDay;
  bool get partOnly => minutes == null && candidates.isEmpty;
}

/// A part of the day at [i]: (part, length, isEnglishAmPm).
(PartOfDay, int, String?)? partOfDayAt(ParseState s, int i) {
  final lex = s.lex;
  int n;
  if ((n = s.match(lex.am, i)) > 0) return (PartOfDay.morning, n, 'am');
  if ((n = s.match(lex.pm, i)) > 0) return (PartOfDay.evening, n, 'pm');
  if ((n = s.match(lex.night, i)) > 0) return (PartOfDay.night, n, null);
  if ((n = s.match(lex.afternoon, i)) > 0) return (PartOfDay.afternoon, n, null);
  if ((n = s.match(lex.morning, i)) > 0) return (PartOfDay.morning, n, null);
  if ((n = s.match(lex.noon, i)) > 0) return (PartOfDay.noon, n, null);
  if ((n = s.match(lex.evening, i)) > 0) return (PartOfDay.evening, n, null);
  return null;
}

/// Exact minutes for an hour 1–12 (with [minute]) said with a part of the
/// day. Egyptian usage: "٢ بالليل" is 02:00, "١٠ بالليل" is 22:00.
/// Returns null when even the part of the day leaves it open (an Arabic
/// "١٢ مساءً" can mean noon or midnight).
int? resolveWithPart(int hour, int minute, PartOfDay part, {String? amPm}) {
  final h12 = hour % 12; // 12 → 0
  final int h24;
  switch (part) {
    case PartOfDay.morning:
      h24 = h12;
    case PartOfDay.noon:
      h24 = hour == 11 ? 11 : h12 + 12;
    case PartOfDay.afternoon:
      h24 = h12 + 12;
    case PartOfDay.evening:
      if (hour == 12 && amPm != 'pm') return null;
      h24 = hour == 12 ? 12 : h12 + 12;
    case PartOfDay.night:
      h24 = hour == 12 ? 0 : (hour <= 5 ? hour : hour + 12);
  }
  return h24 * 60 + minute;
}

final _hourOnly = RegExp(r'^(\d{1,2})$');
final _hourMinute = RegExp(r'^(\d{1,2})([:.])(\d{2})$');

/// Tries to read a time starting at token [i] (without claiming it).
///
/// A bare number only counts as a time with a lead word ("at", `الساعة`),
/// a part-of-day marker, an `H:MM` form or an Arabic fraction (`ونص`), so
/// "buy 5 apples" never becomes 5 o'clock. `5.30` (dot) needs a lead or a
/// marker, since it could be a quantity.
TimeMatch? matchTime(ParseState s, int i) {
  final lex = s.lex;
  var j = i;
  final lead = s.match(lex.timeLeads, j);
  j += lead;

  int n;
  if ((n = s.match(lex.noonExact, j)) > 0) return TimeMatch(j + n - i, minutes: 12 * 60);
  if ((n = s.match(lex.midnightExact, j)) > 0) return TimeMatch(j + n - i, minutes: 0);

  // English "half past 5", "quarter to 6".
  var prefixFraction = 0;
  if ((n = s.match(lex.halfPast, j)) > 0) {
    prefixFraction = 30;
  } else if ((n = s.match(lex.quarterPast, j)) > 0) {
    prefixFraction = 15;
  } else if ((n = s.match(lex.quarterTo, j)) > 0) {
    prefixFraction = -15;
  }
  j += n;

  if (j >= s.length || !s.free(j)) {
    if (lead == 0 && prefixFraction == 0) return _partOnly(s, i);
    return null;
  }
  final text = s[j].text;
  int hour;
  int? minute;
  var colon = false;
  var dot = false;
  final hm = _hourMinute.firstMatch(text);
  final ho = _hourOnly.firstMatch(text);
  if (hm != null) {
    if (prefixFraction != 0) return null;
    hour = int.parse(hm.group(1)!);
    minute = int.parse(hm.group(3)!);
    colon = hm.group(2) == ':';
    dot = !colon;
  } else if (ho != null) {
    hour = int.parse(ho.group(1)!);
  } else {
    if (lead == 0 && prefixFraction == 0) return _partOnly(s, i);
    return null;
  }
  j++;

  // Arabic fractions after the hour: ونص، وربع، إلا ربع… or "و ١٠ دقايق".
  var fraction = prefixFraction;
  if (minute == null && fraction == 0) {
    final f = s.matchMap(lex.arFraction, j);
    if (f != null) {
      fraction = f.$1;
      j += f.$2;
    } else if (j + 1 < s.length && s.free(j) && s[j].text == 'و' && s.number(j + 1) != null) {
      final m = s.number(j + 1)!;
      if (m > 0 && m < 60) {
        fraction = m;
        j += 2;
        final unit = s.matchMap(lex.durationUnits, j);
        if (unit != null && unit.$1 == 1) j += unit.$2;
      }
    }
  }

  // "o'clock" (tokenized "o", "clock").
  if (j + 1 < s.length && s.free(j, 2) && s[j].text == 'o' && s[j + 1].text == 'clock') j += 2;

  final part = partOfDayAt(s, j);
  if (part != null) j += part.$2;

  if (!(lead > 0 || part != null || colon || fraction != 0)) return null;
  if (dot && lead == 0 && part == null) return null;
  if (hour > 23 || (minute ?? 0) > 59) return null;

  final baseMinute = minute ?? 0;
  int apply(int m) => ((m + fraction) % 1440 + 1440) % 1440;

  // 24-hour forms are exact: 0:15, 13…23.
  if (hour == 0 || hour > 12) {
    return TimeMatch(j - i, minutes: apply(hour * 60 + baseMinute));
  }
  if (part != null) {
    final exact = resolveWithPart(hour, baseMinute, part.$1, amPm: part.$3);
    if (exact != null) return TimeMatch(j - i, minutes: apply(exact));
  }
  final a = (hour % 12) * 60 + baseMinute;
  final b = a + 12 * 60;
  final candidates = [apply(a), apply(b)]..sort();
  return TimeMatch(j - i, candidates: candidates);
}

/// A part of the day said on its own ("in the morning", `الصبح`) — but not
/// the short markers (`ص`, `م`, `am`, `pm`), which only count after an hour.
TimeMatch? _partOnly(ParseState s, int i) {
  if (s.match(s.lex.markerOnly, i) > 0) return null;
  final part = partOfDayAt(s, i);
  if (part == null) return null;
  return TimeMatch(part.$2, partOfDay: part.$1);
}

/// A duration at [i] ("15 minutes", "ربع ساعة", "an hour") → (minutes, length).
(int, int)? matchDuration(ParseState s, int i) {
  final phrase = s.matchMap(s.lex.durationPhrases, i);
  final n = s.number(i);
  if (n != null) {
    final unit = s.matchMap(s.lex.durationUnits, i + 1);
    if (unit != null) return (n * unit.$1, 1 + unit.$2);
    // "١٠ دقيقة" may have been split from a prefix; also "15 min" covered above.
    return null;
  }
  if (phrase != null) return phrase;
  return null;
}
