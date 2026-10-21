import '../parse_state.dart';
import '../smart_task_draft.dart';

/// The task kind from its action word: the earliest known word wins
/// ("call to pay the bill" is a call). A phone number with no action word
/// makes it a call. Action words stay in the title — they're part of what
/// the person wants to see ("اتصل بماما").
SmartTaskKind detectKind(ParseState s, {required bool hasPhone}) {
  for (var i = 0; i < s.length; i++) {
    final m = s.lex.kinds.match(s.tokens, i);
    if (m != null) {
      s.mark(i, i + m.$2, SpanKind.action);
      return SmartTaskKind.values.byName(m.$1);
    }
  }
  return hasPhone ? SmartTaskKind.call : SmartTaskKind.general;
}

final _phoneDigits = RegExp(r'^\+?\d{8,15}$');

/// A phone number: one token of 8–15 digits (optionally with `+`), or an
/// Egyptian mobile split by spaces ("0100 123 4567"). Phase 1 only records
/// it; the digits stay in the title.
String? detectPhone(ParseState s) {
  for (var i = 0; i < s.length; i++) {
    if (s.claimed[i]) continue;
    final t = s[i].text;
    if (_phoneDigits.hasMatch(t)) {
      s.mark(i, i + 1, SpanKind.phone);
      return t;
    }
    // Consecutive digit groups that add up to a phone number.
    if (RegExp(r'^\+?\d{2,5}$').hasMatch(t)) {
      var j = i;
      final b = StringBuffer();
      while (j < s.length && !s.claimed[j] && RegExp(r'^\+?\d{2,5}$').hasMatch(s[j].text) && j - i < 4) {
        b.write(s[j].text);
        j++;
      }
      final joined = b.toString();
      if (j - i >= 2 && _phoneDigits.hasMatch(joined) && (joined.startsWith('0') || joined.startsWith('+'))) {
        s.mark(i, j, SpanKind.phone);
        return joined;
      }
    }
  }
  return null;
}
