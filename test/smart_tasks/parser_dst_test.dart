// Clock changes in Africa/Cairo (2026): clocks jump from 00:00 to 01:00 on
// Friday 24 April (00:00–00:59 doesn't exist) and fall back from 24:00 to
// 23:00 on Thursday 29 October (23:00–23:59 happens twice).
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/features/smart_tasks/domain/smart_task_form.dart';
import 'package:org_family/features/smart_tasks/parser/parse_context.dart';
import 'package:org_family/features/smart_tasks/parser/smart_task_draft.dart';
import 'package:org_family/features/smart_tasks/parser/smart_task_parser.dart';
import 'package:org_family/features/smart_tasks/parser/validation.dart';
import 'package:timezone/timezone.dart' as tz;

import 'golden_support.dart';

void main() {
  setUpAll(setUpZones);
  const parser = SmartTaskParser();

  group('checkLocalTime (Cairo 2026)', () {
    test('00:30 on 24 April does not exist; 01:30 does', () {
      expect(checkLocalTime(cairo, dt(2026, 4, 24), hm(0, 30)).status, LocalTimeStatus.nonexistent);
      expect(checkLocalTime(cairo, dt(2026, 4, 24), hm(1, 30)).status, LocalTimeStatus.normal);
    });

    test('23:30 on 29 October happens twice, one hour apart; 22:30 once', () {
      final c = checkLocalTime(cairo, dt(2026, 10, 29), hm(23, 30));
      expect(c.status, LocalTimeStatus.repeated);
      expect(c.instants, hasLength(2));
      expect(c.instants[1].difference(c.instants[0]), const Duration(hours: 1));
      expect(checkLocalTime(cairo, dt(2026, 10, 29), hm(22, 30)).status, LocalTimeStatus.normal);
    });

    test('an ordinary day is normal', () {
      expect(checkLocalTime(cairo, dt(2026, 10, 20), hm(18)).status, LocalTimeStatus.normal);
    });
  });

  group('parser and form on clock-change days', () {
    ParseContext april() => refContext(m: 4, d: 1);

    test('a time inside the spring gap is blocking: pick another time', () {
      final d = parser.parse('call dad at 00:30 on 24/4', april());
      expect(d.has(SmartIssueType.nonexistentLocalTime), isTrue, reason: '$d');
      final form = SmartTaskForm.fromDraft(d, id: 'x');
      expect(form.canSave(april()), isFalse);
      form.setTime(hm(1, 30));
      expect(form.canSave(april()), isTrue);
    });

    test('a repeated time is blocking until one occurrence is chosen; the chosen instant is saved', () {
      final ctx = refContext();
      final d = parser.parse('call dad at 23:30 on 29/10', ctx);
      expect(d.has(SmartIssueType.repeatedLocalTime), isTrue);
      final form = SmartTaskForm.fromDraft(d, id: 'x');
      expect(form.validate(ctx).map((i) => i.type), contains(SmartIssueType.repeatedLocalTime));
      expect(form.canSave(ctx), isFalse);

      final instants = form.repeatedInstants(ctx);
      expect(instants, hasLength(2));
      form.dstInstantMs = instants[1].millisecondsSinceEpoch; // the second 23:30
      expect(form.canSave(ctx), isTrue);
      final save = form.toSave(ctx, defaultReminderSetting: null);
      expect(save.dueDate!.millisecondsSinceEpoch, instants[1].millisecondsSinceEpoch);
      expect(save.dueTimeMinutes, hm(23, 30));
    });

    test('changing the time clears the chosen occurrence', () {
      final ctx = refContext();
      final form = SmartTaskForm.fromDraft(parser.parse('call dad at 23:30 on 29/10', ctx), id: 'x');
      form.dstInstantMs = form.repeatedInstants(ctx).first.millisecondsSinceEpoch;
      form.setTime(hm(23, 45));
      expect(form.dstInstantMs, isNull);
      expect(form.canSave(ctx), isFalse);
    });
  });

  group('determinism', () {
    test('same text and context → identical result, every time', () {
      const inputs = [
        'اتصل بماما يوم الجمعة الساعة ٨ وفكرني قبلها بربع ساعة',
        'Pay electricity bill every month on the 5th',
        'Call Ahmed 01001234567 tomorrow 17:30, remind me 1 hour before',
      ];
      for (final t in inputs) {
        final a = parser.parse(t, refContext()).toString();
        for (var k = 0; k < 5; k++) {
          expect(parser.parse(t, refContext()).toString(), a);
        }
      }
    });

    test('results depend only on the injected clock — never on the device clock', () {
      final a = parser.parse('Gym tomorrow at 6pm', refContext());
      final b = parser.parse('Gym tomorrow at 6pm', refContext(y: 2030, m: 1, d: 1));
      expect(a.date, dt(2026, 10, 21));
      expect(b.date, dt(2030, 1, 2));
      // The same moment expressed in another zone: dates follow that zone.
      final utcCtx = ParseContext(now: tz.TZDateTime(tz.UTC, 2026, 10, 20, 23, 30));
      expect(parser.parse('Gym tomorrow', utcCtx).date, dt(2026, 10, 21));
    });
  });
}
