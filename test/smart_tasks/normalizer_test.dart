import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/features/smart_tasks/parser/lexicon.dart';
import 'package:org_family/features/smart_tasks/parser/normalizer.dart';

List<String> words(String s) =>
    splitPrefixes(Normalizer.tokenize(s), Lexicon.instance.knownWords).map((t) => t.text).toList();

void main() {
  group('Normalizer', () {
    test('Arabic-Indic and Persian digits become ASCII', () {
      expect(Normalizer.text('٠١٢٣٤٥٦٧٨٩'), '0123456789');
      expect(Normalizer.text('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
      expect(Normalizer.text('١٧:٣٠'), '17:30');
    });

    test('letter variants, tatweel and diacritics', () {
      expect(Normalizer.text('أإآ'), 'ااا');
      expect(Normalizer.text('الساعة'), 'الساعه');
      expect(Normalizer.text('اشترى'), 'اشتري');
      expect(Normalizer.text('مـسـاءً'), 'مساء');
      expect(Normalizer.text('بُكْرَة'), 'بكره');
      expect(Normalizer.text('Call MOM'), 'call mom');
    });

    test('tokens keep their spans into the original text', () {
      const text = 'اتصل بماما الساعة ٨';
      final t = Normalizer.tokenize(text);
      expect(t.map((x) => x.text), ['اتصل', 'بماما', 'الساعه', '8']);
      expect(text.substring(t[1].start, t[1].end), 'بماما');
      expect(text.substring(t[3].start, t[3].end), '٨');
    });

    test('letters and digits split; time, date and phone forms stay whole', () {
      expect(Normalizer.tokenize('5pm').map((t) => t.text), ['5', 'pm']);
      expect(Normalizer.tokenize('الساعة٥م').map((t) => t.text), ['الساعه', '5', 'م']);
      expect(Normalizer.tokenize('17:30 5.30 5/11 +201001234567').map((t) => t.text),
          ['17:30', '5.30', '5/11', '+201001234567']);
      expect(Normalizer.tokenize('ok, then.').map((t) => t.text), ['ok', 'then']);
    });
  });

  group('splitPrefixes', () {
    test('splits و/ب/ل/ف only before a known word', () {
      expect(words('وفكرني'), ['و', 'فكرني']);
      expect(words('بربع'), ['ب', 'ربع']);
      expect(words('بساعة'), ['ب', 'ساعه']);
      expect(words('وبكرة'), ['و', 'بكره']);
    });

    test('keeps whole words — including ones that start with a prefix letter', () {
      expect(words('بكرة'), ['بكره']);
      expect(words('بماما'), ['بماما']);
      expect(words('بالليل'), ['بالليل']);
      expect(words('لبن'), ['لبن']);
    });
  });
}
