// Arabic (MSA and Egyptian) golden cases. Reference clock: Tue 20 Oct
// 2026, 10:00, Cairo. Wed 21, Thu 22, Fri 23, Sat 24, Sun 25, Mon 26,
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

/// Arabic-Indic digits for [n].
String ar(int n) => n.toString().split('').map((c) => '٠١٢٣٤٥٦٧٨٩'[int.parse(c)]).join();

void main() {
  runGolden('ar core', [
    // The examples from the requirements.
    G('اشتري لبن بكرة الساعة ٦ مساءً',
        kind: shop, title: 'اشتري لبن', date: dt(2026, 10, 21), time: hm(18), issues: {}),
    G('اتصل بماما يوم الجمعة الساعة ٨ وفكرني قبلها بربع ساعة',
        kind: call, title: 'اتصل بماما', date: dt(2026, 10, 23), candidates: [hm(8), hm(20)],
        before: 15, issues: {amb}),
    G('ادفع فاتورة الكهربا كل شهر يوم ٥',
        kind: pay, title: 'ادفع فاتورة الكهربا', date: dt(2026, 11, 5),
        recurrence: RecurrenceKind.monthly, dayOfMonth: 5, issues: {recNote}),

    // Everyday words that look like dates stay words.
    G('اشتري اتنين لبن', kind: shop, title: 'اشتري اتنين لبن', noDate: true, issues: {}),
    G('اشتري سبت', title: 'اشتري سبت', noDate: true),
    G('اشتري أربع برتقانات', noDate: true),
    G('كلم حد بكرة', kind: call, title: 'كلم حد', date: dt(2026, 10, 21)),
    G('اشتري ٢ كيلو طماطم', kind: shop, noTime: true),

    // Times.
    G('الساعة ٥ ونص المغرب اتصل بخالتي', kind: call, title: 'اتصل بخالتي', time: hm(17, 30)),
    G('روح الجيم النهارده الساعة ٧ بالليل', kind: general, date: dt(2026, 10, 20), time: hm(19)),
    G('روح الجيم النهاردة الساعة ٧', candidates: [hm(7), hm(19)], issues: {amb}),
    G('احجز دكتور الساعة ١١ الصبح بكرة', kind: appt, time: hm(11), date: dt(2026, 10, 21)),
    G('اتصل بأحمد الساعة ٣ العصر', time: hm(15)),
    G('اتصل بأحمد الساعة ٢ بالليل', time: hm(2), date: dt(2026, 10, 21)),
    G('اتصل بأحمد الساعة ١٠ بالليل', time: hm(22)),
    G('اتصل بأحمد الساعة ١٢ الضهر', time: hm(12)),
    G('اتصل بأحمد الساعة ١ الضهر', time: hm(13)),
    G('اتصل بأحمد الساعة ٥ إلا ربع مساءً', time: hm(16, 45)),
    G('اتصل بأحمد الساعة ٥ وربع', candidates: [hm(5, 15), hm(17, 15)]),
    G('اتصل بأحمد الساعة ٥ وتلت الصبح', time: hm(5, 20)),
    G('اتصل بأحمد ١٧:٣٠', time: hm(17, 30)),
    G('اتصل بأحمد ۱۷:۳۰', time: hm(17, 30)), // Persian digits
    G('اتصل بماما الساعة ١٢', candidates: [0, hm(12)]),
    G('اتصل بماما الساعة ١٢ بالليل', time: 0, date: dt(2026, 10, 21)),
    G('اتصل بماما نص الليل', time: 0),
    G('اتصل بماما بكرة الصبح',
        date: dt(2026, 10, 21), part: PartOfDay.morning, issues: {SmartIssueType.partOfDayOnly}),
    G('اتصل بماما الليلة', date: dt(2026, 10, 20), issues: {SmartIssueType.partOfDayOnly}),
    G('اتصل بماما الليلة الساعة ٩', time: hm(21), date: dt(2026, 10, 20)),
    G('مقابلة يوم الاتنين الصبح',
        kind: appt, title: 'مقابلة', date: dt(2026, 10, 26), part: PartOfDay.morning,
        issues: {SmartIssueType.partOfDayOnly}),
    G('اتصل بماما الساعة ٥ والساعة ٦', issues: {SmartIssueType.conflictingTimes}),

    // Dates.
    G('روح الجيم بعد بكرة', date: dt(2026, 10, 22)),
    G('روح الجيم كمان ٣ أيام', date: dt(2026, 10, 23)),
    G('روح الجيم بعد يومين', date: dt(2026, 10, 22)),
    G('روح الجيم بعد أسبوع', date: dt(2026, 10, 27)),
    G('روح الجيم الخميس', date: dt(2026, 10, 22)),
    G('روح الجيم الخميس الجاي', date: dt(2026, 10, 22)),
    G('روح الجيم يوم التلات', date: dt(2026, 10, 27), noTime: true),
    G('روح الجيم يوم التلات الساعة ٦ مساء', date: dt(2026, 10, 20), time: hm(18)),
    G('روح الجيم التلات الجاي', date: dt(2026, 10, 27)),
    G('الجمعة دي احجز دكتور', kind: appt, date: dt(2026, 10, 23)),
    G('اتصل بماما يوم اتنين', date: dt(2026, 10, 26)),
    G('اتصل بماما يوم الحد', date: dt(2026, 10, 25)),
    G('زور تيتة يوم الجمعة الجاية الساعة ٦ المغرب', kind: appt, date: dt(2026, 10, 23), time: hm(18)),
    G('ادفع الإيجار يوم ٥ الشهر الجاي', kind: pay, title: 'ادفع الإيجار', date: dt(2026, 11, 5)),
    G('اتصل بماما يوم ٢٥', date: dt(2026, 10, 25)),
    G('اتصل بماما يوم ٥', date: dt(2026, 11, 5)),
    G('اتصل بماما ٥ نوفمبر', date: dt(2026, 11, 5)),
    G('اتصل بماما ٥/١١', date: dt(2026, 11, 5)),
    G('اتصل بماما ٥/١١/٢٠٢٧', date: dt(2027, 11, 5)),
    G('اتصل بماما ٣١/١١', noDate: true, issues: {SmartIssueType.invalidDate}),
    G('اتصل بماما ٥/١٠', date: dt(2026, 10, 5), issues: {SmartIssueType.pastDate}),
    G('اشتري عيش امبارح', kind: shop, date: dt(2026, 10, 19), issues: {SmartIssueType.pastDate}),
    G('اجتماع الأسبوع الجاي', kind: appt, noDate: true, issues: {SmartIssueType.vagueDate}),
    G('ادفع الفاتورة النهارده او بكرة', issues: {SmartIssueType.conflictingDates}),

    // Repeats (recognised, never saved in Phase 1).
    G('كل اتنين اطلع الزبالة الساعة ٩ بالليل',
        title: 'اطلع الزبالة', recurrence: RecurrenceKind.weekly, weekday: 1,
        date: dt(2026, 10, 26), time: hm(21), issues: {recNote}),
    G('اتصل بماما كل يوم الساعة ٩ مساء', recurrence: RecurrenceKind.daily, time: hm(21)),
    G('اتصل بماما يوميا', recurrence: RecurrenceKind.daily, title: 'اتصل بماما'),
    G('اتصل بماما كل يوم جمعة', recurrence: RecurrenceKind.weekly, weekday: 5),
    G('نضف العربية كل أسبوع', recurrence: RecurrenceKind.weekly, title: 'نضف العربية'),
    G('ادفع الاشتراك شهريا', recurrence: RecurrenceKind.monthly),
    G('عيد ميلاد سارة كل سنة', kind: appt, recurrence: RecurrenceKind.unsupported),
    G('روح النادي كل يومين', recurrence: RecurrenceKind.unsupported, title: 'روح النادي'),
    G('روح النادي كل ٣ أيام', recurrence: RecurrenceKind.unsupported),

    // Reminders.
    G('فكرني اكلم ماما بكرة الساعة ٨ مساء قبلها بساعة', kind: call, time: hm(20), before: 60),
    G('اشتري خضار وفكرني قبلها بنص ساعة الساعة ٦ مساء', kind: shop, before: 30, time: hm(18)),
    G('ميعاد الدكتور بكرة الساعة ٤ العصر ونبهني قبلها بيوم', kind: appt, time: hm(16), before: 1440),
    G('ميعاد الدكتور بكرة وفكرني قبلها بربع ساعة',
        before: 15, issues: {SmartIssueType.reminderWithoutTime}),
    G('ادفع القسط بكرة فكرني الساعة ٩ الصبح', kind: pay, reminderAt: hm(9), noTime: true),
    G('ادفع القسط بكرة فكرني الساعة ٩',
        reminderCandidates: [hm(9), hm(21)], issues: {SmartIssueType.ambiguousReminderTime}),

    // Phone numbers: recognised; the parser keeps them in the draft title
    // (the confirmation moves a call task's number into its call line).
    G('اتصل ب٠١٠٠١٢٣٤٥٦٧ بكرة', kind: call, phone: '01001234567', date: dt(2026, 10, 21),
        issues: <SmartIssueType>{}),
    // A number alone isn't a call (Phase 2).
    G('ادفع للسباك ٠١٠٠١٢٣٤٥٦٧ بكرة', kind: SmartTaskKind.payment, phone: '01001234567'),
    G('٠١٠٠١٢٣٤٥٦٧ بكرة', kind: SmartTaskKind.general, phone: '01001234567'),
  ]);

  // Generated: weekdays with the article (anywhere), after يوم, and "الجاي".
  const days = {
    'الاتنين': 1, 'التلات': 2, 'الأربع': 3, 'الخميس': 4, 'الجمعة': 5, 'السبت': 6, 'الحد': 7,
  };
  int bare(int wd) => (wd - 2 + 7) % 7 == 0 ? 7 : (wd - 2 + 7) % 7;
  runGolden('ar weekdays', [
    for (final e in days.entries) ...[
      G('روح الجيم ${e.key}', date: dt(2026, 10, 20 + bare(e.value))),
      G('روح الجيم يوم ${e.key}', date: dt(2026, 10, 20 + bare(e.value))),
      G('روح الجيم ${e.key} الجاي', date: dt(2026, 10, 20 + bare(e.value))),
    ],
  ]);

  // Generated: hours in Arabic digits — الصبح, مساءً, and without (ambiguous).
  runGolden('ar hours', [
    for (var h = 1; h <= 12; h++) ...[
      G('اتصل بماما الساعة ${ar(h)} الصبح', time: (h % 12) * 60),
      if (h == 12)
        G('اتصل بماما الساعة ${ar(h)} مساءً', candidates: [0, hm(12)])
      else
        G('اتصل بماما الساعة ${ar(h)} مساءً', time: (h + 12) * 60),
      G('اتصل بماما الساعة ${ar(h)}', candidates: [(h % 12) * 60, (h % 12 + 12) * 60], issues: {amb}),
    ],
  ]);

  // Generated: reminder durations.
  const durations = {
    'بربع ساعة': 15, 'بنص ساعة': 30, 'بتلت ساعة': 20, 'بساعة': 60, 'بساعتين': 120,
    'بيوم': 1440, 'بيومين': 2880, 'ب١٠ دقايق': 10, 'ب٥ دقايق': 5, 'ب٣ ساعات': 180,
  };
  runGolden('ar reminders', [
    for (final e in durations.entries)
      G('اتصل بماما بكرة الساعة ٨ مساء وفكرني قبلها ${e.key}', before: e.value, time: hm(20)),
  ]);

  runGolden('ar relative', [
    G('روح الجيم النهاردة', date: dt(2026, 10, 20)),
    G('روح الجيم اليوم', date: dt(2026, 10, 20)),
    G('روح الجيم بكره', date: dt(2026, 10, 21)),
    G('روح الجيم بكرا', date: dt(2026, 10, 21)),
    G('روح الجيم غدا', date: dt(2026, 10, 21)),
    G('روح الجيم بعد بكره', date: dt(2026, 10, 22)),
    G('روح الجيم بعد ٤ أيام', date: dt(2026, 10, 24)),
    G('روح الجيم خلال ٢ أيام', date: dt(2026, 10, 22)),
  ]);

  const arMonths = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر',
    'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  runGolden('ar months', [
    for (var m = 1; m <= 12; m++) G('ادفع يوم ${ar(15)} ${arMonths[m - 1]}', date: dt(2026, m, 15)),
  ]);
}
