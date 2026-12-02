import 'package:org_family/features/smart_tasks/parser/smart_task_draft.dart';

import 'golden_support.dart';

/// Something that happens at a time is suggested as a calendar event;
/// doing something about it (booking, calling, buying, paying) stays a task.
void main() {
  runGolden('event suggestion', [
    G('تمرين السباحة اليوم الساعة ٥', event: true, title: 'تمرين السباحة', candidates: [hm(5), hm(17)]),
    G('حجز السباحة اليوم', event: false, title: 'حجز السباحة'),
    G('احجز تمرين السباحة اليوم الساعة ٥ العصر', event: false),
    G('اجتماع بكرة الساعة ٣ العصر', event: true, time: hm(15), date: dt(2026, 10, 21)),
    G('مقابلة يوم الاتنين الصبح', event: true, part: PartOfDay.morning),
    G('اتصل بالدكتور الساعة ٥ العصر', event: false, kind: SmartTaskKind.call),
    G('Dentist appointment tomorrow at 4 pm', event: true, time: hm(16)),
    G('book the dentist tomorrow at 4 pm', event: false),
    G('call about the meeting at 3pm', event: false),
    G('football practice friday 6pm', event: true, time: hm(18)),
    G('meeting next week', event: false, issues: {SmartIssueType.vagueDate}),
    G('buy a birthday gift tomorrow at 5pm', event: false, kind: SmartTaskKind.shopping),
  ]);
}
