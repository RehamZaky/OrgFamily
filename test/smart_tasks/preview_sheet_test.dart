import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/core/preferences/app_preferences.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/family_members_table.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/repositories/task_repository.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/smart_tasks/parser/smart_task_parser.dart';
import 'package:org_family/features/settings/providers/reminder_providers.dart';
import 'package:org_family/features/smart_tasks/ui/smart_task_preview_sheet.dart';
import 'package:org_family/features/tasks/widgets/quick_add_task_sheet.dart';
import 'package:org_family/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_notification_service.dart';
import 'golden_support.dart';

enum _Flaky { none, failOnce, failAfterInsertOnce, slow }

/// A real [TaskRepository] whose `addTask` can fail, fail after inserting
/// (a lost result), or wait — to test the confirmation's save handling.
class _TestRepo extends TaskRepository {
  _TestRepo(AppDatabase db, this.mode) : super(db, FakeNotificationService(), SyncEngine.inert(db));
  _Flaky mode;
  int calls = 0;
  final gate = Completer<void>();

  @override
  Future<void> addTask({
    required String id,
    required String title,
    String? description,
    DateTime? dueDate,
    int? dueTimeMinutes,
    TaskPriority priority = TaskPriority.normal,
    TaskCategory category = TaskCategory.other,
    String? assigneeId,
    TaskRecurrence recurrence = TaskRecurrence.none,
    TaskReminderType reminderType = TaskReminderType.dueTime,
    int? reminderOffsetMinutes,
    DateTime? reminderAt,
    FamilyRole actingRole = FamilyRole.owner,
    String? actingMemberId,
    bool recordActivity = true,
    String? inheritedCreatedByUid,
  }) async {
    calls++;
    Future<void> insert() => super.addTask(
          id: id, title: title, description: description, dueDate: dueDate,
          dueTimeMinutes: dueTimeMinutes, priority: priority, category: category,
          assigneeId: assigneeId, recurrence: recurrence, reminderType: reminderType,
          reminderOffsetMinutes: reminderOffsetMinutes, reminderAt: reminderAt,
          actingRole: actingRole, actingMemberId: actingMemberId, recordActivity: recordActivity,
          inheritedCreatedByUid: inheritedCreatedByUid,
        );
    switch (mode) {
      case _Flaky.failOnce:
        mode = _Flaky.none;
        throw StateError('disk full');
      case _Flaky.failAfterInsertOnce:
        mode = _Flaky.none;
        await insert();
        throw StateError('result lost');
      case _Flaky.slow:
        await gate.future;
        await insert();
      case _Flaky.none:
        await insert();
    }
  }
}

class _Harness {
  late AppDatabase db;
  late _TestRepo repo;
  Object? result = 'not closed';

  /// Read in the test zone, like the other widget tests: a read through
  /// `runAsync` would wait behind a transaction that only the test zone
  /// can finish.
  Future<List<Task>> tasks(WidgetTester tester) => db.select(db.tasks).get();
  Future<List<Event>> events(WidgetTester tester) => db.select(db.events).get();

  Future<void> pump(WidgetTester tester, String text,
      {_Flaky mode = _Flaky.none,
      Locale locale = const Locale('en'),
      Widget? home,
      ReminderPreferences? reminders}) async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    // Closed after the test zone ends — closing inside it would wait on
    // Drift's stream cleanup forever.
    addTearDown(db.close);
    repo = _TestRepo(db, mode);
    final prefs = await tester.runAsync(AppPreferences.load);
    final ctx = refContext();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appPreferencesProvider.overrideWithValue(prefs!),
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
        notificationServiceProvider.overrideWithValue(FakeNotificationService()),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        taskRepositoryProvider.overrideWithValue(repo),
        smartTaskClockProvider.overrideWithValue(() => ctx.now),
        if (reminders != null) phoneReminderPreferencesProvider.overrideWithValue(reminders),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home ??
            Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await showSmartTaskPreview(context,
                        draft: const SmartTaskParser().parse(text, ctx), parseContext: ctx);
                  },
                  child: const Text('open'),
                ),
              ),
            ),
      ),
    ));
    await tester.pumpAndSettle();
    if (home == null) {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }
  }

  /// Taps [key] and settles (a save completes within the pumps).
  Future<void> tap(WidgetTester tester, Key key) async {
    await tester.ensureVisible(find.byKey(key));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(key));
    await settle(tester);
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pumpAndSettle();
  }

  bool saveEnabled(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byKey(const Key('smartSave'))).onPressed != null;

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }
}

void main() {
  setUpAll(setUpZones);

  testWidgets('an ambiguous hour blocks saving until a choice; then exactly one task is saved',
      (tester) async {
    final h = _Harness();
    await h.pump(tester, 'اتصل بماما يوم الجمعة الساعة ٨ وفكرني قبلها بربع ساعة');
    expect(find.byKey(const Key('smartIssue_ambiguousTime')), findsOneWidget);
    expect(h.saveEnabled(tester), isFalse);

    await h.tap(tester, const Key('smartTimeChip'));
    await h.tap(tester, Key('smartTime_${hm(20)}'));
    expect(h.saveEnabled(tester), isTrue);
    await h.tap(tester, const Key('smartSave'));

    final tasks = await h.tasks(tester);
    expect(tasks, hasLength(1));
    final t = tasks.single;
    expect((t.title, t.dueTimeMinutes, t.reminderType, t.reminderOffsetMinutes, t.recurrence),
        ('اتصل بماما', hm(20), TaskReminderType.offset, 15, TaskRecurrence.none));
    expect(t.dueDate, DateTime(2026, 10, 23, 20));
    expect(h.result, isA<SmartPreviewSaved>());
    await h.dispose(tester);
  });

  testWidgets('a double tap while saving creates one task', (tester) async {
    final h = _Harness();
    await h.pump(tester, 'Buy milk tomorrow at 6pm', mode: _Flaky.slow);
    await tester.ensureVisible(find.byKey(const Key('smartSave')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('smartSave')));
    await tester.pump();
    expect(h.saveEnabled(tester), isFalse, reason: 'disabled while saving');
    await tester.tap(find.byKey(const Key('smartSave')), warnIfMissed: false);
    await tester.pump();
    h.repo.gate.complete();
    await h.settle(tester);
    expect(h.repo.calls, 1);
    expect(await h.tasks(tester), hasLength(1));
    await h.dispose(tester);
  });

  testWidgets('a failed save keeps the draft and the text; retrying saves once', (tester) async {
    final h = _Harness();
    await h.pump(tester, 'Buy milk tomorrow at 6pm', mode: _Flaky.failOnce);
    await h.tap(tester, const Key('smartSave'));
    expect(find.byKey(const Key('smartSaveFailed')), findsOneWidget);
    expect(find.byKey(const Key('smartOriginalText')), findsOneWidget);
    expect(h.saveEnabled(tester), isTrue);
    expect(await h.tasks(tester), isEmpty);

    await h.tap(tester, const Key('smartSave'));
    expect(await h.tasks(tester), hasLength(1));
    expect(h.result, isA<SmartPreviewSaved>());
    await h.dispose(tester);
  });

  testWidgets('a retry after a lost result reuses the id and never duplicates', (tester) async {
    final h = _Harness();
    await h.pump(tester, 'Buy milk tomorrow at 6pm', mode: _Flaky.failAfterInsertOnce);
    await h.tap(tester, const Key('smartSave'));
    expect(find.byKey(const Key('smartSaveFailed')), findsOneWidget);
    expect(await h.tasks(tester), hasLength(1), reason: 'the first attempt did land');

    await h.tap(tester, const Key('smartSave'));
    expect(await h.tasks(tester), hasLength(1));
    expect(h.repo.calls, 1, reason: 'the existing task is found by its id; no second insert');
    expect(h.result, isA<SmartPreviewSaved>());
    await h.dispose(tester);
  });

  testWidgets('a recognised repeat must be acknowledged; the task is saved once, without repeat',
      (tester) async {
    final h = _Harness();
    await h.pump(tester, 'Walk the dog every day at 7pm');
    expect(find.textContaining('every day'), findsWidgets);
    expect(h.saveEnabled(tester), isFalse);
    await h.tap(tester, const Key('smartRecurrenceAck'));
    expect(h.saveEnabled(tester), isTrue);
    await h.tap(tester, const Key('smartSave'));
    final t = (await h.tasks(tester)).single;
    expect(t.recurrence, TaskRecurrence.none);
    await h.dispose(tester);
  });

  testWidgets('a call task with a number: the number moves into the call line', (tester) async {
    final h = _Harness();
    await h.pump(tester, 'Call Dr Ali 01001234567 tomorrow at 4 pm');
    expect(find.text('This will be saved in Tasks'), findsOneWidget);
    expect(find.byKey(const Key('smartCallChip')), findsOneWidget);
    expect(find.text('0100 123 4567'), findsOneWidget);
    expect(h.saveEnabled(tester), isTrue);
    await h.tap(tester, const Key('smartSave'));
    final t = (await h.tasks(tester)).single;
    expect((t.title, t.description), ('Call Dr Ali', '📞 Call: 0100 123 4567'));
    await h.dispose(tester);
  });

  testWidgets('"Save text only" (in the more menu) works even with unresolved issues', (tester) async {
    final h = _Harness();
    const text = 'meeting next week at 5';
    await h.pump(tester, text);
    expect(h.saveEnabled(tester), isFalse);
    expect(find.text('Save as plain task'), findsNothing, reason: 'not in the main actions any more');
    await h.tap(tester, const Key('smartMore'));
    expect(find.textContaining('are dropped'), findsOneWidget, reason: 'says what it discards');
    await h.tap(tester, const Key('smartSaveTextOnly'));
    final t = (await h.tasks(tester)).single;
    expect((t.title, t.dueTimeMinutes, t.recurrence), (text, null, TaskRecurrence.none));
    await h.dispose(tester);
  });

  testWidgets('cancel saves nothing', (tester) async {
    final h = _Harness();
    await h.pump(tester, 'Buy milk tomorrow at 6pm');
    await h.tap(tester, const Key('smartCancel'));
    expect(h.result, isNull);
    expect(await h.tasks(tester), isEmpty);
    await h.dispose(tester);
  });

  testWidgets('quick add: dictated text goes through the same path; cancel keeps the text',
      (tester) async {
    final h = _Harness();
    await h.pump(tester, '',
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showQuickAddTaskSheet(context),
              child: const Text('quick add'),
            ),
          ),
        ));
    await tester.tap(find.text('quick add'));
    await tester.pumpAndSettle();
    // The microphone fills this same field (speech_to_text → controller).
    const spoken = 'اشتري لبن بكرة الساعة ٦ مساءً';
    await tester.enterText(find.byType(TextField).first, spoken);
    await tester.pump();

    await h.tap(tester, const Key('quickAddSmart'));
    expect(find.byKey(const Key('smartOriginalText')), findsOneWidget);
    await h.tap(tester, const Key('smartCancel'));
    expect(find.text(spoken), findsOneWidget, reason: 'the quick-add text is kept');
    expect(await h.tasks(tester), isEmpty);

    await h.tap(tester, const Key('quickAddSmart'));
    await h.tap(tester, const Key('smartSave'));
    final t = (await h.tasks(tester)).single;
    expect((t.title, t.category, t.dueTimeMinutes), ('اشتري لبن', TaskCategory.shopping, hm(18)));
    expect(find.byKey(const Key('quickAddSmart')), findsNothing, reason: 'quick add closed');
    await h.dispose(tester);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('quick add fits a 360dp phone (${locale.languageCode}): Add task fully visible',
        (tester) async {
      // Kareem's phone: 1080×2400 at 3x → 360×800 logical pixels.
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final h = _Harness();
      await h.pump(tester, '',
          locale: locale,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showQuickAddTaskSheet(context),
                child: const Text('quick add'),
              ),
            ),
          ));
      await tester.tap(find.text('quick add'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'اتصل بماما يوم الجمعة الساعة ٨');
      await tester.pumpAndSettle();
      // A RenderFlex overflow would already have failed the test.
      final add = find.ancestor(of: find.byType(Text), matching: find.byType(FilledButton)).last;
      final rect = tester.getRect(add);
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(360));
      expect(find.byKey(const Key('quickAddSmart')), findsOneWidget);
      await h.dispose(tester);
    });
  }

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('the confirmation fits a 360dp phone (${locale.languageCode})', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final h = _Harness();
      await h.pump(tester, 'اتصل بماما 01001234567 كل يوم جمعة الساعة ٨ وفكرني قبلها بربع ساعة',
          locale: locale);
      // A RenderFlex overflow would already have failed the test.
      for (final k in ['smartDateChip', 'smartTimeChip', 'smartReminderChip', 'smartPriorityChip',
        'smartSave', 'smartMore', 'smartEditDetails']) {
        final r = tester.getRect(find.byKey(Key(k)));
        expect(r.left >= 0 && r.right <= 360, isTrue, reason: '$k inside the screen: $r');
      }
      await h.dispose(tester);
    });
  }

  testWidgets('a repeated DST time is chosen from the time menu; the chosen instant is saved',
      (tester) async {
    final h = _Harness();
    await h.pump(tester, 'call dad at 23:30 on 29/10');
    expect(find.byKey(const Key('smartIssue_repeatedLocalTime')), findsOneWidget);
    expect(h.saveEnabled(tester), isFalse);
    await h.tap(tester, const Key('smartTimeChip'));
    await h.tap(tester, const Key('smartDst_1'));
    expect(h.saveEnabled(tester), isTrue);
    await h.tap(tester, const Key('smartSave'));
    final t = (await h.tasks(tester)).single;
    // Second 23:30 on 29 Oct (standard time, UTC+2) = 21:30 UTC.
    expect(t.dueDate!.toUtc(), DateTime.utc(2026, 10, 29, 21, 30));
    await h.dispose(tester);
  });

  testWidgets('a spoken priority is saved, and the priority chip changes it', (tester) async {
    final h = _Harness();
    await h.pump(tester, 'اتصل بماما ضروري ومستعجل بكرة الساعة ٦ مساءً');
    expect(find.text('Urgent'), findsOneWidget);
    await h.tap(tester, const Key('smartPriorityChip'));
    await h.tap(tester, const Key('smartPriority_high'));
    await h.tap(tester, const Key('smartSave'));
    final t = (await h.tasks(tester)).single;
    expect((t.title, t.priority), ('اتصل بماما', TaskPriority.high));
    await h.dispose(tester);
  });

  group('the reminder row shows the resolved reminder (Settings → Reminders → New tasks)', () {
    String reminderText(WidgetTester tester) => tester
        .widgetList<Text>(find.descendant(of: find.byKey(const Key('smartReminderChip')), matching: find.byType(Text)))
        .last
        .data!;
    const setting = ReminderPreferences.defaults;

    testWidgets('default "at the due time", timed task: its time', (tester) async {
      final h = _Harness();
      await h.pump(tester, 'buy milk tomorrow at 6pm');
      expect(reminderText(tester), 'At 6:00 PM');
      expect(find.text('Usual reminder'), findsNothing);
      await h.dispose(tester);
    });

    testWidgets("date-only task: the scheduler's on-the-day time", (tester) async {
      final h = _Harness();
      await h.pump(tester, 'buy milk tomorrow');
      expect(reminderText(tester), 'At 9:00 AM');
      await h.dispose(tester);
    });

    testWidgets('setting "15 min before": the moment it fires', (tester) async {
      final h = _Harness();
      await h.pump(tester, 'buy milk tomorrow at 6pm', reminders: setting.copyWith(taskDefault: () => 15));
      expect(reminderText(tester), 'At 5:45 PM');
      await h.tap(tester, const Key('smartSave'));
      final t = (await h.tasks(tester)).single;
      expect((t.reminderType, t.reminderOffsetMinutes), (TaskReminderType.offset, 15));
      await h.dispose(tester);
    });

    testWidgets('setting "15 min before", date-only task: on the day, as the scheduler does', (tester) async {
      final h = _Harness();
      await h.pump(tester, 'buy milk tomorrow', reminders: setting.copyWith(taskDefault: () => 15));
      expect(reminderText(tester), 'At 9:00 AM');
      await h.dispose(tester);
    });

    testWidgets('setting "none": No reminder', (tester) async {
      final h = _Harness();
      await h.pump(tester, 'buy milk tomorrow at 6pm', reminders: setting.copyWith(taskDefault: () => null));
      expect(reminderText(tester), 'No reminder');
      await h.tap(tester, const Key('smartSave'));
      expect((await h.tasks(tester)).single.reminderType, TaskReminderType.none);
      await h.dispose(tester);
    });

    testWidgets('a spoken "1 day before": the day and time', (tester) async {
      final h = _Harness();
      await h.pump(tester, 'pay rent on 5/11 at 10am remind me 1 day before');
      expect(reminderText(tester), 'At Wed 4 Nov, 10:00 AM');
      await h.dispose(tester);
    });
  });

  group('task or calendar event', () {
    testWidgets('"تمرين السباحة اليوم الساعة ٥" is suggested as an event; one event is saved, no task',
        (tester) async {
      final h = _Harness();
      await h.pump(tester, 'تمرين السباحة اليوم الساعة ٥');
      expect(find.text('Check your event'), findsOneWidget);
      expect(find.text('This will be saved in the Calendar'), findsOneWidget);
      expect(find.byKey(const Key('smartPriorityChip')), findsNothing);
      expect(h.saveEnabled(tester), isFalse, reason: 'AM or PM first');
      await h.tap(tester, const Key('smartTimeChip'));
      await h.tap(tester, Key('smartTime_${hm(17)}'));
      await h.tap(tester, const Key('smartEndChip'));
      await h.tap(tester, const Key('smartEnd_60'));
      await h.tap(tester, const Key('smartSave'));
      final e = (await h.events(tester)).single;
      expect((e.title, e.startAt, e.endAt),
          ('تمرين السباحة', DateTime(2026, 10, 20, 17), DateTime(2026, 10, 20, 18)));
      expect(await h.tasks(tester), isEmpty, reason: 'only one item');
      expect(h.result, isA<SmartPreviewSaved>());
      await h.dispose(tester);
    });

    testWidgets('"حجز السباحة اليوم" is an action: it stays a task', (tester) async {
      final h = _Harness();
      await h.pump(tester, 'حجز السباحة اليوم');
      expect(find.text('This will be saved in Tasks'), findsOneWidget);
      await h.tap(tester, const Key('smartSave'));
      expect((await h.tasks(tester)).single.title, 'حجز السباحة');
      expect(await h.events(tester), isEmpty);
      await h.dispose(tester);
    });

    testWidgets('the suggestion can be corrected from the more menu', (tester) async {
      final h = _Harness();
      await h.pump(tester, 'meeting tomorrow at 3pm');
      expect(find.text('Save event'), findsOneWidget);
      expect(find.byKey(const Key('smartTypeRow')), findsNothing, reason: 'no separate Type control');
      await h.tap(tester, const Key('smartMore'));
      await h.tap(tester, const Key('smartSaveAsTask'));
      expect(find.text('Save task'), findsOneWidget);
      await h.tap(tester, const Key('smartSave'));
      expect((await h.tasks(tester)).single.category, TaskCategory.appointments);
      expect(await h.events(tester), isEmpty);
      await h.dispose(tester);
    });

    testWidgets('"Save as event" from the more menu; an event needs a start time', (tester) async {
      final h = _Harness();
      await h.pump(tester, 'dinner with Sara tomorrow');
      await h.tap(tester, const Key('smartMore'));
      await h.tap(tester, const Key('smartSaveAsEvent'));
      expect(find.byKey(const Key('smartIssue_eventNeedsStartTime')), findsOneWidget);
      expect(h.saveEnabled(tester), isFalse);
      await h.tap(tester, const Key('smartMore'));
      await h.tap(tester, const Key('smartSaveAsTask'));
      expect(h.saveEnabled(tester), isTrue, reason: 'a date-only task is fine');
      await h.dispose(tester);
    });
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final scale in const [1.3, 2.0]) {
      testWidgets('labels stay fully visible at 360dp with text x$scale (${locale.languageCode})', (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final h = _Harness();
        await h.pump(tester, 'اتصل بماما 01001234567 كل يوم جمعة الساعة ٨ مستعجل', locale: locale);
        // A RenderFlex overflow would already have failed the test.
        for (final k in ['smartSave', 'smartEditDetails', 'smartDateChip', 'smartReminderChip']) {
          await tester.ensureVisible(find.byKey(Key(k)));
          await tester.pumpAndSettle();
          final r = tester.getRect(find.byKey(Key(k)));
          expect(r.left >= 0 && r.right <= 360, isTrue, reason: '$k inside the screen: $r');
          for (final p in tester.renderObjectList<RenderParagraph>(
              find.descendant(of: find.byKey(Key(k)), matching: find.byType(RichText)))) {
            expect(p.didExceedMaxLines, isFalse, reason: '$k label cut off');
          }
        }
        await h.dispose(tester);
      });
    }
  }

  testWidgets('Arabic task text reads right to left in the English interface', (tester) async {
    final h = _Harness();
    await h.pump(tester, 'اتصل بماما بكرة الساعة ٦ مساءً');
    final field = tester.widget<TextField>(find.byKey(const Key('smartTitle')));
    expect(field.textDirection, TextDirection.rtl);
    expect(Directionality.of(tester.element(find.byKey(const Key('smartDateChip')))), TextDirection.ltr,
        reason: 'the interface keeps its own layout');
    expect(find.text('You said'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the reminder menu changes the saved reminder', (tester) async {
    final h = _Harness();
    await h.pump(tester, 'buy milk tomorrow at 6pm');
    await h.tap(tester, const Key('smartReminderChip'));
    await h.tap(tester, const Key('smartReminderBefore_30'));
    await h.tap(tester, const Key('smartSave'));
    final t = (await h.tasks(tester)).single;
    expect((t.reminderType, t.reminderOffsetMinutes), (TaskReminderType.offset, 30));
    await h.dispose(tester);
  });

  testWidgets('Arabic interface renders the confirmation', (tester) async {
    final h = _Harness();
    await h.pump(tester, 'اتصل بماما الساعة ٨', locale: const Locale('ar'));
    expect(find.text('راجع المهمة'), findsOneWidget);
    expect(find.text('صباحًا ولا مساءً؟ اختر الوقت.'), findsOneWidget);
    await h.dispose(tester);
  });
}
