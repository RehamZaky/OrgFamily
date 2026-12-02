import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/features/smart_tasks/call/call_task.dart';

/// Smart Tasks Phase 2: what a call task is, the numbers it dials, and the
/// call line in its notes. Pure logic, no app.
void main() {
  group('call recognition', () {
    for (final t in [
      'Call Ahmed',
      'call the plumber tomorrow',
      'Phone mom',
      'ring dad at 5',
      'remind me to call Sara',
      'اتصل بماما',
      'كلم خالتي بكرة',
      'رن على بابا',
      'فكرني اكلم احمد',
      'اتصل ب٠١٠٠١٢٣٤٥٦٧',
    ]) {
      test('a call: "$t"', () => expect(CallTask.isCallTitle(t), isTrue));
    }
    for (final t in [
      'Pay the plumber 01001234567',
      'buy 2 bottles 01001234567',
      '01001234567',
      'ادفع للسباك ٠١٠٠١٢٣٤٥٦٧',
      'pay the bill and call the bank',
      'Walk the dog',
      'Recall the order',
    ]) {
      test('not a call: "$t"', () {
        expect(CallTask.isCallTitle(t), isFalse);
        expect(CallTask.isCallTask(t, null), isFalse, reason: 'a number alone never makes a call task');
      });
    }

    test('the call line makes a call task whatever the title says', () {
      expect(CallTask.isCallTask('Ahmed', 'bring the papers\n📞 Call'), isTrue);
      expect(CallTask.isCallTask('Ahmed', '📞 اتصال: 0100 123 4567'), isTrue);
      expect(CallTask.isCallTask('Ahmed', 'call him maybe'), isFalse, reason: 'only a 📞 line counts');
    });
  });

  group('phone numbers', () {
    test('formats and digits', () {
      expect(CallTask.extractPhones('Call Ahmed 01001234567'), ['01001234567']);
      expect(CallTask.extractPhones('0100 123 4567'), ['01001234567']);
      expect(CallTask.extractPhones('0100-123-4567'), ['01001234567']);
      expect(CallTask.extractPhones('+20 100 123 4567'), ['+201001234567']);
      expect(CallTask.extractPhones('اتصل ب٠١٠٠١٢٣٤٥٦٧'), ['01001234567']);
      expect(CallTask.extractPhones('۰۱۰۰۱۲۳۴۵۶۷'), ['01001234567']);
      expect(CallTask.extractPhones('0100 123 4567 or 0122 765 4321'), ['01001234567', '01227654321']);
    });

    test('never dates, times, amounts or short codes', () {
      for (final t in [
        'on 21/10/2026',
        'at 17:30',
        'pay 1500 جنيه',
        'order 12345',
        'from 21-10-2026',
        'price 12.50',
        'room 2026 floor 3',
      ]) {
        expect(CallTask.extractPhones(t), isEmpty, reason: t);
      }
    });

    test('the same number written two ways is one number', () {
      expect(CallTask.sameNumberKey('+201001234567'), CallTask.sameNumberKey('01001234567'));
      expect(CallTask.numbersToDial('Call Ahmed +20 100 123 4567', '📞 Call: 0100 123 4567'), ['01001234567']);
    });

    test('the call line comes first, then the title', () {
      expect(CallTask.numbersToDial('Call 0122 765 4321', '📞 Call: 0100 123 4567'),
          ['01001234567', '01227654321']);
      expect(CallTask.numbersToDial('Call Ahmed', '📞 Call'), isEmpty);
      expect(CallTask.numbersToDial('Call Ahmed', 'note with 0155 555 5555 elsewhere'), isEmpty,
          reason: 'numbers in ordinary notes are not dialled');
    });

    test('taking numbers out of a title', () {
      expect(CallTask.withoutPhones('Call Ahmed 01001234567'), 'Call Ahmed');
      expect(CallTask.withoutPhones('Call Ahmed 0100 123 4567 about the car'), 'Call Ahmed about the car');
      expect(CallTask.withoutPhones('اتصل بالسباك ٠١٢٢٧٦٥٤٣٢١'), 'اتصل بالسباك');
      expect(CallTask.withoutPhones('Call Ahmed'), 'Call Ahmed');
      expect(CallTask.withoutPhones('Call Sara 01001234567 or 01117654321 today'), 'Call Sara today');
      expect(CallTask.withoutPhones('كلم سارة ٠١٠٠١٢٣٤٥٦٧ أو ٠١١١٧٦٥٤٣٢١'), 'كلم سارة');
      expect(CallTask.withoutPhones('Call Sara or Mona 01001234567'), 'Call Sara or Mona',
          reason: 'a joining word between names stays');
    });
  });

  group('reminder title', () {
    test('📞 for call tasks, once; others untouched', () {
      expect(CallTask.reminderTitle('Call Ahmed', isCall: true), '📞 Call Ahmed');
      expect(CallTask.reminderTitle('📞 Call Ahmed', isCall: true), '📞 Call Ahmed');
      expect(CallTask.reminderTitle('  📞 Call Ahmed', isCall: true), '  📞 Call Ahmed');
      expect(CallTask.reminderTitle('كلم ماما', isCall: true), '📞 كلم ماما');
      expect(CallTask.reminderTitle('Pay the plumber 01001234567', isCall: false), 'Pay the plumber 01001234567');
    });
  });

  group('the call line in notes', () {
    test('added after existing notes, which are kept exactly', () {
      expect(CallTask.withCallLine(null, numbers: ['01001234567'], label: 'Call'), '📞 Call: 0100 123 4567');
      expect(CallTask.withCallLine('', label: 'Call'), '📞 Call');
      expect(CallTask.withCallLine('Bring the papers\n  - and the key', numbers: ['01001234567'], label: 'Call'),
          'Bring the papers\n  - and the key\n📞 Call: 0100 123 4567');
    });

    test('an existing line is extended, never duplicated', () {
      const notes = 'Papers\n📞 Call: 0100 123 4567\nAfter 5';
      expect(CallTask.withCallLine(notes, numbers: ['+201001234567'], label: 'Call'), notes,
          reason: 'same number written differently');
      expect(CallTask.withCallLine(notes, numbers: ['01227654321'], label: 'Call'),
          'Papers\n📞 Call: 0100 123 4567, 0122 765 4321\nAfter 5');
      expect(CallTask.withCallLine('📞 Call', numbers: ['01001234567'], label: 'اتصال'), '📞 Call: 0100 123 4567',
          reason: 'keeps the existing label');
      expect(CallTask.withCallLine('📞 Call', label: 'Call'), '📞 Call');
    });

    test('removing it leaves everything else', () {
      expect(CallTask.withoutCallLine('Papers\n📞 Call: 0100 123 4567\nAfter 5'), 'Papers\nAfter 5');
      expect(CallTask.withoutCallLine('📞 Call'), isNull);
      expect(CallTask.withoutCallLine('Just notes'), 'Just notes');
    });
  });
}
