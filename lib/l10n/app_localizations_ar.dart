// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'OrgFamily';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navTasks => 'المهام';

  @override
  String get navCalendar => 'التقويم';

  @override
  String get navLists => 'القوائم';

  @override
  String get navFamily => 'العائلة';

  @override
  String get drawerProfile => 'الملف الشخصي';

  @override
  String get drawerSwitchProfile => 'تبديل الملف الشخصي';

  @override
  String get drawerSettings => 'الإعدادات';

  @override
  String get drawerAbout => 'حول التطبيق';

  @override
  String get ourFamily => 'عائلتنا';

  @override
  String get ourFamilyTagline => 'معًا ننظم، نخطط، وننمو 💜';

  @override
  String get familySummaryMembers => 'الأفراد';

  @override
  String get familySummaryDoneThisWeek => 'أُنجز هذا الأسبوع';

  @override
  String get familySummaryPointsThisWeek => 'نقاط هذا الأسبوع';

  @override
  String get familyMembersHeading => 'أفراد العائلة';

  @override
  String get addMember => 'إضافة فرد';

  @override
  String get noFamilyMembersYet => 'لا يوجد أفراد عائلة بعد';

  @override
  String tasksTodayCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة اليوم',
      many: '$count مهمة اليوم',
      few: '$count مهام اليوم',
      two: 'مهمتان اليوم',
      one: 'مهمة واحدة اليوم',
    );
    return '$_temp0';
  }

  @override
  String tasksTodayAllDone(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم إنجاز $count مهمة اليوم',
      many: 'تم إنجاز $count مهمة اليوم',
      few: 'تم إنجاز $count مهام اليوم',
      two: 'تم إنجاز مهمتين اليوم',
      one: 'تم إنجاز مهمة واحدة اليوم',
    );
    return '$_temp0';
  }

  @override
  String pointsShort(Object count) {
    return '$count نقطة';
  }

  @override
  String get removeMemberTitle => 'إزالة فرد من العائلة؟';

  @override
  String removeMemberBody(Object name) {
    return 'سيتم إزالة $name من عائلتك.';
  }

  @override
  String get remove => 'إزالة';

  @override
  String get you => 'أنت';

  @override
  String get greetingMorning => 'صباح الخير';

  @override
  String get greetingAfternoon => ' نهارك جميل';

  @override
  String get greetingEvening => 'مساء الخير';

  @override
  String greetingWithName(Object greeting, Object name) {
    return '$greeting، $name 👋';
  }

  @override
  String get greetingFallbackName => 'صديقي';

  @override
  String get statTasksToday => 'مهام اليوم';

  @override
  String get statEvent => 'حدث';

  @override
  String get statEvents => 'أحداث';

  @override
  String get statList => 'قائمة';

  @override
  String get statLists => 'قوائم';

  @override
  String get sectionTodaysPriorities => 'اليوم';

  @override
  String get sectionUpcomingEvents => 'القادمة';

  @override
  String get sectionFamilyActivity => 'نشاط العائلة';

  @override
  String get sectionShopping => 'التسوق';

  @override
  String get viewAll => 'عرض الكل';

  @override
  String get emptyNothingDueToday => 'لا شيء مستحق اليوم 🎉';

  @override
  String get emptyNoTasksYet => 'لا توجد مهام بعد';

  @override
  String get emptyNoTasksHint =>
      'جرّب: شراء البقالة، دفع فاتورة الكهرباء، تنظيف المطبخ';

  @override
  String get emptyNoUpcomingEvents => 'لا توجد أحداث قادمة';

  @override
  String get emptyNoEventsYet => 'لا توجد أحداث بعد';

  @override
  String get emptyNoEventsHint => 'جرّب: عشاء عائلي، اجتماع مدرسي';

  @override
  String get emptyNoListsYet => 'لا توجد قوائم بعد';

  @override
  String get emptyNoListsHint => 'جرّب: قائمة تسوق، قائمة سفر';

  @override
  String get emptyNoItemsYet => 'لا توجد عناصر بعد';

  @override
  String get emptyNoItemsHint => 'جرّب: حليب، بيض، خبز';

  @override
  String get emptyAllDone => 'تم إنجاز الكل ✓';

  @override
  String get emptyNoActivityYet => 'لا يوجد نشاط بعد';

  @override
  String get actionAddEvent => 'إضافة حدث';

  @override
  String get actionAddItem => 'إضافة عنصر';

  @override
  String get taskStatusDone => 'تم';

  @override
  String get overdue => 'متأخرة';

  @override
  String get overdueToday => 'متأخرة منذ اليوم';

  @override
  String get overdueYesterday => 'متأخرة منذ أمس';

  @override
  String get yesterday => 'أمس';

  @override
  String overdueByDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متأخرة منذ $count يوم',
      many: 'متأخرة منذ $count يومًا',
      few: 'متأخرة منذ $count أيام',
      two: 'متأخرة منذ يومين',
      one: 'متأخرة منذ يوم',
    );
    return '$_temp0';
  }

  @override
  String get needsAttention => 'يحتاج انتباهك';

  @override
  String get actionTomorrow => 'غدًا';

  @override
  String get taskTimeOptional => 'الوقت (اختياري)';

  @override
  String get notificationOverdueFollowupTitle => 'لا يزال يحتاج انتباهك';

  @override
  String notificationOverdueFollowupBody(Object title) {
    return '$title متأخرة عن موعدها';
  }

  @override
  String itemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر',
      many: '$count عنصرًا',
      few: '$count عناصر',
      two: 'عنصران',
      one: 'عنصر واحد',
      zero: 'لا عناصر',
    );
    return '$_temp0';
  }

  @override
  String activityCompleted(Object actor) {
    return 'تم إكمال مهمة بواسطة $actor';
  }

  @override
  String activityAdded(Object actor, Object list) {
    return 'تمت الإضافة إلى $list بواسطة $actor';
  }

  @override
  String get activitySomeone => 'شخص ما';

  @override
  String activityTaskCreated(Object actor) {
    return 'تمت إضافة مهمة بواسطة $actor';
  }

  @override
  String activityTaskAssigned(Object actor, Object assignee) {
    return 'تم إسناد مهمة إلى $assignee بواسطة $actor';
  }

  @override
  String activityEventCreated(Object actor) {
    return 'تمت إضافة موعد بواسطة $actor';
  }

  @override
  String activityEventChanged(Object actor) {
    return 'تم تعديل موعد بواسطة $actor';
  }

  @override
  String activityEventCancelled(Object actor) {
    return 'تم إلغاء موعد بواسطة $actor';
  }

  @override
  String activityItemBought(Object actor) {
    return 'تم شراء عنصر بواسطة $actor';
  }

  @override
  String activityItemRemoved(Object actor, Object list) {
    return 'تم الحذف من $list بواسطة $actor';
  }

  @override
  String activityMemberJoined(Object actor) {
    return 'انضمام $actor إلى العائلة';
  }

  @override
  String activityResponsibilityDone(Object actor) {
    return 'تم إنجاز مسؤولية بواسطة $actor';
  }

  @override
  String get activityThisWeek => 'هذا الأسبوع';

  @override
  String get activityStatTasks => 'مهام منجزة';

  @override
  String get activityStatEvents => 'تحديثات المواعيد';

  @override
  String get activityStatShopping => 'تحديثات القوائم';

  @override
  String get activityStatChores => 'مسؤوليات منجزة';

  @override
  String get activityLoadOlder => 'عرض النشاط الأقدم';

  @override
  String get activityNoOlder => 'لا يوجد نشاط أقدم على هذا الجهاز';

  @override
  String get activityFilterEveryone => 'الجميع';

  @override
  String get activityFilterTasks => 'المهام';

  @override
  String get activityFilterEvents => 'المواعيد';

  @override
  String get activityFilterShopping => 'التسوق';

  @override
  String get activityEmptyFiltered => 'لا يوجد نشاط يطابق هذه الاختيارات';

  @override
  String activityWholeFamily(Object range) {
    return 'كل العائلة · $range';
  }

  @override
  String get activityStatTasksShort => 'المهام';

  @override
  String get activityStatEventsShort => 'المواعيد';

  @override
  String get activityStatListsShort => 'القوائم';

  @override
  String get activityStatChoresShort => 'المسؤوليات';

  @override
  String get activityTimeline => 'سجل النشاط';

  @override
  String get activityFilterAllTypes => 'كل الأنواع';

  @override
  String get activityFilterResponsibilities => 'المسؤوليات';

  @override
  String get activityFilterMembers => 'الأعضاء';

  @override
  String get activityFilterByMember => 'عرض نشاط';

  @override
  String get activityFilterByType => 'نوع النشاط';

  @override
  String get today => 'اليوم';

  @override
  String get tomorrow => 'غدًا';

  @override
  String get later => 'لاحقًا';

  @override
  String get tasksNoDate => 'بدون تاريخ';

  @override
  String get tasksTabAll => 'الكل';

  @override
  String get justNow => 'الآن';

  @override
  String minutesAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $count دقيقة',
      many: 'منذ $count دقيقة',
      few: 'منذ $count دقائق',
      two: 'منذ دقيقتين',
      one: 'منذ دقيقة',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $count ساعة',
      many: 'منذ $count ساعة',
      few: 'منذ $count ساعات',
      two: 'منذ ساعتين',
      one: 'منذ ساعة',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $count يوم',
      many: 'منذ $count يومًا',
      few: 'منذ $count أيام',
      two: 'منذ يومين',
      one: 'منذ يوم',
    );
    return '$_temp0';
  }

  @override
  String get onboardingSkip => 'تخطي';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingAddYourself => 'أضف نفسك';

  @override
  String get onboardingComingSoon => 'قريبًا';

  @override
  String get onboardingPage1Title => 'حافظ على تنظيم عائلتك';

  @override
  String get onboardingPage1Body =>
      'أدر المهام والأحداث والقوائم وغير ذلك — كل ذلك في مكان واحد.';

  @override
  String get onboardingFeatureTasks => 'المهام';

  @override
  String get onboardingFeatureEvents => 'الأحداث';

  @override
  String get onboardingFeatureLists => 'القوائم';

  @override
  String get onboardingFeatureProgress => 'التقدّم';

  @override
  String get onboardingPage2Title => 'شارك وابقَ على تواصل';

  @override
  String get onboardingPage2Body =>
      'وزّع المهام، خططوا معًا، وابقوا جميعًا على تناغم.';

  @override
  String get onboardingFeedTaskAdded => 'أضاف مهمة جديدة';

  @override
  String get onboardingFeedListUpdated => 'حدّثت قائمة البقالة';

  @override
  String get onboardingFeedTaskCompleted => 'أكملت مهمتها!';

  @override
  String get onboardingFeedEventAdded => 'أضاف حدثًا';

  @override
  String get onboardingPage3Title => 'أدِر الأموال معًا';

  @override
  String get onboardingPage3Body =>
      'تتبّع المصروفات، وخطط للميزانيات، وحقق أهداف عائلتك.';

  @override
  String get onboardingBudgetGroceries => 'البقالة';

  @override
  String get onboardingBudgetHousehold => 'المنزل';

  @override
  String get onboardingBudgetDining => 'المطاعم';

  @override
  String get onboardingBudgetTransport => 'المواصلات';

  @override
  String get onboardingPage4Title => 'ابنِ غدًا أكثر سعادة';

  @override
  String get onboardingPage4Body => 'خطوات صغيرة اليوم تصنع فرقًا كبيرًا.';

  @override
  String get onboardingChecklistQualityTime => 'وقت أطول معًا';

  @override
  String get onboardingChecklistLessStress => 'توتر أقل';

  @override
  String get onboardingChecklistGetThingsDone => 'إنجاز المهام';

  @override
  String get onboardingChecklistHappierFamily => 'عائلة أكثر سعادة';

  @override
  String get onboardingPage5Title => 'لنُعِدّ عائلتك';

  @override
  String get onboardingPage5Body =>
      'أضف نفسك أولًا — يمكنك إضافة بقية أفراد العائلة بعد ذلك مباشرة.';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsAppearance => 'المظهر';

  @override
  String get settingsThemeLight => 'فاتح';

  @override
  String get settingsThemeDark => 'داكن';

  @override
  String get settingsThemeSystem => 'النظام';

  @override
  String get settingsThemeSystemHint =>
      'يتبع وضع \"النظام\" إعداد المظهر في جهازك.';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageArabic => 'العربية';

  @override
  String get settingsLanguageSystem => 'النظام';

  @override
  String get settingsPreferences => 'التفضيلات';

  @override
  String get settingsTimeFormat => 'تنسيق الوقت';

  @override
  String get settingsTimeFormatSystem => 'الجهاز';

  @override
  String get settingsTimeFormat12 => '١٢ ساعة';

  @override
  String get settingsTimeFormat24 => '٢٤ ساعة';

  @override
  String settingsTimeFormatExample(Object time) {
    return 'مثال: $time';
  }

  @override
  String get settingsStartTab => 'فتح التطبيق على';

  @override
  String get settingsReminders => 'التذكيرات';

  @override
  String settingsRemindersFor(Object name) {
    return 'هذه تذكيرات $name على هذا الجهاز — تبديل الملف الشخصي لا يغيّرها.';
  }

  @override
  String get settingsTaskReminder => 'المهام الجديدة';

  @override
  String get settingsTaskReminderHint =>
      'التذكير المبدئي للمهام التي تنشئها من الآن؛ المهام الحالية تحتفظ بتذكيراتها. المهام بتاريخ فقط يُذكَّر بها الساعة ٩ صباحًا في يومها. «بدون تذكير» يوقفه لكل المهام الجديدة، بما فيها ذات التاريخ فقط.';

  @override
  String get settingsEventReminder => 'المواعيد';

  @override
  String get settingsEventReminderHint =>
      'يغيّر التذكيرات على هذا الجهاز فقط، ولا يغيّر الموعد لأي شخص آخر.';

  @override
  String get settingsDailyReminder => 'المسؤوليات اليومية';

  @override
  String get settingsDailyReminderOff => 'متوقف';

  @override
  String get settingsDailyReminderHint =>
      'تذكير واحد يوميًا بما تبقّى. افتح التطبيق مرة في الأسبوع على الأقل ليستمر.';

  @override
  String get settingsFamilySchedule => 'جدول العائلة';

  @override
  String get settingsSchoolDays => 'أيام الدراسة';

  @override
  String get settingsSchoolDaysHint =>
      'متى تُستحق مسؤوليات «أيام الدراسة». عطلة نهاية الأسبوع في التقويم لا تتغير.';

  @override
  String get settingsWeekStart => 'بداية الأسبوع';

  @override
  String get settingsFamilyScheduleOwnerOnly => 'يحدده مالك العائلة للجميع.';

  @override
  String dailyReminderLeft(int count, Object names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تبقّت $count مسؤولية اليوم 💜 $names',
      few: 'تبقّت $count مسؤوليات اليوم 💜 $names',
      two: 'تبقّت مسؤوليتان اليوم 💜 $names',
      one: 'تبقّت مسؤولية واحدة اليوم 💜 $names',
    );
    return '$_temp0';
  }

  @override
  String get dailyReminderGeneric => 'تحقّق من مسؤوليات اليوم 💜';

  @override
  String memberResponsibilitiesTitle(Object name) {
    return 'مسؤوليات $name';
  }

  @override
  String get responsibilitiesAll => 'الكل';

  @override
  String get responsibilitiesNoneToday => 'لا شيء مستحق اليوم 🎉';

  @override
  String get accountSectionTitle => 'الحساب';

  @override
  String get accountSignOutConfirmTitle => 'تسجيل الخروج؟';

  @override
  String get accountSignOutConfirmBody =>
      'ستبقى بيانات عائلتك على هذا الهاتف. لن تتم مشاركة التغييرات التي تتم أثناء تسجيل الخروج حتى يسجّل أحد أفراد العائلة الدخول ويراجعها.';

  @override
  String get accountSignedOutTitle => 'احفظ بيانات عائلتك وشاركها';

  @override
  String get accountSignedOutBody =>
      'بيانات عائلتك محفوظة على هذا الهاتف. اربط حسابًا لمزامنتها على أجهزة الجميع.';

  @override
  String get accountConnect => 'ربط';

  @override
  String get accountSignOut => 'تسجيل الخروج';

  @override
  String get accountStatusSynced => 'متزامن';

  @override
  String get accountStatusSyncing => 'جارٍ المزامنة';

  @override
  String get accountStatusProblem => 'مشكلة في المزامنة';

  @override
  String get accountStatusNotSyncing => 'لا تتم المزامنة';

  @override
  String get accountStatusWaiting => 'بانتظار المالك';

  @override
  String get accountStatusChecking => 'جارٍ التحقق…';

  @override
  String get accountSyncRow => 'ربط وتحديث ملفاتك على كل الأجهزة';

  @override
  String get accountSyncUpToDate => 'محدّث';

  @override
  String accountSyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تغييرات',
      one: 'تغيير',
    );
    return '$count $_temp0 قيد المزامنة';
  }

  @override
  String accountSyncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تغييرات',
      one: 'تغيير',
    );
    return 'تعذّرت مزامنة $count $_temp0';
  }

  @override
  String get accountSyncWaiting => 'تبدأ عندما يربط مالك العائلة حسابه';

  @override
  String get accountRetry => 'إعادة المحاولة';

  @override
  String get accountReviewHint => 'اختر ما تريد مشاركته مع العائلة';

  @override
  String get accountFamilyRow => 'العائلة على هذا الهاتف';

  @override
  String accountFamilyMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أفراد',
      one: 'فرد',
    );
    return '$count $_temp0 · تعمل دون اتصال';
  }

  @override
  String get accountInviteRow => 'دعوة فرد من العائلة';

  @override
  String get accountInviteHint => 'شارك رمزًا ليتمكن شخص بالغ آخر من الانضمام';

  @override
  String get accountJoinRow => 'الانضمام برمز دعوة';

  @override
  String get accountJoinHint => 'هذا الحساب ليس ضمن سحابة هذه العائلة بعد';

  @override
  String get settingsMoneyGuide => 'دليل الدخل والحسابات';

  @override
  String get settingsMoneyGuideHint => 'ماذا تعني مصدر الدخل، الحساب، والتحويل';

  @override
  String get moneyGuideTitle => 'دليل الدخل والحسابات';

  @override
  String get moneyGuideIntro =>
      'كل معاملة مالية تتتبع أمرين منفصلين: لماذا تحركت الأموال، وأين توجد فعليًا.';

  @override
  String get moneyGuideIncomeSourceHeading => 'مصدر الدخل — لماذا جاء المال';

  @override
  String get moneyGuideIncomeSourceBody =>
      'عند تسجيل دخل، اختر مصدره: راتب، عمل حر، عمل تجاري، مكافأة، هدية، استرداد، أو أخرى.';

  @override
  String get moneyGuideAccountHeading => 'الحساب — أين يوجد المال';

  @override
  String get moneyGuideAccountBody =>
      'كل معاملة لها أيضًا حساب: نقدًا، البنك، محفظة، أو أخرى. بالنسبة للمصروفات، هو المكان الذي دفعت منه. بالنسبة للدخل، هو المكان الذي استلمت فيه المال.';

  @override
  String get moneyGuideTransferHeading =>
      'التحويل — نقل المال بين حساباتك الخاصة';

  @override
  String get moneyGuideTransferBody =>
      'استخدم التحويل عندما ينتقل المال بين حساباتك الخاصة دون أن يكون دخلاً جديدًا أو مصروفًا حقيقيًا — مثل إيداع نقود في البنك. اختر حساب المصدر وحساب الوجهة؛ رصيدك الإجمالي لا يتغير.';

  @override
  String get moneyGuideExamplesHeading => 'أمثلة';

  @override
  String get moneyGuideExample1 => '٢٥٬٠٠٠ ج.م راتب ← استلم في البنك';

  @override
  String get moneyGuideExample2 => '٢٬٠٠٠ ج.م عمل حر ← استلم نقدًا';

  @override
  String get moneyGuideExample3 =>
      'نقدًا ← البنك (تحويل): الرصيد الإجمالي لا يتغير';

  @override
  String get aboutTitle => 'حول التطبيق';

  @override
  String get aboutAppName => 'OrgFamily';

  @override
  String get aboutVersion => 'الإصدار 1.0.0 · النسخة التجريبية الأولى';

  @override
  String get aboutDescription =>
      'منظّم عائلي مشترك: المهام والتقويم وقوائم التسوق التي يراها كل أفراد العائلة ويحدّثونها معًا.';

  @override
  String get aboutBuiltWith => 'بُني باستخدام';

  @override
  String get aboutTechStack =>
      'Flutter وRiverpod وDrift (قاعدة بيانات SQLite محلية).';

  @override
  String get aboutLocalNote =>
      'تُحفظ بيانات عائلتك على هذا الهاتف وتعمل دون اتصال. اربط حسابًا لتبقى محدّثة على أجهزة جميع أفراد العائلة.';

  @override
  String get taskPriorityLow => 'منخفضة';

  @override
  String get taskPriorityNormal => 'عادية';

  @override
  String get taskPriorityHigh => 'مرتفعة';

  @override
  String get taskPriorityUrgent => 'عاجلة';

  @override
  String get taskCategoryHome => 'المنزل';

  @override
  String get taskCategoryShopping => 'التسوق';

  @override
  String get taskCategoryFinance => 'المالية';

  @override
  String get taskCategorySchool => 'المدرسة';

  @override
  String get taskCategoryCar => 'السيارة';

  @override
  String get taskCategoryChores => 'الأعمال المنزلية';

  @override
  String get taskCategoryFamily => 'العائلة';

  @override
  String get taskCategoryEvents => 'المناسبات';

  @override
  String get taskCategoryAppointments => 'المواعيد';

  @override
  String get taskCategoryErrands => 'المشاوير';

  @override
  String get taskCategoryWork => 'العمل';

  @override
  String get taskCategoryOther => 'أخرى';

  @override
  String get taskRecurrenceNone => 'لا يتكرر';

  @override
  String get taskRecurrenceDaily => 'يوميًا';

  @override
  String get taskRecurrenceWeekly => 'أسبوعيًا';

  @override
  String get taskRecurrenceMonthly => 'شهريًا';

  @override
  String get eventCategoryBirthday => 'عيد ميلاد';

  @override
  String get eventCategorySchool => 'المدرسة';

  @override
  String get eventCategoryAppointment => 'موعد';

  @override
  String get eventCategoryWork => 'العمل';

  @override
  String get eventCategoryTravel => 'سفر';

  @override
  String get eventCategoryHome => 'المنزل';

  @override
  String get eventCategoryFamily => 'العائلة';

  @override
  String get eventCategoryOther => 'أخرى';

  @override
  String get labelTitle => 'العنوان';

  @override
  String get labelCategory => 'الفئة';

  @override
  String get labelPriority => 'الأولوية';

  @override
  String get labelDueDate => 'تاريخ الاستحقاق';

  @override
  String get labelRepeat => 'التكرار';

  @override
  String get labelAssignedTo => 'مسندة إلى';

  @override
  String get labelWho => 'من';

  @override
  String get labelDateTime => 'التاريخ والوقت';

  @override
  String get labelNotes => 'ملاحظات';

  @override
  String get unassigned => 'غير مسندة';

  @override
  String get everyone => 'الجميع';

  @override
  String get calendarSharedSection => 'مشترك';

  @override
  String peopleCount(Object count) {
    return '$count أشخاص';
  }

  @override
  String get allCategories => 'كل الفئات';

  @override
  String get clearFilters => 'مسح عوامل التصفية';

  @override
  String get notSet => 'غير محدد';

  @override
  String permissionDenied(String role) {
    return 'ليس لديك صلاحية القيام بذلك كـ $role.';
  }

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get edit => 'تعديل';

  @override
  String get filter => 'تصفية';

  @override
  String get search => 'بحث';

  @override
  String get closeSearch => 'إغلاق البحث';

  @override
  String get addItemScreenTitle => 'إضافة عنصر';

  @override
  String get addItemNameLabel => 'اسم العنصر';

  @override
  String get addItemNameHint => 'أدخل اسم العنصر';

  @override
  String get addItemAddToListLabel => 'الإضافة إلى قائمة';

  @override
  String get addItemNewListValue => 'قائمة \"تسوق\" جديدة';

  @override
  String get addItemButtonLabel => 'إضافة العنصر';

  @override
  String get taskDetailsScreenTitle => 'تفاصيل المهمة';

  @override
  String get taskDetailsNotesHint => 'اكتب ملاحظة أو وصفًا أطول…';

  @override
  String get taskDetailsNotesSaved => 'تم حفظ الملاحظات';

  @override
  String get eventFormNewTitle => 'حدث جديد';

  @override
  String get eventFormEditTitle => 'تعديل الحدث';

  @override
  String get eventFormSubtitleNew => 'أضف تفاصيل حدثك';

  @override
  String get eventFormSubtitleEdit => 'حدّث تفاصيل حدثك';

  @override
  String get eventFormTitleHint => 'عنوان الحدث';

  @override
  String get eventFormLocationLabel => 'الموقع (اختياري)';

  @override
  String get eventFormLocationHint => 'أضف الموقع';

  @override
  String get eventFormWhoHint => 'أضف الأشخاص المشاركين في هذا الحدث.';

  @override
  String get eventFormDescriptionHint => 'أضف وصفًا';

  @override
  String get labelColor => 'اللون';

  @override
  String get eventFormColorDefaultHint => 'افتراضي (حسب الفئة)';

  @override
  String get eventFormAttachmentLabel => 'مرفق';

  @override
  String get eventFormAddAttachment => 'إضافة مرفق';

  @override
  String get eventFormSaveButton => 'حفظ الحدث';

  @override
  String get eventFormSaveChangesButton => 'حفظ التغييرات';

  @override
  String get eventFormDeleteTitle => 'حذف الحدث؟';

  @override
  String eventFormDeleteBody(Object title) {
    return 'سيتم إزالة \"$title\".';
  }

  @override
  String get listsSearchHint => 'ابحث في القوائم…';

  @override
  String get newList => 'قائمة جديدة';

  @override
  String get noListsMatch => 'لا توجد قوائم مطابقة لبحثك';

  @override
  String itemsLeft(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر متبقٍ',
      many: '$count عنصرًا متبقيًا',
      few: '$count عناصر متبقية',
      two: 'عنصران متبقيان',
      one: 'عنصر واحد متبقٍ',
    );
    return '$_temp0';
  }

  @override
  String itemsCompleted(Object done, Object total) {
    return '$done من $total مكتمل';
  }

  @override
  String get tasksSearchHint => 'ابحث في المهام…';

  @override
  String get noTasksMatch => 'لا توجد مهام مطابقة';

  @override
  String get calendarSearchHint => 'ابحث في الأحداث…';

  @override
  String get noEventsMatch => 'لا توجد أحداث مطابقة';

  @override
  String get noEventsThisDay => 'لا توجد أحداث في هذا اليوم';

  @override
  String get taskFormNewTitle => 'مهمة جديدة';

  @override
  String get taskFormEditTitle => 'تعديل المهمة';

  @override
  String get taskFormQuestion => 'ما الذي يجب القيام به؟';

  @override
  String get taskFormTitleHint => 'مثال: شراء البقالة';

  @override
  String get taskFormAssignTo => 'إسناد إلى';

  @override
  String get taskFormTimeLabel => 'الوقت';

  @override
  String get taskFormNotesLabel => 'ملاحظات (اختياري)';

  @override
  String get taskFormNoteHint => 'أضف ملاحظة…';

  @override
  String get taskFormReminder => 'تذكير';

  @override
  String get taskFormChecklist => 'قائمة تحقق';

  @override
  String get taskFormAttachment => 'مرفق';

  @override
  String get taskFormSubtask => 'مهمة فرعية';

  @override
  String taskFormComingSoon(Object feature) {
    return 'ميزة $feature قادمة قريبًا';
  }

  @override
  String get reminderOptionDueTime => 'عند وقت الاستحقاق';

  @override
  String get reminderOption15MinBefore => 'قبل 15 دقيقة';

  @override
  String get reminderOption30MinBefore => 'قبل 30 دقيقة';

  @override
  String get reminderOption1HourBefore => 'قبل ساعة واحدة';

  @override
  String get reminderOption1DayBefore => 'قبل يوم واحد';

  @override
  String get reminderOptionCustom => 'تاريخ ووقت مخصص';

  @override
  String get reminderOptionNone => 'بدون تذكير';

  @override
  String get reminderSelectDueDateFirst =>
      'حدد تاريخ استحقاق أولاً لضبط تذكير.';

  @override
  String get reminderPastError => 'لقد فات موعد هذا التذكير بالفعل.';

  @override
  String get reminderRemindNow => 'ذكّرني الآن بدلاً من ذلك';

  @override
  String reminderSummary(Object value) {
    return 'تذكير: $value';
  }

  @override
  String get taskFormCreateButton => 'إنشاء المهمة';

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get completed => 'مكتملة';

  @override
  String get tasksEmptyHint => 'اضغط + لإضافة شيء تحتاجه العائلة.';

  @override
  String get sectionNotes => 'الملاحظات';

  @override
  String get notesSortByDate => 'الترتيب حسب التاريخ';

  @override
  String get notesSortByColor => 'الترتيب حسب اللون';

  @override
  String get notesEmptyHint =>
      'لا توجد ملاحظات بعد — اضغط + واختر \"ملاحظة\" لإضافة واحدة.';

  @override
  String get noteHint => 'اكتب ملاحظة…';

  @override
  String get quickAddTitle => 'ماذا تريد أن تضيف؟';

  @override
  String get quickAddTask => 'مهمة';

  @override
  String get quickAddEvent => 'حدث';

  @override
  String get quickAddShopping => 'تسوق';

  @override
  String get quickAddNote => 'ملاحظة';

  @override
  String get quickAddTaskMoreOptions => 'خيارات إضافية';

  @override
  String get quickAddTaskMoreShort => 'المزيد';

  @override
  String get quickAddTaskAdd => 'إضافة مهمة';

  @override
  String get quickAddTaskVoiceInput => 'الإدخال الصوتي';

  @override
  String get quickAddTaskVoiceUnavailable =>
      'الإدخال الصوتي غير متاح على هذا الجهاز';

  @override
  String get quickAddTaskListening => 'جارٍ الاستماع…';

  @override
  String get quickAddTaskStopListening => 'إيقاف الاستماع';

  @override
  String get quickAddTaskVoiceNotHeard => 'لم أسمع شيئًا. حاول مرة أخرى.';

  @override
  String get quickAddTaskVoiceLanguageUnavailable =>
      'الإدخال الصوتي بهذه اللغة غير متاح على هذا الهاتف.';

  @override
  String get quickAddTaskDateShort => 'التاريخ';

  @override
  String get quickAddTaskAssignShort => 'إسناد';

  @override
  String get navBudget => 'الأموال';

  @override
  String get quickAddTransaction => 'معاملة';

  @override
  String get moneyOverviewTitle => 'مالية العائلة';

  @override
  String get moneyOverviewTagline => 'معًا نحو غد أفضل';

  @override
  String get totalBalance => 'الرصيد الإجمالي';

  @override
  String get income => 'الدخل';

  @override
  String get expenses => 'المصروفات';

  @override
  String get savings => 'المدخرات';

  @override
  String netThisMonth(Object amount) {
    return 'الصافي: $amount';
  }

  @override
  String get moneyTileBudget => 'الميزانية';

  @override
  String get moneyTileGoals => 'الأهداف';

  @override
  String noBudgetSetForMonth(Object month) {
    return 'لم يتم تحديد ميزانية لشهر $month';
  }

  @override
  String budgetRemainingAmount(Object amount) {
    return 'متبقي $amount';
  }

  @override
  String goalsSavedSummary(Object amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count هدف',
      many: '$count هدفًا',
      few: '$count أهداف',
      two: 'هدفين',
      one: 'هدف واحد',
    );
    return 'تم ادخار $amount عبر $_temp0';
  }

  @override
  String get spendingByCategory => 'الإنفاق حسب الفئة';

  @override
  String get thisMonth => 'هذا الشهر';

  @override
  String get recentTransactions => 'أحدث المعاملات';

  @override
  String get transactionsTitle => 'المعاملات';

  @override
  String get transactionsSearchHint => 'ابحث عن معاملة...';

  @override
  String get transactionFilterAll => 'الكل';

  @override
  String get noTransactionsYet => 'لا توجد معاملات بعد';

  @override
  String get transactionsEmptyHint => 'اضغط + واختر \"معاملة\" لإضافة واحدة.';

  @override
  String get budgetTitle => 'الميزانية الشهرية';

  @override
  String budgetUsedPercent(Object percent) {
    return '$percent%';
  }

  @override
  String get budgetUsedLabel => 'المستخدم';

  @override
  String get budgetRemaining => 'المتبقي';

  @override
  String get categoryBudgets => 'ميزانيات الفئات';

  @override
  String get budgetLimitPlaceholder => 'الحد';

  @override
  String get setBudget => 'تحديد الميزانية';

  @override
  String get setTotalBudget => 'الميزانية الشهرية الإجمالية';

  @override
  String get setCategoryBudget => 'حد الفئة';

  @override
  String get noBudgetSet => 'لم يتم تحديد ميزانية';

  @override
  String get currency => 'العملة';

  @override
  String budgetUnallocatedLabel(Object amount) {
    return 'مرن / غير مخصص: $amount';
  }

  @override
  String budgetOverTotalWarning(Object amount) {
    return '$amount أكثر من ميزانيتك الشهرية';
  }

  @override
  String get addTransaction => 'إضافة معاملة';

  @override
  String get editTransaction => 'تعديل المعاملة';

  @override
  String get transactionAmount => 'المبلغ';

  @override
  String get transactionTitleHint => 'مثال: بقالة';

  @override
  String get transactionTypeLabel => 'النوع';

  @override
  String get transactionCategoryLabel => 'الفئة';

  @override
  String get transactionIncomeSourceLabel => 'مصدر الدخل';

  @override
  String get transactionPaidFromLabel => 'دفع من';

  @override
  String get transactionReceivedIntoLabel => 'استلام في';

  @override
  String get transactionFromAccountLabel => 'من';

  @override
  String get transactionToAccountLabel => 'إلى';

  @override
  String get transactionDateLabel => 'التاريخ';

  @override
  String get transactionNoteLabel => 'ملاحظة (اختياري)';

  @override
  String get warningApproachingLimit => 'اقتراب من الحد';

  @override
  String get warningOverBudget => 'تجاوز الميزانية';

  @override
  String get transactionTypeExpense => 'مصروف';

  @override
  String get transactionTypeIncome => 'دخل';

  @override
  String get transactionTypeTransfer => 'تحويل';

  @override
  String get transactionCategoryGroceries => 'بقالة';

  @override
  String get transactionCategoryTransport => 'مواصلات';

  @override
  String get transactionCategoryBills => 'فواتير';

  @override
  String get transactionCategoryShopping => 'تسوق';

  @override
  String get transactionCategoryHealth => 'صحة';

  @override
  String get transactionCategoryEducation => 'تعليم';

  @override
  String get transactionCategoryFoodDrinks => 'طعام ومشروبات';

  @override
  String get transactionCategoryOther => 'أخرى';

  @override
  String get incomeSourceSalary => 'راتب';

  @override
  String get incomeSourceFreelance => 'عمل حر';

  @override
  String get incomeSourceBusiness => 'عمل تجاري';

  @override
  String get incomeSourceBonus => 'مكافأة';

  @override
  String get incomeSourceGift => 'هدية';

  @override
  String get incomeSourceRefund => 'استرداد';

  @override
  String get incomeSourceOther => 'أخرى';

  @override
  String get accountCash => 'نقدًا';

  @override
  String get accountBank => 'البنك';

  @override
  String get accountWallet => 'محفظة';

  @override
  String get accountOther => 'أخرى';

  @override
  String get goalsTitle => 'أهداف الادخار';

  @override
  String get goalsBanner => 'الأحلام الكبيرة تبدأ بخطوات صغيرة';

  @override
  String get goalsBannerSubtitle => 'ادخر اليوم من أجل غدٍ أفضل 💜';

  @override
  String get goalCompleted => 'مكتمل';

  @override
  String goalCelebrationMessage(Object amount) {
    return 'تم ادخار $amount!';
  }

  @override
  String goalOfTarget(Object amount) {
    return 'من $amount';
  }

  @override
  String goalTargetDateLabel(Object date) {
    return 'الهدف: $date';
  }

  @override
  String get addGoal => 'إضافة هدف';

  @override
  String get editGoal => 'تعديل الهدف';

  @override
  String get goalNameHint => 'مثال: إجازة العائلة';

  @override
  String get goalTargetAmount => 'المبلغ المستهدف';

  @override
  String get goalTargetDateOptional => 'تاريخ الهدف (اختياري)';

  @override
  String get contribute => 'إضافة مبلغ';

  @override
  String get contributeAmount => 'المبلغ المراد إضافته';

  @override
  String get noGoalsYet => 'لا توجد أهداف ادخار بعد';

  @override
  String get goalsEmptyHint => 'اضغط + لبدء هدف جديد.';

  @override
  String get savingsGoalIconVacation => 'إجازة';

  @override
  String get savingsGoalIconGadget => 'جهاز إلكتروني';

  @override
  String get savingsGoalIconEmergency => 'صندوق الطوارئ';

  @override
  String get savingsGoalIconEducation => 'تعليم';

  @override
  String get savingsGoalIconHome => 'منزل';

  @override
  String get savingsGoalIconCar => 'سيارة';

  @override
  String get savingsGoalIconGift => 'هدية';

  @override
  String get savingsGoalIconOther => 'أخرى';

  @override
  String get reportsTitle => 'التقارير';

  @override
  String get reportsSpendingTab => 'الإنفاق';

  @override
  String get reportsIncomeTab => 'الدخل';

  @override
  String get reportsSavingsTab => 'المدخرات';

  @override
  String get monthlySpending => 'الإنفاق الشهري';

  @override
  String get monthlyIncome => 'الدخل الشهري';

  @override
  String get topCategories => 'أكثر الفئات إنفاقًا';

  @override
  String insightLessSpending(Object percent) {
    return 'أنفقت أقل بنسبة $percent% هذا الشهر. عمل رائع!';
  }

  @override
  String insightMoreSpending(Object percent) {
    return 'أنفقت أكثر بنسبة $percent% هذا الشهر مقارنة بالشهر الماضي.';
  }

  @override
  String get insightNoChange => 'تقريبًا نفس الشهر الماضي.';

  @override
  String get inviteTitle => 'دعوة فرد من العائلة';

  @override
  String get inviteSubtitle => 'أضف شخصًا إلى مساحة عائلتك';

  @override
  String get inviteYourCode => 'رمز الدعوة الخاص بك';

  @override
  String get inviteCopyCode => 'نسخ الرمز';

  @override
  String get inviteShare => 'مشاركة الدعوة';

  @override
  String get inviteCodeCopied => 'تم نسخ الرمز';

  @override
  String inviteExpiresInDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تنتهي خلال $count يوم',
      many: 'تنتهي خلال $count يومًا',
      few: 'تنتهي خلال $count أيام',
      two: 'تنتهي خلال يومين',
      one: 'تنتهي خلال يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String inviteShareMessage(Object code) {
    return 'انضم إلى عائلتنا على OrgFamily! افتح التطبيق، واختر الانضمام إلى عائلة موجودة، ثم أدخل هذا الرمز: $code';
  }

  @override
  String get inviteShareSubject => 'رمز دعوة OrgFamily';

  @override
  String get inviteCreateFailed =>
      'تعذّر إنشاء الدعوة. يرجى التحقق من الاتصال والمحاولة مرة أخرى.';

  @override
  String get retry => 'حاول مرة أخرى';

  @override
  String get manageInvites => 'إدارة الدعوات';

  @override
  String get manageInvitesEmpty => 'لم تنشئ أي دعوات بعد.';

  @override
  String get manageInvitesLoadFailed =>
      'تعذّر تحميل دعواتك. يرجى التحقق من الاتصال والمحاولة مرة أخرى.';

  @override
  String get inviteStatusUsed => 'مستخدمة';

  @override
  String get inviteStatusExpired => 'منتهية';

  @override
  String get inviteRevoke => 'إبطال';

  @override
  String get inviteRevokeTitle => 'إبطال هذه الدعوة؟';

  @override
  String inviteRevokeBody(Object code) {
    return 'سيتوقف الرمز $code عن العمل فورًا.';
  }

  @override
  String get inviteRevokeFailed =>
      'تعذّر إبطال الدعوة. يرجى المحاولة مرة أخرى.';

  @override
  String get joinFamilyTitle => 'الانضمام إلى عائلة';

  @override
  String get joinEnterCode => 'أدخل رمز الدعوة';

  @override
  String get joinCodeHelper => 'اطلب الرمز من أحد أفراد العائلة.';

  @override
  String get joinContinue => 'متابعة';

  @override
  String get joinErrorNotFound =>
      'هذا الرمز لا يطابق أي دعوة. تحقق منه وحاول مرة أخرى.';

  @override
  String get joinErrorUsed => 'تم استخدام هذه الدعوة بالفعل. اطلب دعوة جديدة.';

  @override
  String get joinErrorExpired => 'انتهت صلاحية هذه الدعوة. اطلب دعوة جديدة.';

  @override
  String get joinErrorGeneric =>
      'حدث خطأ ما. يرجى التحقق من الاتصال والمحاولة مرة أخرى.';

  @override
  String get joinErrorOtherFamily =>
      'هذا الجهاز مرتبط بعائلة أخرى بالفعل، لذا لا يمكن استخدام هذه الدعوة هنا.';

  @override
  String get cloudNotMemberTitle => 'لا تتم مزامنة هذه العائلة';

  @override
  String get cloudNotMemberBody =>
      'هذا الحساب ليس عضوًا في سحابة هذه العائلة بعد. اطلب رمز دعوة من أحد أفراد العائلة.';

  @override
  String get cloudNotMemberAction => 'إدخال الرمز';

  @override
  String syncListenerError(Object code) {
    return 'تعذّر استلام تحديثات السحابة ($code)';
  }

  @override
  String syncReviewTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تغييرات',
      one: 'تغيير',
    );
    return '$count $_temp0 بحاجة إلى مراجعة';
  }

  @override
  String get syncReviewBody =>
      'تمت أثناء توقف المزامنة أو بواسطة حساب آخر. لن تُرفع حتى تختار.';

  @override
  String get syncReviewAction => 'مراجعة';

  @override
  String get syncReviewSheetBody =>
      'تمت هذه التغييرات على هذا الهاتف عندما لم يكن يزامن باسمك، لذلك لم تتم مشاركتها مع العائلة. تمت مقارنة كل تغيير بنسخة العائلة في السحابة — اختر ما تريد فعله به.';

  @override
  String get syncReviewChecking => 'جارٍ المقارنة مع السحابة…';

  @override
  String get syncReviewCheckFailed =>
      'تعذّر الوصول إلى السحابة لمقارنة النسخ. حاول مرة أخرى عند الاتصال، أو احتفظ بهذه التغييرات على هذا الهاتف.';

  @override
  String syncReviewConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تغييرات لها',
      one: 'تغيير له',
    );
    return '$count $_temp0 نسخة أحدث في السحابة — تم اختيار نسخة السحابة.';
  }

  @override
  String get syncReviewStateNew => 'غير موجود في السحابة بعد';

  @override
  String get syncReviewStatePhoneNewer => 'تم تعديله هنا بعد نسخة السحابة';

  @override
  String get syncReviewStateCloudNewer => 'السحابة بها نسخة أحدث';

  @override
  String get syncReviewStateInSync => 'مطابق للسحابة بالفعل';

  @override
  String get syncReviewChoiceUpload => 'رفع';

  @override
  String get syncReviewChoiceUseCloud => 'نسخة السحابة';

  @override
  String get syncReviewChoicePhoneOnly => 'الهاتف فقط';

  @override
  String get syncReviewApply => 'تطبيق';

  @override
  String syncReviewApplying(int done, int total) {
    return 'جارٍ التطبيق $done من $total…';
  }

  @override
  String get syncReviewUpload => 'رفع';

  @override
  String get syncReviewKeepLocal => 'الاحتفاظ على هذا الهاتف';

  @override
  String get syncReviewTask => 'مهمة';

  @override
  String get syncReviewEvent => 'حدث';

  @override
  String get syncReviewShoppingItem => 'عنصر تسوق';

  @override
  String get syncReviewShoppingList => 'قائمة تسوق';

  @override
  String get syncReviewMember => 'فرد من العائلة';

  @override
  String get syncReviewFamily => 'إعدادات العائلة';

  @override
  String get syncReviewResponsibility => 'مسؤولية';

  @override
  String get roleOwner => 'المالك';

  @override
  String get roleAdult => 'بالغ';

  @override
  String get roleChild => 'طفل';

  @override
  String ageYearsOld(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'عمره $years سنة',
      many: 'عمره $years سنة',
      few: 'عمره $years سنوات',
      two: 'عمره سنتان',
      one: 'عمره سنة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get profileEdit => 'تعديل';

  @override
  String get profilePoints => 'النقاط';

  @override
  String get profileSchedule => 'الجدول';

  @override
  String profileAbout(Object name) {
    return 'عن $name';
  }

  @override
  String get profileRole => 'الدور';

  @override
  String get profileBirthday => 'تاريخ الميلاد';

  @override
  String get profileNotSet => 'غير محدد';

  @override
  String get profileGrade => 'الصف الدراسي';

  @override
  String get profileSchool => 'المدرسة';

  @override
  String get profileFavoriteColor => 'اللون المفضل';

  @override
  String get profileNotes => 'ملاحظات';

  @override
  String get profileThisWeek => 'هذا الأسبوع';

  @override
  String get profileTasksDone => 'مهام منجزة';

  @override
  String get profileTasksPending => 'مهام متبقية';

  @override
  String get profileGoalContributed => 'مساهمة في الأهداف';

  @override
  String memberScheduleTitle(Object name) {
    return 'جدول $name';
  }

  @override
  String get comingSoon => 'قريبًا';

  @override
  String get responsibilitiesTitle => 'المسؤوليات';

  @override
  String get moneyBackupTitle => 'النسخ الاحتياطي للأموال';

  @override
  String get moneyBackupSettingsHint =>
      'نسخة احتياطية مشفّرة من سجلات أموال عائلتك';

  @override
  String moneyBackupLastBackup(Object when) {
    return 'آخر نسخة: $when';
  }

  @override
  String get moneyBackupNever => 'لا توجد نسخة بعد';

  @override
  String get moneyBackupAutoInfo =>
      'يتم النسخ تلقائيًا مرة يوميًا عند تغيّر سجلات الأموال. الاستعادة تستبدل سجلات الأموال على هذا الهاتف فقط.';

  @override
  String get moneyBackupNow => 'نسخ احتياطي الآن';

  @override
  String get moneyBackupDone => 'تم حفظ النسخة';

  @override
  String get moneyBackupLimit =>
      'يمكنك الاحتفاظ بثلاث نسخ يدوية كحد أقصى. احذف واحدة لإضافة أخرى.';

  @override
  String get moneyBackupFailed =>
      'تعذّر إتمام العملية. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get moneyBackupAutomatic => 'تلقائية';

  @override
  String get moneyBackupManual => 'يدوية';

  @override
  String get moneyBackupSafety => 'قبل الاستعادة';

  @override
  String moneyBackupCounts(int transactions, int goals) {
    return '$transactions معاملة · $goals هدف ادخار';
  }

  @override
  String get moneyBackupRestore => 'استعادة';

  @override
  String get moneyBackupRestoreTitle => 'استعادة هذه النسخة؟';

  @override
  String moneyBackupRestoreBody(
    Object when,
    int transactions,
    int limits,
    int goals,
  ) {
    return 'نسخة بتاريخ $when: $transactions معاملة و$limits ميزانية فئات و$goals هدف ادخار.\n\nستحل محل سجلات الأموال على هذا الهاتف. يتم أولًا حفظ نسخة أمان من سجلاتك الحالية، لتتمكن من التراجع.';
  }

  @override
  String get moneyBackupRestored => 'تمت استعادة سجلات الأموال';

  @override
  String get moneyBackupDeleteTitle => 'حذف هذه النسخة؟';

  @override
  String get moneyBackupDelete => 'حذف';

  @override
  String get moneyBackupOwnerOnly =>
      'يمكن لمالك العائلة فقط النسخ الاحتياطي والاستعادة لسجلات الأموال.';

  @override
  String get moneyBackupNeedsAccount =>
      'اربط حساب مالك العائلة لعمل نسخة احتياطية لسجلات الأموال.';

  @override
  String get responsibilitiesEmpty => 'لا توجد مسؤوليات بعد';

  @override
  String get responsibilityNew => 'مسؤولية جديدة';

  @override
  String get responsibilityTitleHint => 'مثال: ترتيب السرير';

  @override
  String get responsibilityRepeats => 'التكرار';

  @override
  String get responsibilityDaily => 'يوميًا';

  @override
  String get responsibilitySchoolDays => 'أيام الدراسة';

  @override
  String get responsibilityCustom => 'مخصص';

  @override
  String get responsibilityAdd => 'إضافة';

  @override
  String responsibilityEvery(Object days) {
    return 'كل $days';
  }

  @override
  String responsibilityNext(Object day) {
    return 'التالي: $day';
  }

  @override
  String get responsibilityDeleteTitle => 'حذف المسؤولية؟';

  @override
  String responsibilityDeleteBody(Object title) {
    return 'سيتم حذف \"$title\" لجميع أفراد العائلة.';
  }

  @override
  String get responsibilityDelete => 'حذف';

  @override
  String get homeMyResponsibilities => 'مسؤولياتي';

  @override
  String homeResponsibilitiesProgress(int done, int total) {
    return 'تم $done من $total';
  }

  @override
  String get homeResponsibilitiesAllDone => 'أنجزت كل مسؤوليات اليوم 🎉';

  @override
  String get syncReviewDeleted => '(لم يعد موجودًا على هذا الهاتف)';

  @override
  String get restoreFamilyChecking => 'جارٍ البحث عن عائلتك…';

  @override
  String get restoreFamilyError =>
      'تعذّر التحقق من وجود عائلة. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get restoreFamilyRetry => 'حاول مرة أخرى';

  @override
  String joinConfirmTitleNamed(Object name) {
    return 'الانضمام إلى عائلة $name؟';
  }

  @override
  String get joinConfirmTitle => 'الانضمام إلى هذه العائلة؟';

  @override
  String joinFamilyNamed(Object name) {
    return 'عائلة $name';
  }

  @override
  String get joinFamilyUnnamed => 'عائلتك الجديدة';

  @override
  String get joinConfirmBody =>
      'ستتم مشاركة المهام والأحداث وقوائم التسوق معك.';

  @override
  String get joinFamilyButton => 'انضمام إلى العائلة';

  @override
  String get drawerGroupMySpace => 'مساحتي';

  @override
  String get drawerGroupFamily => 'العائلة';

  @override
  String get drawerGroupApp => 'التطبيق';

  @override
  String get drawerInviteMember => 'دعوة فرد للعائلة';

  @override
  String get remindersTitle => 'تذكيراتي';

  @override
  String get remindersMine => 'تذكيراتي';

  @override
  String get remindersEveryone => 'الجميع';

  @override
  String get remindersKindTask => 'مهمة';

  @override
  String get remindersKindEvent => 'حدث';

  @override
  String get remindersWholeFamily => 'كل العائلة';

  @override
  String get remindersFooter =>
      'التذكيرات التي سيعرضها هذا الهاتف خلال الأيام السبعة القادمة. قد يتأخر أندرويد في عرض التذكير بضع دقائق لتوفير البطارية.';

  @override
  String get remindersEmptyMine =>
      'لا توجد تذكيرات لك خلال الأيام السبعة القادمة';

  @override
  String get remindersEmptyEveryone =>
      'لا توجد تذكيرات خلال الأيام السبعة القادمة';

  @override
  String get remindersEmptyHint =>
      'تذكّر المهام في موعد استحقاقها أو في الوقت الذي اخترته. أما تذكيرات الأحداث والمسؤوليات اليومية فتُضبط من الإعدادات › التذكيرات.';

  @override
  String get remindersOpenSettings => 'إعدادات التذكيرات';

  @override
  String get remindersPermissionOff =>
      'الإشعارات متوقفة لتطبيق OrgFamily على هذا الهاتف، لذلك لن يظهر أي من هذه التذكيرات.';

  @override
  String get remindersPermissionStillOff =>
      'الإشعارات ما زالت متوقفة. فعّلها من إعدادات الهاتف › التطبيقات › OrgFamily › الإشعارات.';

  @override
  String get remindersPermissionAllow => 'السماح بالإشعارات';

  @override
  String get insightsTitle => 'إحصائيات العائلة';

  @override
  String get insightsWeek => 'أسبوع';

  @override
  String get insightsMonth => 'شهر';

  @override
  String get insightsThisMonth => 'هذا الشهر';

  @override
  String get insightsTasksCompleted => 'مهام مكتملة';

  @override
  String get insightsResponsibilitiesDone => 'مسؤوليات منجزة';

  @override
  String get insightsShoppingAdded => 'عناصر تسوق مضافة';

  @override
  String get insightsShoppingPurchased => 'عناصر تسوق مشتراة';

  @override
  String get insightsEventUpdates => 'تحديثات الأحداث';

  @override
  String get insightsVsLastWeek => 'مقارنة بالفترة نفسها من الأسبوع الماضي';

  @override
  String get insightsVsLastMonth => 'مقارنة بالفترة نفسها من الشهر الماضي';

  @override
  String insightsSameAs(Object comparison) {
    return 'بلا تغيير $comparison';
  }

  @override
  String get insightsWhoCompleted => 'من أنجز ماذا';

  @override
  String get insightsLegendTasks => 'المهام';

  @override
  String get insightsLegendResponsibilities => 'المسؤوليات';

  @override
  String insightsMemberSemantics(Object name, int tasks, int responsibilities) {
    return '$name — المهام: $tasks، المسؤوليات: $responsibilities';
  }

  @override
  String insightsHistoryFrom(Object date) {
    return 'يبدأ نشاط هذا الهاتف في $date، لذلك لا تتوفر الأيام السابقة.';
  }

  @override
  String get insightsHowCounted =>
      'تُحسب الأرقام من النشاط المسجل على هذا الهاتف: كل مهمة مرة واحدة، وكل مسؤولية مرة واحدة في اليوم. قد يكون النشاط الأقدم ناقصًا، فالمسؤوليات والمشتريات وتغييرات الأحداث تُسجَّل فقط منذ إضافة نشاط العائلة، والهاتف الذي انضم لاحقًا يحتفظ بآخر 30 يومًا فقط.';

  @override
  String get helpTitle => 'المساعدة والدعم';

  @override
  String get helpFaqHeader => 'أسئلة شائعة';

  @override
  String get helpGuidesHeader => 'أدلة';

  @override
  String get helpSwitchProfileQ => 'كيف أنتقل إلى ملف فرد آخر من العائلة؟';

  @override
  String get helpSwitchProfileA =>
      'افتح القائمة واضغط على الدور تحت اسمك (مثل \"المالك\")، ثم اختر أحد أفراد العائلة. سيعرض التطبيق مهامه ومسؤولياته ويعمل باسمه. اضغط مرة أخرى للعودة. تبقى تذكيراتك على هذا الهاتف كما هي.';

  @override
  String get helpInviteQ => 'كيف أضيف شخصًا إلى العائلة؟';

  @override
  String get helpInviteA =>
      'افتح القائمة › دعوة فرد للعائلة (أو الإعدادات › الحساب › دعوة فرد من العائلة) وشارك الرمز. يثبّت الشخص تطبيق OrgFamily ويسجل الدخول ثم يختار الإعدادات › الحساب › الانضمام برمز دعوة. كل رمز يُستخدم مرة واحدة وتنتهي صلاحيته.';

  @override
  String get helpRolesQ => 'من يستطيع تعديل ماذا؟';

  @override
  String get helpRolesA =>
      'يستطيع المالك فعل كل شيء، بما في ذلك إدارة الأفراد وجدول العائلة. ويستطيع البالغون فعل كل ما عدا ذلك: المهام والأحداث والقوائم والمسؤوليات والأموال. ويستطيع الأطفال إضافة مهام وعناصر تسوق، وإكمال مهامهم ومسؤولياتهم، وتغيير موعد استحقاق مهامهم.';

  @override
  String get helpResponsibilitiesQ => 'ما الفرق بين المهام والمسؤوليات؟';

  @override
  String get helpResponsibilitiesA =>
      'المهمة عمل لمرة واحدة له موعد نهائي وتذكير، مثل \"إنهاء واجب العلوم قبل السابعة مساءً\". أما المسؤولية فهي عادة يومية متكررة تُنجز اليوم أو لا، مثل \"ترتيب السرير\"، وتكون كل يوم أو في أيام الدراسة أو في أيام تختارها.';

  @override
  String get helpRemindersQ => 'لماذا لم يظهر التذكير؟';

  @override
  String get helpRemindersA =>
      'تأكد من السماح بالإشعارات لتطبيق OrgFamily (تعرض شاشة تذكيراتي تنبيهًا عندما تكون متوقفة)، ومن أن توفير البطارية لا يقيّد التطبيق. قد يتأخر أندرويد في عرض التذكير بضع دقائق. يُخطَّط تذكير المسؤوليات اليومي لأسبوع مقدمًا، لذا افتح التطبيق مرة واحدة على الأقل كل أسبوع.';

  @override
  String get helpOfflineQ => 'هل يعمل OrgFamily دون إنترنت؟';

  @override
  String get helpOfflineA =>
      'نعم. يُحفظ كل ما تغيّره على هاتفك فورًا ويُرسل إلى عائلتك عند عودة الاتصال. ويُظهر صف «ربط وتحديث ملفاتك على كل الأجهزة» في الإعدادات › الحساب ما إذا كان هناك شيء بانتظار الإرسال.';

  @override
  String get helpMoneyQ => 'من يستطيع رؤية أموالنا؟';

  @override
  String get helpMoneyA =>
      'تبقى الأموال (المعاملات والميزانية وأهداف الادخار) على هذا الهاتف فقط ولا تُشارك مع العائلة، ولا يستطيع الأطفال فتحها. ويستطيع المالك إنشاء نسخة احتياطية مشفرة من الإعدادات › النسخ الاحتياطي للأموال.';

  @override
  String get helpLanguageQ => 'كيف أغيّر اللغة أو المظهر؟';

  @override
  String get helpLanguageA =>
      'من الإعدادات › التفضيلات يمكنك اختيار العربية أو الإنجليزية، والوضع الفاتح أو الداكن، ونظام 12 أو 24 ساعة، والتبويب الذي يفتح عليه التطبيق.';

  @override
  String get insightsWelcomeTitle => 'هنا تبدأ إنجازات عائلتك! 💜';

  @override
  String get insightsWelcomeBody =>
      'ستظهر المزيد من الإحصائيات كلما استخدمت عائلتك OrgFamily.';

  @override
  String get smartAdd => 'إضافة ذكية';

  @override
  String get smartPreviewTitle => 'راجع المهمة';

  @override
  String get smartFieldDate => 'التاريخ';

  @override
  String get smartFieldTime => 'الوقت';

  @override
  String get smartFieldReminder => 'التذكير';

  @override
  String get smartNoTime => 'بدون وقت';

  @override
  String get smartOtherTime => 'وقت آخر';

  @override
  String get smartPickDay => 'اختر يومًا';

  @override
  String get smartReminderNone => 'بدون تذكير';

  @override
  String smartReminderMinutesBefore(int minutes) {
    return 'قبلها بـ$minutes دقيقة';
  }

  @override
  String get smartReminderHourBefore => 'قبلها بساعة';

  @override
  String get smartReminderDayBefore => 'قبلها بيوم';

  @override
  String smartReminderAt(String time) {
    return 'الساعة $time';
  }

  @override
  String smartRepeatedFirst(String time) {
    return '$time — المرة الأولى (قبل تغيير الساعة)';
  }

  @override
  String smartRepeatedSecond(String time) {
    return '$time — المرة الثانية (بعد تغيير الساعة)';
  }

  @override
  String get smartIssueAmbiguousTime => 'صباحًا ولا مساءً؟ اختر الوقت.';

  @override
  String get smartIssueAmbiguousReminderTime =>
      'اختر وقت التذكير (صباحًا أو مساءً).';

  @override
  String get smartIssuePartOfDayOnly => 'اختر وقتًا محددًا.';

  @override
  String get smartIssueVagueDate => 'اختر يومًا محددًا.';

  @override
  String get smartIssuePastDate => 'هذا التاريخ فات. اختر تاريخًا آخر.';

  @override
  String smartIssueSuggestNextYear(String date) {
    return 'استخدم $date';
  }

  @override
  String get smartIssueInvalidDate =>
      'هذا التاريخ غير موجود. اختر تاريخًا آخر.';

  @override
  String get smartIssueConflictingDates =>
      'تم العثور على تاريخين مختلفين. اختر واحدًا.';

  @override
  String get smartIssueConflictingTimes =>
      'تم العثور على وقتين مختلفين. اختر واحدًا.';

  @override
  String get smartIssueReminderWithoutTime =>
      'التذكير قبل المهمة يحتاج إلى وقت. أضف وقتًا أو غيّر التذكير.';

  @override
  String get smartIssueNonexistentTime =>
      'هذا الوقت غير موجود في ذلك اليوم بسبب تغيير الساعة. اختر وقتًا آخر.';

  @override
  String get smartIssueRepeatedTime =>
      'هذا الوقت يتكرر مرتين في ذلك اليوم بسبب تغيير الساعة. أيهما تقصد؟';

  @override
  String smartIssueRecurrence(String repeat) {
    return 'الإضافة الذكية بتحفظ ده مرة واحدة حاليًا. التكرار ($repeat) مش هيتحفظ.';
  }

  @override
  String get smartRecurrenceAck => 'احفظها مرة واحدة بدون تكرار';

  @override
  String get smartRepeatDaily => 'كل يوم';

  @override
  String get smartRepeatWeekly => 'كل أسبوع';

  @override
  String smartRepeatWeeklyOn(String day) {
    return 'كل $day';
  }

  @override
  String get smartRepeatMonthly => 'كل شهر';

  @override
  String smartRepeatMonthlyOn(int day) {
    return 'كل شهر يوم $day';
  }

  @override
  String get smartSave => 'حفظ المهمة';

  @override
  String get smartEditDetails => 'تعديل التفاصيل';

  @override
  String get smartSaveFailed => 'تعذّر الحفظ. نصك محفوظ — حاول مرة أخرى.';

  @override
  String get smartPickTime => 'اختر الوقت';

  @override
  String smartWhichTime(String time) {
    return 'أي $time؟';
  }

  @override
  String get smartReminderAtDueTime => 'في الميعاد';

  @override
  String smartReminderFromSettings(String value) {
    return '$value (من الإعدادات)';
  }

  @override
  String get smartYouSaid => 'قلت';

  @override
  String get smartFieldPriority => 'الأولوية';

  @override
  String get smartFieldStart => 'يبدأ';

  @override
  String get smartFieldEnd => 'ينتهي';

  @override
  String get smartNoEnd => 'بدون وقت نهاية';

  @override
  String get smartSaveEvent => 'حفظ الحدث';

  @override
  String get smartSaveAsEvent => 'احفظ كحدث';

  @override
  String get smartSaveAsTask => 'احفظ كمهمة';

  @override
  String get smartSaveTextOnly => 'احفظ النص فقط';

  @override
  String get smartSaveTextOnlyHint =>
      'يحفظ كلامك كعنوان لمهمة النهارده، ومن غير النوع والتاريخ والوقت والتذكير والأولوية والتكرار اللي اتعرفوا.';

  @override
  String get smartSavedInTasks => 'هتتحفظ في المهام';

  @override
  String get smartSavedInCalendar => 'هيتحفظ في التقويم';

  @override
  String get smartIssueEventNeedsTime => 'الحدث محتاج وقت بداية. اختر الوقت.';

  @override
  String get smartIssueEndBeforeStart =>
      'وقت النهاية لازم يكون بعد وقت البداية.';

  @override
  String get smartMoreOptions => 'خيارات أكتر';

  @override
  String get smartPreviewTitleEvent => 'راجع الحدث';

  @override
  String get callTaskLineLabel => 'اتصال';

  @override
  String get callAction => 'اتصال';

  @override
  String callActionWithNumber(String number) {
    return 'اتصال $number';
  }

  @override
  String get callCantOpenDialer => 'مش قادر يفتح تطبيق الاتصال';

  @override
  String get callPickNumber => 'أي رقم؟';

  @override
  String get callTaskSwitch => 'مهمة اتصال';

  @override
  String get callTaskSwitchHint => 'يظهر زر اتصال هنا وفي التذكير';

  @override
  String get callTaskGone => 'المهمة دي مش موجودة';

  @override
  String get callNotAllowed => 'التذكير ده من عيلة الحساب ده مش مسموحله يفتحها';

  @override
  String get notificationPromptTitle => 'تشغيل التذكيرات؟';

  @override
  String get notificationPromptBody =>
      'عندك مهام ليها تذكيرات، بس إشعارات OrgFamily مقفولة على الموبايل ده، فمش هتوصلك.';

  @override
  String get notificationPromptOpenSettings => 'افتح الإعدادات';

  @override
  String get notificationPromptNotNow => 'مش دلوقتي';

  @override
  String get remindersMissedTitle => 'تذكيرات فاتت';

  @override
  String get remindersMissedHint =>
      'دي كان ميعادها والموبايل ده مكانش متحدّث. مش هترن دلوقتي.';

  @override
  String remindersUnlinkedWarning(String names) {
    return '$names مش داخل بحسابه على موبايله، فتذكيرات مهامه مش هترن عند حد. اطلب منه ينضم للعيلة بدعوة.';
  }

  @override
  String get remindersPreciseOff =>
      'التذكيرات ممكن توصل متأخرة لحد ساعة. شغّل التذكيرات الدقيقة علشان ترن في ميعادها.';

  @override
  String get remindersPreciseAction => 'تشغيل التذكيرات الدقيقة';

  @override
  String get overdueShow => 'اعرض المهام المتأخرة';

  @override
  String get overdueHide => 'اخفِ المهام المتأخرة';

  @override
  String get overdueManage => 'إدارة المهام المتأخرة';

  @override
  String get overdueRescheduleAll => 'إعادة جدولة الكل';

  @override
  String get overdueRemoveDueDates => 'إزالة المواعيد';

  @override
  String get overdueDeleteAll => 'حذف الكل';

  @override
  String get overdueRescheduleTitle => 'إعادة جدولة المهام المتأخرة';

  @override
  String overdueRescheduleBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'انقل $count مهمة متأخرة إلى:',
      many: 'انقل $count مهمة متأخرة إلى:',
      few: 'انقل $count مهام متأخرة إلى:',
      two: 'انقل مهمتين متأخرتين إلى:',
      one: 'انقل مهمة متأخرة واحدة إلى:',
    );
    return '$_temp0';
  }

  @override
  String get overdueKeepEachTime => 'احتفظ بوقت كل مهمة';

  @override
  String get overdueSetTime => 'حدد وقت';

  @override
  String overdueSwitchFixedReminders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count مهمة ليها تذكير في وقت ثابت فات. خلّي التذكير في الميعاد الجديد',
      many:
          '$count مهمة ليها تذكير في وقت ثابت فات. خلّي التذكير في الميعاد الجديد',
      few:
          '$count مهام ليها تذكير في وقت ثابت فات. خلّي التذكير في الميعاد الجديد',
      two: 'مهمتين ليهم تذكير في وقت ثابت فات. خلّي التذكير في الميعاد الجديد',
      one:
          'مهمة واحدة ليها تذكير في وقت ثابت فات. خلّي التذكير في الميعاد الجديد',
    );
    return '$_temp0';
  }

  @override
  String overdueFixedRemindersLocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count مهمة ليها تذكير في وقت ثابت فات، ومش مسموح لك تغيّره، فمش هيرن.',
      many:
          '$count مهمة ليها تذكير في وقت ثابت فات، ومش مسموح لك تغيّره، فمش هيرن.',
      few:
          '$count مهام ليها تذكير في وقت ثابت فات، ومش مسموح لك تغيّره، فمش هيرن.',
      two: 'مهمتين ليهم تذكير في وقت ثابت فات، ومش مسموح لك تغيّره، فمش هيرن.',
      one:
          'مهمة واحدة ليها تذكير في وقت ثابت فات، ومش مسموح لك تغيّره، فمش هيرن.',
    );
    return '$_temp0';
  }

  @override
  String get overdueStillOverdue =>
      'في مهام هتفضل متأخرة في الوقت ده. اختار تاريخ أو وقت بعد كده.';

  @override
  String get overdueRescheduleAction => 'إعادة جدولة';

  @override
  String get overdueRemoveDatesTitle => 'إزالة المواعيد؟';

  @override
  String overdueRemoveDatesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count مهمة متأخرة هيفضلوا في قائمة مهامك من غير ميعاد، وتذكيراتهم هتتلغي.',
      many:
          '$count مهمة متأخرة هيفضلوا في قائمة مهامك من غير ميعاد، وتذكيراتهم هتتلغي.',
      few:
          '$count مهام متأخرة هيفضلوا في قائمة مهامك من غير ميعاد، وتذكيراتهم هتتلغي.',
      two:
          'مهمتين متأخرتين هيفضلوا في قائمة مهامك من غير ميعاد، وتذكيراتهم هتتلغي.',
      one:
          'مهمة متأخرة واحدة هتفضل في قائمة مهامك من غير ميعاد، وتذكيرها هيتلغي.',
    );
    return '$_temp0';
  }

  @override
  String get overdueRemoveDatesAction => 'إزالة المواعيد';

  @override
  String get overdueDeleteTitle => 'حذف المهام المتأخرة؟';

  @override
  String overdueDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة متأخرة هتتحذف عند كل العيلة. مش هتقدر ترجّعها.',
      many: '$count مهمة متأخرة هتتحذف عند كل العيلة. مش هتقدر ترجّعها.',
      few: '$count مهام متأخرة هتتحذف عند كل العيلة. مش هتقدر ترجّعها.',
      two: 'مهمتين متأخرتين هيتحذفوا عند كل العيلة. مش هتقدر ترجّعهم.',
      one: 'مهمة متأخرة واحدة هتتحذف عند كل العيلة. مش هتقدر ترجّعها.',
    );
    return '$_temp0';
  }

  @override
  String overdueKeptRecurring(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count مهمة متكررة هتفضل زي ما هي — افتحها لو عايز تغيّر التكرار.',
      many: '$count مهمة متكررة هتفضل زي ما هي — افتحها لو عايز تغيّر التكرار.',
      few: '$count مهام متكررة هتفضل زي ما هي — افتحها لو عايز تغيّر التكرار.',
      two: 'مهمتين متكررتين هيفضلوا زي ما هم — افتحهم لو عايز تغيّر التكرار.',
      one: 'مهمة متكررة واحدة هتفضل زي ما هي — افتحها لو عايز تغيّر التكرار.',
    );
    return '$_temp0';
  }

  @override
  String overdueKeptNotAllowed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة مش مسموح لك تغيّرها هتفضل زي ما هي.',
      many: '$count مهمة مش مسموح لك تغيّرها هتفضل زي ما هي.',
      few: '$count مهام مش مسموح لك تغيّرها هتفضل زي ما هي.',
      two: 'مهمتين مش مسموح لك تغيّرهم هيفضلوا زي ما هم.',
      one: 'مهمة واحدة مش مسموح لك تغيّرها هتفضل زي ما هي.',
    );
    return '$_temp0';
  }

  @override
  String overdueDoneRescheduled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اتعاد جدولة $count مهمة',
      many: 'اتعاد جدولة $count مهمة',
      few: 'اتعاد جدولة $count مهام',
      two: 'اتعاد جدولة مهمتين',
      one: 'اتعاد جدولة مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String overdueDoneUndated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اتشال الميعاد من $count مهمة',
      many: 'اتشال الميعاد من $count مهمة',
      few: 'اتشال الميعاد من $count مهام',
      two: 'اتشال الميعاد من مهمتين',
      one: 'اتشال الميعاد من مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String overdueDoneDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اتحذفت $count مهمة',
      many: 'اتحذفت $count مهمة',
      few: 'اتحذفت $count مهام',
      two: 'اتحذفت مهمتين',
      one: 'اتحذفت مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String overdueDoneSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة اتسابت — اتغيرت في نفس الوقت أو مش مسموح',
      many: '$count مهمة اتسابت — اتغيرت في نفس الوقت أو مش مسموح',
      few: '$count مهام اتسابت — اتغيرت في نفس الوقت أو مش مسموح',
      two: 'مهمتين اتسابوا — اتغيروا في نفس الوقت أو مش مسموح',
      one: 'مهمة واحدة اتسابت — اتغيرت في نفس الوقت أو مش مسموح',
    );
    return '$_temp0';
  }

  @override
  String overdueDoneRemindersKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تذكير ثابت فضل زي ما هو',
      many: '$count تذكير ثابت فضل زي ما هو',
      few: '$count تذكيرات ثابتة فضلت زي ما هي',
      two: 'تذكيرين ثابتين فضلوا زي ما هم',
      one: 'تذكير ثابت واحد فضل زي ما هو',
    );
    return '$_temp0';
  }

  @override
  String get overdueDoneRemindersFailed =>
      'اتحفظ، بس في تذكيرات ماتحدّثتش. هتتظبط أول ما تفتح OrgFamily تاني.';

  @override
  String get overdueNothingChanged =>
      'ماتغيرش حاجة — المهام دي اتحدّثت قبل كده.';

  @override
  String get taskEditNotAllowed =>
      'يمكن فقط لمنشئ المهمة أو المكلَّف بها أو المالك تعديل هذه المهمة.';

  @override
  String get taskDeleteNotAllowed =>
      'يمكن فقط لمنشئ المهمة أو المالك حذف هذه المهمة.';

  @override
  String get eventChangeNotAllowed =>
      'يمكن فقط لمنشئ الحدث أو المالك تعديل هذا الحدث أو حذفه.';

  @override
  String removeMemberOffline(String name) {
    return 'تعذّرت إزالة $name الآن. تحقّق من الاتصال وحاول مرة أخرى.';
  }

  @override
  String get familyReadOnlyCopy => 'لم تعد عضوًا في العائلة.';

  @override
  String get familyRemovedTitle => 'تمت الإزالة من العائلة';

  @override
  String get familyRemovedBody =>
      'قام مالك العائلة بإزالة حسابك. يحتفظ هاتفك بنسخة للقراءة فقط من بيانات العائلة، ولم يعد يزامنها. للانضمام مرة أخرى، اطلب من المالك دعوة جديدة.';

  @override
  String syncRejectedRow(int count) {
    return 'تغييرات لم تُقبل: $count';
  }

  @override
  String get syncRejectedHint =>
      'تمت استعادة نسخة العائلة. ما أدخلته محفوظ هنا.';

  @override
  String get syncRejectedSnack =>
      'لم تقبل العائلة أحد التغييرات. راجع الإعدادات › المزامنة السحابية.';

  @override
  String get syncRejectedTitle => 'تغييرات لم تُقبل';

  @override
  String get syncRejectedIntro =>
      'رفضت سحابة العائلة هذه التغييرات لأن هذا الحساب غير مسموح له بإجرائها. لم يُستبدل شيء، وما أدخلته محفوظ أدناه.';

  @override
  String get syncRejectedRestored => 'عادت نسخة العائلة إلى هذا الهاتف.';

  @override
  String get syncRejectedNotAdded =>
      'لم يُضف إلى العائلة. يبقى على هذا الهاتف فقط.';

  @override
  String get syncRejectedItem => 'تغيير';

  @override
  String get syncRejectedNone => 'لا يوجد شيء آخر للمراجعة.';

  @override
  String get syncRejectedDismiss => 'تجاهل';

  @override
  String get syncRejectedSaveAsTask => 'حفظ كمهمة خاصة بي';

  @override
  String get syncRejectedSaved => 'تم الحفظ كمهمة جديدة خاصة بك.';
}
