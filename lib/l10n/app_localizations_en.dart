// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'OrgFamily';

  @override
  String get navHome => 'Home';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navLists => 'Lists';

  @override
  String get navFamily => 'Family';

  @override
  String get drawerProfile => 'Profile';

  @override
  String get drawerSwitchProfile => 'Switch profile';

  @override
  String get drawerSettings => 'Settings';

  @override
  String get drawerAbout => 'About';

  @override
  String get ourFamily => 'Our Family';

  @override
  String get ourFamilyTagline => 'Together we organize, plan and grow 💜';

  @override
  String get familySummaryMembers => 'Members';

  @override
  String get familySummaryDoneThisWeek => 'Done this week';

  @override
  String get familySummaryPointsThisWeek => 'Points this week';

  @override
  String get familyMembersHeading => 'Family Members';

  @override
  String get addMember => 'Add member';

  @override
  String get noFamilyMembersYet => 'No family members yet';

  @override
  String tasksTodayCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tasks',
      one: 'task',
    );
    return '$count $_temp0 today';
  }

  @override
  String tasksTodayAllDone(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tasks',
      one: 'task',
    );
    return '$count $_temp0 done today';
  }

  @override
  String pointsShort(Object count) {
    return '$count pts';
  }

  @override
  String get removeMemberTitle => 'Remove family member?';

  @override
  String removeMemberBody(Object name) {
    return '$name will be removed from your family.';
  }

  @override
  String get remove => 'Remove';

  @override
  String get you => 'You';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String greetingWithName(Object greeting, Object name) {
    return '$greeting, $name 👋';
  }

  @override
  String get greetingFallbackName => 'there';

  @override
  String get statTasksToday => 'Tasks today';

  @override
  String get statEvent => 'Event';

  @override
  String get statEvents => 'Events';

  @override
  String get statList => 'List';

  @override
  String get statLists => 'Lists';

  @override
  String get sectionTodaysPriorities => 'Today';

  @override
  String get sectionUpcomingEvents => 'Upcoming';

  @override
  String get sectionFamilyActivity => 'Family activity';

  @override
  String get sectionShopping => 'Shopping';

  @override
  String get viewAll => 'View all';

  @override
  String get emptyNothingDueToday => 'Nothing due today 🎉';

  @override
  String get emptyNoTasksYet => 'No tasks yet';

  @override
  String get emptyNoTasksHint =>
      'Try: Buy groceries, Pay electricity bill, Clean the kitchen';

  @override
  String get emptyNoUpcomingEvents => 'No upcoming events';

  @override
  String get emptyNoEventsYet => 'No events yet';

  @override
  String get emptyNoEventsHint => 'Try: Family dinner, School meeting';

  @override
  String get emptyNoListsYet => 'No lists yet';

  @override
  String get emptyNoListsHint => 'Try: Groceries list, Packing list';

  @override
  String get emptyNoItemsYet => 'No items yet';

  @override
  String get emptyNoItemsHint => 'Try: Milk, Eggs, Bread';

  @override
  String get emptyAllDone => 'All done ✓';

  @override
  String get emptyNoActivityYet => 'No activity yet';

  @override
  String get actionAddEvent => 'Add event';

  @override
  String get actionAddItem => 'Add';

  @override
  String get taskStatusDone => 'Done';

  @override
  String get overdue => 'Overdue';

  @override
  String get overdueToday => 'Overdue today';

  @override
  String get overdueYesterday => 'Overdue since yesterday';

  @override
  String get yesterday => 'Yesterday';

  @override
  String overdueByDays(num count) {
    return 'Overdue by $count days';
  }

  @override
  String get needsAttention => 'Needs attention';

  @override
  String get actionTomorrow => 'Tomorrow';

  @override
  String get taskTimeOptional => 'Time (optional)';

  @override
  String get notificationOverdueFollowupTitle => 'Still needs attention';

  @override
  String notificationOverdueFollowupBody(Object title) {
    return '$title is overdue';
  }

  @override
  String itemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'items',
      one: 'item',
    );
    return '$count $_temp0';
  }

  @override
  String activityCompleted(Object actor) {
    return '$actor completed a task';
  }

  @override
  String activityAdded(Object actor, Object list) {
    return '$actor added to $list';
  }

  @override
  String get activitySomeone => 'Someone';

  @override
  String activityTaskCreated(Object actor) {
    return '$actor added a task';
  }

  @override
  String activityTaskAssigned(Object actor, Object assignee) {
    return '$actor assigned a task to $assignee';
  }

  @override
  String activityEventCreated(Object actor) {
    return '$actor added an event';
  }

  @override
  String activityEventChanged(Object actor) {
    return '$actor updated an event';
  }

  @override
  String activityEventCancelled(Object actor) {
    return '$actor cancelled an event';
  }

  @override
  String activityItemBought(Object actor) {
    return '$actor bought an item';
  }

  @override
  String activityItemRemoved(Object actor, Object list) {
    return '$actor removed from $list';
  }

  @override
  String activityMemberJoined(Object actor) {
    return '$actor joined the family';
  }

  @override
  String activityResponsibilityDone(Object actor) {
    return '$actor finished a responsibility';
  }

  @override
  String get activityThisWeek => 'This week';

  @override
  String get activityStatTasks => 'Tasks done';

  @override
  String get activityStatEvents => 'Event updates';

  @override
  String get activityStatShopping => 'List updates';

  @override
  String get activityStatChores => 'Chores done';

  @override
  String get activityLoadOlder => 'Show older activity';

  @override
  String get activityNoOlder => 'No older activity on this phone';

  @override
  String get activityFilterEveryone => 'Everyone';

  @override
  String get activityFilterTasks => 'Tasks';

  @override
  String get activityFilterEvents => 'Events';

  @override
  String get activityFilterShopping => 'Shopping';

  @override
  String get activityEmptyFiltered => 'No activity matches these filters';

  @override
  String activityWholeFamily(Object range) {
    return 'Whole family · $range';
  }

  @override
  String get activityStatTasksShort => 'Tasks';

  @override
  String get activityStatEventsShort => 'Events';

  @override
  String get activityStatListsShort => 'Lists';

  @override
  String get activityStatChoresShort => 'Chores';

  @override
  String get activityTimeline => 'Activity timeline';

  @override
  String get activityFilterAllTypes => 'All types';

  @override
  String get activityFilterResponsibilities => 'Responsibilities';

  @override
  String get activityFilterMembers => 'Members';

  @override
  String get activityFilterByMember => 'Show activity by';

  @override
  String get activityFilterByType => 'Activity type';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get later => 'Later';

  @override
  String get tasksNoDate => 'No date';

  @override
  String get tasksTabAll => 'All';

  @override
  String get justNow => 'Just now';

  @override
  String minutesAgo(num count) {
    return '$count minutes ago';
  }

  @override
  String hoursAgo(num count) {
    return '$count hours ago';
  }

  @override
  String daysAgo(num count) {
    return '$count days ago';
  }

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingAddYourself => 'Add yourself';

  @override
  String get onboardingComingSoon => 'Coming soon';

  @override
  String get onboardingPage1Title => 'Keep your family organized';

  @override
  String get onboardingPage1Body =>
      'Manage tasks, events, lists and more — all in one place.';

  @override
  String get onboardingFeatureTasks => 'Tasks';

  @override
  String get onboardingFeatureEvents => 'Events';

  @override
  String get onboardingFeatureLists => 'Lists';

  @override
  String get onboardingFeatureProgress => 'Progress';

  @override
  String get onboardingPage2Title => 'Share and stay connected';

  @override
  String get onboardingPage2Body =>
      'Assign tasks, plan together and keep everyone in sync.';

  @override
  String get onboardingFeedTaskAdded => 'Added a new task';

  @override
  String get onboardingFeedListUpdated => 'Updated the groceries list';

  @override
  String get onboardingFeedTaskCompleted => 'Completed her task!';

  @override
  String get onboardingFeedEventAdded => 'Added an event';

  @override
  String get onboardingPage3Title => 'Manage money together';

  @override
  String get onboardingPage3Body =>
      'Track expenses, plan budgets and reach your family goals.';

  @override
  String get onboardingBudgetGroceries => 'Groceries';

  @override
  String get onboardingBudgetHousehold => 'Household';

  @override
  String get onboardingBudgetDining => 'Dining';

  @override
  String get onboardingBudgetTransport => 'Transport';

  @override
  String get onboardingPage4Title => 'Build a happier tomorrow';

  @override
  String get onboardingPage4Body => 'Small steps today make a big difference.';

  @override
  String get onboardingChecklistQualityTime => 'More quality time';

  @override
  String get onboardingChecklistLessStress => 'Less stress';

  @override
  String get onboardingChecklistGetThingsDone => 'Get things done';

  @override
  String get onboardingChecklistHappierFamily => 'A happier family';

  @override
  String get onboardingPage5Title => 'Let\'s set up your family';

  @override
  String get onboardingPage5Body =>
      'Add yourself first — you can bring in the rest of the family right after.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeSystemHint =>
      'System follows your device\'s appearance setting.';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageArabic => 'العربية';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String get settingsPreferences => 'Preferences';

  @override
  String get settingsTimeFormat => 'Time format';

  @override
  String get settingsTimeFormatSystem => 'Phone';

  @override
  String get settingsTimeFormat12 => '12-hour';

  @override
  String get settingsTimeFormat24 => '24-hour';

  @override
  String settingsTimeFormatExample(Object time) {
    return 'Example: $time';
  }

  @override
  String get settingsStartTab => 'Open the app on';

  @override
  String get settingsReminders => 'Reminders';

  @override
  String settingsRemindersFor(Object name) {
    return 'These are $name\'s reminders on this phone — switching profile doesn\'t change them.';
  }

  @override
  String get settingsTaskReminder => 'New tasks';

  @override
  String get settingsTaskReminderHint =>
      'The starting reminder for tasks you create from now on; existing tasks keep theirs. Date-only tasks are reminded at 9 AM that day. \"No reminder\" turns it off for all new tasks, date-only ones included.';

  @override
  String get settingsEventReminder => 'Events';

  @override
  String get settingsEventReminderHint =>
      'Only changes reminders on this phone, not the event for anyone else.';

  @override
  String get settingsDailyReminder => 'Daily responsibilities';

  @override
  String get settingsDailyReminderOff => 'Off';

  @override
  String get settingsDailyReminderHint =>
      'One reminder a day with what\'s left. Open the app at least once a week to keep it coming.';

  @override
  String get settingsFamilySchedule => 'Family schedule';

  @override
  String get settingsSchoolDays => 'School days';

  @override
  String get settingsSchoolDaysHint =>
      'When \"School days\" responsibilities are due. The calendar\'s weekend stays the same.';

  @override
  String get settingsWeekStart => 'Week starts on';

  @override
  String get settingsFamilyScheduleOwnerOnly =>
      'Set by the family Owner for everyone.';

  @override
  String dailyReminderLeft(int count, Object names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count responsibilities left today 💜 $names',
      one: '1 responsibility left today 💜 $names',
    );
    return '$_temp0';
  }

  @override
  String get dailyReminderGeneric => 'Check today\'s responsibilities 💜';

  @override
  String memberResponsibilitiesTitle(Object name) {
    return '$name\'s responsibilities';
  }

  @override
  String get responsibilitiesAll => 'All';

  @override
  String get responsibilitiesNoneToday => 'Nothing due today 🎉';

  @override
  String get accountSectionTitle => 'Account';

  @override
  String get accountSignOutConfirmTitle => 'Sign out?';

  @override
  String get accountSignOutConfirmBody =>
      'Your family stays on this phone. Changes made while signed out won\'t be shared until a family member signs in and reviews them.';

  @override
  String get accountSignedOutTitle => 'Back up and share with your family';

  @override
  String get accountSignedOutBody =>
      'Your family is saved on this phone. Connect an account to keep it in sync across everyone\'s devices.';

  @override
  String get accountConnect => 'Connect';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountStatusSynced => 'Synced';

  @override
  String get accountStatusSyncing => 'Syncing';

  @override
  String get accountStatusProblem => 'Sync problem';

  @override
  String get accountStatusNotSyncing => 'Not syncing';

  @override
  String get accountStatusWaiting => 'Waiting for owner';

  @override
  String get accountStatusChecking => 'Checking…';

  @override
  String get accountSyncRow => 'Cloud sync';

  @override
  String get accountSyncUpToDate => 'Up to date';

  @override
  String accountSyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'changes',
      one: 'change',
    );
    return '$count $_temp0 syncing';
  }

  @override
  String accountSyncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'changes',
      one: 'change',
    );
    return '$count $_temp0 couldn\'t sync';
  }

  @override
  String get accountSyncWaiting => 'Starts once the family owner connects';

  @override
  String get accountRetry => 'Retry';

  @override
  String get accountReviewHint => 'Choose what to share with the family';

  @override
  String get accountFamilyRow => 'Family on this phone';

  @override
  String accountFamilyMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'members',
      one: 'member',
    );
    return '$count $_temp0 · works offline';
  }

  @override
  String get accountInviteRow => 'Invite a family member';

  @override
  String get accountInviteHint => 'Share a code so another adult can join';

  @override
  String get accountJoinRow => 'Join with an invite code';

  @override
  String get accountJoinHint =>
      'This account isn\'t part of this family\'s cloud yet';

  @override
  String get settingsMoneyGuide => 'Income & Accounts Guide';

  @override
  String get settingsMoneyGuideHint =>
      'What Income Source, Account, and Transfer mean';

  @override
  String get moneyGuideTitle => 'Income & Accounts Guide';

  @override
  String get moneyGuideIntro =>
      'Every Money transaction tracks two separate things: why the money moved, and where it physically is.';

  @override
  String get moneyGuideIncomeSourceHeading =>
      'Income Source — why money came in';

  @override
  String get moneyGuideIncomeSourceBody =>
      'When you log income, pick what it\'s for: Salary, Freelance, Business, Bonus, Gift, Refund, or Other.';

  @override
  String get moneyGuideAccountHeading => 'Account — where the money is';

  @override
  String get moneyGuideAccountBody =>
      'Every transaction also has an Account: Cash, Bank, Wallet, or Other. For an expense, it\'s what you paid from. For income, it\'s what you received into.';

  @override
  String get moneyGuideTransferHeading =>
      'Transfer — moving money between your own accounts';

  @override
  String get moneyGuideTransferBody =>
      'Use Transfer when money moves between your own accounts without being new income or a real expense — like depositing cash into the bank. Pick a From account and a To account; your total balance doesn\'t change.';

  @override
  String get moneyGuideExamplesHeading => 'Examples';

  @override
  String get moneyGuideExample1 => 'E£25,000 Salary → received into Bank';

  @override
  String get moneyGuideExample2 => 'E£2,000 Freelance → received as Cash';

  @override
  String get moneyGuideExample3 =>
      'Cash → Bank (Transfer): total balance unchanged';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutAppName => 'OrgFamily';

  @override
  String get aboutVersion => 'Version 1.0.0 · V1 MVP';

  @override
  String get aboutDescription =>
      'A shared family organizer: tasks, calendar, and shopping lists that every family member sees and updates together.';

  @override
  String get aboutBuiltWith => 'Built with';

  @override
  String get aboutTechStack => 'Flutter, Riverpod, and Drift (local SQLite).';

  @override
  String get aboutLocalNote =>
      'Your family\'s data is saved on this phone and works offline. Connect an account to keep it up to date on every family member\'s device.';

  @override
  String get taskPriorityLow => 'Low';

  @override
  String get taskPriorityNormal => 'Normal';

  @override
  String get taskPriorityHigh => 'High';

  @override
  String get taskPriorityUrgent => 'Urgent';

  @override
  String get taskCategoryHome => 'Home';

  @override
  String get taskCategoryShopping => 'Shopping';

  @override
  String get taskCategoryFinance => 'Finance';

  @override
  String get taskCategorySchool => 'School';

  @override
  String get taskCategoryCar => 'Car';

  @override
  String get taskCategoryChores => 'Chores';

  @override
  String get taskCategoryFamily => 'Family';

  @override
  String get taskCategoryEvents => 'Events';

  @override
  String get taskCategoryAppointments => 'Appointments';

  @override
  String get taskCategoryErrands => 'Errands';

  @override
  String get taskCategoryWork => 'Work';

  @override
  String get taskCategoryOther => 'Other';

  @override
  String get taskRecurrenceNone => 'Does not repeat';

  @override
  String get taskRecurrenceDaily => 'Daily';

  @override
  String get taskRecurrenceWeekly => 'Weekly';

  @override
  String get taskRecurrenceMonthly => 'Monthly';

  @override
  String get eventCategoryBirthday => 'Birthday';

  @override
  String get eventCategorySchool => 'School';

  @override
  String get eventCategoryAppointment => 'Appointment';

  @override
  String get eventCategoryWork => 'Work';

  @override
  String get eventCategoryTravel => 'Travel';

  @override
  String get eventCategoryHome => 'Home';

  @override
  String get eventCategoryFamily => 'Family';

  @override
  String get eventCategoryOther => 'Other';

  @override
  String get labelTitle => 'Title';

  @override
  String get labelCategory => 'Category';

  @override
  String get labelPriority => 'Priority';

  @override
  String get labelDueDate => 'Due date';

  @override
  String get labelRepeat => 'Repeat';

  @override
  String get labelAssignedTo => 'Assigned to';

  @override
  String get labelWho => 'Who';

  @override
  String get labelDateTime => 'Date & Time';

  @override
  String get labelNotes => 'Notes';

  @override
  String get unassigned => 'Unassigned';

  @override
  String get everyone => 'Everyone';

  @override
  String get calendarSharedSection => 'Shared';

  @override
  String peopleCount(Object count) {
    return '$count people';
  }

  @override
  String get allCategories => 'All categories';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get notSet => 'Not set';

  @override
  String permissionDenied(String role) {
    return 'You don\'t have permission to do that as $role.';
  }

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get filter => 'Filter';

  @override
  String get search => 'Search';

  @override
  String get closeSearch => 'Close search';

  @override
  String get addItemScreenTitle => 'Add Item';

  @override
  String get addItemNameLabel => 'Item name';

  @override
  String get addItemNameHint => 'Enter item name';

  @override
  String get addItemAddToListLabel => 'Add to list';

  @override
  String get addItemNewListValue => 'New \"Shopping\" list';

  @override
  String get addItemButtonLabel => 'Add Item';

  @override
  String get taskDetailsScreenTitle => 'Task Details';

  @override
  String get taskDetailsNotesHint => 'Write a notes or task description…';

  @override
  String get taskDetailsNotesSaved => 'Notes saved';

  @override
  String get eventFormNewTitle => 'New Event';

  @override
  String get eventFormEditTitle => 'Edit Event';

  @override
  String get eventFormSubtitleNew => 'Add the details of your event';

  @override
  String get eventFormSubtitleEdit => 'Update the details of your event';

  @override
  String get eventFormTitleHint => 'Event title';

  @override
  String get eventFormLocationLabel => 'Location (optional)';

  @override
  String get eventFormLocationHint => 'Add location';

  @override
  String get eventFormWhoHint => 'Add people who are part of this event.';

  @override
  String get eventFormDescriptionHint => 'Add a description';

  @override
  String get labelColor => 'Color';

  @override
  String get eventFormColorDefaultHint => 'Default (matches category)';

  @override
  String get eventFormAttachmentLabel => 'Attachment';

  @override
  String get eventFormAddAttachment => 'Add attachment';

  @override
  String get eventFormSaveButton => 'Save Event';

  @override
  String get eventFormSaveChangesButton => 'Save changes';

  @override
  String get eventFormDeleteTitle => 'Delete event?';

  @override
  String eventFormDeleteBody(Object title) {
    return '\"$title\" will be removed.';
  }

  @override
  String get listsSearchHint => 'Search lists…';

  @override
  String get newList => 'New list';

  @override
  String get noListsMatch => 'No lists match your search';

  @override
  String itemsLeft(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'items',
      one: 'item',
    );
    return '$count $_temp0 left';
  }

  @override
  String itemsCompleted(Object done, Object total) {
    return '$done of $total completed';
  }

  @override
  String get tasksSearchHint => 'Search tasks…';

  @override
  String get noTasksMatch => 'No tasks match';

  @override
  String get calendarSearchHint => 'Search events…';

  @override
  String get noEventsMatch => 'No events match';

  @override
  String get noEventsThisDay => 'No events this day';

  @override
  String get taskFormNewTitle => 'New task';

  @override
  String get taskFormEditTitle => 'Edit task';

  @override
  String get taskFormQuestion => 'What needs to be done?';

  @override
  String get taskFormTitleHint => 'e.g. Buy groceries';

  @override
  String get taskFormAssignTo => 'Assign to';

  @override
  String get taskFormTimeLabel => 'Time';

  @override
  String get taskFormNotesLabel => 'Notes (optional)';

  @override
  String get taskFormNoteHint => 'Add a note…';

  @override
  String get taskFormReminder => 'Reminder';

  @override
  String get taskFormChecklist => 'Checklist';

  @override
  String get taskFormAttachment => 'Attachment';

  @override
  String get taskFormSubtask => 'Subtask';

  @override
  String taskFormComingSoon(Object feature) {
    return '$feature is coming soon';
  }

  @override
  String get reminderOptionDueTime => 'At the due time';

  @override
  String get reminderOption15MinBefore => '15 minutes before';

  @override
  String get reminderOption30MinBefore => '30 minutes before';

  @override
  String get reminderOption1HourBefore => '1 hour before';

  @override
  String get reminderOption1DayBefore => '1 day before';

  @override
  String get reminderOptionCustom => 'Custom date and time';

  @override
  String get reminderOptionNone => 'No reminder';

  @override
  String get reminderSelectDueDateFirst =>
      'Select a due date first to set a reminder.';

  @override
  String get reminderPastError => 'That reminder time has already passed.';

  @override
  String get reminderRemindNow => 'Remind me now instead';

  @override
  String reminderSummary(Object value) {
    return 'Reminder: $value';
  }

  @override
  String get taskFormCreateButton => 'Create Task';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get completed => 'Completed';

  @override
  String get tasksEmptyHint => 'Tap + to add something the family needs to do.';

  @override
  String get sectionNotes => 'Notes';

  @override
  String get notesSortByDate => 'Sort by date';

  @override
  String get notesSortByColor => 'Sort by color';

  @override
  String get notesEmptyHint =>
      'No notes yet — tap + and choose Note to add one.';

  @override
  String get noteHint => 'Write a note…';

  @override
  String get quickAddTitle => 'What do you want to add?';

  @override
  String get quickAddTask => 'Task';

  @override
  String get quickAddEvent => 'Event';

  @override
  String get quickAddShopping => 'Shopping';

  @override
  String get quickAddNote => 'Note';

  @override
  String get quickAddTaskMoreOptions => 'More options';

  @override
  String get quickAddTaskMoreShort => 'More';

  @override
  String get quickAddTaskAdd => 'Add task';

  @override
  String get quickAddTaskVoiceInput => 'Voice input';

  @override
  String get quickAddTaskVoiceUnavailable =>
      'Voice input isn\'t available on this device';

  @override
  String get quickAddTaskListening => 'Listening…';

  @override
  String get quickAddTaskStopListening => 'Stop listening';

  @override
  String get quickAddTaskVoiceNotHeard => 'Didn\'t catch that. Try again.';

  @override
  String get quickAddTaskVoiceLanguageUnavailable =>
      'Voice input in this language isn\'t available on this phone.';

  @override
  String get quickAddTaskDateShort => 'Date';

  @override
  String get quickAddTaskAssignShort => 'Assign';

  @override
  String get navBudget => 'Money';

  @override
  String get quickAddTransaction => 'Transaction';

  @override
  String get moneyOverviewTitle => 'Family Finances';

  @override
  String get moneyOverviewTagline => 'Together for a brighter tomorrow';

  @override
  String get totalBalance => 'Total Balance';

  @override
  String get income => 'Income';

  @override
  String get expenses => 'Expenses';

  @override
  String get savings => 'Savings';

  @override
  String netThisMonth(Object amount) {
    return 'Net: $amount';
  }

  @override
  String get moneyTileBudget => 'Budget';

  @override
  String get moneyTileGoals => 'Goals';

  @override
  String noBudgetSetForMonth(Object month) {
    return 'No budget set for $month';
  }

  @override
  String budgetRemainingAmount(Object amount) {
    return '$amount remaining';
  }

  @override
  String goalsSavedSummary(Object amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'goals',
      one: 'goal',
    );
    return '$amount saved across $count $_temp0';
  }

  @override
  String get spendingByCategory => 'Spending by Category';

  @override
  String get thisMonth => 'This month';

  @override
  String get recentTransactions => 'Recent Transactions';

  @override
  String get transactionsTitle => 'Transactions';

  @override
  String get transactionsSearchHint => 'Search transactions...';

  @override
  String get transactionFilterAll => 'All';

  @override
  String get noTransactionsYet => 'No transactions yet';

  @override
  String get transactionsEmptyHint =>
      'Tap + and choose Transaction to add one.';

  @override
  String get budgetTitle => 'Monthly Budget';

  @override
  String budgetUsedPercent(Object percent) {
    return '$percent%';
  }

  @override
  String get budgetUsedLabel => 'Used';

  @override
  String get budgetRemaining => 'Remaining';

  @override
  String get categoryBudgets => 'Category Budgets';

  @override
  String get budgetLimitPlaceholder => 'Limit';

  @override
  String get setBudget => 'Set Budget';

  @override
  String get setTotalBudget => 'Total monthly budget';

  @override
  String get setCategoryBudget => 'Category limit';

  @override
  String get noBudgetSet => 'No budget set';

  @override
  String get currency => 'Currency';

  @override
  String budgetUnallocatedLabel(Object amount) {
    return 'Flexible / unallocated: $amount';
  }

  @override
  String budgetOverTotalWarning(Object amount) {
    return '$amount over your monthly budget';
  }

  @override
  String get addTransaction => 'Add Transaction';

  @override
  String get editTransaction => 'Edit Transaction';

  @override
  String get transactionAmount => 'Amount';

  @override
  String get transactionTitleHint => 'e.g. Groceries';

  @override
  String get transactionTypeLabel => 'Type';

  @override
  String get transactionCategoryLabel => 'Category';

  @override
  String get transactionIncomeSourceLabel => 'Income Source';

  @override
  String get transactionPaidFromLabel => 'Paid From';

  @override
  String get transactionReceivedIntoLabel => 'Received Into';

  @override
  String get transactionFromAccountLabel => 'From';

  @override
  String get transactionToAccountLabel => 'To';

  @override
  String get transactionDateLabel => 'Date';

  @override
  String get transactionNoteLabel => 'Note (optional)';

  @override
  String get warningApproachingLimit => 'Approaching limit';

  @override
  String get warningOverBudget => 'Over budget';

  @override
  String get transactionTypeExpense => 'Expense';

  @override
  String get transactionTypeIncome => 'Income';

  @override
  String get transactionTypeTransfer => 'Transfer';

  @override
  String get transactionCategoryGroceries => 'Groceries';

  @override
  String get transactionCategoryTransport => 'Transport';

  @override
  String get transactionCategoryBills => 'Bills';

  @override
  String get transactionCategoryShopping => 'Shopping';

  @override
  String get transactionCategoryHealth => 'Health';

  @override
  String get transactionCategoryEducation => 'Education';

  @override
  String get transactionCategoryFoodDrinks => 'Food & Drinks';

  @override
  String get transactionCategoryOther => 'Other';

  @override
  String get incomeSourceSalary => 'Salary';

  @override
  String get incomeSourceFreelance => 'Freelance';

  @override
  String get incomeSourceBusiness => 'Business';

  @override
  String get incomeSourceBonus => 'Bonus';

  @override
  String get incomeSourceGift => 'Gift';

  @override
  String get incomeSourceRefund => 'Refund';

  @override
  String get incomeSourceOther => 'Other';

  @override
  String get accountCash => 'Cash';

  @override
  String get accountBank => 'Bank';

  @override
  String get accountWallet => 'Wallet';

  @override
  String get accountOther => 'Other';

  @override
  String get goalsTitle => 'Savings Goals';

  @override
  String get goalsBanner => 'Big dreams start with small steps';

  @override
  String get goalsBannerSubtitle => 'Save today for a brighter tomorrow 💜';

  @override
  String get goalCompleted => 'Completed';

  @override
  String goalCelebrationMessage(Object amount) {
    return '$amount saved!';
  }

  @override
  String goalOfTarget(Object amount) {
    return 'of $amount';
  }

  @override
  String goalTargetDateLabel(Object date) {
    return 'Target: $date';
  }

  @override
  String get addGoal => 'Add Goal';

  @override
  String get editGoal => 'Edit Goal';

  @override
  String get goalNameHint => 'e.g. Family Vacation';

  @override
  String get goalTargetAmount => 'Target amount';

  @override
  String get goalTargetDateOptional => 'Target date (optional)';

  @override
  String get contribute => 'Contribute';

  @override
  String get contributeAmount => 'Amount to add';

  @override
  String get noGoalsYet => 'No savings goals yet';

  @override
  String get goalsEmptyHint => 'Tap + to start a new goal.';

  @override
  String get savingsGoalIconVacation => 'Vacation';

  @override
  String get savingsGoalIconGadget => 'Gadget';

  @override
  String get savingsGoalIconEmergency => 'Emergency Fund';

  @override
  String get savingsGoalIconEducation => 'Education';

  @override
  String get savingsGoalIconHome => 'Home';

  @override
  String get savingsGoalIconCar => 'Car';

  @override
  String get savingsGoalIconGift => 'Gift';

  @override
  String get savingsGoalIconOther => 'Other';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsSpendingTab => 'Spending';

  @override
  String get reportsIncomeTab => 'Income';

  @override
  String get reportsSavingsTab => 'Savings';

  @override
  String get monthlySpending => 'Monthly Spending';

  @override
  String get monthlyIncome => 'Monthly Income';

  @override
  String get topCategories => 'Top Categories';

  @override
  String insightLessSpending(Object percent) {
    return 'You spent $percent% less this month. Great job!';
  }

  @override
  String insightMoreSpending(Object percent) {
    return 'You spent $percent% more this month than last.';
  }

  @override
  String get insightNoChange => 'About the same as last month.';

  @override
  String get inviteTitle => 'Invite family member';

  @override
  String get inviteSubtitle => 'Bring someone into your family space';

  @override
  String get inviteYourCode => 'Your invite code';

  @override
  String get inviteCopyCode => 'Copy code';

  @override
  String get inviteShare => 'Share invite';

  @override
  String get inviteCodeCopied => 'Code copied';

  @override
  String inviteExpiresInDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days',
      one: 'day',
    );
    return 'Expires in $count $_temp0';
  }

  @override
  String inviteShareMessage(Object code) {
    return 'Join our family on OrgFamily! Open the app, choose to join an existing family, and enter this code: $code';
  }

  @override
  String get inviteShareSubject => 'OrgFamily invite code';

  @override
  String get inviteCreateFailed =>
      'Couldn\'t create an invite. Please check your connection and try again.';

  @override
  String get retry => 'Try again';

  @override
  String get manageInvites => 'Manage invites';

  @override
  String get manageInvitesEmpty => 'You haven\'t created any invites yet.';

  @override
  String get manageInvitesLoadFailed =>
      'Couldn\'t load your invites. Please check your connection and try again.';

  @override
  String get inviteStatusUsed => 'Used';

  @override
  String get inviteStatusExpired => 'Expired';

  @override
  String get inviteRevoke => 'Revoke';

  @override
  String get inviteRevokeTitle => 'Revoke this invite?';

  @override
  String inviteRevokeBody(Object code) {
    return 'The code $code will stop working right away.';
  }

  @override
  String get inviteRevokeFailed =>
      'Couldn\'t revoke the invite. Please try again.';

  @override
  String get joinFamilyTitle => 'Join a family';

  @override
  String get joinEnterCode => 'Enter invitation code';

  @override
  String get joinCodeHelper => 'Ask a family member for their code.';

  @override
  String get joinContinue => 'Continue';

  @override
  String get joinErrorNotFound =>
      'That code doesn\'t match any invite. Double-check it and try again.';

  @override
  String get joinErrorUsed =>
      'This invite has already been used. Ask for a new one.';

  @override
  String get joinErrorExpired => 'This invite has expired. Ask for a new one.';

  @override
  String get joinErrorGeneric =>
      'Something went wrong. Please check your connection and try again.';

  @override
  String get joinErrorOtherFamily =>
      'This device already belongs to a different family, so this invite can\'t be used here.';

  @override
  String get cloudNotMemberTitle => 'Not syncing this family';

  @override
  String get cloudNotMemberBody =>
      'This account isn\'t a member of this family\'s cloud yet. Ask a family member for an invite code.';

  @override
  String get cloudNotMemberAction => 'Enter code';

  @override
  String syncListenerError(Object code) {
    return 'Can\'t receive cloud updates ($code)';
  }

  @override
  String syncReviewTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'changes',
      one: 'change',
    );
    return '$count $_temp0 to review';
  }

  @override
  String get syncReviewBody =>
      'Made while not syncing, or by another account. They won\'t upload until you choose.';

  @override
  String get syncReviewAction => 'Review';

  @override
  String get syncReviewSheetBody =>
      'These changes were made on this phone while it wasn\'t syncing as you, so they haven\'t been shared with the family. Each one has been compared with the family\'s cloud copy — choose what to do with it.';

  @override
  String get syncReviewChecking => 'Comparing with the cloud…';

  @override
  String get syncReviewCheckFailed =>
      'Couldn\'t reach the cloud to compare versions. Try again when you\'re online, or keep these changes on this phone.';

  @override
  String syncReviewConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'have',
      one: 'has',
    );
    return '$count $_temp0 a newer version in the cloud — set to use the cloud version.';
  }

  @override
  String get syncReviewStateNew => 'Not in the cloud yet';

  @override
  String get syncReviewStatePhoneNewer =>
      'Changed here after the cloud version';

  @override
  String get syncReviewStateCloudNewer => 'The cloud has a newer version';

  @override
  String get syncReviewStateInSync => 'Already matches the cloud';

  @override
  String get syncReviewChoiceUpload => 'Upload';

  @override
  String get syncReviewChoiceUseCloud => 'Use cloud';

  @override
  String get syncReviewChoicePhoneOnly => 'Phone only';

  @override
  String get syncReviewApply => 'Apply';

  @override
  String syncReviewApplying(int done, int total) {
    return 'Applying $done of $total…';
  }

  @override
  String get syncReviewUpload => 'Upload';

  @override
  String get syncReviewKeepLocal => 'Keep on this phone';

  @override
  String get syncReviewTask => 'Task';

  @override
  String get syncReviewEvent => 'Event';

  @override
  String get syncReviewShoppingItem => 'Shopping item';

  @override
  String get syncReviewShoppingList => 'Shopping list';

  @override
  String get syncReviewMember => 'Family member';

  @override
  String get syncReviewFamily => 'Family settings';

  @override
  String get syncReviewResponsibility => 'Responsibility';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleAdult => 'Adult';

  @override
  String get roleChild => 'Child';

  @override
  String ageYearsOld(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: 'years',
      one: 'year',
    );
    return '$years $_temp0 old';
  }

  @override
  String get profileEdit => 'Edit';

  @override
  String get profilePoints => 'Points';

  @override
  String get profileSchedule => 'Schedule';

  @override
  String profileAbout(Object name) {
    return 'About $name';
  }

  @override
  String get profileRole => 'Role';

  @override
  String get profileBirthday => 'Birthday';

  @override
  String get profileNotSet => 'Not set';

  @override
  String get profileGrade => 'Grade';

  @override
  String get profileSchool => 'School';

  @override
  String get profileFavoriteColor => 'Favorite color';

  @override
  String get profileNotes => 'Notes';

  @override
  String get profileThisWeek => 'This week';

  @override
  String get profileTasksDone => 'Tasks done';

  @override
  String get profileTasksPending => 'Tasks pending';

  @override
  String get profileGoalContributed => 'Goal contributed';

  @override
  String memberScheduleTitle(Object name) {
    return '$name\'s schedule';
  }

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get responsibilitiesTitle => 'Responsibilities';

  @override
  String get moneyBackupTitle => 'Money backup';

  @override
  String get moneyBackupSettingsHint =>
      'Encrypted backup of your family\'s money records';

  @override
  String moneyBackupLastBackup(Object when) {
    return 'Last backup: $when';
  }

  @override
  String get moneyBackupNever => 'No backup yet';

  @override
  String get moneyBackupAutoInfo =>
      'Backed up automatically once a day when your money records change. Restoring replaces the money records on this phone only.';

  @override
  String get moneyBackupNow => 'Back up now';

  @override
  String get moneyBackupDone => 'Backup saved';

  @override
  String get moneyBackupLimit =>
      'You can keep up to 3 manual backups. Delete one to make room.';

  @override
  String get moneyBackupFailed =>
      'Couldn\'t complete that. Check your connection and try again.';

  @override
  String get moneyBackupAutomatic => 'Automatic';

  @override
  String get moneyBackupManual => 'Manual';

  @override
  String get moneyBackupSafety => 'Before restore';

  @override
  String moneyBackupCounts(int transactions, int goals) {
    return '$transactions transactions · $goals savings goals';
  }

  @override
  String get moneyBackupRestore => 'Restore';

  @override
  String get moneyBackupRestoreTitle => 'Restore this backup?';

  @override
  String moneyBackupRestoreBody(
    Object when,
    int transactions,
    int limits,
    int goals,
  ) {
    return 'Backup from $when: $transactions transactions, $limits category budgets and $goals savings goals.\n\nIt will replace the money records on this phone. A safety backup of your current records is made first, so you can undo this.';
  }

  @override
  String get moneyBackupRestored => 'Money records restored';

  @override
  String get moneyBackupDeleteTitle => 'Delete this backup?';

  @override
  String get moneyBackupDelete => 'Delete';

  @override
  String get moneyBackupOwnerOnly =>
      'Only the family Owner can back up and restore money records.';

  @override
  String get moneyBackupNeedsAccount =>
      'Connect the family Owner\'s account to back up money records.';

  @override
  String get responsibilitiesEmpty => 'No responsibilities yet';

  @override
  String get responsibilityNew => 'New responsibility';

  @override
  String get responsibilityTitleHint => 'e.g. Make bed';

  @override
  String get responsibilityRepeats => 'Repeats';

  @override
  String get responsibilityDaily => 'Daily';

  @override
  String get responsibilitySchoolDays => 'School days';

  @override
  String get responsibilityCustom => 'Custom';

  @override
  String get responsibilityAdd => 'Add';

  @override
  String responsibilityEvery(Object days) {
    return 'Every $days';
  }

  @override
  String responsibilityNext(Object day) {
    return 'Next: $day';
  }

  @override
  String get responsibilityDeleteTitle => 'Delete responsibility?';

  @override
  String responsibilityDeleteBody(Object title) {
    return '\"$title\" will be removed for everyone in the family.';
  }

  @override
  String get responsibilityDelete => 'Delete';

  @override
  String get homeMyResponsibilities => 'My responsibilities';

  @override
  String homeResponsibilitiesProgress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get homeResponsibilitiesAllDone => 'All done for today 🎉';

  @override
  String get syncReviewDeleted => '(no longer on this phone)';

  @override
  String get restoreFamilyChecking => 'Looking for your family…';

  @override
  String get restoreFamilyError =>
      'Couldn\'t check for an existing family. Check your connection and try again.';

  @override
  String get restoreFamilyRetry => 'Try again';

  @override
  String joinConfirmTitleNamed(Object name) {
    return 'Join $name\'s family?';
  }

  @override
  String get joinConfirmTitle => 'Join this family?';

  @override
  String joinFamilyNamed(Object name) {
    return '$name\'s family';
  }

  @override
  String get joinFamilyUnnamed => 'Your new family';

  @override
  String get joinConfirmBody =>
      'Tasks, events and shopping lists will be shared with you.';

  @override
  String get joinFamilyButton => 'Join family';

  @override
  String get drawerGroupMySpace => 'My space';

  @override
  String get drawerGroupFamily => 'Family';

  @override
  String get drawerGroupApp => 'App';

  @override
  String get drawerInviteMember => 'Invite member';

  @override
  String get remindersTitle => 'My reminders';

  @override
  String get remindersMine => 'Mine';

  @override
  String get remindersEveryone => 'Everyone';

  @override
  String get remindersKindTask => 'Task';

  @override
  String get remindersKindEvent => 'Event';

  @override
  String get remindersWholeFamily => 'Whole family';

  @override
  String get remindersFooter =>
      'Reminders this phone will show over the next 7 days. To save battery, Android may show one a few minutes late.';

  @override
  String get remindersEmptyMine => 'No reminders for you in the next 7 days';

  @override
  String get remindersEmptyEveryone => 'No reminders in the next 7 days';

  @override
  String get remindersEmptyHint =>
      'Tasks remind at their due time or the reminder you chose. Event and daily responsibility reminders are set in Settings › Reminders.';

  @override
  String get remindersOpenSettings => 'Reminder settings';

  @override
  String get remindersPermissionOff =>
      'Notifications are turned off for OrgFamily on this phone, so none of these reminders will appear.';

  @override
  String get remindersPermissionStillOff =>
      'Notifications are still off. Turn them on in your phone\'s Settings › Apps › OrgFamily › Notifications.';

  @override
  String get remindersPermissionAllow => 'Allow notifications';

  @override
  String get insightsTitle => 'Family insights';

  @override
  String get insightsWeek => 'Week';

  @override
  String get insightsMonth => 'Month';

  @override
  String get insightsThisMonth => 'This month';

  @override
  String get insightsTasksCompleted => 'Tasks completed';

  @override
  String get insightsResponsibilitiesDone => 'Responsibilities done';

  @override
  String get insightsShoppingAdded => 'Shopping items added';

  @override
  String get insightsShoppingPurchased => 'Shopping items bought';

  @override
  String get insightsEventUpdates => 'Event updates';

  @override
  String get insightsVsLastWeek => 'vs. same time last week';

  @override
  String get insightsVsLastMonth => 'vs. same time last month';

  @override
  String insightsSameAs(Object comparison) {
    return 'No change $comparison';
  }

  @override
  String get insightsWhoCompleted => 'Who completed what';

  @override
  String get insightsLegendTasks => 'Tasks';

  @override
  String get insightsLegendResponsibilities => 'Responsibilities';

  @override
  String insightsMemberSemantics(Object name, int tasks, int responsibilities) {
    return '$name — tasks: $tasks, responsibilities: $responsibilities';
  }

  @override
  String insightsHistoryFrom(Object date) {
    return 'This phone\'s activity starts on $date, so earlier days are missing.';
  }

  @override
  String get insightsHowCounted =>
      'Counted from the activity on this phone: each task once, each responsibility once per day. Older activity may be incomplete — responsibilities, purchases and event changes are only recorded since Family Activity was added, and a phone that joined later only has the last 30 days.';

  @override
  String get helpTitle => 'Help & support';

  @override
  String get helpFaqHeader => 'Common questions';

  @override
  String get helpGuidesHeader => 'Guides';

  @override
  String get helpSwitchProfileQ => 'How do I switch to another family member?';

  @override
  String get helpSwitchProfileA =>
      'Open the menu and tap the role under your name (for example \"Owner\"), then pick a family member. The app then shows their tasks and responsibilities and acts as them. Tap it again to switch back. Your reminders on this phone stay yours.';

  @override
  String get helpInviteQ => 'How do I add someone to the family?';

  @override
  String get helpInviteA =>
      'Open the menu › Invite member (or Settings › Account › Invite a family member) and share the code. They install OrgFamily, sign in, and choose Settings › Account › Join with an invite code. Each code works once and expires.';

  @override
  String get helpRolesQ => 'Who can change what?';

  @override
  String get helpRolesA =>
      'The Owner can do everything, including managing members and the family schedule. Adults can do everything else: tasks, events, lists, responsibilities and Money. Children can add tasks and shopping items, complete their own tasks and responsibilities, and move their own task\'s due date.';

  @override
  String get helpResponsibilitiesQ =>
      'What\'s the difference between tasks and responsibilities?';

  @override
  String get helpResponsibilitiesA =>
      'A task is a one-off job with a deadline and a reminder, like \"Finish science homework by 7 PM\". A responsibility is a recurring everyday expectation that\'s simply done today or not, like \"Make your bed\" — every day, on school days, or on days you choose.';

  @override
  String get helpRemindersQ => 'Why didn\'t a reminder appear?';

  @override
  String get helpRemindersA =>
      'Check that notifications are allowed for OrgFamily (My reminders shows a warning when they\'re off) and that battery saving isn\'t restricting the app. Android may show a reminder a few minutes late. The daily responsibilities reminder is planned a week ahead, so open the app at least once a week.';

  @override
  String get helpOfflineQ => 'Does OrgFamily work offline?';

  @override
  String get helpOfflineA =>
      'Yes. Everything you change is saved on your phone straight away and sent to your family as soon as you\'re back online. Settings › Account › Cloud sync shows whether anything is still waiting to be sent.';

  @override
  String get helpMoneyQ => 'Who can see our Money?';

  @override
  String get helpMoneyA =>
      'Money (transactions, budget and savings goals) stays on this phone only — it isn\'t shared with the family. Children can\'t open it. The Owner can make an encrypted backup from Settings › Money backup.';

  @override
  String get helpLanguageQ => 'How do I change the language or theme?';

  @override
  String get helpLanguageA =>
      'Go to Settings › Preferences to choose Arabic or English, light or dark mode, 12- or 24-hour time, and which tab the app opens on.';

  @override
  String get insightsWelcomeTitle => 'Your family\'s progress starts here! 💜';

  @override
  String get insightsWelcomeBody =>
      'More insights will appear as your family uses OrgFamily.';

  @override
  String get smartAdd => 'Smart add';

  @override
  String get smartPreviewTitle => 'Check your task';

  @override
  String get smartFieldDate => 'Date';

  @override
  String get smartFieldTime => 'Time';

  @override
  String get smartFieldReminder => 'Reminder';

  @override
  String get smartNoTime => 'No time';

  @override
  String get smartOtherTime => 'Other time';

  @override
  String get smartPickDay => 'Pick a day';

  @override
  String get smartReminderNone => 'No reminder';

  @override
  String smartReminderMinutesBefore(int minutes) {
    return '$minutes min before';
  }

  @override
  String get smartReminderHourBefore => '1 hour before';

  @override
  String get smartReminderDayBefore => '1 day before';

  @override
  String smartReminderAt(String time) {
    return 'At $time';
  }

  @override
  String smartRepeatedFirst(String time) {
    return '$time — first time (before the clocks change)';
  }

  @override
  String smartRepeatedSecond(String time) {
    return '$time — second time (after the clocks change)';
  }

  @override
  String get smartIssueAmbiguousTime => 'Morning or evening? Pick a time.';

  @override
  String get smartIssueAmbiguousReminderTime =>
      'Pick the reminder time (morning or evening).';

  @override
  String get smartIssuePartOfDayOnly => 'Pick an exact time.';

  @override
  String get smartIssueVagueDate => 'Pick a day.';

  @override
  String get smartIssuePastDate => 'This date has passed. Pick another date.';

  @override
  String smartIssueSuggestNextYear(String date) {
    return 'Use $date';
  }

  @override
  String get smartIssueInvalidDate =>
      'That date doesn\'t exist. Pick another date.';

  @override
  String get smartIssueConflictingDates =>
      'Two different dates were found. Pick one.';

  @override
  String get smartIssueConflictingTimes =>
      'Two different times were found. Pick one.';

  @override
  String get smartIssueReminderWithoutTime =>
      'A reminder before the task needs a time. Add a time or change the reminder.';

  @override
  String get smartIssueNonexistentTime =>
      'This time doesn\'t exist on that day because the clocks change. Pick another time.';

  @override
  String get smartIssueRepeatedTime =>
      'This time happens twice that day because the clocks change. Which one?';

  @override
  String smartIssueRecurrence(String repeat) {
    return 'Smart add saves this once for now. The repeat ($repeat) will not be saved.';
  }

  @override
  String get smartRecurrenceAck => 'Save once, without repeating';

  @override
  String get smartRepeatDaily => 'every day';

  @override
  String get smartRepeatWeekly => 'every week';

  @override
  String smartRepeatWeeklyOn(String day) {
    return 'every $day';
  }

  @override
  String get smartRepeatMonthly => 'every month';

  @override
  String smartRepeatMonthlyOn(int day) {
    return 'every month on day $day';
  }

  @override
  String get smartSave => 'Save task';

  @override
  String get smartEditDetails => 'Edit details';

  @override
  String get smartSaveFailed =>
      'Couldn\'t save. Your text is kept — try again.';

  @override
  String get smartPickTime => 'Pick a time';

  @override
  String smartWhichTime(String time) {
    return 'Which $time?';
  }

  @override
  String get smartReminderAtDueTime => 'At the due time';

  @override
  String smartReminderFromSettings(String value) {
    return '$value (your setting)';
  }

  @override
  String get smartYouSaid => 'You said';

  @override
  String get smartFieldPriority => 'Priority';

  @override
  String get smartFieldStart => 'Starts';

  @override
  String get smartFieldEnd => 'Ends';

  @override
  String get smartNoEnd => 'No end time';

  @override
  String get smartSaveEvent => 'Save event';

  @override
  String get smartSaveAsEvent => 'Save as event';

  @override
  String get smartSaveAsTask => 'Save as task';

  @override
  String get smartSaveTextOnly => 'Save text only';

  @override
  String get smartSaveTextOnlyHint =>
      'Saves your words as the title of a task due today. The detected type, date, time, reminder, priority and repeat are dropped.';

  @override
  String get smartSavedInTasks => 'This will be saved in Tasks';

  @override
  String get smartSavedInCalendar => 'This will be saved in the Calendar';

  @override
  String get smartIssueEventNeedsTime =>
      'An event needs a start time. Pick a time.';

  @override
  String get smartIssueEndBeforeStart =>
      'The end time must be after the start time.';

  @override
  String get smartMoreOptions => 'More options';

  @override
  String get smartPreviewTitleEvent => 'Check your event';

  @override
  String get callTaskLineLabel => 'Call';

  @override
  String get callAction => 'Call';

  @override
  String callActionWithNumber(String number) {
    return 'Call $number';
  }

  @override
  String get callCantOpenDialer => 'Can\'t open the phone app';

  @override
  String get callPickNumber => 'Which number?';

  @override
  String get callTaskSwitch => 'Call task';

  @override
  String get callTaskSwitchHint =>
      'Shows a Call button here and on its reminder';

  @override
  String get callTaskGone => 'This task no longer exists';

  @override
  String get callNotAllowed =>
      'This reminder is from a family this account can\'t open';

  @override
  String get notificationPromptTitle => 'Turn on reminders?';

  @override
  String get notificationPromptBody =>
      'You have tasks with reminders, but notifications are off for OrgFamily on this phone, so they won\'t ring.';

  @override
  String get notificationPromptOpenSettings => 'Open settings';

  @override
  String get notificationPromptNotNow => 'Not now';

  @override
  String get remindersMissedTitle => 'Missed reminders';

  @override
  String get remindersMissedHint =>
      'These were due while this phone wasn\'t up to date. They won\'t ring now.';

  @override
  String remindersUnlinkedWarning(String names) {
    return '$names isn\'t signed in on their own phone, so their task reminders won\'t ring anywhere. Ask them to join the family with an invite.';
  }

  @override
  String get remindersPreciseOff =>
      'Reminders may arrive up to an hour late. Turn on precise reminders so they ring on time.';

  @override
  String get remindersPreciseAction => 'Enable precise reminders';

  @override
  String get overdueShow => 'Show overdue tasks';

  @override
  String get overdueHide => 'Hide overdue tasks';

  @override
  String get overdueManage => 'Manage overdue tasks';

  @override
  String get overdueRescheduleAll => 'Reschedule all';

  @override
  String get overdueRemoveDueDates => 'Remove due dates';

  @override
  String get overdueDeleteAll => 'Delete all';

  @override
  String get overdueRescheduleTitle => 'Reschedule overdue tasks';

  @override
  String overdueRescheduleBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move $count overdue tasks to:',
      one: 'Move 1 overdue task to:',
    );
    return '$_temp0';
  }

  @override
  String get overdueKeepEachTime => 'Keep each task’s time';

  @override
  String get overdueSetTime => 'Set a time';

  @override
  String overdueSwitchFixedReminders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count tasks have fixed-time reminders that have passed. Remind at the new due time instead',
      one:
          '1 task has a fixed-time reminder that has passed. Remind at the new due time instead',
    );
    return '$_temp0';
  }

  @override
  String overdueFixedRemindersLocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count tasks have fixed-time reminders that have passed. You can’t change them, so they won’t ring.',
      one:
          '1 task has a fixed-time reminder that has passed. You can’t change it, so it won’t ring.',
    );
    return '$_temp0';
  }

  @override
  String get overdueStillOverdue =>
      'Some tasks would still be overdue then. Pick a later date or time.';

  @override
  String get overdueRescheduleAction => 'Reschedule';

  @override
  String get overdueRemoveDatesTitle => 'Remove due dates?';

  @override
  String overdueRemoveDatesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count overdue tasks stay in your task list without a due date. Their reminders are cancelled.',
      one:
          '1 overdue task stays in your task list without a due date. Its reminder is cancelled.',
    );
    return '$_temp0';
  }

  @override
  String get overdueRemoveDatesAction => 'Remove dates';

  @override
  String get overdueDeleteTitle => 'Delete overdue tasks?';

  @override
  String overdueDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count overdue tasks will be deleted for the whole family. This can’t be undone.',
      one:
          '1 overdue task will be deleted for the whole family. This can’t be undone.',
    );
    return '$_temp0';
  }

  @override
  String overdueKeptRecurring(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count repeating tasks are kept — open them to change the series.',
      one: '1 repeating task is kept — open it to change the series.',
    );
    return '$_temp0';
  }

  @override
  String overdueKeptNotAllowed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks you can’t change are kept.',
      one: '1 task you can’t change is kept.',
    );
    return '$_temp0';
  }

  @override
  String overdueDoneRescheduled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks rescheduled',
      one: '1 task rescheduled',
    );
    return '$_temp0';
  }

  @override
  String overdueDoneUndated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks kept without a due date',
      one: '1 task kept without a due date',
    );
    return '$_temp0';
  }

  @override
  String overdueDoneDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks deleted',
      one: '1 task deleted',
    );
    return '$_temp0';
  }

  @override
  String overdueDoneSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count skipped — changed meanwhile or not allowed',
      one: '1 skipped — changed meanwhile or not allowed',
    );
    return '$_temp0';
  }

  @override
  String overdueDoneRemindersKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fixed-time reminders kept as they were',
      one: '1 fixed-time reminder kept as it was',
    );
    return '$_temp0';
  }

  @override
  String get overdueDoneRemindersFailed =>
      'Saved, but some reminders couldn’t be updated. They’ll be fixed when OrgFamily next opens.';

  @override
  String get overdueNothingChanged =>
      'Nothing changed — these tasks were already updated.';

  @override
  String get taskEditNotAllowed =>
      'Only the task\'s creator, the person it\'s assigned to or the Owner can change this task.';

  @override
  String get taskDeleteNotAllowed =>
      'Only the task\'s creator or the Owner can delete this task.';

  @override
  String get eventChangeNotAllowed =>
      'Only the event\'s creator or the Owner can change or delete this event.';

  @override
  String removeMemberOffline(String name) {
    return 'Couldn\'t remove $name right now. Check the connection and try again.';
  }

  @override
  String get familyReadOnlyCopy => 'No longer a family member.';

  @override
  String get familyRemovedTitle => 'Removed from the family';

  @override
  String get familyRemovedBody =>
      'The family\'s Owner removed your account. Your phone keeps a read-only copy of the family\'s data, and it no longer syncs. To join again, ask the Owner for a new invite.';

  @override
  String syncRejectedRow(int count) {
    return 'Changes not accepted: $count';
  }

  @override
  String get syncRejectedHint =>
      'The family\'s version was restored. What you entered is kept here.';

  @override
  String get syncRejectedSnack =>
      'A change wasn\'t accepted by the family. See Settings › Cloud sync.';

  @override
  String get syncRejectedTitle => 'Changes not accepted';

  @override
  String get syncRejectedIntro =>
      'The family\'s cloud refused these changes because this account isn\'t allowed to make them. Nothing was overwritten, and what you entered is saved below.';

  @override
  String get syncRejectedRestored =>
      'The family\'s version is back on this phone.';

  @override
  String get syncRejectedNotAdded =>
      'Not added to the family. It stays only on this phone.';

  @override
  String get syncRejectedItem => 'A change';

  @override
  String get syncRejectedNone => 'Nothing left to review.';

  @override
  String get syncRejectedDismiss => 'Dismiss';

  @override
  String get syncRejectedSaveAsTask => 'Save as my own task';

  @override
  String get syncRejectedSaved => 'Saved as your own new task.';
}
