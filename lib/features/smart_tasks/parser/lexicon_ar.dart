// Arabic vocabulary (Modern Standard and common Egyptian) for the Smart
// Tasks parser. Data only — written in natural spelling; `Lexicon`
// normalises every entry once at load (أ/إ/آ → ا, ة → ه, ى → ي, digits).

/// Weekdays with the article — recognised anywhere.
const arWeekdays = <String, int>{
  'السبت': 6, 'الأحد': 7, 'الحد': 7,
  'الإثنين': 1, 'الاتنين': 1, 'الإتنين': 1,
  'الثلاثاء': 2, 'التلات': 2, 'الثلاث': 2, 'التلاتاء': 2,
  'الأربعاء': 3, 'الأربع': 3, 'الاربعا': 3,
  'الخميس': 4, 'الجمعة': 5,
};

/// Bare weekdays — only after `يوم` or `كل` (`يوم اتنين`, `كل اتنين`),
/// because on their own several are everyday words: `اتنين` two, `تلات`
/// three, `أربع` four, `سبت` basket, `حد` someone.
const arWeekdaysBare = <String, int>{
  'سبت': 6, 'أحد': 7, 'حد': 7, 'اتنين': 1, 'اثنين': 1, 'إثنين': 1,
  'تلات': 2, 'ثلاثاء': 2, 'أربع': 3, 'اربعاء': 3, 'خميس': 4, 'جمعة': 5,
};

const arMonths = <String, int>{
  'يناير': 1, 'فبراير': 2, 'مارس': 3, 'أبريل': 4, 'إبريل': 4, 'مايو': 5, 'يونيو': 6,
  'يوليو': 7, 'أغسطس': 8, 'سبتمبر': 9, 'أكتوبر': 10, 'نوفمبر': 11, 'ديسمبر': 12,
};

const arRelativeDays = <String, int>{
  'النهاردة': 0, 'انهاردة': 0, 'النهارده': 0, 'النهاردا': 0, 'اليوم': 0,
  'الليلة': 0, 'الليلادي': 0, 'الليلة دي': 0,
  'بكرة': 1, 'بكرا': 1, 'غدا': 1, 'غدًا': 1, 'الغد': 1,
  'بعد بكرة': 2, 'بعد غد': 2,
  'امبارح': -1, 'إمبارح': -1, 'أمس': -1, 'الأمس': -1,
  'أول امبارح': -2, 'اول امبارح': -2,
};
const arTonight = {'الليلة', 'الليلادي', 'الليلة دي'};

const arNextAfter = {'الجاي', 'الجاية', 'اللي جاي', 'اللي جاية', 'القادم', 'القادمة', 'الجاى'};
const arThisAfter = {'ده', 'دي', 'دا', 'دى', 'هذا', 'هذه'};
const arVagueDates = {
  'الأسبوع الجاي', 'الاسبوع الجاي', 'الأسبوع القادم', 'الأسبوع ده', 'الشهر الجاي',
  'الشهر القادم', 'الشهر ده', 'بعدين', 'قريب', 'قريبا',
};
const arDayWord = {'يوم'};

const arMorning = {'الصبح', 'صباحا', 'صباحًا', 'الصباح', 'ص', 'الفجر', 'فجرا', 'بدري'};
const arNoon = {'الضهر', 'الظهر', 'ضهرا', 'ظهرا'};
const arAfternoon = {'العصر', 'عصرا', 'بعد الضهر', 'بعد الظهر'};
const arEvening = {'المغرب', 'المسا', 'المساء', 'مساء', 'مساءا', 'مساءً', 'م', 'بالمسا', 'بليل'};
const arNight = {'بالليل', 'ليلا', 'ليلًا', 'الليل', 'بليل'};
const arMidnightExact = {'نص الليل', 'منتصف الليل', 'نصف الليل'};

const arTimeLeads = {'الساعة', 'ساعة', 'على الساعة', 'ع الساعة', 'حوالي الساعة', 'حوالي', 'الساعه'};

/// Fractions after an hour: minutes to add.
const arFractions = <String, int>{
  'ونص': 30, 'و نص': 30, 'ونصف': 30, 'و نصف': 30,
  'وربع': 15, 'و ربع': 15,
  'إلا ربع': -15, 'الا ربع': -15, 'غير ربع': -15,
  'وتلت': 20, 'و تلت': 20, 'وثلث': 20, 'و ثلث': 20,
  'إلا تلت': -20, 'الا تلت': -20, 'إلا ثلث': -20,
};

const arReminderLeads = {'فكرني', 'ذكرني', 'نبهني', 'فكريني', 'ذكريني', 'نبهيني', 'تنبيه', 'منبه'};
const arBefore = {'قبلها', 'قبل', 'قبليها', 'قبل كده', 'قبل الميعاد', 'قبل الموعد'};

const arDurationUnits = <String, int>{
  'دقيقة': 1, 'دقايق': 1, 'دقائق': 1, 'دقيقه': 1, 'د': 1,
  'ساعة': 60, 'ساعات': 60,
  'يوم': 1440, 'أيام': 1440, 'ايام': 1440,
  'أسبوع': 10080, 'اسابيع': 10080, 'أسابيع': 10080,
};

const arDurationPhrases = <String, int>{
  'ربع ساعة': 15, 'نص ساعة': 30, 'نصف ساعة': 30, 'تلت ساعة': 20, 'ثلث ساعة': 20,
  'ساعة ونص': 90, 'ساعة و نص': 90, 'ساعة إلا ربع': 45, 'ساعة الا ربع': 45,
  'ساعتين': 120, 'ساعة': 60, 'دقيقتين': 2, 'يومين': 2880, 'يوم': 1440,
  'أسبوع': 10080, 'اسبوعين': 20160,
};

const arInDays = {'بعد', 'كمان', 'خلال'};

const arRecurrenceLead = {'كل'};
const arDaily = {'يوميا', 'يوميًا', 'كل يوم'};
const arWeekly = {'أسبوعيا', 'أسبوعيًا', 'اسبوعيا'};
const arMonthly = {'شهريا', 'شهريًا'};
const arUnsupportedRepeats = {
  'سنويا', 'سنويًا', 'كل سنة', 'كل عام', 'كل يومين', 'كل أسبوعين', 'كل شهرين',
  'أيام الأسبوع', 'ايام الشغل', 'كل ويك اند',
};

/// Priority words (Egyptian and standard). `مهمة` is left out: it also
/// means "task".
const arPriority = <String, String>{
  'مستعجل': 'urgent', 'مستعجلة': 'urgent', 'عاجل': 'urgent', 'عاجلة': 'urgent',
  'ضروري جدا': 'urgent', 'ضرورية جدا': 'urgent', 'مهم جدا': 'urgent', 'حالا': 'urgent',
  'فورا': 'urgent', 'بسرعة': 'urgent', 'طوارئ': 'urgent',
  'ضروري': 'high', 'ضرورية': 'high', 'مهم': 'high', 'هام': 'high', 'هامة': 'high',
  'مش مستعجل': 'low', 'مش مستعجلة': 'low', 'مش ضروري': 'low', 'مش ضرورية': 'low',
  'مش مهم': 'low', 'على مهلك': 'low', 'براحتك': 'low', 'وقت ما تفضى': 'low', 'لما تفضى': 'low',
};

const arFillers = {'في', 'يوم', 'على', 'ع', 'و', 'اللي', 'الساعة', 'بتاع', 'من'};

const arKinds = <String, String>{
  'اتصل': 'call', 'اتصلي': 'call', 'كلم': 'call', 'كلمي': 'call', 'أكلم': 'call',
  'رن': 'call', 'رني': 'call', 'اتكلم': 'call', 'مكالمة': 'call',
  'اشتري': 'shopping', 'اشترى': 'shopping', 'اشتريلي': 'shopping', 'هات': 'shopping',
  'هاتي': 'shopping', 'جيب': 'shopping', 'جيبي': 'shopping', 'شراء': 'shopping',
  'سوبرماركت': 'shopping',
  'ادفع': 'payment', 'ادفعي': 'payment', 'سدد': 'payment', 'سددي': 'payment', 'دفع': 'payment',
  'فاتورة': 'payment', 'إيجار': 'payment', 'قسط': 'payment',
  'احجز': 'appointment', 'احجزي': 'appointment', 'حجز': 'appointment', 'موعد': 'appointment',
  'ميعاد': 'appointment', 'اجتماع': 'appointment', 'دكتور': 'appointment',
  'دكتورة': 'appointment', 'زور': 'appointment', 'زوري': 'appointment', 'زيارة': 'appointment',
  'عيد ميلاد': 'appointment', 'مقابلة': 'appointment', 'حفلة': 'appointment', 'كشف': 'appointment',
  'تمرين': 'appointment', 'درس': 'appointment', 'حصة': 'appointment', 'محاضرة': 'appointment',
  'امتحان': 'appointment', 'فرح': 'appointment', 'جلسة': 'appointment', 'ماتش': 'appointment',
};

/// Things that happen at a time (a calendar event when a time is given).
const arEventNouns = {
  'اجتماع', 'موعد', 'ميعاد', 'مقابلة', 'حفلة', 'عيد ميلاد', 'تمرين', 'درس', 'حصة', 'محاضرة',
  'امتحان', 'فرح', 'جلسة', 'ماتش', 'دكتور', 'دكتورة', 'كشف', 'زيارة',
};

/// Doing something about an event — booking it, cancelling it — is a task:
/// `حجز السباحة اليوم` stays a task, `تمرين السباحة الساعة ٥` is an event.
const arBookingWords = {
  'احجز', 'احجزي', 'احجزلي', 'حجز', 'الغي', 'إلغاء', 'الغاء', 'أكد', 'اكد', 'أجل', 'اجل',
};
