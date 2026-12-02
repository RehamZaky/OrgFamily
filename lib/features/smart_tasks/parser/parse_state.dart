import 'lexicon.dart';
import 'normalizer.dart';
import 'parse_context.dart';
import 'smart_task_draft.dart';

/// Working state of one parse: the tokens, which of them an extractor has
/// already claimed, and what was found. Extractors only match unclaimed
/// tokens, so each word is understood once.
class ParseState {
  ParseState(this.text, this.ctx)
      : tokens = splitPrefixes(Normalizer.tokenize(text), Lexicon.instance.knownWords) {
    claimed = List.filled(tokens.length, false);
  }

  final String text;
  final ParseContext ctx;
  final List<Token> tokens;
  late final List<bool> claimed;
  final Lexicon lex = Lexicon.instance;
  final List<RecognizedSpan> spans = [];

  int get length => tokens.length;
  Token operator [](int i) => tokens[i];

  bool free(int i, [int len = 1]) {
    if (i < 0 || i + len > tokens.length) return false;
    for (var k = i; k < i + len; k++) {
      if (claimed[k]) return false;
    }
    return true;
  }

  /// Length of the longest phrase of [set] at [i] made of unclaimed tokens.
  int match(PhraseSet set, int i) {
    if (i >= tokens.length) return 0;
    final n = set.match(tokens, i);
    return n > 0 && free(i, n) ? n : 0;
  }

  (V, int)? matchMap<V>(PhraseMap<V> map, int i) {
    if (i >= tokens.length) return null;
    final m = map.match(tokens, i);
    if (m == null || !free(i, m.$2)) return null;
    return m;
  }

  /// The integer at [i] if it's a plain unclaimed number.
  int? number(int i) => i < tokens.length && !claimed[i] ? tokens[i].intValue : null;

  /// Claims tokens [a, b) as [kind] — plus up to two filler words right
  /// before them ("on", "at", `يوم`, `و`…) so the title doesn't keep them.
  void claim(int a, int b, SpanKind kind, {bool takeFillers = true}) {
    var start = a;
    if (takeFillers) {
      for (var k = 0; k < 2; k++) {
        final j = start - 1;
        if (j < 0 || claimed[j] || lex.fillers.match(tokens, j) != 1) break;
        start = j;
      }
    }
    for (var k = start; k < b; k++) {
      claimed[k] = true;
    }
    spans.add(RecognizedSpan(kind, tokens[start].start, tokens[b - 1].end));
  }

  /// Records a span without claiming it (the words stay in the title).
  void mark(int a, int b, SpanKind kind) =>
      spans.add(RecognizedSpan(kind, tokens[a].start, tokens[b - 1].end));

  /// The original text of tokens [a, b).
  String original(int a, int b) => text.substring(tokens[a].start, tokens[b - 1].end);
}
