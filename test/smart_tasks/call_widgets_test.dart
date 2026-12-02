import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/core/preferences/app_preferences.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/repositories/task_repository.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/smart_tasks/call/dialer.dart';
import 'package:org_family/features/smart_tasks/parser/smart_task_parser.dart';
import 'package:org_family/features/smart_tasks/ui/smart_task_preview_sheet.dart';
import 'package:org_family/features/tasks/screens/task_form_screen.dart';
import 'package:org_family/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_notification_service.dart';
import 'golden_support.dart';

/// Records what the dialer was asked to open; [works] false = no dialer.
class _FakeDialer implements Dialer {
  final opened = <String?>[];
  bool works = true;

  @override
  Future<bool> open(String? number) async {
    opened.add(number);
    return works;
  }
}

class _Harness {
  late AppDatabase db;
  late TaskRepository repo;
  late FakeNotificationService notifications;
  final dialer = _FakeDialer();
  bool _ready = false;

  Future<void> pump(WidgetTester tester, Widget Function(BuildContext) home,
      {Locale locale = const Locale('en')}) async {
    if (!_ready) {
      // One database per test, kept across re-pumps (the editor re-pumps).
      _ready = true;
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      notifications = FakeNotificationService();
      repo = TaskRepository(db, notifications, SyncEngine.inert(db));
    }
    final prefs = await tester.runAsync(AppPreferences.load);
    final ctx = refContext();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appPreferencesProvider.overrideWithValue(prefs!),
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
        notificationServiceProvider.overrideWithValue(notifications),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        taskRepositoryProvider.overrideWithValue(repo),
        smartTaskClockProvider.overrideWithValue(() => ctx.now),
        dialerProvider.overrideWithValue(dialer),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: home),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<Task> add(String title, {String? notes}) async {
    await repo.addTask(id: title.hashCode.toString(), title: title, description: notes);
    return (await db.select(db.tasks).get()).firstWhere((t) => t.title == title);
  }

  Future<Task> reload(Task t) async => (await repo.getById(t.id))!;

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pump();
    await tester.pumpAndSettle();
  }

  Future<void> openEditor(WidgetTester tester, Task task) async {
    await pump(
      tester,
      (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => TaskFormScreen(existing: task))),
          child: const Text('open'),
        ),
      ),
    );
    await tap(tester, find.text('open'));
  }

  Future<void> save(WidgetTester tester) => tap(tester, find.byIcon(Icons.check).first);

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }
}

void main() {
  setUpAll(setUpZones);

  group('task screen: Call button', () {
    testWidgets('one number: the dialer opens with it', (tester) async {
      final h = _Harness();
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('Call Ahmed', notes: '📞 Call: 0100 123 4567'));
      await h.openEditor(tester, task!);
      expect(find.text('Call 0100 123 4567'), findsOneWidget);
      await h.tap(tester, find.byKey(const Key('taskCallButton')));
      expect(h.dialer.opened, ['01001234567']);
      await h.dispose(tester);
    });

    testWidgets('no number: the dialer opens empty', (tester) async {
      final h = _Harness();
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('كلم السباك'));
      await h.openEditor(tester, task!);
      await h.tap(tester, find.byKey(const Key('taskCallButton')));
      expect(h.dialer.opened, [null]);
      await h.dispose(tester);
    });

    testWidgets('two numbers: a picker first, never a silent first choice', (tester) async {
      final h = _Harness();
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('Call 0122 765 4321', notes: '📞 Call: 0100 123 4567'));
      await h.openEditor(tester, task!);
      await h.tap(tester, find.byKey(const Key('taskCallButton')));
      expect(find.byKey(const Key('callNumberPicker')), findsOneWidget);
      expect(h.dialer.opened, isEmpty);
      await h.tap(tester, find.byKey(const Key('callNumber_01227654321')));
      expect(h.dialer.opened, ['01227654321']);
      await h.dispose(tester);
    });

    testWidgets('picker dismissed: nothing opens', (tester) async {
      final h = _Harness();
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('Call 0122 765 4321', notes: '📞 Call: 0100 123 4567'));
      await h.openEditor(tester, task!);
      await h.tap(tester, find.byKey(const Key('taskCallButton')));
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(h.dialer.opened, isEmpty);
      await h.dispose(tester);
    });

    testWidgets('no dialer on the phone: says so', (tester) async {
      final h = _Harness()..dialer.works = false;
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('Call Ahmed'));
      await h.openEditor(tester, task!);
      await h.tap(tester, find.byKey(const Key('taskCallButton')));
      expect(find.text("Can't open the phone app"), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('not a call task (a number alone): no Call button', (tester) async {
      final h = _Harness();
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('Pay the plumber 01001234567'));
      await h.openEditor(tester, task!);
      expect(find.byKey(const Key('taskCallButton')), findsNothing);
      expect(tester.widget<SwitchListTile>(find.byKey(const Key('taskCallSwitch'))).value, isFalse);
      await h.dispose(tester);
    });
  });

  group('task screen: Call task switch and title edits', () {
    testWidgets('switching on adds the call line after the notes; off removes only it', (tester) async {
      final h = _Harness();
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('Ahmed', notes: 'Bring the papers'));
      await h.openEditor(tester, task!);
      await h.tap(tester, find.byKey(const Key('taskCallSwitch')));
      await h.save(tester);
      var saved = (await tester.runAsync(() => h.reload(task)))!;
      expect(saved.description, 'Bring the papers\n📞 Call');
      expect(h.notifications.callReminders, isEmpty, reason: 'undated: no reminder at all');

      await h.dispose(tester);
      await h.openEditor(tester, saved);
      await h.tap(tester, find.byKey(const Key('taskCallSwitch')));
      await h.save(tester);
      saved = (await tester.runAsync(() => h.reload(task)))!;
      expect(saved.description, 'Bring the papers');
      await h.dispose(tester);
    });

    testWidgets('fixed on while the title is a call', (tester) async {
      final h = _Harness();
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('Call Ahmed'));
      await h.openEditor(tester, task!);
      final sw = tester.widget<SwitchListTile>(find.byKey(const Key('taskCallSwitch')));
      expect((sw.value, sw.onChanged), (true, null));
      await h.dispose(tester);
    });

    testWidgets('renaming a title-only call task keeps it a call task', (tester) async {
      final h = _Harness();
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('Call Ahmed', notes: 'About the car'));
      await h.openEditor(tester, task!);
      await tester.enterText(find.byType(TextField).first, 'Ahmed about the car');
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(find.byKey(const Key('taskCallSwitch'))).value, isTrue);
      await h.save(tester);
      final saved = (await tester.runAsync(() => h.reload(task)))!;
      expect((saved.title, saved.description), ('Ahmed about the car', 'About the car\n📞 Call'));
      await h.dispose(tester);
    });

    testWidgets('renaming a task with a call line keeps the line as is', (tester) async {
      final h = _Harness();
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('Call Ahmed', notes: 'x\n📞 Call: 0100 123 4567'));
      await h.openEditor(tester, task!);
      await tester.enterText(find.byType(TextField).first, 'Ahmed');
      await h.save(tester);
      final saved = (await tester.runAsync(() => h.reload(task)))!;
      expect((saved.title, saved.description), ('Ahmed', 'x\n📞 Call: 0100 123 4567'));
      await h.dispose(tester);
    });

    testWidgets('a task that was never a call gains nothing on rename', (tester) async {
      final h = _Harness();
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('Buy milk', notes: 'Low fat'));
      await h.openEditor(tester, task!);
      await tester.enterText(find.byType(TextField).first, 'Buy bread');
      await h.save(tester);
      final saved = (await tester.runAsync(() => h.reload(task)))!;
      expect((saved.title, saved.description), ('Buy bread', 'Low fat'));
      await h.dispose(tester);
    });

    testWidgets('switching a renamed call task off: it really stops being a call', (tester) async {
      final h = _Harness();
      await h.pump(tester, (_) => const SizedBox());
      final task = await tester.runAsync(() => h.add('Call Ahmed'));
      await h.openEditor(tester, task!);
      await tester.enterText(find.byType(TextField).first, 'Ahmed');
      await tester.pumpAndSettle();
      await h.tap(tester, find.byKey(const Key('taskCallSwitch')));
      await h.save(tester);
      final saved = (await tester.runAsync(() => h.reload(task)))!;
      expect((saved.title, saved.description), ('Ahmed', null));
      await h.dispose(tester);
    });
  });

  group('Smart add: Call task', () {
    Future<void> pumpPreview(_Harness h, WidgetTester tester, String text, {Locale locale = const Locale('en')}) async {
      final ctx = refContext();
      await h.pump(
        tester,
        (context) => Scaffold(
          body: TextButton(
            onPressed: () => showSmartTaskPreview(context,
                draft: const SmartTaskParser().parse(text, ctx), parseContext: ctx),
            child: const Text('open'),
          ),
        ),
        locale: locale,
      );
      await h.tap(tester, find.text('open'));
    }

    testWidgets('a call without a number is saved with "📞 Call"; its reminder gets Call', (tester) async {
      final h = _Harness();
      await pumpPreview(h, tester, 'call the plumber tomorrow at 5pm');
      expect(find.byKey(const Key('smartCallChip')), findsOneWidget);
      await h.tap(tester, find.byKey(const Key('smartSave')));
      final t = (await tester.runAsync(() => h.db.select(h.db.tasks).getSingle()))!;
      expect((t.title, t.description), ('call the plumber', '📞 Call'));
      expect(h.notifications.callReminders, {t.id});
      await h.dispose(tester);
    });

    testWidgets('Arabic: the number moves into "📞 اتصال: …"', (tester) async {
      final h = _Harness();
      await pumpPreview(h, tester, 'اتصل بالسباك ٠١٢٢٧٦٥٤٣٢١ بكرة الساعة ٥ العصر', locale: const Locale('ar'));
      await h.tap(tester, find.byKey(const Key('smartSave')));
      final t = (await tester.runAsync(() => h.db.select(h.db.tasks).getSingle()))!;
      expect((t.title, t.description), ('اتصل بالسباك', '📞 اتصال: 0122 765 4321'));
      await h.dispose(tester);
    });

    testWidgets('a payment with a number stays a payment; "Call task" in ⋮ makes it a call and back', (tester) async {
      final h = _Harness();
      await pumpPreview(h, tester, 'Pay the plumber 01001234567 tomorrow');
      expect(find.byKey(const Key('smartCallChip')), findsNothing);
      await h.tap(tester, find.byKey(const Key('smartMore')));
      await h.tap(tester, find.byKey(const Key('smartCallTask')));
      expect(find.byKey(const Key('smartCallChip')), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(const Key('smartTitle'))).controller!.text, 'Pay the plumber');
      await h.tap(tester, find.byKey(const Key('smartMore')));
      await h.tap(tester, find.byKey(const Key('smartCallTask')));
      expect(tester.widget<TextField>(find.byKey(const Key('smartTitle'))).controller!.text,
          'Pay the plumber 01001234567', reason: 'switching off puts the number back');
      await h.tap(tester, find.byKey(const Key('smartSave')));
      final t = (await tester.runAsync(() => h.db.select(h.db.tasks).getSingle()))!;
      expect((t.title, t.description, t.category), ('Pay the plumber 01001234567', null, TaskCategory.finance));
      expect(h.notifications.callReminders, isEmpty);
      await h.dispose(tester);
    });
  });
}
