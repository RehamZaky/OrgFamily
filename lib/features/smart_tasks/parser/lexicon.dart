import 'lexicon_ar.dart';
import 'lexicon_en.dart';
import 'normalizer.dart';

/// A set of phrases, each a sequence of normalised words; longest first so
/// matching always prefers "day after tomorrow" over "day".
class PhraseSet {
  PhraseSet(Iterable<String> phrases)
      : _phrases = {for (final p in phrases) Normalizer.text(p)}
            .map((p) => p.split(' '))
            .toList()
          ..sort((a, b) => b.length.compareTo(a.length));

  final List<List<String>> _phrases;

  /// Length (in tokens) of the longest phrase starting at [i], or 0.
  int match(List<Token> t, int i) {
    for (final p in _phrases) {
      if (i + p.length > t.length) continue;
      var ok = true;
      for (var k = 0; k < p.length; k++) {
        if (t[i + k].text != p[k]) {
          ok = false;
          break;
        }
      }
      if (ok) return p.length;
    }
    return 0;
  }

  Iterable<String> get words => _phrases.expand((p) => p);
}

/// A phrase → value table (weekday numbers, minutes, offsets…).
class PhraseMap<V> {
  PhraseMap(Map<String, V> entries)
      : _values = {for (final e in entries.entries) Normalizer.text(e.key): e.value},
        _set = PhraseSet(entries.keys);

  final Map<String, V> _values;
  final PhraseSet _set;

  /// The value and length of the longest phrase at [i], or null.
  (V, int)? match(List<Token> t, int i) {
    final len = _set.match(t, i);
    if (len == 0) return null;
    final key = t.sublist(i, i + len).map((x) => x.text).join(' ');
    return (_values[key] as V, len);
  }

  Iterable<String> get words => _set.words;
}

/// Both languages' vocabulary, normalised once.
class Lexicon {
  Lexicon._();
  static final Lexicon instance = Lexicon._();

  final weekdays = PhraseMap<int>({...enWeekdays, ...arWeekdays});
  final weekdaysBare = PhraseMap<int>(arWeekdaysBare);
  final months = PhraseMap<int>({...enMonths, ...arMonths});
  final relativeDays = PhraseMap<int>({...enRelativeDays, ...arRelativeDays});
  final tonight = PhraseSet({...enTonight, ...arTonight});
  final nextBefore = PhraseSet(enNext);
  final thisBefore = PhraseSet(enThis);
  final nextAfter = PhraseSet(arNextAfter);
  final thisAfter = PhraseSet(arThisAfter);
  final vagueDates = PhraseSet({...enVagueDates, ...arVagueDates});
  final dayWord = PhraseSet(arDayWord);
  final nextMonth = PhraseSet({
    'next month', 'of next month', 'الشهر الجاي', 'الشهر القادم', 'من الشهر الجاي', 'الشهر اللي جاي',
  });
  final thisMonth = PhraseSet({'this month', 'of this month', 'الشهر ده', 'من الشهر ده'});

  final morning = PhraseSet({...enMorning, ...arMorning, ...enAm});
  final noon = PhraseSet(arNoon);
  final afternoon = PhraseSet({...enAfternoon, ...arAfternoon});
  final evening = PhraseSet({...enEvening, ...arEvening, ...enPm});
  final night = PhraseSet({...enNight, ...arNight});
  final am = PhraseSet(enAm);
  final pm = PhraseSet(enPm);
  final noonExact = PhraseSet(enNoonExact);
  final midnightExact = PhraseSet({...enMidnightExact, ...arMidnightExact});

  /// Markers too short to stand alone as "a part of the day" (`ص`, `م`,
  /// `am`, `pm`): they only count right after an hour.
  final markerOnly = PhraseSet({'ص', 'م', ...enAm, ...enPm});

  final timeLeads = PhraseSet({...enTimeLeads, ...arTimeLeads});
  final halfPast = PhraseSet(enHalfPast);
  final quarterPast = PhraseSet(enQuarterPast);
  final quarterTo = PhraseSet(enQuarterTo);
  final arFraction = PhraseMap<int>(arFractions);

  final reminderLeads = PhraseSet({...enReminderLeads, ...arReminderLeads});
  final before = PhraseSet({...enBefore, ...arBefore});
  final durationUnits = PhraseMap<int>({...enDurationUnits, ...arDurationUnits});
  final durationPhrases = PhraseMap<int>({...enDurationPhrases, ...arDurationPhrases});
  final inDays = PhraseSet({...enInDays, ...arInDays});

  final recurrenceLeads = PhraseSet({...enRecurrenceLeads, ...arRecurrenceLead});
  final daily = PhraseSet({...enDaily, ...arDaily});
  final weekly = PhraseSet({...enWeekly, ...arWeekly});
  final monthly = PhraseSet({...enMonthly, ...arMonthly});
  final unsupportedRepeats = PhraseSet({...enUnsupportedRepeatWords, ...arUnsupportedRepeats});
  final dayUnit = PhraseSet({'day', 'يوم'});
  final weekUnit = PhraseSet({'week', 'أسبوع', 'اسبوع'});
  final monthUnit = PhraseSet({'month', 'شهر'});
  final yearUnit = PhraseSet({'year', 'سنة', 'عام'});
  final weekdayWord = PhraseSet({'weekday', 'weekdays', 'weekend', 'weekends', 'business day'});
  final other = PhraseSet({'other', 'second', 'alternate'});

  final ordinalSuffixes = PhraseSet(enOrdinalSuffixes);
  final fillers = PhraseSet({...enFillers, ...arFillers});
  final kinds = PhraseMap<String>({...enKinds, ...arKinds});
  final priorities = PhraseMap<String>({...enPriority, ...arPriority});
  final eventNouns = PhraseSet({...enEventNouns, ...arEventNouns});
  final bookingWords = PhraseSet({...enBookingWords, ...arBookingWords});

  late final Set<String> knownWords = {
    for (final s in <Iterable<String>>[
      weekdays.words, weekdaysBare.words, months.words, relativeDays.words, nextAfter.words, thisAfter.words,
      vagueDates.words, dayWord.words, morning.words, noon.words, afternoon.words,
      evening.words, night.words, midnightExact.words, timeLeads.words, arFraction.words,
      reminderLeads.words, before.words, durationUnits.words, durationPhrases.words,
      inDays.words, recurrenceLeads.words, daily.words, weekly.words, monthly.words,
      unsupportedRepeats.words, kinds.words, priorities.words, eventNouns.words, bookingWords.words,
    ])
      ...s,
  };
}

/// Splits Arabic one-letter prefixes (`و` and, `ب` with/by, `ل` for, `ف`)
/// off a word **only** when the rest is a known word or a number and the
/// whole word isn't known itself: `وفكرني` → `و` + `فكرني`, `بربع` → `ب` +
/// `ربع`, `ب15` stays split by the tokenizer, but `بكره` (tomorrow) and
/// `بماما` stay whole.
List<Token> splitPrefixes(List<Token> tokens, Set<String> known) {
  const prefixes = ['و', 'ب', 'ل', 'ف'];
  final out = <Token>[];
  for (final tok in tokens) {
    var current = tok;
    final pieces = <Token>[];
    // At most two prefixes ("وب…").
    for (var round = 0; round < 2; round++) {
      final w = current.text;
      if (known.contains(w) || w.length < 3) break;
      final p = w[0];
      if (!prefixes.contains(p)) break;
      final rest = w.substring(1);
      final restKnown = known.contains(rest) ||
          (rest.length > 2 && prefixes.contains(rest[0]) && known.contains(rest.substring(1)));
      if (!restKnown) break;
      pieces.add(Token(p, current.start, current.start + 1));
      current = Token(rest, current.start + 1, current.end);
    }
    out
      ..addAll(pieces)
      ..add(current);
  }
  return out;
}
