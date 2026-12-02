/// One word (or number) of the input: its normalised [text] and where it
/// came from in the original string ([start], [end]).
class Token {
  const Token(this.text, this.start, this.end);
  final String text;
  final int start;
  final int end;

  bool get isNumber => _number.hasMatch(text);
  int? get intValue => isNumber ? int.tryParse(text) : null;

  @override
  String toString() => 'Token($text, $start-$end)';

  static final _number = RegExp(r'^\d+$');
}

/// Normalisation shared by the parser and its lexicons, so a word is
/// written once in the lexicon and still matches every common spelling.
///
/// - Arabic-Indic (٠–٩) and Persian (۰–۹) digits → 0–9; `٫`/`٬` → `.`/`,`.
/// - `أ إ آ` → `ا`, `ة` → `ه`, `ى` → `ي`, `ؤ` → `و`, `ئ` → `ي`.
/// - Tatweel and Arabic diacritics removed.
/// - Latin letters lower-cased.
class Normalizer {
  static const _arabicIndicZero = 0x0660;
  static const _persianZero = 0x06F0;

  /// The normalised form of one character, or '' to drop it.
  static String char(int code) {
    if (code >= _arabicIndicZero && code <= _arabicIndicZero + 9) {
      return String.fromCharCode(0x30 + code - _arabicIndicZero);
    }
    if (code >= _persianZero && code <= _persianZero + 9) {
      return String.fromCharCode(0x30 + code - _persianZero);
    }
    switch (code) {
      case 0x0623: // أ
      case 0x0625: // إ
      case 0x0622: // آ
      case 0x0671: // ٱ
        return 'ا';
      case 0x0629: // ة
        return 'ه';
      case 0x0649: // ى
        return 'ي';
      case 0x0624: // ؤ
        return 'و';
      case 0x0626: // ئ
        return 'ي';
      case 0x066B: // ٫ Arabic decimal separator
        return '.';
      case 0x066C: // ٬
      case 0x060C: // ، Arabic comma
        return ',';
      case 0x061B: // ؛
        return ';';
      case 0x061F: // ؟
        return '?';
      case 0x0640: // tatweel
        return '';
    }
    if (code >= 0x064B && code <= 0x065F) return ''; // harakat
    if (code == 0x0670) return ''; // superscript alef
    return String.fromCharCode(code).toLowerCase();
  }

  /// [input] normalised as a whole (used for lexicon entries).
  static String text(String input) {
    final b = StringBuffer();
    for (final r in input.runes) {
      b.write(char(r));
    }
    return b.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static bool _isDigit(String c) => c.codeUnitAt(0) >= 0x30 && c.codeUnitAt(0) <= 0x39;
  static bool _isLetter(String c) {
    final u = c.codeUnitAt(0);
    return (u >= 0x61 && u <= 0x7A) || (u >= 0x0620 && u <= 0x06FF) || u > 0x07FF;
  }

  /// Splits [input] into tokens. Letters and digits form separate tokens
  /// (`5pm` → `5`, `pm`; `الساعة٥` → `الساعه`, `5`), except that `:`, `.`
  /// and `/` between digits stay inside a number (`17:30`, `5.30`, `5/11`)
  /// and a leading `+` stays with a number (`+2010…`).
  static List<Token> tokenize(String input) {
    // Normalised characters with the original index each came from.
    final chars = <String>[];
    final origin = <int>[];
    for (var i = 0; i < input.length;) {
      final code = input.codeUnitAt(i);
      var len = 1;
      var rune = code;
      if (code >= 0xD800 && code <= 0xDBFF && i + 1 < input.length) {
        rune = 0x10000 + ((code - 0xD800) << 10) + (input.codeUnitAt(i + 1) - 0xDC00);
        len = 2;
      }
      final n = char(rune);
      for (final c in n.split('')) {
        chars.add(c);
        origin.add(i);
      }
      i += len;
    }

    final tokens = <Token>[];
    var i = 0;
    while (i < chars.length) {
      final c = chars[i];
      if (_isDigit(c) || (c == '+' && i + 1 < chars.length && _isDigit(chars[i + 1]))) {
        final start = i;
        i++;
        while (i < chars.length) {
          final d = chars[i];
          if (_isDigit(d)) {
            i++;
          } else if ((d == ':' || d == '.' || d == '/') &&
              i + 1 < chars.length &&
              _isDigit(chars[i + 1]) &&
              _isDigit(chars[i - 1])) {
            i++;
          } else {
            break;
          }
        }
        tokens.add(Token(chars.sublist(start, i).join(), origin[start], _endOf(origin, input, i)));
      } else if (_isLetter(c)) {
        final start = i;
        while (i < chars.length && _isLetter(chars[i])) {
          i++;
        }
        tokens.add(Token(chars.sublist(start, i).join(), origin[start], _endOf(origin, input, i)));
      } else {
        i++;
      }
    }
    return tokens;
  }

  static int _endOf(List<int> origin, String input, int i) =>
      i < origin.length ? origin[i] : input.length;
}
