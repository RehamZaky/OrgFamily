import 'package:org_family/core/notifications/notification_router.dart';
import 'package:org_family/core/notifications/notification_service.dart';

/// No-op stand-in for tests — avoids touching real platform notification
/// channels, which aren't available under `flutter_test`.
class FakeNotificationService implements NotificationService {
  @override
  final router = NotificationRouter();

  @override
  set onNotificationTapped(void Function(String type, String id)? f) => router.onOpen = f;

  @override
  set onCallActionTapped(void Function(String taskId)? f) => router.onCall = f;

  @override
  String callActionLabel = 'Call';

  @override
  Future<void> init() async {}

  @override
  Future<void> handlePendingLaunch() async {}

  /// What [notificationsEnabled] reports; [requestNotificationPermission]
  /// sets it to [grantOnRequest].
  bool? enabled = true;
  bool? grantOnRequest = true;
  int permissionRequests = 0;

  @override
  Future<bool?> notificationsEnabled() async => enabled;

  @override
  Future<bool?> requestNotificationPermission() async {
    permissionRequests++;
    return enabled = grantOnRequest;
  }

  /// Precise alarms: what the phone reports ([canScheduleExactAlarms]) and
  /// the mode reminders are being scheduled in ([exactAlarmsAllowed]).
  bool exactAllowed = false;
  bool _exactMode = false;

  /// Times the precise-alarm screen was opened — only a tap may do it.
  int exactPermissionRequests = 0;

  @override
  bool get exactAlarmsAllowed => _exactMode;

  @override
  void Function()? onExactAlarmsLost;

  @override
  Future<bool> canScheduleExactAlarms() async => exactAllowed;

  @override
  Future<bool> refreshExactAlarmCapability() async {
    final changed = exactAllowed != _exactMode;
    _exactMode = exactAllowed;
    return changed;
  }

  @override
  Future<void> requestExactAlarmPermission() async => exactPermissionRequests++;

  /// Every schedule call, in order: kind (`task`/`event`/`daily`), the
  /// entity id or slot, and whether it was set as a precise alarm.
  final scheduleLog = <({String kind, String key, bool exact})>[];

  /// Task reminders currently scheduled: task id → when.
  final taskReminders = <String, DateTime>{};

  /// Scheduled task reminders that carry the Call action.
  final callReminders = <String>{};

  /// The title each scheduled task reminder shows.
  final taskReminderTitles = <String, String>{};

  /// The body each scheduled task reminder shows.
  final taskReminderBodies = <String, String>{};

  /// How many task reminders were scheduled allowing / not allowing the
  /// permission dialog (sync must never allow it).
  int permissionAskingSchedules = 0;
  int silentSchedules = 0;

  /// Reminders "left on the phone" outside [taskReminders] (an earlier
  /// account's or app version's) — returned by [pendingTaskReminderIds].
  final strayPendingTaskIds = <String>{};

  @override
  Future<Set<String>> pendingTaskReminderIds() async => {...taskReminders.keys, ...strayPendingTaskIds};

  int settingsOpened = 0;

  @override
  Future<bool> openNotificationSettings() async {
    settingsOpened++;
    return true;
  }

  @override
  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required String body,
    required DateTime dueDate,
    bool callAction = false,
    bool askPermission = true,
  }) async {
    taskReminders[taskId] = dueDate;
    scheduleLog.add((kind: 'task', key: taskId, exact: _exactMode));
    if (askPermission) {
      permissionAskingSchedules++;
    } else {
      silentSchedules++;
    }
    taskReminderTitles[taskId] = title;
    taskReminderBodies[taskId] = body;
    if (callAction) {
      callReminders.add(taskId);
    } else {
      callReminders.remove(taskId);
    }
  }

  @override
  Future<void> cancelTaskReminder(String taskId) async {
    taskReminders.remove(taskId);
    callReminders.remove(taskId);
    taskReminderTitles.remove(taskId);
    taskReminderBodies.remove(taskId);
    strayPendingTaskIds.remove(taskId);
  }

  @override
  Future<void> scheduleTaskOverdueFollowup({
    required String taskId,
    required String title,
    required String body,
    required DateTime at,
  }) async {}

  @override
  Future<void> cancelTaskOverdueFollowup(String taskId) async {}

  /// Event reminders currently scheduled: event id → minutes before, and
  /// event id → when.
  final eventReminders = <String, int>{};
  final eventReminderTimes = <String, DateTime>{};

  /// Event schedules that were allowed to bring up the permission dialog.
  int eventPermissionAsks = 0;

  @override
  Future<void> scheduleEventReminder({
    required String eventId,
    required String title,
    required DateTime startAt,
    int? minutesBefore = 15,
    bool askPermission = true,
  }) async {
    if (askPermission) eventPermissionAsks++;
    if (minutesBefore == null) {
      eventReminders.remove(eventId);
      eventReminderTimes.remove(eventId);
    } else {
      eventReminders[eventId] = minutesBefore;
      scheduleLog.add((kind: 'event', key: eventId, exact: _exactMode));
      eventReminderTimes[eventId] = startAt.subtract(Duration(minutes: minutesBefore));
    }
  }

  @override
  Future<void> cancelEventReminder(String eventId) async {
    eventReminders.remove(eventId);
    eventReminderTimes.remove(eventId);
  }

  /// Daily responsibilities reminders currently scheduled, by slot.
  final dailyReminders = <int, ({String title, String body, DateTime at})>{};

  @override
  Future<void> scheduleDailyResponsibilityReminder({
    required int slot,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    dailyReminders[slot] = (title: title, body: body, at: at);
    scheduleLog.add((kind: 'daily', key: '$slot', exact: _exactMode));
  }

  @override
  Future<void> cancelDailyResponsibilityReminders() async => dailyReminders.clear();
}
