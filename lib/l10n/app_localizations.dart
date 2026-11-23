import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'OrgFamily'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get navTasks;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navLists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get navLists;

  /// No description provided for @navFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get navFamily;

  /// No description provided for @drawerProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get drawerProfile;

  /// No description provided for @drawerSwitchProfile.
  ///
  /// In en, this message translates to:
  /// **'Switch profile'**
  String get drawerSwitchProfile;

  /// No description provided for @drawerSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get drawerSettings;

  /// No description provided for @drawerAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get drawerAbout;

  /// No description provided for @ourFamily.
  ///
  /// In en, this message translates to:
  /// **'Our Family'**
  String get ourFamily;

  /// No description provided for @ourFamilyTagline.
  ///
  /// In en, this message translates to:
  /// **'Together we organize, plan and grow 💜'**
  String get ourFamilyTagline;

  /// No description provided for @familySummaryMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get familySummaryMembers;

  /// No description provided for @familySummaryDoneThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Done this week'**
  String get familySummaryDoneThisWeek;

  /// No description provided for @familySummaryPointsThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Points this week'**
  String get familySummaryPointsThisWeek;

  /// No description provided for @familyMembersHeading.
  ///
  /// In en, this message translates to:
  /// **'Family Members'**
  String get familyMembersHeading;

  /// No description provided for @addMember.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get addMember;

  /// No description provided for @noFamilyMembersYet.
  ///
  /// In en, this message translates to:
  /// **'No family members yet'**
  String get noFamilyMembersYet;

  /// No description provided for @tasksTodayCount.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{task} other{tasks}} today'**
  String tasksTodayCount(num count);

  /// No description provided for @tasksTodayAllDone.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{task} other{tasks}} done today'**
  String tasksTodayAllDone(num count);

  /// No description provided for @pointsShort.
  ///
  /// In en, this message translates to:
  /// **'{count} pts'**
  String pointsShort(Object count);

  /// No description provided for @removeMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove family member?'**
  String get removeMemberTitle;

  /// No description provided for @removeMemberBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will be removed from your family.'**
  String removeMemberBody(Object name);

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @greetingWithName.
  ///
  /// In en, this message translates to:
  /// **'{greeting}, {name} 👋'**
  String greetingWithName(Object greeting, Object name);

  /// No description provided for @greetingFallbackName.
  ///
  /// In en, this message translates to:
  /// **'there'**
  String get greetingFallbackName;

  /// No description provided for @statTasksToday.
  ///
  /// In en, this message translates to:
  /// **'Tasks today'**
  String get statTasksToday;

  /// No description provided for @statEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get statEvent;

  /// No description provided for @statEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get statEvents;

  /// No description provided for @statList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get statList;

  /// No description provided for @statLists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get statLists;

  /// No description provided for @sectionTodaysPriorities.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get sectionTodaysPriorities;

  /// No description provided for @sectionUpcomingEvents.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get sectionUpcomingEvents;

  /// No description provided for @sectionFamilyActivity.
  ///
  /// In en, this message translates to:
  /// **'Family activity'**
  String get sectionFamilyActivity;

  /// No description provided for @sectionShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get sectionShopping;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @emptyNothingDueToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing due today 🎉'**
  String get emptyNothingDueToday;

  /// No description provided for @emptyNoTasksYet.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet'**
  String get emptyNoTasksYet;

  /// No description provided for @emptyNoTasksHint.
  ///
  /// In en, this message translates to:
  /// **'Try: Buy groceries, Pay electricity bill, Clean the kitchen'**
  String get emptyNoTasksHint;

  /// No description provided for @emptyNoUpcomingEvents.
  ///
  /// In en, this message translates to:
  /// **'No upcoming events'**
  String get emptyNoUpcomingEvents;

  /// No description provided for @emptyNoEventsYet.
  ///
  /// In en, this message translates to:
  /// **'No events yet'**
  String get emptyNoEventsYet;

  /// No description provided for @emptyNoEventsHint.
  ///
  /// In en, this message translates to:
  /// **'Try: Family dinner, School meeting'**
  String get emptyNoEventsHint;

  /// No description provided for @emptyNoListsYet.
  ///
  /// In en, this message translates to:
  /// **'No lists yet'**
  String get emptyNoListsYet;

  /// No description provided for @emptyNoListsHint.
  ///
  /// In en, this message translates to:
  /// **'Try: Groceries list, Packing list'**
  String get emptyNoListsHint;

  /// No description provided for @emptyNoItemsYet.
  ///
  /// In en, this message translates to:
  /// **'No items yet'**
  String get emptyNoItemsYet;

  /// No description provided for @emptyNoItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Try: Milk, Eggs, Bread'**
  String get emptyNoItemsHint;

  /// No description provided for @emptyAllDone.
  ///
  /// In en, this message translates to:
  /// **'All done ✓'**
  String get emptyAllDone;

  /// No description provided for @emptyNoActivityYet.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get emptyNoActivityYet;

  /// No description provided for @actionAddEvent.
  ///
  /// In en, this message translates to:
  /// **'Add event'**
  String get actionAddEvent;

  /// No description provided for @actionAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get actionAddItem;

  /// No description provided for @taskStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get taskStatusDone;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @overdueToday.
  ///
  /// In en, this message translates to:
  /// **'Overdue today'**
  String get overdueToday;

  /// No description provided for @overdueYesterday.
  ///
  /// In en, this message translates to:
  /// **'Overdue since yesterday'**
  String get overdueYesterday;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @overdueByDays.
  ///
  /// In en, this message translates to:
  /// **'Overdue by {count} days'**
  String overdueByDays(num count);

  /// No description provided for @needsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get needsAttention;

  /// No description provided for @actionTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get actionTomorrow;

  /// No description provided for @taskTimeOptional.
  ///
  /// In en, this message translates to:
  /// **'Time (optional)'**
  String get taskTimeOptional;

  /// No description provided for @notificationOverdueFollowupTitle.
  ///
  /// In en, this message translates to:
  /// **'Still needs attention'**
  String get notificationOverdueFollowupTitle;

  /// No description provided for @notificationOverdueFollowupBody.
  ///
  /// In en, this message translates to:
  /// **'{title} is overdue'**
  String notificationOverdueFollowupBody(Object title);

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{item} other{items}}'**
  String itemsCount(num count);

  /// No description provided for @activityCompleted.
  ///
  /// In en, this message translates to:
  /// **'{actor} completed a task'**
  String activityCompleted(Object actor);

  /// No description provided for @activityAdded.
  ///
  /// In en, this message translates to:
  /// **'{actor} added to {list}'**
  String activityAdded(Object actor, Object list);

  /// No description provided for @activitySomeone.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get activitySomeone;

  /// No description provided for @activityTaskCreated.
  ///
  /// In en, this message translates to:
  /// **'{actor} added a task'**
  String activityTaskCreated(Object actor);

  /// No description provided for @activityTaskAssigned.
  ///
  /// In en, this message translates to:
  /// **'{actor} assigned a task to {assignee}'**
  String activityTaskAssigned(Object actor, Object assignee);

  /// No description provided for @activityEventCreated.
  ///
  /// In en, this message translates to:
  /// **'{actor} added an event'**
  String activityEventCreated(Object actor);

  /// No description provided for @activityEventChanged.
  ///
  /// In en, this message translates to:
  /// **'{actor} updated an event'**
  String activityEventChanged(Object actor);

  /// No description provided for @activityEventCancelled.
  ///
  /// In en, this message translates to:
  /// **'{actor} cancelled an event'**
  String activityEventCancelled(Object actor);

  /// No description provided for @activityItemBought.
  ///
  /// In en, this message translates to:
  /// **'{actor} bought an item'**
  String activityItemBought(Object actor);

  /// No description provided for @activityItemRemoved.
  ///
  /// In en, this message translates to:
  /// **'{actor} removed from {list}'**
  String activityItemRemoved(Object actor, Object list);

  /// No description provided for @activityMemberJoined.
  ///
  /// In en, this message translates to:
  /// **'{actor} joined the family'**
  String activityMemberJoined(Object actor);

  /// No description provided for @activityResponsibilityDone.
  ///
  /// In en, this message translates to:
  /// **'{actor} finished a responsibility'**
  String activityResponsibilityDone(Object actor);

  /// No description provided for @activityThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get activityThisWeek;

  /// No description provided for @activityStatTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks done'**
  String get activityStatTasks;

  /// No description provided for @activityStatEvents.
  ///
  /// In en, this message translates to:
  /// **'Event updates'**
  String get activityStatEvents;

  /// No description provided for @activityStatShopping.
  ///
  /// In en, this message translates to:
  /// **'List updates'**
  String get activityStatShopping;

  /// No description provided for @activityStatChores.
  ///
  /// In en, this message translates to:
  /// **'Chores done'**
  String get activityStatChores;

  /// No description provided for @activityLoadOlder.
  ///
  /// In en, this message translates to:
  /// **'Show older activity'**
  String get activityLoadOlder;

  /// No description provided for @activityNoOlder.
  ///
  /// In en, this message translates to:
  /// **'No older activity on this phone'**
  String get activityNoOlder;

  /// No description provided for @activityFilterEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get activityFilterEveryone;

  /// No description provided for @activityFilterTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get activityFilterTasks;

  /// No description provided for @activityFilterEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get activityFilterEvents;

  /// No description provided for @activityFilterShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get activityFilterShopping;

  /// No description provided for @activityEmptyFiltered.
  ///
  /// In en, this message translates to:
  /// **'No activity matches these filters'**
  String get activityEmptyFiltered;

  /// No description provided for @activityWholeFamily.
  ///
  /// In en, this message translates to:
  /// **'Whole family · {range}'**
  String activityWholeFamily(Object range);

  /// No description provided for @activityStatTasksShort.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get activityStatTasksShort;

  /// No description provided for @activityStatEventsShort.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get activityStatEventsShort;

  /// No description provided for @activityStatListsShort.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get activityStatListsShort;

  /// No description provided for @activityStatChoresShort.
  ///
  /// In en, this message translates to:
  /// **'Chores'**
  String get activityStatChoresShort;

  /// No description provided for @activityTimeline.
  ///
  /// In en, this message translates to:
  /// **'Activity timeline'**
  String get activityTimeline;

  /// No description provided for @activityFilterAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get activityFilterAllTypes;

  /// No description provided for @activityFilterResponsibilities.
  ///
  /// In en, this message translates to:
  /// **'Responsibilities'**
  String get activityFilterResponsibilities;

  /// No description provided for @activityFilterMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get activityFilterMembers;

  /// No description provided for @activityFilterByMember.
  ///
  /// In en, this message translates to:
  /// **'Show activity by'**
  String get activityFilterByMember;

  /// No description provided for @activityFilterByType.
  ///
  /// In en, this message translates to:
  /// **'Activity type'**
  String get activityFilterByType;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @tasksNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get tasksNoDate;

  /// No description provided for @tasksTabAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tasksTabAll;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} minutes ago'**
  String minutesAgo(num count);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} hours ago'**
  String hoursAgo(num count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} days ago'**
  String daysAgo(num count);

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingAddYourself.
  ///
  /// In en, this message translates to:
  /// **'Add yourself'**
  String get onboardingAddYourself;

  /// No description provided for @onboardingComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get onboardingComingSoon;

  /// No description provided for @onboardingPage1Title.
  ///
  /// In en, this message translates to:
  /// **'Keep your family organized'**
  String get onboardingPage1Title;

  /// No description provided for @onboardingPage1Body.
  ///
  /// In en, this message translates to:
  /// **'Manage tasks, events, lists and more — all in one place.'**
  String get onboardingPage1Body;

  /// No description provided for @onboardingFeatureTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get onboardingFeatureTasks;

  /// No description provided for @onboardingFeatureEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get onboardingFeatureEvents;

  /// No description provided for @onboardingFeatureLists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get onboardingFeatureLists;

  /// No description provided for @onboardingFeatureProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get onboardingFeatureProgress;

  /// No description provided for @onboardingPage2Title.
  ///
  /// In en, this message translates to:
  /// **'Share and stay connected'**
  String get onboardingPage2Title;

  /// No description provided for @onboardingPage2Body.
  ///
  /// In en, this message translates to:
  /// **'Assign tasks, plan together and keep everyone in sync.'**
  String get onboardingPage2Body;

  /// No description provided for @onboardingFeedTaskAdded.
  ///
  /// In en, this message translates to:
  /// **'Added a new task'**
  String get onboardingFeedTaskAdded;

  /// No description provided for @onboardingFeedListUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated the groceries list'**
  String get onboardingFeedListUpdated;

  /// No description provided for @onboardingFeedTaskCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed her task!'**
  String get onboardingFeedTaskCompleted;

  /// No description provided for @onboardingFeedEventAdded.
  ///
  /// In en, this message translates to:
  /// **'Added an event'**
  String get onboardingFeedEventAdded;

  /// No description provided for @onboardingPage3Title.
  ///
  /// In en, this message translates to:
  /// **'Manage money together'**
  String get onboardingPage3Title;

  /// No description provided for @onboardingPage3Body.
  ///
  /// In en, this message translates to:
  /// **'Track expenses, plan budgets and reach your family goals.'**
  String get onboardingPage3Body;

  /// No description provided for @onboardingBudgetGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get onboardingBudgetGroceries;

  /// No description provided for @onboardingBudgetHousehold.
  ///
  /// In en, this message translates to:
  /// **'Household'**
  String get onboardingBudgetHousehold;

  /// No description provided for @onboardingBudgetDining.
  ///
  /// In en, this message translates to:
  /// **'Dining'**
  String get onboardingBudgetDining;

  /// No description provided for @onboardingBudgetTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get onboardingBudgetTransport;

  /// No description provided for @onboardingPage4Title.
  ///
  /// In en, this message translates to:
  /// **'Build a happier tomorrow'**
  String get onboardingPage4Title;

  /// No description provided for @onboardingPage4Body.
  ///
  /// In en, this message translates to:
  /// **'Small steps today make a big difference.'**
  String get onboardingPage4Body;

  /// No description provided for @onboardingChecklistQualityTime.
  ///
  /// In en, this message translates to:
  /// **'More quality time'**
  String get onboardingChecklistQualityTime;

  /// No description provided for @onboardingChecklistLessStress.
  ///
  /// In en, this message translates to:
  /// **'Less stress'**
  String get onboardingChecklistLessStress;

  /// No description provided for @onboardingChecklistGetThingsDone.
  ///
  /// In en, this message translates to:
  /// **'Get things done'**
  String get onboardingChecklistGetThingsDone;

  /// No description provided for @onboardingChecklistHappierFamily.
  ///
  /// In en, this message translates to:
  /// **'A happier family'**
  String get onboardingChecklistHappierFamily;

  /// No description provided for @onboardingPage5Title.
  ///
  /// In en, this message translates to:
  /// **'Let\'s set up your family'**
  String get onboardingPage5Title;

  /// No description provided for @onboardingPage5Body.
  ///
  /// In en, this message translates to:
  /// **'Add yourself first — you can bring in the rest of the family right after.'**
  String get onboardingPage5Body;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeSystemHint.
  ///
  /// In en, this message translates to:
  /// **'System follows your device\'s appearance setting.'**
  String get settingsThemeSystemHint;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsLanguageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get settingsLanguageArabic;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsPreferences;

  /// No description provided for @settingsTimeFormat.
  ///
  /// In en, this message translates to:
  /// **'Time format'**
  String get settingsTimeFormat;

  /// No description provided for @settingsTimeFormatSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get settingsTimeFormatSystem;

  /// No description provided for @settingsTimeFormat12.
  ///
  /// In en, this message translates to:
  /// **'12-hour'**
  String get settingsTimeFormat12;

  /// No description provided for @settingsTimeFormat24.
  ///
  /// In en, this message translates to:
  /// **'24-hour'**
  String get settingsTimeFormat24;

  /// No description provided for @settingsTimeFormatExample.
  ///
  /// In en, this message translates to:
  /// **'Example: {time}'**
  String settingsTimeFormatExample(Object time);

  /// No description provided for @settingsStartTab.
  ///
  /// In en, this message translates to:
  /// **'Open the app on'**
  String get settingsStartTab;

  /// No description provided for @settingsReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get settingsReminders;

  /// No description provided for @settingsRemindersFor.
  ///
  /// In en, this message translates to:
  /// **'These are {name}\'s reminders on this phone — switching profile doesn\'t change them.'**
  String settingsRemindersFor(Object name);

  /// No description provided for @settingsTaskReminder.
  ///
  /// In en, this message translates to:
  /// **'New tasks'**
  String get settingsTaskReminder;

  /// No description provided for @settingsTaskReminderHint.
  ///
  /// In en, this message translates to:
  /// **'The starting reminder for tasks you create from now on; existing tasks keep theirs. Date-only tasks are reminded at 9 AM that day. \"No reminder\" turns it off for all new tasks, date-only ones included.'**
  String get settingsTaskReminderHint;

  /// No description provided for @settingsEventReminder.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get settingsEventReminder;

  /// No description provided for @settingsEventReminderHint.
  ///
  /// In en, this message translates to:
  /// **'Only changes reminders on this phone, not the event for anyone else.'**
  String get settingsEventReminderHint;

  /// No description provided for @settingsDailyReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily responsibilities'**
  String get settingsDailyReminder;

  /// No description provided for @settingsDailyReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsDailyReminderOff;

  /// No description provided for @settingsDailyReminderHint.
  ///
  /// In en, this message translates to:
  /// **'One reminder a day with what\'s left. Open the app at least once a week to keep it coming.'**
  String get settingsDailyReminderHint;

  /// No description provided for @settingsFamilySchedule.
  ///
  /// In en, this message translates to:
  /// **'Family schedule'**
  String get settingsFamilySchedule;

  /// No description provided for @settingsSchoolDays.
  ///
  /// In en, this message translates to:
  /// **'School days'**
  String get settingsSchoolDays;

  /// No description provided for @settingsSchoolDaysHint.
  ///
  /// In en, this message translates to:
  /// **'When \"School days\" responsibilities are due. The calendar\'s weekend stays the same.'**
  String get settingsSchoolDaysHint;

  /// No description provided for @settingsWeekStart.
  ///
  /// In en, this message translates to:
  /// **'Week starts on'**
  String get settingsWeekStart;

  /// No description provided for @settingsFamilyScheduleOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'Set by the family Owner for everyone.'**
  String get settingsFamilyScheduleOwnerOnly;

  /// No description provided for @dailyReminderLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 responsibility left today 💜 {names}} other{{count} responsibilities left today 💜 {names}}}'**
  String dailyReminderLeft(int count, Object names);

  /// No description provided for @dailyReminderGeneric.
  ///
  /// In en, this message translates to:
  /// **'Check today\'s responsibilities 💜'**
  String get dailyReminderGeneric;

  /// No description provided for @memberResponsibilitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s responsibilities'**
  String memberResponsibilitiesTitle(Object name);

  /// No description provided for @responsibilitiesAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get responsibilitiesAll;

  /// No description provided for @responsibilitiesNoneToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing due today 🎉'**
  String get responsibilitiesNoneToday;

  /// No description provided for @accountSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSectionTitle;

  /// No description provided for @accountSignOutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get accountSignOutConfirmTitle;

  /// No description provided for @accountSignOutConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your family stays on this phone. Changes made while signed out won\'t be shared until a family member signs in and reviews them.'**
  String get accountSignOutConfirmBody;

  /// No description provided for @accountSignedOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Back up and share with your family'**
  String get accountSignedOutTitle;

  /// No description provided for @accountSignedOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your family is saved on this phone. Connect an account to keep it in sync across everyone\'s devices.'**
  String get accountSignedOutBody;

  /// No description provided for @accountConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get accountConnect;

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @accountStatusSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get accountStatusSynced;

  /// No description provided for @accountStatusSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get accountStatusSyncing;

  /// No description provided for @accountStatusProblem.
  ///
  /// In en, this message translates to:
  /// **'Sync problem'**
  String get accountStatusProblem;

  /// No description provided for @accountStatusNotSyncing.
  ///
  /// In en, this message translates to:
  /// **'Not syncing'**
  String get accountStatusNotSyncing;

  /// No description provided for @accountStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for owner'**
  String get accountStatusWaiting;

  /// No description provided for @accountStatusChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get accountStatusChecking;

  /// No description provided for @accountSyncRow.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync'**
  String get accountSyncRow;

  /// No description provided for @accountSyncUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get accountSyncUpToDate;

  /// No description provided for @accountSyncPending.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{change} other{changes}} syncing'**
  String accountSyncPending(int count);

  /// No description provided for @accountSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{change} other{changes}} couldn\'t sync'**
  String accountSyncFailed(int count);

  /// No description provided for @accountSyncWaiting.
  ///
  /// In en, this message translates to:
  /// **'Starts once the family owner connects'**
  String get accountSyncWaiting;

  /// No description provided for @accountRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get accountRetry;

  /// No description provided for @accountReviewHint.
  ///
  /// In en, this message translates to:
  /// **'Choose what to share with the family'**
  String get accountReviewHint;

  /// No description provided for @accountFamilyRow.
  ///
  /// In en, this message translates to:
  /// **'Family on this phone'**
  String get accountFamilyRow;

  /// No description provided for @accountFamilyMembers.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{member} other{members}} · works offline'**
  String accountFamilyMembers(int count);

  /// No description provided for @accountInviteRow.
  ///
  /// In en, this message translates to:
  /// **'Invite a family member'**
  String get accountInviteRow;

  /// No description provided for @accountInviteHint.
  ///
  /// In en, this message translates to:
  /// **'Share a code so another adult can join'**
  String get accountInviteHint;

  /// No description provided for @accountJoinRow.
  ///
  /// In en, this message translates to:
  /// **'Join with an invite code'**
  String get accountJoinRow;

  /// No description provided for @accountJoinHint.
  ///
  /// In en, this message translates to:
  /// **'This account isn\'t part of this family\'s cloud yet'**
  String get accountJoinHint;

  /// No description provided for @settingsMoneyGuide.
  ///
  /// In en, this message translates to:
  /// **'Income & Accounts Guide'**
  String get settingsMoneyGuide;

  /// No description provided for @settingsMoneyGuideHint.
  ///
  /// In en, this message translates to:
  /// **'What Income Source, Account, and Transfer mean'**
  String get settingsMoneyGuideHint;

  /// No description provided for @moneyGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Income & Accounts Guide'**
  String get moneyGuideTitle;

  /// No description provided for @moneyGuideIntro.
  ///
  /// In en, this message translates to:
  /// **'Every Money transaction tracks two separate things: why the money moved, and where it physically is.'**
  String get moneyGuideIntro;

  /// No description provided for @moneyGuideIncomeSourceHeading.
  ///
  /// In en, this message translates to:
  /// **'Income Source — why money came in'**
  String get moneyGuideIncomeSourceHeading;

  /// No description provided for @moneyGuideIncomeSourceBody.
  ///
  /// In en, this message translates to:
  /// **'When you log income, pick what it\'s for: Salary, Freelance, Business, Bonus, Gift, Refund, or Other.'**
  String get moneyGuideIncomeSourceBody;

  /// No description provided for @moneyGuideAccountHeading.
  ///
  /// In en, this message translates to:
  /// **'Account — where the money is'**
  String get moneyGuideAccountHeading;

  /// No description provided for @moneyGuideAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Every transaction also has an Account: Cash, Bank, Wallet, or Other. For an expense, it\'s what you paid from. For income, it\'s what you received into.'**
  String get moneyGuideAccountBody;

  /// No description provided for @moneyGuideTransferHeading.
  ///
  /// In en, this message translates to:
  /// **'Transfer — moving money between your own accounts'**
  String get moneyGuideTransferHeading;

  /// No description provided for @moneyGuideTransferBody.
  ///
  /// In en, this message translates to:
  /// **'Use Transfer when money moves between your own accounts without being new income or a real expense — like depositing cash into the bank. Pick a From account and a To account; your total balance doesn\'t change.'**
  String get moneyGuideTransferBody;

  /// No description provided for @moneyGuideExamplesHeading.
  ///
  /// In en, this message translates to:
  /// **'Examples'**
  String get moneyGuideExamplesHeading;

  /// No description provided for @moneyGuideExample1.
  ///
  /// In en, this message translates to:
  /// **'E£25,000 Salary → received into Bank'**
  String get moneyGuideExample1;

  /// No description provided for @moneyGuideExample2.
  ///
  /// In en, this message translates to:
  /// **'E£2,000 Freelance → received as Cash'**
  String get moneyGuideExample2;

  /// No description provided for @moneyGuideExample3.
  ///
  /// In en, this message translates to:
  /// **'Cash → Bank (Transfer): total balance unchanged'**
  String get moneyGuideExample3;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutAppName.
  ///
  /// In en, this message translates to:
  /// **'OrgFamily'**
  String get aboutAppName;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version 1.0.0 · V1 MVP'**
  String get aboutVersion;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'A shared family organizer: tasks, calendar, and shopping lists that every family member sees and updates together.'**
  String get aboutDescription;

  /// No description provided for @aboutBuiltWith.
  ///
  /// In en, this message translates to:
  /// **'Built with'**
  String get aboutBuiltWith;

  /// No description provided for @aboutTechStack.
  ///
  /// In en, this message translates to:
  /// **'Flutter, Riverpod, and Drift (local SQLite).'**
  String get aboutTechStack;

  /// No description provided for @aboutLocalNote.
  ///
  /// In en, this message translates to:
  /// **'Your family\'s data is saved on this phone and works offline. Connect an account to keep it up to date on every family member\'s device.'**
  String get aboutLocalNote;

  /// No description provided for @taskPriorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get taskPriorityLow;

  /// No description provided for @taskPriorityNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get taskPriorityNormal;

  /// No description provided for @taskPriorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get taskPriorityHigh;

  /// No description provided for @taskPriorityUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get taskPriorityUrgent;

  /// No description provided for @taskCategoryHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get taskCategoryHome;

  /// No description provided for @taskCategoryShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get taskCategoryShopping;

  /// No description provided for @taskCategoryFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get taskCategoryFinance;

  /// No description provided for @taskCategorySchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get taskCategorySchool;

  /// No description provided for @taskCategoryCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get taskCategoryCar;

  /// No description provided for @taskCategoryChores.
  ///
  /// In en, this message translates to:
  /// **'Chores'**
  String get taskCategoryChores;

  /// No description provided for @taskCategoryFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get taskCategoryFamily;

  /// No description provided for @taskCategoryEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get taskCategoryEvents;

  /// No description provided for @taskCategoryAppointments.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get taskCategoryAppointments;

  /// No description provided for @taskCategoryErrands.
  ///
  /// In en, this message translates to:
  /// **'Errands'**
  String get taskCategoryErrands;

  /// No description provided for @taskCategoryWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get taskCategoryWork;

  /// No description provided for @taskCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get taskCategoryOther;

  /// No description provided for @taskRecurrenceNone.
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get taskRecurrenceNone;

  /// No description provided for @taskRecurrenceDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get taskRecurrenceDaily;

  /// No description provided for @taskRecurrenceWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get taskRecurrenceWeekly;

  /// No description provided for @taskRecurrenceMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get taskRecurrenceMonthly;

  /// No description provided for @eventCategoryBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get eventCategoryBirthday;

  /// No description provided for @eventCategorySchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get eventCategorySchool;

  /// No description provided for @eventCategoryAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get eventCategoryAppointment;

  /// No description provided for @eventCategoryWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get eventCategoryWork;

  /// No description provided for @eventCategoryTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get eventCategoryTravel;

  /// No description provided for @eventCategoryHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get eventCategoryHome;

  /// No description provided for @eventCategoryFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get eventCategoryFamily;

  /// No description provided for @eventCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get eventCategoryOther;

  /// No description provided for @labelTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get labelTitle;

  /// No description provided for @labelCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get labelCategory;

  /// No description provided for @labelPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get labelPriority;

  /// No description provided for @labelDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get labelDueDate;

  /// No description provided for @labelRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get labelRepeat;

  /// No description provided for @labelAssignedTo.
  ///
  /// In en, this message translates to:
  /// **'Assigned to'**
  String get labelAssignedTo;

  /// No description provided for @labelWho.
  ///
  /// In en, this message translates to:
  /// **'Who'**
  String get labelWho;

  /// No description provided for @labelDateTime.
  ///
  /// In en, this message translates to:
  /// **'Date & Time'**
  String get labelDateTime;

  /// No description provided for @labelNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get labelNotes;

  /// No description provided for @unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get unassigned;

  /// No description provided for @everyone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get everyone;

  /// No description provided for @calendarSharedSection.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get calendarSharedSection;

  /// No description provided for @peopleCount.
  ///
  /// In en, this message translates to:
  /// **'{count} people'**
  String peopleCount(Object count);

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @permissionDenied.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to do that as {role}.'**
  String permissionDenied(String role);

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @closeSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get closeSearch;

  /// No description provided for @addItemScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get addItemScreenTitle;

  /// No description provided for @addItemNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get addItemNameLabel;

  /// No description provided for @addItemNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter item name'**
  String get addItemNameHint;

  /// No description provided for @addItemAddToListLabel.
  ///
  /// In en, this message translates to:
  /// **'Add to list'**
  String get addItemAddToListLabel;

  /// No description provided for @addItemNewListValue.
  ///
  /// In en, this message translates to:
  /// **'New \"Shopping\" list'**
  String get addItemNewListValue;

  /// No description provided for @addItemButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get addItemButtonLabel;

  /// No description provided for @taskDetailsScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Task Details'**
  String get taskDetailsScreenTitle;

  /// No description provided for @taskDetailsNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Write a notes or task description…'**
  String get taskDetailsNotesHint;

  /// No description provided for @taskDetailsNotesSaved.
  ///
  /// In en, this message translates to:
  /// **'Notes saved'**
  String get taskDetailsNotesSaved;

  /// No description provided for @eventFormNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New Event'**
  String get eventFormNewTitle;

  /// No description provided for @eventFormEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Event'**
  String get eventFormEditTitle;

  /// No description provided for @eventFormSubtitleNew.
  ///
  /// In en, this message translates to:
  /// **'Add the details of your event'**
  String get eventFormSubtitleNew;

  /// No description provided for @eventFormSubtitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Update the details of your event'**
  String get eventFormSubtitleEdit;

  /// No description provided for @eventFormTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Event title'**
  String get eventFormTitleHint;

  /// No description provided for @eventFormLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location (optional)'**
  String get eventFormLocationLabel;

  /// No description provided for @eventFormLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get eventFormLocationHint;

  /// No description provided for @eventFormWhoHint.
  ///
  /// In en, this message translates to:
  /// **'Add people who are part of this event.'**
  String get eventFormWhoHint;

  /// No description provided for @eventFormDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Add a description'**
  String get eventFormDescriptionHint;

  /// No description provided for @labelColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get labelColor;

  /// No description provided for @eventFormColorDefaultHint.
  ///
  /// In en, this message translates to:
  /// **'Default (matches category)'**
  String get eventFormColorDefaultHint;

  /// No description provided for @eventFormAttachmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get eventFormAttachmentLabel;

  /// No description provided for @eventFormAddAttachment.
  ///
  /// In en, this message translates to:
  /// **'Add attachment'**
  String get eventFormAddAttachment;

  /// No description provided for @eventFormSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save Event'**
  String get eventFormSaveButton;

  /// No description provided for @eventFormSaveChangesButton.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get eventFormSaveChangesButton;

  /// No description provided for @eventFormDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete event?'**
  String get eventFormDeleteTitle;

  /// No description provided for @eventFormDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be removed.'**
  String eventFormDeleteBody(Object title);

  /// No description provided for @listsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search lists…'**
  String get listsSearchHint;

  /// No description provided for @newList.
  ///
  /// In en, this message translates to:
  /// **'New list'**
  String get newList;

  /// No description provided for @noListsMatch.
  ///
  /// In en, this message translates to:
  /// **'No lists match your search'**
  String get noListsMatch;

  /// No description provided for @itemsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{item} other{items}} left'**
  String itemsLeft(num count);

  /// No description provided for @itemsCompleted.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} completed'**
  String itemsCompleted(Object done, Object total);

  /// No description provided for @tasksSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tasks…'**
  String get tasksSearchHint;

  /// No description provided for @noTasksMatch.
  ///
  /// In en, this message translates to:
  /// **'No tasks match'**
  String get noTasksMatch;

  /// No description provided for @calendarSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search events…'**
  String get calendarSearchHint;

  /// No description provided for @noEventsMatch.
  ///
  /// In en, this message translates to:
  /// **'No events match'**
  String get noEventsMatch;

  /// No description provided for @noEventsThisDay.
  ///
  /// In en, this message translates to:
  /// **'No events this day'**
  String get noEventsThisDay;

  /// No description provided for @taskFormNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get taskFormNewTitle;

  /// No description provided for @taskFormEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get taskFormEditTitle;

  /// No description provided for @taskFormQuestion.
  ///
  /// In en, this message translates to:
  /// **'What needs to be done?'**
  String get taskFormQuestion;

  /// No description provided for @taskFormTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Buy groceries'**
  String get taskFormTitleHint;

  /// No description provided for @taskFormAssignTo.
  ///
  /// In en, this message translates to:
  /// **'Assign to'**
  String get taskFormAssignTo;

  /// No description provided for @taskFormTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get taskFormTimeLabel;

  /// No description provided for @taskFormNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get taskFormNotesLabel;

  /// No description provided for @taskFormNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note…'**
  String get taskFormNoteHint;

  /// No description provided for @taskFormReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get taskFormReminder;

  /// No description provided for @taskFormChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get taskFormChecklist;

  /// No description provided for @taskFormAttachment.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get taskFormAttachment;

  /// No description provided for @taskFormSubtask.
  ///
  /// In en, this message translates to:
  /// **'Subtask'**
  String get taskFormSubtask;

  /// No description provided for @taskFormComingSoon.
  ///
  /// In en, this message translates to:
  /// **'{feature} is coming soon'**
  String taskFormComingSoon(Object feature);

  /// No description provided for @reminderOptionDueTime.
  ///
  /// In en, this message translates to:
  /// **'At the due time'**
  String get reminderOptionDueTime;

  /// No description provided for @reminderOption15MinBefore.
  ///
  /// In en, this message translates to:
  /// **'15 minutes before'**
  String get reminderOption15MinBefore;

  /// No description provided for @reminderOption30MinBefore.
  ///
  /// In en, this message translates to:
  /// **'30 minutes before'**
  String get reminderOption30MinBefore;

  /// No description provided for @reminderOption1HourBefore.
  ///
  /// In en, this message translates to:
  /// **'1 hour before'**
  String get reminderOption1HourBefore;

  /// No description provided for @reminderOption1DayBefore.
  ///
  /// In en, this message translates to:
  /// **'1 day before'**
  String get reminderOption1DayBefore;

  /// No description provided for @reminderOptionCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom date and time'**
  String get reminderOptionCustom;

  /// No description provided for @reminderOptionNone.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get reminderOptionNone;

  /// No description provided for @reminderSelectDueDateFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a due date first to set a reminder.'**
  String get reminderSelectDueDateFirst;

  /// No description provided for @reminderPastError.
  ///
  /// In en, this message translates to:
  /// **'That reminder time has already passed.'**
  String get reminderPastError;

  /// No description provided for @reminderRemindNow.
  ///
  /// In en, this message translates to:
  /// **'Remind me now instead'**
  String get reminderRemindNow;

  /// No description provided for @reminderSummary.
  ///
  /// In en, this message translates to:
  /// **'Reminder: {value}'**
  String reminderSummary(Object value);

  /// No description provided for @taskFormCreateButton.
  ///
  /// In en, this message translates to:
  /// **'Create Task'**
  String get taskFormCreateButton;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @tasksEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add something the family needs to do.'**
  String get tasksEmptyHint;

  /// No description provided for @sectionNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get sectionNotes;

  /// No description provided for @notesSortByDate.
  ///
  /// In en, this message translates to:
  /// **'Sort by date'**
  String get notesSortByDate;

  /// No description provided for @notesSortByColor.
  ///
  /// In en, this message translates to:
  /// **'Sort by color'**
  String get notesSortByColor;

  /// No description provided for @notesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'No notes yet — tap + and choose Note to add one.'**
  String get notesEmptyHint;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Write a note…'**
  String get noteHint;

  /// No description provided for @quickAddTitle.
  ///
  /// In en, this message translates to:
  /// **'What do you want to add?'**
  String get quickAddTitle;

  /// No description provided for @quickAddTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get quickAddTask;

  /// No description provided for @quickAddEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get quickAddEvent;

  /// No description provided for @quickAddShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get quickAddShopping;

  /// No description provided for @quickAddNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get quickAddNote;

  /// No description provided for @quickAddTaskMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get quickAddTaskMoreOptions;

  /// No description provided for @quickAddTaskMoreShort.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get quickAddTaskMoreShort;

  /// No description provided for @quickAddTaskAdd.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get quickAddTaskAdd;

  /// No description provided for @quickAddTaskVoiceInput.
  ///
  /// In en, this message translates to:
  /// **'Voice input'**
  String get quickAddTaskVoiceInput;

  /// No description provided for @quickAddTaskVoiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice input isn\'t available on this device'**
  String get quickAddTaskVoiceUnavailable;

  /// No description provided for @quickAddTaskListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get quickAddTaskListening;

  /// No description provided for @quickAddTaskStopListening.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get quickAddTaskStopListening;

  /// No description provided for @quickAddTaskVoiceNotHeard.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t catch that. Try again.'**
  String get quickAddTaskVoiceNotHeard;

  /// No description provided for @quickAddTaskVoiceLanguageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice input in this language isn\'t available on this phone.'**
  String get quickAddTaskVoiceLanguageUnavailable;

  /// No description provided for @quickAddTaskDateShort.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get quickAddTaskDateShort;

  /// No description provided for @quickAddTaskAssignShort.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get quickAddTaskAssignShort;

  /// No description provided for @navBudget.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get navBudget;

  /// No description provided for @quickAddTransaction.
  ///
  /// In en, this message translates to:
  /// **'Transaction'**
  String get quickAddTransaction;

  /// No description provided for @moneyOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Family Finances'**
  String get moneyOverviewTitle;

  /// No description provided for @moneyOverviewTagline.
  ///
  /// In en, this message translates to:
  /// **'Together for a brighter tomorrow'**
  String get moneyOverviewTagline;

  /// No description provided for @totalBalance.
  ///
  /// In en, this message translates to:
  /// **'Total Balance'**
  String get totalBalance;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// No description provided for @savings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get savings;

  /// No description provided for @netThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Net: {amount}'**
  String netThisMonth(Object amount);

  /// No description provided for @moneyTileBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get moneyTileBudget;

  /// No description provided for @moneyTileGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get moneyTileGoals;

  /// No description provided for @noBudgetSetForMonth.
  ///
  /// In en, this message translates to:
  /// **'No budget set for {month}'**
  String noBudgetSetForMonth(Object month);

  /// No description provided for @budgetRemainingAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} remaining'**
  String budgetRemainingAmount(Object amount);

  /// No description provided for @goalsSavedSummary.
  ///
  /// In en, this message translates to:
  /// **'{amount} saved across {count} {count, plural, one{goal} other{goals}}'**
  String goalsSavedSummary(Object amount, int count);

  /// No description provided for @spendingByCategory.
  ///
  /// In en, this message translates to:
  /// **'Spending by Category'**
  String get spendingByCategory;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @recentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent Transactions'**
  String get recentTransactions;

  /// No description provided for @transactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactionsTitle;

  /// No description provided for @transactionsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search transactions...'**
  String get transactionsSearchHint;

  /// No description provided for @transactionFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get transactionFilterAll;

  /// No description provided for @noTransactionsYet.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get noTransactionsYet;

  /// No description provided for @transactionsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + and choose Transaction to add one.'**
  String get transactionsEmptyHint;

  /// No description provided for @budgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Budget'**
  String get budgetTitle;

  /// No description provided for @budgetUsedPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String budgetUsedPercent(Object percent);

  /// No description provided for @budgetUsedLabel.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get budgetUsedLabel;

  /// No description provided for @budgetRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get budgetRemaining;

  /// No description provided for @categoryBudgets.
  ///
  /// In en, this message translates to:
  /// **'Category Budgets'**
  String get categoryBudgets;

  /// No description provided for @budgetLimitPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Limit'**
  String get budgetLimitPlaceholder;

  /// No description provided for @setBudget.
  ///
  /// In en, this message translates to:
  /// **'Set Budget'**
  String get setBudget;

  /// No description provided for @setTotalBudget.
  ///
  /// In en, this message translates to:
  /// **'Total monthly budget'**
  String get setTotalBudget;

  /// No description provided for @setCategoryBudget.
  ///
  /// In en, this message translates to:
  /// **'Category limit'**
  String get setCategoryBudget;

  /// No description provided for @noBudgetSet.
  ///
  /// In en, this message translates to:
  /// **'No budget set'**
  String get noBudgetSet;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @budgetUnallocatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Flexible / unallocated: {amount}'**
  String budgetUnallocatedLabel(Object amount);

  /// No description provided for @budgetOverTotalWarning.
  ///
  /// In en, this message translates to:
  /// **'{amount} over your monthly budget'**
  String budgetOverTotalWarning(Object amount);

  /// No description provided for @addTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add Transaction'**
  String get addTransaction;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit Transaction'**
  String get editTransaction;

  /// No description provided for @transactionAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get transactionAmount;

  /// No description provided for @transactionTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Groceries'**
  String get transactionTitleHint;

  /// No description provided for @transactionTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get transactionTypeLabel;

  /// No description provided for @transactionCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get transactionCategoryLabel;

  /// No description provided for @transactionIncomeSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Income Source'**
  String get transactionIncomeSourceLabel;

  /// No description provided for @transactionPaidFromLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid From'**
  String get transactionPaidFromLabel;

  /// No description provided for @transactionReceivedIntoLabel.
  ///
  /// In en, this message translates to:
  /// **'Received Into'**
  String get transactionReceivedIntoLabel;

  /// No description provided for @transactionFromAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get transactionFromAccountLabel;

  /// No description provided for @transactionToAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get transactionToAccountLabel;

  /// No description provided for @transactionDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get transactionDateLabel;

  /// No description provided for @transactionNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get transactionNoteLabel;

  /// No description provided for @warningApproachingLimit.
  ///
  /// In en, this message translates to:
  /// **'Approaching limit'**
  String get warningApproachingLimit;

  /// No description provided for @warningOverBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get warningOverBudget;

  /// No description provided for @transactionTypeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get transactionTypeExpense;

  /// No description provided for @transactionTypeIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get transactionTypeIncome;

  /// No description provided for @transactionTypeTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transactionTypeTransfer;

  /// No description provided for @transactionCategoryGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get transactionCategoryGroceries;

  /// No description provided for @transactionCategoryTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get transactionCategoryTransport;

  /// No description provided for @transactionCategoryBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get transactionCategoryBills;

  /// No description provided for @transactionCategoryShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get transactionCategoryShopping;

  /// No description provided for @transactionCategoryHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get transactionCategoryHealth;

  /// No description provided for @transactionCategoryEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get transactionCategoryEducation;

  /// No description provided for @transactionCategoryFoodDrinks.
  ///
  /// In en, this message translates to:
  /// **'Food & Drinks'**
  String get transactionCategoryFoodDrinks;

  /// No description provided for @transactionCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get transactionCategoryOther;

  /// No description provided for @incomeSourceSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get incomeSourceSalary;

  /// No description provided for @incomeSourceFreelance.
  ///
  /// In en, this message translates to:
  /// **'Freelance'**
  String get incomeSourceFreelance;

  /// No description provided for @incomeSourceBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get incomeSourceBusiness;

  /// No description provided for @incomeSourceBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get incomeSourceBonus;

  /// No description provided for @incomeSourceGift.
  ///
  /// In en, this message translates to:
  /// **'Gift'**
  String get incomeSourceGift;

  /// No description provided for @incomeSourceRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get incomeSourceRefund;

  /// No description provided for @incomeSourceOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get incomeSourceOther;

  /// No description provided for @accountCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get accountCash;

  /// No description provided for @accountBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get accountBank;

  /// No description provided for @accountWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get accountWallet;

  /// No description provided for @accountOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get accountOther;

  /// No description provided for @goalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings Goals'**
  String get goalsTitle;

  /// No description provided for @goalsBanner.
  ///
  /// In en, this message translates to:
  /// **'Big dreams start with small steps'**
  String get goalsBanner;

  /// No description provided for @goalsBannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save today for a brighter tomorrow 💜'**
  String get goalsBannerSubtitle;

  /// No description provided for @goalCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get goalCompleted;

  /// No description provided for @goalCelebrationMessage.
  ///
  /// In en, this message translates to:
  /// **'{amount} saved!'**
  String goalCelebrationMessage(Object amount);

  /// No description provided for @goalOfTarget.
  ///
  /// In en, this message translates to:
  /// **'of {amount}'**
  String goalOfTarget(Object amount);

  /// No description provided for @goalTargetDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Target: {date}'**
  String goalTargetDateLabel(Object date);

  /// No description provided for @addGoal.
  ///
  /// In en, this message translates to:
  /// **'Add Goal'**
  String get addGoal;

  /// No description provided for @editGoal.
  ///
  /// In en, this message translates to:
  /// **'Edit Goal'**
  String get editGoal;

  /// No description provided for @goalNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Family Vacation'**
  String get goalNameHint;

  /// No description provided for @goalTargetAmount.
  ///
  /// In en, this message translates to:
  /// **'Target amount'**
  String get goalTargetAmount;

  /// No description provided for @goalTargetDateOptional.
  ///
  /// In en, this message translates to:
  /// **'Target date (optional)'**
  String get goalTargetDateOptional;

  /// No description provided for @contribute.
  ///
  /// In en, this message translates to:
  /// **'Contribute'**
  String get contribute;

  /// No description provided for @contributeAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount to add'**
  String get contributeAmount;

  /// No description provided for @noGoalsYet.
  ///
  /// In en, this message translates to:
  /// **'No savings goals yet'**
  String get noGoalsYet;

  /// No description provided for @goalsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap + to start a new goal.'**
  String get goalsEmptyHint;

  /// No description provided for @savingsGoalIconVacation.
  ///
  /// In en, this message translates to:
  /// **'Vacation'**
  String get savingsGoalIconVacation;

  /// No description provided for @savingsGoalIconGadget.
  ///
  /// In en, this message translates to:
  /// **'Gadget'**
  String get savingsGoalIconGadget;

  /// No description provided for @savingsGoalIconEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency Fund'**
  String get savingsGoalIconEmergency;

  /// No description provided for @savingsGoalIconEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get savingsGoalIconEducation;

  /// No description provided for @savingsGoalIconHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get savingsGoalIconHome;

  /// No description provided for @savingsGoalIconCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get savingsGoalIconCar;

  /// No description provided for @savingsGoalIconGift.
  ///
  /// In en, this message translates to:
  /// **'Gift'**
  String get savingsGoalIconGift;

  /// No description provided for @savingsGoalIconOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get savingsGoalIconOther;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @reportsSpendingTab.
  ///
  /// In en, this message translates to:
  /// **'Spending'**
  String get reportsSpendingTab;

  /// No description provided for @reportsIncomeTab.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get reportsIncomeTab;

  /// No description provided for @reportsSavingsTab.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get reportsSavingsTab;

  /// No description provided for @monthlySpending.
  ///
  /// In en, this message translates to:
  /// **'Monthly Spending'**
  String get monthlySpending;

  /// No description provided for @monthlyIncome.
  ///
  /// In en, this message translates to:
  /// **'Monthly Income'**
  String get monthlyIncome;

  /// No description provided for @topCategories.
  ///
  /// In en, this message translates to:
  /// **'Top Categories'**
  String get topCategories;

  /// No description provided for @insightLessSpending.
  ///
  /// In en, this message translates to:
  /// **'You spent {percent}% less this month. Great job!'**
  String insightLessSpending(Object percent);

  /// No description provided for @insightMoreSpending.
  ///
  /// In en, this message translates to:
  /// **'You spent {percent}% more this month than last.'**
  String insightMoreSpending(Object percent);

  /// No description provided for @insightNoChange.
  ///
  /// In en, this message translates to:
  /// **'About the same as last month.'**
  String get insightNoChange;

  /// No description provided for @inviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite family member'**
  String get inviteTitle;

  /// No description provided for @inviteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bring someone into your family space'**
  String get inviteSubtitle;

  /// No description provided for @inviteYourCode.
  ///
  /// In en, this message translates to:
  /// **'Your invite code'**
  String get inviteYourCode;

  /// No description provided for @inviteCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get inviteCopyCode;

  /// No description provided for @inviteShare.
  ///
  /// In en, this message translates to:
  /// **'Share invite'**
  String get inviteShare;

  /// No description provided for @inviteCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get inviteCodeCopied;

  /// No description provided for @inviteExpiresInDays.
  ///
  /// In en, this message translates to:
  /// **'Expires in {count} {count, plural, one{day} other{days}}'**
  String inviteExpiresInDays(num count);

  /// No description provided for @inviteShareMessage.
  ///
  /// In en, this message translates to:
  /// **'Join our family on OrgFamily! Open the app, choose to join an existing family, and enter this code: {code}'**
  String inviteShareMessage(Object code);

  /// No description provided for @inviteShareSubject.
  ///
  /// In en, this message translates to:
  /// **'OrgFamily invite code'**
  String get inviteShareSubject;

  /// No description provided for @inviteCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create an invite. Please check your connection and try again.'**
  String get inviteCreateFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @manageInvites.
  ///
  /// In en, this message translates to:
  /// **'Manage invites'**
  String get manageInvites;

  /// No description provided for @manageInvitesEmpty.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t created any invites yet.'**
  String get manageInvitesEmpty;

  /// No description provided for @manageInvitesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your invites. Please check your connection and try again.'**
  String get manageInvitesLoadFailed;

  /// No description provided for @inviteStatusUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get inviteStatusUsed;

  /// No description provided for @inviteStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get inviteStatusExpired;

  /// No description provided for @inviteRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get inviteRevoke;

  /// No description provided for @inviteRevokeTitle.
  ///
  /// In en, this message translates to:
  /// **'Revoke this invite?'**
  String get inviteRevokeTitle;

  /// No description provided for @inviteRevokeBody.
  ///
  /// In en, this message translates to:
  /// **'The code {code} will stop working right away.'**
  String inviteRevokeBody(Object code);

  /// No description provided for @inviteRevokeFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t revoke the invite. Please try again.'**
  String get inviteRevokeFailed;

  /// No description provided for @joinFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'Join a family'**
  String get joinFamilyTitle;

  /// No description provided for @joinEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter invitation code'**
  String get joinEnterCode;

  /// No description provided for @joinCodeHelper.
  ///
  /// In en, this message translates to:
  /// **'Ask a family member for their code.'**
  String get joinCodeHelper;

  /// No description provided for @joinContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get joinContinue;

  /// No description provided for @joinErrorNotFound.
  ///
  /// In en, this message translates to:
  /// **'That code doesn\'t match any invite. Double-check it and try again.'**
  String get joinErrorNotFound;

  /// No description provided for @joinErrorUsed.
  ///
  /// In en, this message translates to:
  /// **'This invite has already been used. Ask for a new one.'**
  String get joinErrorUsed;

  /// No description provided for @joinErrorExpired.
  ///
  /// In en, this message translates to:
  /// **'This invite has expired. Ask for a new one.'**
  String get joinErrorExpired;

  /// No description provided for @joinErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please check your connection and try again.'**
  String get joinErrorGeneric;

  /// No description provided for @joinErrorOtherFamily.
  ///
  /// In en, this message translates to:
  /// **'This device already belongs to a different family, so this invite can\'t be used here.'**
  String get joinErrorOtherFamily;

  /// No description provided for @cloudNotMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Not syncing this family'**
  String get cloudNotMemberTitle;

  /// No description provided for @cloudNotMemberBody.
  ///
  /// In en, this message translates to:
  /// **'This account isn\'t a member of this family\'s cloud yet. Ask a family member for an invite code.'**
  String get cloudNotMemberBody;

  /// No description provided for @cloudNotMemberAction.
  ///
  /// In en, this message translates to:
  /// **'Enter code'**
  String get cloudNotMemberAction;

  /// No description provided for @syncListenerError.
  ///
  /// In en, this message translates to:
  /// **'Can\'t receive cloud updates ({code})'**
  String syncListenerError(Object code);

  /// No description provided for @syncReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{change} other{changes}} to review'**
  String syncReviewTitle(int count);

  /// No description provided for @syncReviewBody.
  ///
  /// In en, this message translates to:
  /// **'Made while not syncing, or by another account. They won\'t upload until you choose.'**
  String get syncReviewBody;

  /// No description provided for @syncReviewAction.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get syncReviewAction;

  /// No description provided for @syncReviewSheetBody.
  ///
  /// In en, this message translates to:
  /// **'These changes were made on this phone while it wasn\'t syncing as you, so they haven\'t been shared with the family. Each one has been compared with the family\'s cloud copy — choose what to do with it.'**
  String get syncReviewSheetBody;

  /// No description provided for @syncReviewChecking.
  ///
  /// In en, this message translates to:
  /// **'Comparing with the cloud…'**
  String get syncReviewChecking;

  /// No description provided for @syncReviewCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the cloud to compare versions. Try again when you\'re online, or keep these changes on this phone.'**
  String get syncReviewCheckFailed;

  /// No description provided for @syncReviewConflicts.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{has} other{have}} a newer version in the cloud — set to use the cloud version.'**
  String syncReviewConflicts(int count);

  /// No description provided for @syncReviewStateNew.
  ///
  /// In en, this message translates to:
  /// **'Not in the cloud yet'**
  String get syncReviewStateNew;

  /// No description provided for @syncReviewStatePhoneNewer.
  ///
  /// In en, this message translates to:
  /// **'Changed here after the cloud version'**
  String get syncReviewStatePhoneNewer;

  /// No description provided for @syncReviewStateCloudNewer.
  ///
  /// In en, this message translates to:
  /// **'The cloud has a newer version'**
  String get syncReviewStateCloudNewer;

  /// No description provided for @syncReviewStateInSync.
  ///
  /// In en, this message translates to:
  /// **'Already matches the cloud'**
  String get syncReviewStateInSync;

  /// No description provided for @syncReviewChoiceUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get syncReviewChoiceUpload;

  /// No description provided for @syncReviewChoiceUseCloud.
  ///
  /// In en, this message translates to:
  /// **'Use cloud'**
  String get syncReviewChoiceUseCloud;

  /// No description provided for @syncReviewChoicePhoneOnly.
  ///
  /// In en, this message translates to:
  /// **'Phone only'**
  String get syncReviewChoicePhoneOnly;

  /// No description provided for @syncReviewApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get syncReviewApply;

  /// No description provided for @syncReviewApplying.
  ///
  /// In en, this message translates to:
  /// **'Applying {done} of {total}…'**
  String syncReviewApplying(int done, int total);

  /// No description provided for @syncReviewUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get syncReviewUpload;

  /// No description provided for @syncReviewKeepLocal.
  ///
  /// In en, this message translates to:
  /// **'Keep on this phone'**
  String get syncReviewKeepLocal;

  /// No description provided for @syncReviewTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get syncReviewTask;

  /// No description provided for @syncReviewEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get syncReviewEvent;

  /// No description provided for @syncReviewShoppingItem.
  ///
  /// In en, this message translates to:
  /// **'Shopping item'**
  String get syncReviewShoppingItem;

  /// No description provided for @syncReviewShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get syncReviewShoppingList;

  /// No description provided for @syncReviewMember.
  ///
  /// In en, this message translates to:
  /// **'Family member'**
  String get syncReviewMember;

  /// No description provided for @syncReviewFamily.
  ///
  /// In en, this message translates to:
  /// **'Family settings'**
  String get syncReviewFamily;

  /// No description provided for @syncReviewResponsibility.
  ///
  /// In en, this message translates to:
  /// **'Responsibility'**
  String get syncReviewResponsibility;

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// No description provided for @roleAdult.
  ///
  /// In en, this message translates to:
  /// **'Adult'**
  String get roleAdult;

  /// No description provided for @roleChild.
  ///
  /// In en, this message translates to:
  /// **'Child'**
  String get roleChild;

  /// No description provided for @ageYearsOld.
  ///
  /// In en, this message translates to:
  /// **'{years} {years, plural, one{year} other{years}} old'**
  String ageYearsOld(int years);

  /// No description provided for @profileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get profileEdit;

  /// No description provided for @profilePoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get profilePoints;

  /// No description provided for @profileSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get profileSchedule;

  /// No description provided for @profileAbout.
  ///
  /// In en, this message translates to:
  /// **'About {name}'**
  String profileAbout(Object name);

  /// No description provided for @profileRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get profileRole;

  /// No description provided for @profileBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get profileBirthday;

  /// No description provided for @profileNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get profileNotSet;

  /// No description provided for @profileGrade.
  ///
  /// In en, this message translates to:
  /// **'Grade'**
  String get profileGrade;

  /// No description provided for @profileSchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get profileSchool;

  /// No description provided for @profileFavoriteColor.
  ///
  /// In en, this message translates to:
  /// **'Favorite color'**
  String get profileFavoriteColor;

  /// No description provided for @profileNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get profileNotes;

  /// No description provided for @profileThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get profileThisWeek;

  /// No description provided for @profileTasksDone.
  ///
  /// In en, this message translates to:
  /// **'Tasks done'**
  String get profileTasksDone;

  /// No description provided for @profileTasksPending.
  ///
  /// In en, this message translates to:
  /// **'Tasks pending'**
  String get profileTasksPending;

  /// No description provided for @profileGoalContributed.
  ///
  /// In en, this message translates to:
  /// **'Goal contributed'**
  String get profileGoalContributed;

  /// No description provided for @memberScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s schedule'**
  String memberScheduleTitle(Object name);

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @responsibilitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Responsibilities'**
  String get responsibilitiesTitle;

  /// No description provided for @moneyBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Money backup'**
  String get moneyBackupTitle;

  /// No description provided for @moneyBackupSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup of your family\'s money records'**
  String get moneyBackupSettingsHint;

  /// No description provided for @moneyBackupLastBackup.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {when}'**
  String moneyBackupLastBackup(Object when);

  /// No description provided for @moneyBackupNever.
  ///
  /// In en, this message translates to:
  /// **'No backup yet'**
  String get moneyBackupNever;

  /// No description provided for @moneyBackupAutoInfo.
  ///
  /// In en, this message translates to:
  /// **'Backed up automatically once a day when your money records change. Restoring replaces the money records on this phone only.'**
  String get moneyBackupAutoInfo;

  /// No description provided for @moneyBackupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get moneyBackupNow;

  /// No description provided for @moneyBackupDone.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get moneyBackupDone;

  /// No description provided for @moneyBackupLimit.
  ///
  /// In en, this message translates to:
  /// **'You can keep up to 3 manual backups. Delete one to make room.'**
  String get moneyBackupLimit;

  /// No description provided for @moneyBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t complete that. Check your connection and try again.'**
  String get moneyBackupFailed;

  /// No description provided for @moneyBackupAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get moneyBackupAutomatic;

  /// No description provided for @moneyBackupManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get moneyBackupManual;

  /// No description provided for @moneyBackupSafety.
  ///
  /// In en, this message translates to:
  /// **'Before restore'**
  String get moneyBackupSafety;

  /// No description provided for @moneyBackupCounts.
  ///
  /// In en, this message translates to:
  /// **'{transactions} transactions · {goals} savings goals'**
  String moneyBackupCounts(int transactions, int goals);

  /// No description provided for @moneyBackupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get moneyBackupRestore;

  /// No description provided for @moneyBackupRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get moneyBackupRestoreTitle;

  /// No description provided for @moneyBackupRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'Backup from {when}: {transactions} transactions, {limits} category budgets and {goals} savings goals.\n\nIt will replace the money records on this phone. A safety backup of your current records is made first, so you can undo this.'**
  String moneyBackupRestoreBody(
    Object when,
    int transactions,
    int limits,
    int goals,
  );

  /// No description provided for @moneyBackupRestored.
  ///
  /// In en, this message translates to:
  /// **'Money records restored'**
  String get moneyBackupRestored;

  /// No description provided for @moneyBackupDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this backup?'**
  String get moneyBackupDeleteTitle;

  /// No description provided for @moneyBackupDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get moneyBackupDelete;

  /// No description provided for @moneyBackupOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the family Owner can back up and restore money records.'**
  String get moneyBackupOwnerOnly;

  /// No description provided for @moneyBackupNeedsAccount.
  ///
  /// In en, this message translates to:
  /// **'Connect the family Owner\'s account to back up money records.'**
  String get moneyBackupNeedsAccount;

  /// No description provided for @responsibilitiesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No responsibilities yet'**
  String get responsibilitiesEmpty;

  /// No description provided for @responsibilityNew.
  ///
  /// In en, this message translates to:
  /// **'New responsibility'**
  String get responsibilityNew;

  /// No description provided for @responsibilityTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Make bed'**
  String get responsibilityTitleHint;

  /// No description provided for @responsibilityRepeats.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get responsibilityRepeats;

  /// No description provided for @responsibilityDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get responsibilityDaily;

  /// No description provided for @responsibilitySchoolDays.
  ///
  /// In en, this message translates to:
  /// **'School days'**
  String get responsibilitySchoolDays;

  /// No description provided for @responsibilityCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get responsibilityCustom;

  /// No description provided for @responsibilityAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get responsibilityAdd;

  /// No description provided for @responsibilityEvery.
  ///
  /// In en, this message translates to:
  /// **'Every {days}'**
  String responsibilityEvery(Object days);

  /// No description provided for @responsibilityNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {day}'**
  String responsibilityNext(Object day);

  /// No description provided for @responsibilityDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete responsibility?'**
  String get responsibilityDeleteTitle;

  /// No description provided for @responsibilityDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be removed for everyone in the family.'**
  String responsibilityDeleteBody(Object title);

  /// No description provided for @responsibilityDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get responsibilityDelete;

  /// No description provided for @homeMyResponsibilities.
  ///
  /// In en, this message translates to:
  /// **'My responsibilities'**
  String get homeMyResponsibilities;

  /// No description provided for @homeResponsibilitiesProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String homeResponsibilitiesProgress(int done, int total);

  /// No description provided for @homeResponsibilitiesAllDone.
  ///
  /// In en, this message translates to:
  /// **'All done for today 🎉'**
  String get homeResponsibilitiesAllDone;

  /// No description provided for @syncReviewDeleted.
  ///
  /// In en, this message translates to:
  /// **'(no longer on this phone)'**
  String get syncReviewDeleted;

  /// No description provided for @restoreFamilyChecking.
  ///
  /// In en, this message translates to:
  /// **'Looking for your family…'**
  String get restoreFamilyChecking;

  /// No description provided for @restoreFamilyError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for an existing family. Check your connection and try again.'**
  String get restoreFamilyError;

  /// No description provided for @restoreFamilyRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get restoreFamilyRetry;

  /// No description provided for @joinConfirmTitleNamed.
  ///
  /// In en, this message translates to:
  /// **'Join {name}\'s family?'**
  String joinConfirmTitleNamed(Object name);

  /// No description provided for @joinConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Join this family?'**
  String get joinConfirmTitle;

  /// No description provided for @joinFamilyNamed.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s family'**
  String joinFamilyNamed(Object name);

  /// No description provided for @joinFamilyUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Your new family'**
  String get joinFamilyUnnamed;

  /// No description provided for @joinConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Tasks, events and shopping lists will be shared with you.'**
  String get joinConfirmBody;

  /// No description provided for @joinFamilyButton.
  ///
  /// In en, this message translates to:
  /// **'Join family'**
  String get joinFamilyButton;

  /// No description provided for @drawerGroupMySpace.
  ///
  /// In en, this message translates to:
  /// **'My space'**
  String get drawerGroupMySpace;

  /// No description provided for @drawerGroupFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get drawerGroupFamily;

  /// No description provided for @drawerGroupApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get drawerGroupApp;

  /// No description provided for @drawerInviteMember.
  ///
  /// In en, this message translates to:
  /// **'Invite member'**
  String get drawerInviteMember;

  /// No description provided for @remindersTitle.
  ///
  /// In en, this message translates to:
  /// **'My reminders'**
  String get remindersTitle;

  /// No description provided for @remindersMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get remindersMine;

  /// No description provided for @remindersEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get remindersEveryone;

  /// No description provided for @remindersKindTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get remindersKindTask;

  /// No description provided for @remindersKindEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get remindersKindEvent;

  /// No description provided for @remindersWholeFamily.
  ///
  /// In en, this message translates to:
  /// **'Whole family'**
  String get remindersWholeFamily;

  /// No description provided for @remindersFooter.
  ///
  /// In en, this message translates to:
  /// **'Reminders this phone will show over the next 7 days. To save battery, Android may show one a few minutes late.'**
  String get remindersFooter;

  /// No description provided for @remindersEmptyMine.
  ///
  /// In en, this message translates to:
  /// **'No reminders for you in the next 7 days'**
  String get remindersEmptyMine;

  /// No description provided for @remindersEmptyEveryone.
  ///
  /// In en, this message translates to:
  /// **'No reminders in the next 7 days'**
  String get remindersEmptyEveryone;

  /// No description provided for @remindersEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tasks remind at their due time or the reminder you chose. Event and daily responsibility reminders are set in Settings › Reminders.'**
  String get remindersEmptyHint;

  /// No description provided for @remindersOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Reminder settings'**
  String get remindersOpenSettings;

  /// No description provided for @remindersPermissionOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for OrgFamily on this phone, so none of these reminders will appear.'**
  String get remindersPermissionOff;

  /// No description provided for @remindersPermissionStillOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are still off. Turn them on in your phone\'s Settings › Apps › OrgFamily › Notifications.'**
  String get remindersPermissionStillOff;

  /// No description provided for @remindersPermissionAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get remindersPermissionAllow;

  /// No description provided for @insightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Family insights'**
  String get insightsTitle;

  /// No description provided for @insightsWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get insightsWeek;

  /// No description provided for @insightsMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get insightsMonth;

  /// No description provided for @insightsThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get insightsThisMonth;

  /// No description provided for @insightsTasksCompleted.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed'**
  String get insightsTasksCompleted;

  /// No description provided for @insightsResponsibilitiesDone.
  ///
  /// In en, this message translates to:
  /// **'Responsibilities done'**
  String get insightsResponsibilitiesDone;

  /// No description provided for @insightsShoppingAdded.
  ///
  /// In en, this message translates to:
  /// **'Shopping items added'**
  String get insightsShoppingAdded;

  /// No description provided for @insightsShoppingPurchased.
  ///
  /// In en, this message translates to:
  /// **'Shopping items bought'**
  String get insightsShoppingPurchased;

  /// No description provided for @insightsEventUpdates.
  ///
  /// In en, this message translates to:
  /// **'Event updates'**
  String get insightsEventUpdates;

  /// No description provided for @insightsVsLastWeek.
  ///
  /// In en, this message translates to:
  /// **'vs. same time last week'**
  String get insightsVsLastWeek;

  /// No description provided for @insightsVsLastMonth.
  ///
  /// In en, this message translates to:
  /// **'vs. same time last month'**
  String get insightsVsLastMonth;

  /// No description provided for @insightsSameAs.
  ///
  /// In en, this message translates to:
  /// **'No change {comparison}'**
  String insightsSameAs(Object comparison);

  /// No description provided for @insightsWhoCompleted.
  ///
  /// In en, this message translates to:
  /// **'Who completed what'**
  String get insightsWhoCompleted;

  /// No description provided for @insightsLegendTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get insightsLegendTasks;

  /// No description provided for @insightsLegendResponsibilities.
  ///
  /// In en, this message translates to:
  /// **'Responsibilities'**
  String get insightsLegendResponsibilities;

  /// No description provided for @insightsMemberSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name} — tasks: {tasks}, responsibilities: {responsibilities}'**
  String insightsMemberSemantics(Object name, int tasks, int responsibilities);

  /// No description provided for @insightsHistoryFrom.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s activity starts on {date}, so earlier days are missing.'**
  String insightsHistoryFrom(Object date);

  /// No description provided for @insightsHowCounted.
  ///
  /// In en, this message translates to:
  /// **'Counted from the activity on this phone: each task once, each responsibility once per day. Older activity may be incomplete — responsibilities, purchases and event changes are only recorded since Family Activity was added, and a phone that joined later only has the last 30 days.'**
  String get insightsHowCounted;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & support'**
  String get helpTitle;

  /// No description provided for @helpFaqHeader.
  ///
  /// In en, this message translates to:
  /// **'Common questions'**
  String get helpFaqHeader;

  /// No description provided for @helpGuidesHeader.
  ///
  /// In en, this message translates to:
  /// **'Guides'**
  String get helpGuidesHeader;

  /// No description provided for @helpSwitchProfileQ.
  ///
  /// In en, this message translates to:
  /// **'How do I switch to another family member?'**
  String get helpSwitchProfileQ;

  /// No description provided for @helpSwitchProfileA.
  ///
  /// In en, this message translates to:
  /// **'Open the menu and tap the role under your name (for example \"Owner\"), then pick a family member. The app then shows their tasks and responsibilities and acts as them. Tap it again to switch back. Your reminders on this phone stay yours.'**
  String get helpSwitchProfileA;

  /// No description provided for @helpInviteQ.
  ///
  /// In en, this message translates to:
  /// **'How do I add someone to the family?'**
  String get helpInviteQ;

  /// No description provided for @helpInviteA.
  ///
  /// In en, this message translates to:
  /// **'Open the menu › Invite member (or Settings › Account › Invite a family member) and share the code. They install OrgFamily, sign in, and choose Settings › Account › Join with an invite code. Each code works once and expires.'**
  String get helpInviteA;

  /// No description provided for @helpRolesQ.
  ///
  /// In en, this message translates to:
  /// **'Who can change what?'**
  String get helpRolesQ;

  /// No description provided for @helpRolesA.
  ///
  /// In en, this message translates to:
  /// **'The Owner can do everything, including managing members and the family schedule. Adults can do everything else: tasks, events, lists, responsibilities and Money. Children can add tasks and shopping items, complete their own tasks and responsibilities, and move their own task\'s due date.'**
  String get helpRolesA;

  /// No description provided for @helpResponsibilitiesQ.
  ///
  /// In en, this message translates to:
  /// **'What\'s the difference between tasks and responsibilities?'**
  String get helpResponsibilitiesQ;

  /// No description provided for @helpResponsibilitiesA.
  ///
  /// In en, this message translates to:
  /// **'A task is a one-off job with a deadline and a reminder, like \"Finish science homework by 7 PM\". A responsibility is a recurring everyday expectation that\'s simply done today or not, like \"Make your bed\" — every day, on school days, or on days you choose.'**
  String get helpResponsibilitiesA;

  /// No description provided for @helpRemindersQ.
  ///
  /// In en, this message translates to:
  /// **'Why didn\'t a reminder appear?'**
  String get helpRemindersQ;

  /// No description provided for @helpRemindersA.
  ///
  /// In en, this message translates to:
  /// **'Check that notifications are allowed for OrgFamily (My reminders shows a warning when they\'re off) and that battery saving isn\'t restricting the app. Android may show a reminder a few minutes late. The daily responsibilities reminder is planned a week ahead, so open the app at least once a week.'**
  String get helpRemindersA;

  /// No description provided for @helpOfflineQ.
  ///
  /// In en, this message translates to:
  /// **'Does OrgFamily work offline?'**
  String get helpOfflineQ;

  /// No description provided for @helpOfflineA.
  ///
  /// In en, this message translates to:
  /// **'Yes. Everything you change is saved on your phone straight away and sent to your family as soon as you\'re back online. Settings › Account › Cloud sync shows whether anything is still waiting to be sent.'**
  String get helpOfflineA;

  /// No description provided for @helpMoneyQ.
  ///
  /// In en, this message translates to:
  /// **'Who can see our Money?'**
  String get helpMoneyQ;

  /// No description provided for @helpMoneyA.
  ///
  /// In en, this message translates to:
  /// **'Money (transactions, budget and savings goals) stays on this phone only — it isn\'t shared with the family. Children can\'t open it. The Owner can make an encrypted backup from Settings › Money backup.'**
  String get helpMoneyA;

  /// No description provided for @helpLanguageQ.
  ///
  /// In en, this message translates to:
  /// **'How do I change the language or theme?'**
  String get helpLanguageQ;

  /// No description provided for @helpLanguageA.
  ///
  /// In en, this message translates to:
  /// **'Go to Settings › Preferences to choose Arabic or English, light or dark mode, 12- or 24-hour time, and which tab the app opens on.'**
  String get helpLanguageA;

  /// No description provided for @insightsWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your family\'s progress starts here! 💜'**
  String get insightsWelcomeTitle;

  /// No description provided for @insightsWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'More insights will appear as your family uses OrgFamily.'**
  String get insightsWelcomeBody;

  /// No description provided for @smartAdd.
  ///
  /// In en, this message translates to:
  /// **'Smart add'**
  String get smartAdd;

  /// No description provided for @smartPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your task'**
  String get smartPreviewTitle;

  /// No description provided for @smartFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get smartFieldDate;

  /// No description provided for @smartFieldTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get smartFieldTime;

  /// No description provided for @smartFieldReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get smartFieldReminder;

  /// No description provided for @smartNoTime.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get smartNoTime;

  /// No description provided for @smartOtherTime.
  ///
  /// In en, this message translates to:
  /// **'Other time'**
  String get smartOtherTime;

  /// No description provided for @smartPickDay.
  ///
  /// In en, this message translates to:
  /// **'Pick a day'**
  String get smartPickDay;

  /// No description provided for @smartReminderNone.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get smartReminderNone;

  /// No description provided for @smartReminderMinutesBefore.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min before'**
  String smartReminderMinutesBefore(int minutes);

  /// No description provided for @smartReminderHourBefore.
  ///
  /// In en, this message translates to:
  /// **'1 hour before'**
  String get smartReminderHourBefore;

  /// No description provided for @smartReminderDayBefore.
  ///
  /// In en, this message translates to:
  /// **'1 day before'**
  String get smartReminderDayBefore;

  /// No description provided for @smartReminderAt.
  ///
  /// In en, this message translates to:
  /// **'At {time}'**
  String smartReminderAt(String time);

  /// No description provided for @smartRepeatedFirst.
  ///
  /// In en, this message translates to:
  /// **'{time} — first time (before the clocks change)'**
  String smartRepeatedFirst(String time);

  /// No description provided for @smartRepeatedSecond.
  ///
  /// In en, this message translates to:
  /// **'{time} — second time (after the clocks change)'**
  String smartRepeatedSecond(String time);

  /// No description provided for @smartIssueAmbiguousTime.
  ///
  /// In en, this message translates to:
  /// **'Morning or evening? Pick a time.'**
  String get smartIssueAmbiguousTime;

  /// No description provided for @smartIssueAmbiguousReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Pick the reminder time (morning or evening).'**
  String get smartIssueAmbiguousReminderTime;

  /// No description provided for @smartIssuePartOfDayOnly.
  ///
  /// In en, this message translates to:
  /// **'Pick an exact time.'**
  String get smartIssuePartOfDayOnly;

  /// No description provided for @smartIssueVagueDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a day.'**
  String get smartIssueVagueDate;

  /// No description provided for @smartIssuePastDate.
  ///
  /// In en, this message translates to:
  /// **'This date has passed. Pick another date.'**
  String get smartIssuePastDate;

  /// No description provided for @smartIssueSuggestNextYear.
  ///
  /// In en, this message translates to:
  /// **'Use {date}'**
  String smartIssueSuggestNextYear(String date);

  /// No description provided for @smartIssueInvalidDate.
  ///
  /// In en, this message translates to:
  /// **'That date doesn\'t exist. Pick another date.'**
  String get smartIssueInvalidDate;

  /// No description provided for @smartIssueConflictingDates.
  ///
  /// In en, this message translates to:
  /// **'Two different dates were found. Pick one.'**
  String get smartIssueConflictingDates;

  /// No description provided for @smartIssueConflictingTimes.
  ///
  /// In en, this message translates to:
  /// **'Two different times were found. Pick one.'**
  String get smartIssueConflictingTimes;

  /// No description provided for @smartIssueReminderWithoutTime.
  ///
  /// In en, this message translates to:
  /// **'A reminder before the task needs a time. Add a time or change the reminder.'**
  String get smartIssueReminderWithoutTime;

  /// No description provided for @smartIssueNonexistentTime.
  ///
  /// In en, this message translates to:
  /// **'This time doesn\'t exist on that day because the clocks change. Pick another time.'**
  String get smartIssueNonexistentTime;

  /// No description provided for @smartIssueRepeatedTime.
  ///
  /// In en, this message translates to:
  /// **'This time happens twice that day because the clocks change. Which one?'**
  String get smartIssueRepeatedTime;

  /// No description provided for @smartIssueRecurrence.
  ///
  /// In en, this message translates to:
  /// **'Smart add saves this once for now. The repeat ({repeat}) will not be saved.'**
  String smartIssueRecurrence(String repeat);

  /// No description provided for @smartRecurrenceAck.
  ///
  /// In en, this message translates to:
  /// **'Save once, without repeating'**
  String get smartRecurrenceAck;

  /// No description provided for @smartRepeatDaily.
  ///
  /// In en, this message translates to:
  /// **'every day'**
  String get smartRepeatDaily;

  /// No description provided for @smartRepeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'every week'**
  String get smartRepeatWeekly;

  /// No description provided for @smartRepeatWeeklyOn.
  ///
  /// In en, this message translates to:
  /// **'every {day}'**
  String smartRepeatWeeklyOn(String day);

  /// No description provided for @smartRepeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'every month'**
  String get smartRepeatMonthly;

  /// No description provided for @smartRepeatMonthlyOn.
  ///
  /// In en, this message translates to:
  /// **'every month on day {day}'**
  String smartRepeatMonthlyOn(int day);

  /// No description provided for @smartSave.
  ///
  /// In en, this message translates to:
  /// **'Save task'**
  String get smartSave;

  /// No description provided for @smartEditDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get smartEditDetails;

  /// No description provided for @smartSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Your text is kept — try again.'**
  String get smartSaveFailed;

  /// No description provided for @smartPickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get smartPickTime;

  /// No description provided for @smartWhichTime.
  ///
  /// In en, this message translates to:
  /// **'Which {time}?'**
  String smartWhichTime(String time);

  /// No description provided for @smartReminderAtDueTime.
  ///
  /// In en, this message translates to:
  /// **'At the due time'**
  String get smartReminderAtDueTime;

  /// No description provided for @smartReminderFromSettings.
  ///
  /// In en, this message translates to:
  /// **'{value} (your setting)'**
  String smartReminderFromSettings(String value);

  /// No description provided for @smartYouSaid.
  ///
  /// In en, this message translates to:
  /// **'You said'**
  String get smartYouSaid;

  /// No description provided for @smartFieldPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get smartFieldPriority;

  /// No description provided for @smartFieldStart.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get smartFieldStart;

  /// No description provided for @smartFieldEnd.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get smartFieldEnd;

  /// No description provided for @smartNoEnd.
  ///
  /// In en, this message translates to:
  /// **'No end time'**
  String get smartNoEnd;

  /// No description provided for @smartSaveEvent.
  ///
  /// In en, this message translates to:
  /// **'Save event'**
  String get smartSaveEvent;

  /// No description provided for @smartSaveAsEvent.
  ///
  /// In en, this message translates to:
  /// **'Save as event'**
  String get smartSaveAsEvent;

  /// No description provided for @smartSaveAsTask.
  ///
  /// In en, this message translates to:
  /// **'Save as task'**
  String get smartSaveAsTask;

  /// No description provided for @smartSaveTextOnly.
  ///
  /// In en, this message translates to:
  /// **'Save text only'**
  String get smartSaveTextOnly;

  /// No description provided for @smartSaveTextOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Saves your words as the title of a task due today. The detected type, date, time, reminder, priority and repeat are dropped.'**
  String get smartSaveTextOnlyHint;

  /// No description provided for @smartSavedInTasks.
  ///
  /// In en, this message translates to:
  /// **'This will be saved in Tasks'**
  String get smartSavedInTasks;

  /// No description provided for @smartSavedInCalendar.
  ///
  /// In en, this message translates to:
  /// **'This will be saved in the Calendar'**
  String get smartSavedInCalendar;

  /// No description provided for @smartIssueEventNeedsTime.
  ///
  /// In en, this message translates to:
  /// **'An event needs a start time. Pick a time.'**
  String get smartIssueEventNeedsTime;

  /// No description provided for @smartIssueEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The end time must be after the start time.'**
  String get smartIssueEndBeforeStart;

  /// No description provided for @smartMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get smartMoreOptions;

  /// No description provided for @smartPreviewTitleEvent.
  ///
  /// In en, this message translates to:
  /// **'Check your event'**
  String get smartPreviewTitleEvent;

  /// No description provided for @callTaskLineLabel.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callTaskLineLabel;

  /// No description provided for @callAction.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callAction;

  /// No description provided for @callActionWithNumber.
  ///
  /// In en, this message translates to:
  /// **'Call {number}'**
  String callActionWithNumber(String number);

  /// No description provided for @callCantOpenDialer.
  ///
  /// In en, this message translates to:
  /// **'Can\'t open the phone app'**
  String get callCantOpenDialer;

  /// No description provided for @callPickNumber.
  ///
  /// In en, this message translates to:
  /// **'Which number?'**
  String get callPickNumber;

  /// No description provided for @callTaskSwitch.
  ///
  /// In en, this message translates to:
  /// **'Call task'**
  String get callTaskSwitch;

  /// No description provided for @callTaskSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Shows a Call button here and on its reminder'**
  String get callTaskSwitchHint;

  /// No description provided for @callTaskGone.
  ///
  /// In en, this message translates to:
  /// **'This task no longer exists'**
  String get callTaskGone;

  /// No description provided for @callNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This reminder is from a family this account can\'t open'**
  String get callNotAllowed;

  /// No description provided for @notificationPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on reminders?'**
  String get notificationPromptTitle;

  /// No description provided for @notificationPromptBody.
  ///
  /// In en, this message translates to:
  /// **'You have tasks with reminders, but notifications are off for OrgFamily on this phone, so they won\'t ring.'**
  String get notificationPromptBody;

  /// No description provided for @notificationPromptOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get notificationPromptOpenSettings;

  /// No description provided for @notificationPromptNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notificationPromptNotNow;

  /// No description provided for @remindersMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'Missed reminders'**
  String get remindersMissedTitle;

  /// No description provided for @remindersMissedHint.
  ///
  /// In en, this message translates to:
  /// **'These were due while this phone wasn\'t up to date. They won\'t ring now.'**
  String get remindersMissedHint;

  /// No description provided for @remindersUnlinkedWarning.
  ///
  /// In en, this message translates to:
  /// **'{names} isn\'t signed in on their own phone, so their task reminders won\'t ring anywhere. Ask them to join the family with an invite.'**
  String remindersUnlinkedWarning(String names);

  /// No description provided for @remindersPreciseOff.
  ///
  /// In en, this message translates to:
  /// **'Reminders may arrive up to an hour late. Turn on precise reminders so they ring on time.'**
  String get remindersPreciseOff;

  /// No description provided for @remindersPreciseAction.
  ///
  /// In en, this message translates to:
  /// **'Enable precise reminders'**
  String get remindersPreciseAction;

  /// No description provided for @overdueShow.
  ///
  /// In en, this message translates to:
  /// **'Show overdue tasks'**
  String get overdueShow;

  /// No description provided for @overdueHide.
  ///
  /// In en, this message translates to:
  /// **'Hide overdue tasks'**
  String get overdueHide;

  /// No description provided for @overdueManage.
  ///
  /// In en, this message translates to:
  /// **'Manage overdue tasks'**
  String get overdueManage;

  /// No description provided for @overdueRescheduleAll.
  ///
  /// In en, this message translates to:
  /// **'Reschedule all'**
  String get overdueRescheduleAll;

  /// No description provided for @overdueRemoveDueDates.
  ///
  /// In en, this message translates to:
  /// **'Remove due dates'**
  String get overdueRemoveDueDates;

  /// No description provided for @overdueDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get overdueDeleteAll;

  /// No description provided for @overdueRescheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Reschedule overdue tasks'**
  String get overdueRescheduleTitle;

  /// No description provided for @overdueRescheduleBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Move 1 overdue task to:} other{Move {count} overdue tasks to:}}'**
  String overdueRescheduleBody(int count);

  /// No description provided for @overdueKeepEachTime.
  ///
  /// In en, this message translates to:
  /// **'Keep each task’s time'**
  String get overdueKeepEachTime;

  /// No description provided for @overdueSetTime.
  ///
  /// In en, this message translates to:
  /// **'Set a time'**
  String get overdueSetTime;

  /// No description provided for @overdueSwitchFixedReminders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task has a fixed-time reminder that has passed. Remind at the new due time instead} other{{count} tasks have fixed-time reminders that have passed. Remind at the new due time instead}}'**
  String overdueSwitchFixedReminders(int count);

  /// No description provided for @overdueFixedRemindersLocked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task has a fixed-time reminder that has passed. You can’t change it, so it won’t ring.} other{{count} tasks have fixed-time reminders that have passed. You can’t change them, so they won’t ring.}}'**
  String overdueFixedRemindersLocked(int count);

  /// No description provided for @overdueStillOverdue.
  ///
  /// In en, this message translates to:
  /// **'Some tasks would still be overdue then. Pick a later date or time.'**
  String get overdueStillOverdue;

  /// No description provided for @overdueRescheduleAction.
  ///
  /// In en, this message translates to:
  /// **'Reschedule'**
  String get overdueRescheduleAction;

  /// No description provided for @overdueRemoveDatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove due dates?'**
  String get overdueRemoveDatesTitle;

  /// No description provided for @overdueRemoveDatesBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 overdue task stays in your task list without a due date. Its reminder is cancelled.} other{{count} overdue tasks stay in your task list without a due date. Their reminders are cancelled.}}'**
  String overdueRemoveDatesBody(int count);

  /// No description provided for @overdueRemoveDatesAction.
  ///
  /// In en, this message translates to:
  /// **'Remove dates'**
  String get overdueRemoveDatesAction;

  /// No description provided for @overdueDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete overdue tasks?'**
  String get overdueDeleteTitle;

  /// No description provided for @overdueDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 overdue task will be deleted for the whole family. This can’t be undone.} other{{count} overdue tasks will be deleted for the whole family. This can’t be undone.}}'**
  String overdueDeleteBody(int count);

  /// No description provided for @overdueKeptRecurring.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 repeating task is kept — open it to change the series.} other{{count} repeating tasks are kept — open them to change the series.}}'**
  String overdueKeptRecurring(int count);

  /// No description provided for @overdueKeptNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task you can’t change is kept.} other{{count} tasks you can’t change are kept.}}'**
  String overdueKeptNotAllowed(int count);

  /// No description provided for @overdueDoneRescheduled.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task rescheduled} other{{count} tasks rescheduled}}'**
  String overdueDoneRescheduled(int count);

  /// No description provided for @overdueDoneUndated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task kept without a due date} other{{count} tasks kept without a due date}}'**
  String overdueDoneUndated(int count);

  /// No description provided for @overdueDoneDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task deleted} other{{count} tasks deleted}}'**
  String overdueDoneDeleted(int count);

  /// No description provided for @overdueDoneSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 skipped — changed meanwhile or not allowed} other{{count} skipped — changed meanwhile or not allowed}}'**
  String overdueDoneSkipped(int count);

  /// No description provided for @overdueDoneRemindersKept.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 fixed-time reminder kept as it was} other{{count} fixed-time reminders kept as they were}}'**
  String overdueDoneRemindersKept(int count);

  /// No description provided for @overdueDoneRemindersFailed.
  ///
  /// In en, this message translates to:
  /// **'Saved, but some reminders couldn’t be updated. They’ll be fixed when OrgFamily next opens.'**
  String get overdueDoneRemindersFailed;

  /// No description provided for @overdueNothingChanged.
  ///
  /// In en, this message translates to:
  /// **'Nothing changed — these tasks were already updated.'**
  String get overdueNothingChanged;

  /// No description provided for @taskEditNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Only the task\'s creator, the person it\'s assigned to or the Owner can change this task.'**
  String get taskEditNotAllowed;

  /// No description provided for @taskDeleteNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Only the task\'s creator or the Owner can delete this task.'**
  String get taskDeleteNotAllowed;

  /// No description provided for @eventChangeNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Only the event\'s creator or the Owner can change or delete this event.'**
  String get eventChangeNotAllowed;

  /// No description provided for @removeMemberOffline.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove {name} right now. Check the connection and try again.'**
  String removeMemberOffline(String name);

  /// No description provided for @familyReadOnlyCopy.
  ///
  /// In en, this message translates to:
  /// **'No longer a family member.'**
  String get familyReadOnlyCopy;

  /// No description provided for @familyRemovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Removed from the family'**
  String get familyRemovedTitle;

  /// No description provided for @familyRemovedBody.
  ///
  /// In en, this message translates to:
  /// **'The family\'s Owner removed your account. Your phone keeps a read-only copy of the family\'s data, and it no longer syncs. To join again, ask the Owner for a new invite.'**
  String get familyRemovedBody;

  /// No description provided for @syncRejectedRow.
  ///
  /// In en, this message translates to:
  /// **'Changes not accepted: {count}'**
  String syncRejectedRow(int count);

  /// No description provided for @syncRejectedHint.
  ///
  /// In en, this message translates to:
  /// **'The family\'s version was restored. What you entered is kept here.'**
  String get syncRejectedHint;

  /// No description provided for @syncRejectedSnack.
  ///
  /// In en, this message translates to:
  /// **'A change wasn\'t accepted by the family. See Settings › Cloud sync.'**
  String get syncRejectedSnack;

  /// No description provided for @syncRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Changes not accepted'**
  String get syncRejectedTitle;

  /// No description provided for @syncRejectedIntro.
  ///
  /// In en, this message translates to:
  /// **'The family\'s cloud refused these changes because this account isn\'t allowed to make them. Nothing was overwritten, and what you entered is saved below.'**
  String get syncRejectedIntro;

  /// No description provided for @syncRejectedRestored.
  ///
  /// In en, this message translates to:
  /// **'The family\'s version is back on this phone.'**
  String get syncRejectedRestored;

  /// No description provided for @syncRejectedNotAdded.
  ///
  /// In en, this message translates to:
  /// **'Not added to the family. It stays only on this phone.'**
  String get syncRejectedNotAdded;

  /// No description provided for @syncRejectedItem.
  ///
  /// In en, this message translates to:
  /// **'A change'**
  String get syncRejectedItem;

  /// No description provided for @syncRejectedNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to review.'**
  String get syncRejectedNone;

  /// No description provided for @syncRejectedDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get syncRejectedDismiss;

  /// No description provided for @syncRejectedSaveAsTask.
  ///
  /// In en, this message translates to:
  /// **'Save as my own task'**
  String get syncRejectedSaveAsTask;

  /// No description provided for @syncRejectedSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved as your own new task.'**
  String get syncRejectedSaved;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
