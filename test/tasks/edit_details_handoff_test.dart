import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/smart_tasks/domain/smart_task_form.dart';
import 'package:org_family/features/smart_tasks/parser/smart_task_parser.dart';
import 'package:org_family/features/tasks/screens/task_form_screen.dart';
import 'package:org_family/l10n/app_localizations.dart';

import '../fakes/fake_notification_service.dart';
import '../smart_tasks/golden_support.dart';

/// Smart add → "Edit details": the full task form opens with the time and
/// reminder that were understood, not just the date ("today at 5 pm" used
/// to open with "Time (optional)").
void main() {
  setUpAll(setUpZones);
  const parser = SmartTaskParser();
  SmartTaskForm form(String text) => SmartTaskForm.fromDraft(parser.parse(text, refContext()), id: 'id-1');
  final day = DateTime(2026, 10, 20);

  group('the reminder handed to the form', () {
    test('nothing said → the phone default (null)', () {
      final f = form('Pay the bills today at 5 pm');
      expect(f.timeMinutes, 17 * 60);
      expect(smartReminderForEditor(f, date: day), isNull);
    });

    test('"before" → that offset', () {
      final f = form('Pay the bills today at 5 pm')..setReminderBefore(30);
      expect(smartReminderForEditor(f, date: day),
          (type: TaskReminderType.offset, offsetMinutes: 30, at: null));
    });

    test('"at" a time → that moment on the due day', () {
      final f = form('Pay the bills today at 5 pm')..setReminderAt(16 * 60 + 45);
      expect(smartReminderForEditor(f, date: day),
          (type: TaskReminderType.custom, offsetMinutes: null, at: DateTime(2026, 10, 20, 16, 45)));
    });

    test('none → none; an unfinished choice → the default', () {
      final f = form('Pay the bills today at 5 pm')..setReminderMode(ReminderMode.none);
      expect(smartReminderForEditor(f, date: day)?.type, TaskReminderType.none);
      f
        ..setReminderMode(ReminderMode.at)
        ..reminderAt = null;
      expect(smartReminderForEditor(f, date: day), isNull);
    });
  });

  group('the task form', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
        notificationServiceProvider.overrideWithValue(FakeNotificationService()),
      ]);
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    Future<Task> openAndSave(WidgetTester tester, TaskFormScreen screen) async {
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: screen,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Time (optional)'), findsNothing, reason: 'the time was carried over');
      await tester.tap(find.byTooltip('Save'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      return (await tester.runAsync(() => db.select(db.tasks).getSingle()))!;
    }

    final tomorrow = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + 1);

    testWidgets('opens with the due time and keeps it on save', (tester) async {
      final t = await openAndSave(
        tester,
        TaskFormScreen(
          initialTitle: 'Pay the bills',
          initialDueDate: tomorrow,
          initialDueTimeMinutes: 17 * 60,
          initialReminderIsDefault: true,
        ),
      );
      expect(t.dueTimeMinutes, 17 * 60);
    });

    testWidgets('keeps the reminder chosen in Smart add', (tester) async {
      final t = await openAndSave(
        tester,
        TaskFormScreen(
          initialTitle: 'Pay the bills',
          initialDueDate: tomorrow,
          initialDueTimeMinutes: 17 * 60,
          initialReminderType: TaskReminderType.offset,
          initialReminderOffsetMinutes: 30,
        ),
      );
      expect((t.dueTimeMinutes, t.reminderType, t.reminderOffsetMinutes), (17 * 60, TaskReminderType.offset, 30));
    });
  });
}
