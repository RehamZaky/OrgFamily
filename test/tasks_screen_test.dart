import 'package:drift/native.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/tasks/screens/tasks_screen.dart';
import 'package:org_family/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_notification_service.dart';

void main() {
  testWidgets('search narrows the task list by title', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    final container = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
      notificationServiceProvider.overrideWithValue(FakeNotificationService()),
    ]);
    addTearDown(container.dispose);

    await container.read(taskRepositoryProvider).addTask(
          id: 'task-1',
          title: 'Buy groceries',
          category: TaskCategory.shopping,
        );
    await container.read(taskRepositoryProvider).addTask(
          id: 'task-2',
          title: 'Wash the car',
          category: TaskCategory.car,
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const TasksScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Buy groceries'), findsOneWidget);
    expect(find.text('Wash the car'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'groceries');
    await tester.pumpAndSettle();

    expect(find.text('Buy groceries'), findsOneWidget);
    expect(find.text('Wash the car'), findsNothing);
  });

  group('tasks without a date get their own "No date" section', () {
    Future<void> pumpTasks(WidgetTester tester, {Locale locale = const Locale('en')}) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
        notificationServiceProvider.overrideWithValue(FakeNotificationService()),
      ]);
      addTearDown(container.dispose);
      final now = DateTime.now();
      final repo = container.read(taskRepositoryProvider);
      await repo.addTask(
          id: 'due-today',
          title: 'Created for today',
          category: TaskCategory.other,
          dueDate: DateTime(now.year, now.month, now.day));
      // e.g. an overdue task whose date was removed.
      await repo.addTask(id: 'undated', title: 'Date removed', category: TaskCategory.other);
      await repo.addTask(
          id: 'later',
          title: 'Next week',
          category: TaskCategory.other,
          dueDate: DateTime(now.year, now.month, now.day + 7));
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const TasksScreen(),
        ),
      ));
      await tester.pumpAndSettle();
    }

    double y(WidgetTester tester, Finder f) => tester.getTopLeft(f).dy;

    testWidgets('Today tab: due-today tasks under Today, the undated one under No date',
        (tester) async {
      await pumpTasks(tester);
      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('NO DATE'), findsOneWidget);
      expect(y(tester, find.text('TODAY')), lessThan(y(tester, find.text('Created for today'))));
      expect(y(tester, find.text('Created for today')), lessThan(y(tester, find.text('NO DATE'))));
      expect(y(tester, find.text('NO DATE')), lessThan(y(tester, find.text('Date removed'))));
      expect(find.text('Next week'), findsNothing);
    });

    testWidgets('All tab: the undated task is under No date, not Later', (tester) async {
      await pumpTasks(tester);
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(y(tester, find.text('LATER')), lessThan(y(tester, find.text('Next week'))));
      expect(y(tester, find.text('Next week')), lessThan(y(tester, find.text('NO DATE'))));
      expect(y(tester, find.text('NO DATE')), lessThan(y(tester, find.text('Date removed'))));
    });

    testWidgets('Arabic: بدون تاريخ', (tester) async {
      await pumpTasks(tester, locale: const Locale('ar'));
      expect(find.text('بدون تاريخ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
