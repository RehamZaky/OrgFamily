import 'package:org_family/features/smart_tasks/parser/smart_task_draft.dart';

import 'golden_support.dart';

/// Priority words are recognised, taken out of the title, and the highest
/// one said wins; "low" counts only when nothing higher was said.
void main() {
  const u = SmartPriority.urgent, h = SmartPriority.high, l = SmartPriority.low, n = SmartPriority.normal;

  runGolden('priority en', [
    G('urgent call mom tomorrow at 6pm', priority: u, title: 'call mom', kind: SmartTaskKind.call, time: hm(18)),
    G('call the plumber asap', priority: u, title: 'call the plumber'),
    G('pay the rent, important', priority: h, title: 'pay the rent'),
    G('buy milk - high priority', priority: h, title: 'buy milk'),
    G('fix the shelf whenever', priority: l, title: 'fix the shelf'),
    G('fix the shelf, not urgent', priority: l, title: 'fix the shelf'),
    G('important and urgent: send the report', priority: u, title: 'send the report'),
    G('not urgent but important: renew passport', priority: h),
    G('buy milk tomorrow', priority: n, title: 'buy milk'),
  ]);

  runGolden('priority ar', [
    G('اتصل بماما ضروري', priority: h, title: 'اتصل بماما', kind: SmartTaskKind.call),
    G('اتصل بماما مستعجل', priority: u, title: 'اتصل بماما'),
    G('اتصل بماما ضروري و مستعجل', priority: u, title: 'اتصل بماما'),
    G('اتصل بماما ضروري ومستعجل', priority: u, title: 'اتصل بماما'),
    G('ضروري ادفع الفاتورة بكرة', priority: h, title: 'ادفع الفاتورة', date: dt(2026, 10, 21)),
    G('هات عيش بسرعة', priority: u, title: 'هات عيش'),
    G('اشتري لبن مش مستعجل', priority: l, title: 'اشتري لبن'),
    G('رتب الدولاب على مهلك', priority: l, title: 'رتب الدولاب'),
    G('ابعت الملف مهم جدا', priority: u, title: 'ابعت الملف'),
    G('عاجل اتصل بالسباك الساعة ٥ العصر', priority: u, title: 'اتصل بالسباك', time: hm(17)),
    G('ضرورية: كلمي خالتي', priority: h, title: 'كلمي خالتي'),
    G('اكتب مهمة الشغل', priority: n, title: 'اكتب مهمة الشغل'),
    G('اشتري لبن بكرة', priority: n),
  ]);
}
