import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/features/smart_tasks/domain/smart_task_form.dart';
import 'package:org_family/features/smart_tasks/parser/smart_task_draft.dart';
import 'package:org_family/features/smart_tasks/parser/smart_task_parser.dart';

import 'golden_support.dart';

void main() {
  setUpAll(setUpZones);
  const parser = SmartTaskParser();
  SmartTaskForm form(String text) => SmartTaskForm.fromDraft(parser.parse(text, refContext()), id: 'id-1');

  test('a call task: its number moves from the title into the call line', () {
    final ctx = refContext();
    final f = form('Call Ahmed 01001234567 tomorrow 17:30');
    expect(f.validate(ctx), isEmpty);
    expect(f.canSave(ctx), isTrue);
    expect(f.isCall, isTrue);
    expect(f.title, 'Call Ahmed');
    final save = f.toSave(ctx, defaultReminderSetting: 0);
    expect((save.title, save.description), ('Call Ahmed', '📞 Call: 0100 123 4567'));

    final appt = form('Dentist appointment tomorrow at 4 pm');
    expect(appt.validate(ctx), isEmpty);
    expect(appt.destination, SmartDestination.event, reason: 'an appointment at a time is suggested as an event');
    expect(appt.canSave(ctx), isTrue);
  });

  test('an ambiguous hour is never guessed: saving waits for a choice', () {
    final ctx = refContext();
    final f = form('اتصل بماما يوم الجمعة الساعة ٦');
    expect(f.timeMinutes, isNull);
    expect(f.timeCandidates, [hm(6), hm(18)]);
    expect(f.canSave(ctx), isFalse);
    f.setTime(hm(18));
    expect(f.canSave(ctx), isTrue);
    expect(f.toSave(ctx, defaultReminderSetting: null).dueTimeMinutes, hm(18));
  });

  test('a recognised repeat needs explicit acknowledgement and is never saved', () {
    final ctx = refContext();
    final f = form('Walk the dog every day at 7pm');
    expect(f.validate(ctx).map((i) => i.type), contains(SmartIssueType.recurrenceNotSaved));
    expect(f.canSave(ctx), isFalse);
    f.recurrenceAcknowledged = true;
    expect(f.canSave(ctx), isTrue);
    // SmartTaskSave has no recurrence at all: the task is saved once.
    final save = f.toSave(ctx, defaultReminderSetting: null);
    expect(save.dueTimeMinutes, hm(19));
  });

  test('part of the day only, vague date, conflicts and past dates block until fixed', () {
    final ctx = refContext();
    final part = form('Call mom in the morning');
    expect(part.canSave(ctx), isFalse);
    part.setTime(hm(9, 30));
    // No date was said: a time already passed today means tomorrow.
    expect(part.effectiveDate(ctx), dt(2026, 10, 21));
    expect(part.canSave(ctx), isTrue);
    part.setDate(dt(2026, 10, 20));
    expect(part.canSave(ctx), isFalse, reason: '09:30 today has passed');

    final vague = form('meeting next week');
    expect(vague.canSave(ctx), isFalse);
    vague.setDate(dt(2026, 10, 28));
    expect(vague.canSave(ctx), isTrue);

    final conflict = form('Meeting tomorrow or Friday');
    expect(conflict.canSave(ctx), isFalse);
    conflict.setDate(dt(2026, 10, 23));
    expect(conflict.canSave(ctx), isTrue);

    final past = form('Submit form on 5/10');
    expect(past.canSave(ctx), isFalse);
    expect(past.suggestedDateIfPast, dt(2027, 10, 5));
    past.setDate(past.suggestedDateIfPast!);
    expect(past.canSave(ctx), isTrue);
  });

  test('"before" reminder without a time blocks; removing the time resets it', () {
    final ctx = refContext();
    final f = form('Call mom tomorrow, remind me 15 minutes before');
    expect(f.validate(ctx).map((i) => i.type), contains(SmartIssueType.reminderWithoutTime));
    f.setTime(hm(18));
    expect(f.canSave(ctx), isTrue);
    expect(f.toSave(ctx, defaultReminderSetting: null).reminderType, TaskReminderType.offset);
    f.setTime(null);
    expect(f.reminderMode, ReminderMode.asDefault);
  });

  test('maps kind to the existing category, and uses the usual reminder when none was said', () {
    final ctx = refContext();
    expect(form('اشتري لبن بكرة').toSave(ctx, defaultReminderSetting: 0).category, TaskCategory.shopping);
    expect(form('Pay rent tomorrow').toSave(ctx, defaultReminderSetting: 0).category, TaskCategory.finance);
    expect(form('Dentist tomorrow').toSave(ctx, defaultReminderSetting: 0).category,
        TaskCategory.appointments);
    expect(form('Call mom tomorrow').toSave(ctx, defaultReminderSetting: 0).category, TaskCategory.other);

    final timed = form('Gym tomorrow at 6pm').toSave(ctx, defaultReminderSetting: 30);
    expect((timed.reminderType, timed.reminderOffsetMinutes), (TaskReminderType.offset, 30));
    final dateOnly = form('Gym tomorrow').toSave(ctx, defaultReminderSetting: 30);
    expect(dateOnly.reminderType, TaskReminderType.dueTime);
    expect(dateOnly.dueTimeMinutes, isNull);
    final none = form('Gym tomorrow at 6pm').toSave(ctx, defaultReminderSetting: null);
    expect(none.reminderType, TaskReminderType.none);
  });

  test('"remind me at" becomes a custom reminder on the task date', () {
    final ctx = refContext();
    final s = form('Call mom tomorrow at 6pm remind me at 5pm').toSave(ctx, defaultReminderSetting: null);
    expect(s.reminderType, TaskReminderType.custom);
    expect(s.reminderAt, DateTime(2026, 10, 21, 17));
  });

  test('without a date the task date is shown explicitly: today, or tomorrow for a passed time', () {
    final ctx = refContext();
    expect(form('Buy milk').effectiveDate(ctx), dt(2026, 10, 20));
    final f = form('remind me to call mom at 5');
    f.setTime(hm(5));
    expect(f.effectiveDate(ctx), dt(2026, 10, 21));
    f.setTime(hm(17));
    expect(f.effectiveDate(ctx), dt(2026, 10, 20));
  });

  test('an empty title can\'t be saved', () {
    final ctx = refContext();
    final f = form('Buy milk tomorrow');
    f.title = '   ';
    expect(f.canSave(ctx), isFalse);
  });

  test('an event: needs a start time; the end must come after the start; one event is described', () {
    final ctx = refContext();
    final f = form('meeting tomorrow at 3pm');
    expect(f.destination, SmartDestination.event);
    f.endMinutes = hm(14);
    expect(f.validate(ctx).map((i) => i.type), contains(SmartIssueType.endBeforeStart));
    expect(f.canSave(ctx), isFalse);
    f.endMinutes = hm(16);
    expect(f.canSave(ctx), isTrue);
    final e = f.toEvent(ctx);
    expect((e.title, e.startAt, e.endAt), ('meeting', DateTime(2026, 10, 21, 15), DateTime(2026, 10, 21, 16)));
    f.setTime(null);
    expect(f.validate(ctx).map((i) => i.type), contains(SmartIssueType.eventNeedsStartTime));
    f.destination = SmartDestination.task;
    expect(f.canSave(ctx), isTrue, reason: 'a task without a time is fine');
  });

  test('events not allowed for this profile: never suggested', () {
    final d = parser.parse('meeting tomorrow at 3pm', refContext());
    expect(SmartTaskForm.fromDraft(d, id: 'x', eventsAllowed: false).destination, SmartDestination.task);
  });

  test('"remind me 30 minutes before" with an AM/PM still to choose: one question, not two', () {
    final ctx = refContext();
    final f = form('call dad tomorrow at 8 remind me 30 minutes before');
    expect(f.validate(ctx).map((i) => i.type), [SmartIssueType.ambiguousTime]);
    f.setTime(hm(20));
    expect(f.validate(ctx), isEmpty);
    f.setTime(null);
    expect(f.reminderMode, ReminderMode.asDefault, reason: 'clearing the time drops a "before" reminder');
    expect(f.validate(ctx), isEmpty);
  });
}
