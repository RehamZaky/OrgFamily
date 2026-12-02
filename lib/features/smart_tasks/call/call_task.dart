import '../parser/lexicon.dart';
import '../parser/normalizer.dart';

/// Phase 2 call actions, without any new stored field: a task is a call
/// task when its notes hold a **call line** (`📞 Call: 0100 123 4567`, or
/// just `📞 Call`) or its title's action word is a call verb. A phone number
/// on its own never makes a call task ("Pay the plumber 0100…" is a
/// payment). Pure Dart — see docs/architecture/smart-tasks-phase2-call-actions.md.
abstract final class CallTask {
  /// The marker a call line starts with, in any language.
  static const marker = '📞';

  /// Whether the task should offer Call.
  static bool isCallTask(String title, String? notes) => hasCallLine(notes) || isCallTitle(title);

  /// The title's earliest action word is a call verb (`call`, `اتصل`,
  /// `كلم`…), as the Smart add parser reads it: "pay the bill and call the
  /// bank" is a payment.
  static bool isCallTitle(String title) {
    final lex = Lexicon.instance;
    final tokens = splitPrefixes(Normalizer.tokenize(title), lex.knownWords);
    for (var i = 0; i < tokens.length; i++) {
      final m = lex.kinds.match(tokens, i);
      if (m != null) return m.$1 == 'call';
    }
    return false;
  }

  static bool hasCallLine(String? notes) => _callLineIndex(notes) != null;

  /// The title a reminder shows: a call task's starts with 📞 so it reads
  /// as a call even when the notification is collapsed or grouped (never
  /// twice). Only the notification text — the task's title isn't changed.
  static String reminderTitle(String title, {required bool isCall}) {
    if (!isCall || title.trimLeft().startsWith(marker)) return title;
    return '$marker $title';
  }

  /// Numbers to offer for dialling: the call line's first, then any in the
  /// title (a task typed as "Call Ahmed 01001234567"), without repeats.
  static List<String> numbersToDial(String title, String? notes) {
    final out = <String>[];
    final seen = <String>{};
    final line = _callLine(notes);
    for (final n in [...?(line == null ? null : extractPhones(line)), ...extractPhones(title)]) {
      if (seen.add(sameNumberKey(n))) out.add(n);
    }
    return out;
  }

  /// [notes] with a call line holding [numbers] (if any): a new line after
  /// the existing notes, or the existing call line extended with numbers it
  /// doesn't already have. Other notes are never changed or reordered.
  /// [label] is the word after the marker ("Call", `اتصال`).
  static String withCallLine(String? notes, {List<String> numbers = const [], required String label}) {
    final lines = notes == null || notes.isEmpty ? <String>[] : notes.split('\n');
    final i = _callLineIndex(notes);
    if (i == null) {
      final line = _format(label, _distinct(numbers));
      final body = lines.join('\n').trimRight();
      return body.isEmpty ? line : '$body\n$line';
    }
    final existing = extractPhones(lines[i]);
    final keys = existing.map(sameNumberKey).toSet();
    final added = [for (final n in _distinct(numbers)) if (!keys.contains(sameNumberKey(n))) n];
    if (added.isEmpty) return notes!;
    lines[i] = _format(_labelOf(lines[i]) ?? label, [...existing, ...added]);
    return lines.join('\n');
  }

  /// [notes] without the call line; everything else kept. Null when nothing
  /// else was there.
  static String? withoutCallLine(String? notes) {
    final i = _callLineIndex(notes);
    if (i == null) return notes;
    final lines = notes!.split('\n')..removeAt(i);
    final rest = lines.join('\n').trimRight();
    return rest.isEmpty ? null : rest;
  }

  /// Phone numbers in [text], normalised for dialling (Arabic and Persian
  /// digits → 0–9, spaces and dashes removed, a leading `+` kept): 8–15
  /// digits in one run, or an Egyptian-style number split by spaces or
  /// dashes that starts with `0` or `+`. Dates, times and short codes never
  /// match.
  static List<String> extractPhones(String text) => [
        for (final m in _phoneCandidate.allMatches(_asciiDigits(text))) ?_asPhone(m.group(0)!),
      ];

  /// [text] with its phone numbers taken out and the spacing tidied —
  /// "Call Ahmed 0100 123 4567 tomorrow" → "Call Ahmed tomorrow".
  static String withoutPhones(String text) {
    // Digit mapping keeps every UTF-16 position, so match offsets apply to [text].
    final phones = [
      for (final m in _phoneCandidate.allMatches(_asciiDigits(text)))
        if (_asPhone(m.group(0)!) != null) m,
    ];
    final b = StringBuffer();
    var pos = 0;
    for (var i = 0; i < phones.length; i++) {
      final m = phones[i];
      b.write(text.substring(pos, m.start));
      pos = m.end;
      // "0100… or 0122…": the joining word goes with the numbers.
      if (i + 1 < phones.length) {
        final between = text.substring(m.end, phones[i + 1].start).trim();
        if (_joiners.contains(between.toLowerCase())) pos = phones[i + 1].start;
      }
    }
    b.write(text.substring(pos));
    return b.toString().replaceAll(RegExp(r'[ \t]{2,}'), ' ').replaceAll(RegExp(r' +([,،.;:])'), r'$1').trim();
  }

  static const _joiners = {'or', 'and', '/', ',', '،', '-', '&', 'او', 'أو', 'و', 'ولا'};

  /// A matched digit run as a dialable number, or null when it isn't one.
  static String? _asPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.length < 8 || digits.length > 15) return null;
    final grouped = raw.contains(RegExp(r'[ \-]'));
    if (grouped && !(raw.startsWith('0') || raw.startsWith('+'))) return null;
    return raw.startsWith('+') ? '+$digits' : digits;
  }

  /// Compares numbers written differently: `+20 100…` and `0100…` are the
  /// same Egyptian number.
  static String sameNumberKey(String number) {
    final d = number.replaceAll(RegExp(r'[^\d]'), '');
    if (d.startsWith('20') && d.length == 12) return '0${d.substring(2)}';
    return d;
  }

  /// "0100 123 4567" for an 11-digit Egyptian mobile; others as written.
  static String display(String number) {
    if (RegExp(r'^0\d{10}$').hasMatch(number)) {
      return '${number.substring(0, 4)} ${number.substring(4, 7)} ${number.substring(7)}';
    }
    return number;
  }

  // A run of digits possibly split by single spaces or dashes, not glued to
  // other digits, `/`, `:` or `.` (dates, times, decimals).
  static final _phoneCandidate = RegExp(r'(?<![\d/:.])\+?\d(?:[ \-]?\d){6,17}(?![\d/:])');

  static String _asciiDigits(String s) => String.fromCharCodes(s.runes.map((r) {
        if (r >= 0x0660 && r <= 0x0669) return r - 0x0660 + 0x30;
        if (r >= 0x06F0 && r <= 0x06F9) return r - 0x06F0 + 0x30;
        return r;
      }));

  static int? _callLineIndex(String? notes) {
    if (notes == null || notes.isEmpty) return null;
    final lines = notes.split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].trimLeft().startsWith(marker)) return i;
    }
    return null;
  }

  static String? _callLine(String? notes) {
    final i = _callLineIndex(notes);
    return i == null ? null : notes!.split('\n')[i];
  }

  static String? _labelOf(String line) {
    final m = RegExp('^\\s*$marker\\s*([^:\\d+]*?)\\s*(?::|\$)').firstMatch(line);
    final l = m?.group(1)?.trim();
    return l == null || l.isEmpty ? null : l;
  }

  static List<String> _distinct(List<String> numbers) {
    final seen = <String>{};
    return [for (final n in numbers) if (seen.add(sameNumberKey(n))) n];
  }

  static String _format(String label, List<String> numbers) =>
      numbers.isEmpty ? '$marker $label' : '$marker $label: ${numbers.map(display).join(', ')}';
}
