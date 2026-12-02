import '../parse_state.dart';
import 'time_extractor.dart';

/// A reminder: minutes [before] the task, a [time] of its own (exact or
/// two candidates), or just "remind me" ([bare]: the default reminder).
class ReminderMatch {
  const ReminderMatch(this.length, {this.before, this.time});
  final int length;
  final int? before;
  final TimeMatch? time;
  bool get bare => before == null && time == null;
}

/// Tries to read a reminder starting at token [i] (without claiming it):
///
/// - "remind me 15 minutes before", "remind me an hour earlier";
/// - `فكرني قبلها بربع ساعة`, `فكرني بساعة قبلها`, `قبلها بيوم`;
/// - "remind me at 7 pm", `فكرني الساعة ٧` (a time of its own);
/// - "remind me", `فكرني` alone (the default reminder).
ReminderMatch? matchReminder(ParseState s, int i) {
  final lex = s.lex;
  final lead = s.match(lex.reminderLeads, i);
  var j = i + lead;

  // [قبلها|قبل] [ب] DURATION [قبلها|before]
  var k = j;
  var sawBefore = false;
  var n = s.match(lex.before, k);
  if (n > 0) {
    sawBefore = true;
    k += n;
  }
  if (k < s.length && s.free(k) && s[k].text == 'ب') k++;
  final duration = matchDuration(s, k);
  if (duration != null) {
    k += duration.$2;
    n = s.match(lex.before, k);
    if (n > 0) {
      sawBefore = true;
      k += n;
    }
    if (sawBefore) return ReminderMatch(k - i, before: duration.$1);
  }

  if (lead == 0) return null;

  // "remind me at 7 pm" / فكرني الساعة ٧
  final time = matchTime(s, j);
  if (time != null && !time.partOnly) return ReminderMatch(lead + time.length, time: time);

  return ReminderMatch(lead);
}
