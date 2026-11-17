import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:org_family/core/utils/date_format_x.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/tasks/domain/task_due_label.dart';
import 'package:org_family/features/tasks/screens/tasks_screen.dart';
import 'package:org_family/l10n/app_localizations.dart';

import '../fakes/fake_notification_service.dart';

/// The task list/detail label shows the task's separate due time — not the
/// midnight clock of the stored date (which read "12:00 AM").
void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  Task task({required DateTime? dueDate, int? minutes}) => Task(
        id: 't',
        title: 't',
        dueDate: dueDate,
        dueTimeMinutes: minutes,
        priority: TaskPriority.normal,
        category: TaskCategory.other,
        isCompleted: false,
        recurrence: TaskRecurrence.none,
        reminderType: TaskReminderType.dueTime,
        createdAt: today,
        updatedAt: today,
      );

  // Task form: date stored at midnight, time kept separately.
  final formTask = task(dueDate: today, minutes: 18 * 60 + 30);
  // Smart add: the time is inside the date too.
  final smartTask = task(dueDate: today.add(const Duration(hours: 18, minutes: 30)), minutes: 18 * 60 + 30);
  final dateOnly = task(dueDate: today);

  // intl puts a narrow no-break space before AM/PM; compare as plain spaces.
  String? label(Task t) => taskDueLabel(t)?.replaceAll(' ', ' ').replaceAll(' ', ' ');

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
  });
  tearDown(() {
    TimeFormatting.use24Hour = false;
    TimeFormatting.locale = null;
  });

  test('English, 12-hour: both creation paths read 6:30 PM; date-only shows the day only', () {
    TimeFormatting.locale = 'en';
    expect(label(formTask), 'Today • 6:30 PM');
    expect(label(smartTask), 'Today • 6:30 PM');
    expect(label(dateOnly), 'Today');
    expect(label(formTask), isNot(contains('12:00')));
  });

  test('English, 24-hour', () {
    TimeFormatting.locale = 'en';
    TimeFormatting.use24Hour = true;
    expect(label(formTask), 'Today • 18:30');
    expect(label(smartTask), 'Today • 18:30');
  });

  test('Arabic numerals, 12- and 24-hour', () {
    TimeFormatting.locale = 'ar';
    // The app's existing Arabic time format ("6:30 م"); only the source of
    // the time changes here, not how it's formatted.
    final twelve = label(formTask)!;
    expect(twelve, contains('6:30'));
    expect(twelve, contains('م'));
    expect(twelve, isNot(contains('12:00')));
    TimeFormatting.use24Hour = true;
    expect(label(formTask), contains('18:30'));
    expect(label(smartTask), contains('18:30'));
  });

  test('no due date → no label', () {
    expect(taskDueLabel(task(dueDate: null)), isNull);
    expect(taskDueLabel(dateOnly.copyWith(dueDate: const Value(null))), isNull);
  });

  testWidgets('the Tasks list shows the due time, not midnight', (tester) async {
    TimeFormatting.locale = 'en';
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
      notificationServiceProvider.overrideWithValue(FakeNotificationService()),
    ]);
    addTearDown(container.dispose);
    final later = DateTime(now.year, now.month, now.day + 1);
    // As the task form saves it, as Smart add saves it, and date-only.
    await container.read(taskRepositoryProvider).addTask(
        id: 'form', title: 'Form task', dueDate: later, dueTimeMinutes: 18 * 60);
    await container.read(taskRepositoryProvider).addTask(
        id: 'smart', title: 'Smart task', dueDate: later.add(const Duration(hours: 19)), dueTimeMinutes: 19 * 60);
    await container.read(taskRepositoryProvider).addTask(id: 'day', title: 'Day task', dueDate: later);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const TasksScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    String plain(String s) => s.replaceAll(' ', ' ').replaceAll(' ', ' ');
    final rows = tester.widgetList<Text>(find.byType(Text)).map((t) => plain(t.data ?? '')).toList();
    expect(rows.where((t) => t.contains('Tomorrow • 6:00 PM')), hasLength(1));
    expect(rows.where((t) => t.contains('Tomorrow • 7:00 PM')), hasLength(1));
    expect(rows.where((t) => t.endsWith('• Tomorrow')), hasLength(1), reason: 'date-only: the day only');
    expect(rows.where((t) => t.contains('12:00 AM')), isEmpty);
  });
}
