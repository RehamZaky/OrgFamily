// English golden cases. Reference clock: Tue 20 Oct 2026, 10:00, Cairo.
// Weekdays from there: Wed 21, Thu 22, Fri 23, Sat 24, Sun 25, Mon 26,
// next Tue 27.
import 'package:org_family/features/smart_tasks/parser/smart_task_draft.dart';

import 'golden_support.dart';

const call = SmartTaskKind.call;
const shop = SmartTaskKind.shopping;
const pay = SmartTaskKind.payment;
const appt = SmartTaskKind.appointment;
const general = SmartTaskKind.general;
const amb = SmartIssueType.ambiguousTime;
const recNote = SmartIssueType.recurrenceNotSaved;

void main() {
  runGolden('en core', [
    // The examples from the requirements.
    G('Pay electricity bill every month on the 5th',
        kind: pay, title: 'Pay electricity bill', date: dt(2026, 11, 5), noTime: true,
        recurrence: RecurrenceKind.monthly, dayOfMonth: 5, issues: {recNote}),
    G('Call Ahmed 01001234567 tomorrow 17:30, remind me 1 hour before',
        kind: call, title: 'Call Ahmed 01001234567', date: dt(2026, 10, 21), time: hm(17, 30),
        before: 60, phone: '01001234567', issues: <SmartIssueType>{}),
    G('Pay the plumber 01001234567 tomorrow', kind: SmartTaskKind.payment, phone: '01001234567'),
    G('buy 2 bottles 01001234567', kind: SmartTaskKind.shopping, phone: '01001234567'),
    G('01001234567 tomorrow', kind: SmartTaskKind.general, phone: '01001234567'),
    G('Dentist appointment next Friday at 4 pm',
        kind: appt, title: 'Dentist appointment', date: dt(2026, 10, 23), time: hm(16), issues: <SmartIssueType>{}),
    G('Birthday party for Sara on 31/12',
        kind: appt, title: 'Birthday party for Sara', date: dt(2026, 12, 31), noTime: true, issues: <SmartIssueType>{}),
    G('Water plants every weekday',
        title: 'Water plants', recurrence: RecurrenceKind.unsupported, issues: {recNote}),

    // Plain text stays plain.
    G('buy 5 apples', kind: shop, title: 'buy 5 apples', noDate: true, noTime: true, issues: {}),
    G('Read 20 pages', kind: general, title: 'Read 20 pages', noDate: true, noTime: true, issues: {}),
    G('Buy 2 kg tomatoes', kind: shop, noTime: true, issues: {}),
    G('Pay 1.5k for school fees', kind: pay, noTime: true),
    G('Pick up kids at 3 PM', kind: general, title: 'Pick up kids', time: hm(15)),

    // Times.
    G('Buy milk today at 6pm', kind: shop, title: 'Buy milk', date: dt(2026, 10, 20), time: hm(18), issues: {}),
    G('Buy milk at 9am', date: dt(2026, 10, 21), time: hm(9)), // already past today
    G('Buy milk at 11am', date: dt(2026, 10, 20), time: hm(11)),
    G('Call grandma at noon', time: hm(12), date: dt(2026, 10, 20)),
    G('Take medicine at midnight', time: 0, date: dt(2026, 10, 21)),
    G('Call mom at 5:30', candidates: [hm(5, 30), hm(17, 30)], issues: {amb}),
    G('Call mom at 17:30', time: hm(17, 30)),
    G('Call mom at 0:15 tomorrow', time: 15, date: dt(2026, 10, 21)),
    G('Call mom at half past 5 pm', time: hm(17, 30)),
    G('Call mom at quarter to 6 pm', time: hm(17, 45)),
    G('Call mom at quarter past 7', candidates: [hm(7, 15), hm(19, 15)]),
    G('Meeting at 5 in the afternoon on Thursday', time: hm(17), date: dt(2026, 10, 22)),
    G('Get groceries at 7 in the evening', kind: shop, time: hm(19)),
    G('Meeting at 2:30pm on Wed', time: hm(14, 30), date: dt(2026, 10, 21)),
    G('Meeting at 14:30 on wed', time: hm(14, 30), date: dt(2026, 10, 21)),
    G('meeting at 9 tomorrow morning', time: hm(9), date: dt(2026, 10, 21)),
    G('meeting at 9 tomorrow evening', time: hm(21)),
    G('meeting at 12 pm tomorrow', time: hm(12)),
    G('meeting at 12 am tomorrow', time: 0),
    G('meeting at 12 tomorrow', candidates: [0, hm(12)]),
    G('tomorrow morning at 8 gym', title: 'gym', date: dt(2026, 10, 21), time: hm(8)),
    G('Lunch with Sam at 1 tomorrow',
        date: dt(2026, 10, 21), candidates: [hm(1), hm(13)], issues: {amb}),
    G('remind me to call mom at 5',
        kind: call, title: 'call mom', noDate: true, candidates: [hm(5), hm(17)], issues: {amb}),
    G('Take out trash tonight',
        date: dt(2026, 10, 20), part: PartOfDay.night, noTime: true, issues: {SmartIssueType.partOfDayOnly}),
    G('Take out trash tonight at 9', time: hm(21), date: dt(2026, 10, 20)),
    G('Call mom in the morning', part: PartOfDay.morning, issues: {SmartIssueType.partOfDayOnly}),
    G('Call +201001234567 tonight at 8', phone: '+201001234567', time: hm(20), date: dt(2026, 10, 20)),
    G('Call 0100 123 4567 about the car', phone: '01001234567', kind: call),
    G('Book a table for Friday at 8pm', kind: appt, date: dt(2026, 10, 23), time: hm(20)),

    // Dates.
    G('Pay rent on the 1st', kind: pay, date: dt(2026, 11, 1)),
    G('Pay rent on the 25th', date: dt(2026, 10, 25)),
    G('Exam on the 20th', date: dt(2026, 10, 20), issues: {}),
    G('Call the bank on 5 Nov', kind: call, date: dt(2026, 11, 5)),
    G('Call the bank on November 5th 2027', date: dt(2027, 11, 5)),
    G('Pay bill on December 1', date: dt(2026, 12, 1)),
    G('Pay bill Dec 1st', date: dt(2026, 12, 1)),
    G('Visit grandma on Sunday', kind: appt, date: dt(2026, 10, 25)),
    G('Visit grandma this Sunday', date: dt(2026, 10, 25)),
    G('Visit grandma next Sunday', date: dt(2026, 10, 25)),
    G('Gym on Tuesday at 6pm', date: dt(2026, 10, 20), time: hm(18)),
    G('Gym on Tuesday at 8am', date: dt(2026, 10, 27), time: hm(8)),
    G('Gym on Tuesday', date: dt(2026, 10, 27), noTime: true),
    G('Gym next Tuesday at 6pm', date: dt(2026, 10, 27)),
    G('Doctor in 3 days', kind: appt, date: dt(2026, 10, 23)),
    G('Doctor in a week', date: dt(2026, 10, 27)),
    G('Buy bread yesterday', date: dt(2026, 10, 19), issues: {SmartIssueType.pastDate}),
    G('Submit form on 5/10', date: dt(2026, 10, 5), issues: {SmartIssueType.pastDate}),
    G('Submit form on 31/11', noDate: true, issues: {SmartIssueType.invalidDate}),
    G('meeting next week', kind: appt, noDate: true, issues: {SmartIssueType.vagueDate}),
    G('Meeting tomorrow or Friday', issues: {SmartIssueType.conflictingDates}),
    G('Meeting tomorrow at 5pm and at 6pm', issues: {SmartIssueType.conflictingTimes}),

    // Repeats (recognised, never saved in Phase 1).
    G('Pay installment every month', recurrence: RecurrenceKind.monthly, noDate: true, issues: {recNote}),
    G('Walk the dog every day at 7pm',
        recurrence: RecurrenceKind.daily, time: hm(19), date: dt(2026, 10, 20)),
    G('Walk the dog daily', recurrence: RecurrenceKind.daily, title: 'Walk the dog'),
    G('Team meeting every Monday at 10am',
        recurrence: RecurrenceKind.weekly, weekday: 1, date: dt(2026, 10, 26), time: hm(10)),
    G('Clean the car every 2 weeks', recurrence: RecurrenceKind.unsupported, title: 'Clean the car'),
    G('Birthday every year', recurrence: RecurrenceKind.unsupported),
    G('Water plants every other day', recurrence: RecurrenceKind.unsupported),
    G('Water plants weekly', recurrence: RecurrenceKind.weekly),
    G('Water plants yearly', recurrence: RecurrenceKind.unsupported),
    G('Buy milk', noRecurrence: true),

    // Reminders.
    G('Call mom at 5pm and remind me 15 minutes before', title: 'Call mom', time: hm(17), before: 15),
    G('Call mom at 5pm, remind me half an hour before', before: 30),
    G('Call mom tomorrow at 6pm and remind me a day before', before: 1440),
    G('Call mom tomorrow at 6pm remind me 2 hours earlier', before: 120),
    G('Call mom tomorrow, remind me 15 minutes before',
        before: 15, issues: {SmartIssueType.reminderWithoutTime}),
    G('Call mom tomorrow at 6pm remind me at 5pm', time: hm(18), reminderAt: hm(17)),
    G('Call mom tomorrow at 6pm remind me at 5',
        reminderCandidates: [hm(5), hm(17)], issues: {SmartIssueType.ambiguousReminderTime}),
    G('Remind me to stretch', title: 'stretch', issues: {}),
  ]);

  // Generated: weekdays (bare, "next", with a time still ahead today).
  const names = {
    'monday': 1, 'tuesday': 2, 'wednesday': 3, 'thursday': 4, 'friday': 5, 'saturday': 6, 'sunday': 7,
  };
  const abbr = {'mon': 1, 'tue': 2, 'wed': 3, 'thu': 4, 'fri': 5, 'sat': 6, 'sun': 7};
  int bare(int wd) => (wd - 2 + 7) % 7 == 0 ? 7 : (wd - 2 + 7) % 7;
  runGolden('en weekdays', [
    for (final e in names.entries) ...[
      G('Gym on ${e.key}', date: dt(2026, 10, 20 + bare(e.value)), noTime: true),
      G('Gym next ${e.key}', date: dt(2026, 10, 20 + bare(e.value))),
      G('Gym ${e.key} at 6pm',
          date: dt(2026, 10, 20 + (e.value == 2 ? 0 : bare(e.value))), time: hm(18)),
    ],
    for (final e in abbr.entries) G('Gym ${e.key}', date: dt(2026, 10, 20 + bare(e.value))),
  ]);

  // Generated: every hour with am, pm and without (ambiguous).
  runGolden('en hours', [
    for (var h = 1; h <= 12; h++) ...[
      G('Call at ${h}am', time: (h % 12) * 60),
      G('Call at $h pm', time: (h % 12 + 12) * 60),
      G('Call at $h', candidates: [(h % 12) * 60, (h % 12 + 12) * 60], issues: {amb}),
    ],
    for (var h = 13; h <= 23; h++) G('Call at $h:00', time: h * 60),
  ]);

  runGolden('en relative', [
    G('Gym today', date: dt(2026, 10, 20)),
    G('Gym tomorrow', date: dt(2026, 10, 21)),
    G('Gym tmrw', date: dt(2026, 10, 21)),
    G('Gym day after tomorrow', date: dt(2026, 10, 22)),
    G('Gym the day after tomorrow', date: dt(2026, 10, 22)),
    G('Gym in 2 days', date: dt(2026, 10, 22)),
    G('Gym in 10 days', date: dt(2026, 10, 30)),
    G('Gym in 2 weeks', date: dt(2026, 11, 3)),
    G('Gym after a week', date: dt(2026, 10, 27)),
  ]);

  const months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September',
    'October', 'November', 'December',
  ];
  runGolden('en months', [
    for (var m = 1; m <= 12; m++) G('Pay on 15 ${months[m - 1]}', date: dt(2026, m, 15)),
    for (var m = 1; m <= 12; m++) G('Pay on ${months[m - 1]} 25th', date: dt(2026, m, 25)),
  ]);
}
