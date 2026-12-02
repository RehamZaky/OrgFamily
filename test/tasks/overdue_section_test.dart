import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/core/permissions/active_profile_provider.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/family_members_table.dart';
import 'package:org_family/data/local/tables/tasks_table.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/family/providers/family_providers.dart';
import 'package:org_family/features/tasks/screens/tasks_screen.dart';
import 'package:org_family/l10n/app_localizations.dart';

import '../fakes/fake_notification_service.dart';

/// The Overdue section on the Tasks screen: collapsed by default with its
/// count, the *Manage* menu's per-action counts, each action's flow, the
/// tabs, the visible scope, a Child's view and Arabic.
void main() {
  late AppDatabase db;
  late ProviderContainer container;

  final now = DateTime.now();
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  final lastWeek = DateTime(now.year, now.month, now.day - 7);
  final nextWeek = DateTime(now.year, now.month, now.day + 7);

  Future<void> task(String id, String title, {DateTime? due, TaskRecurrence rec = TaskRecurrence.none,
          String? assignee, String createdBy = 'm-owner'}) =>
      db.into(db.tasks).insert(TasksCompanion.insert(
            id: id,
            title: title,
            dueDate: Value(due),
            recurrence: Value(rec),
            assigneeId: Value(assignee),
            createdByMemberId: Value(createdBy),
          ));

  Future<void> setUpApp({FamilyRole role = FamilyRole.owner, String memberId = 'm-owner'}) async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(overrides: [
      databaseProvider.overrideWithValue(db),
      syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
      notificationServiceProvider.overrideWithValue(FakeNotificationService()),
      activeRoleProvider.overrideWithValue(role),
      actingMemberIdProvider.overrideWithValue(memberId),
    ]);
    for (final (id, r) in [('m-owner', FamilyRole.owner), ('m-child', FamilyRole.child)]) {
      await db.into(db.familyMembers).insert(
            FamilyMembersCompanion.insert(id: id, name: id, colorValue: 0, role: Value(r)),
          );
    }
    await task('pay', 'Pay the bills', due: yesterday);
    await task('errand', 'Old errand', due: lastWeek);
    await task('plants', 'Water the plants', due: yesterday, rec: TaskRecurrence.weekly);
    await task('undated', 'Someday thing');
    await task('later', 'Next week thing', due: nextWeek);
  }

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> pump(WidgetTester tester, {Locale? locale}) async {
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

  /// Lets the database work started by a tap finish, then the UI catch up.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  String countBadge(WidgetTester tester) =>
      (tester.widget<Text>(find.descendant(of: find.byKey(const Key('overdueCount')), matching: find.byType(Text))))
          .data!;

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('overdueManage')));
    await tester.pumpAndSettle();
  }

  String itemCount(WidgetTester tester, String key) => tester
      .widgetList<Text>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)))
      .last
      .data!;

  Future<Task> row(String id) => (db.select(db.tasks)..where((t) => t.id.equals(id))).getSingle();

  testWidgets('collapsed by default, with the count; tap to show and hide', (tester) async {
    await setUpApp();
    await pump(tester);
    expect(countBadge(tester), '3');
    expect(find.text('Pay the bills'), findsNothing);
    expect(find.text('Someday thing'), findsOneWidget);

    await tester.tap(find.byKey(const Key('overdueHeader')));
    await tester.pumpAndSettle();
    expect(find.text('Pay the bills'), findsOneWidget);
    expect(find.text('Old errand'), findsOneWidget);

    await tester.tap(find.byKey(const Key('overdueHeader')));
    await tester.pumpAndSettle();
    expect(find.text('Pay the bills'), findsNothing);
  });

  testWidgets('Manage: a count per action; Delete all last, after a divider', (tester) async {
    await setUpApp();
    await pump(tester);
    await openMenu(tester);
    expect(itemCount(tester, 'overdueRescheduleAll'), '3');
    expect(itemCount(tester, 'overdueRemoveDueDates'), '2', reason: 'the repeating task is excluded');
    expect(itemCount(tester, 'overdueDeleteAll'), '2');
    double y(String k) => tester.getTopLeft(find.byKey(Key(k))).dy;
    expect(y('overdueRescheduleAll') < y('overdueRemoveDueDates'), isTrue);
    expect(y('overdueRemoveDueDates') < y('overdueDeleteAll'), isTrue);
    expect(find.byType(PopupMenuDivider), findsOneWidget);
  });

  testWidgets('Remove due dates: confirm, then they stay in the list undated', (tester) async {
    await setUpApp();
    await pump(tester);
    await openMenu(tester);
    await tester.tap(find.byKey(const Key('overdueRemoveDueDates')));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 overdue tasks stay in your task list'), findsOneWidget);
    expect(find.textContaining('1 repeating task is kept'), findsOneWidget);

    await tester.tap(find.byKey(const Key('overdueConfirm')));
    await settle(tester);
    expect(find.text('2 tasks kept without a due date'), findsOneWidget);
    expect(countBadge(tester), '1');
    expect(find.text('Pay the bills'), findsOneWidget, reason: 'now an undated task on Today');
    expect((await tester.runAsync(() => row('pay')))!.dueDate, isNull);
  });

  testWidgets('Delete all: cancelling keeps everything; confirming deletes', (tester) async {
    await setUpApp();
    await pump(tester);
    await openMenu(tester);
    await tester.tap(find.byKey(const Key('overdueDeleteAll')));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 overdue tasks will be deleted'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect((await tester.runAsync(() => row('pay')))!.deletedAt, isNull);

    await openMenu(tester);
    await tester.tap(find.byKey(const Key('overdueDeleteAll')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('overdueConfirm')));
    await settle(tester);
    expect(find.text('2 tasks deleted'), findsOneWidget);
    expect((await tester.runAsync(() => row('pay')))!.deletedAt, isNotNull);
    expect((await tester.runAsync(() => row('plants')))!.deletedAt, isNull);
  });

  testWidgets('Reschedule all: tomorrow by default; the section empties', (tester) async {
    await setUpApp();
    await pump(tester);
    await openMenu(tester);
    await tester.tap(find.byKey(const Key('overdueRescheduleAll')));
    await tester.pumpAndSettle();
    expect(find.text('Move 3 overdue tasks to:'), findsOneWidget);
    await tester.tap(find.byKey(const Key('overdueConfirm')));
    await settle(tester);
    expect(find.text('3 tasks rescheduled'), findsOneWidget);
    expect(find.byKey(const Key('overdueHeader')), findsNothing);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    expect((await tester.runAsync(() => row('plants')))!.dueDate, tomorrow);
  });

  testWidgets('tabs: Upcoming has no Overdue section, All has it', (tester) async {
    await setUpApp();
    await pump(tester);
    await tester.tap(find.text('Upcoming'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('overdueHeader')), findsNothing);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(countBadge(tester), '3');
  });

  testWidgets('acts only on the overdue tasks in view (search)', (tester) async {
    await setUpApp();
    await pump(tester);
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'bills');
    await tester.pumpAndSettle();
    expect(countBadge(tester), '1');

    await openMenu(tester);
    await tester.tap(find.byKey(const Key('overdueDeleteAll')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('overdueConfirm')));
    await settle(tester);
    expect((await tester.runAsync(() => row('pay')))!.deletedAt, isNotNull);
    expect((await tester.runAsync(() => row('errand')))!.deletedAt, isNull);
  });

  testWidgets("a Child sees counts for their own tasks only", (tester) async {
    await setUpApp(role: FamilyRole.child, memberId: 'm-child');
    await tester.runAsync(() => task('kid', 'Homework', due: yesterday, assignee: 'm-child'));
    await pump(tester);
    expect(countBadge(tester), '4');
    await openMenu(tester);
    expect(itemCount(tester, 'overdueRescheduleAll'), '1');
    expect(itemCount(tester, 'overdueRemoveDueDates'), '1');
    expect(itemCount(tester, 'overdueDeleteAll'), '0');
    final delete = tester.widget<PopupMenuItem<Object?>>(find.byKey(const Key('overdueDeleteAll')));
    expect(delete.enabled, isFalse);
  });

  testWidgets('Arabic: right-to-left, translated, Arabic plural forms', (tester) async {
    await setUpApp();
    await pump(tester, locale: const Locale('ar'));
    expect(Directionality.of(tester.element(find.byKey(const Key('overdueHeader')))), TextDirection.rtl);
    await openMenu(tester);
    expect(find.text('إعادة جدولة الكل'), findsOneWidget);
    expect(find.text('حذف الكل'), findsOneWidget);
    await tester.tap(find.byKey(const Key('overdueRemoveDueDates')));
    await tester.pumpAndSettle();
    expect(find.textContaining('مهمتين متأخرتين'), findsOneWidget, reason: 'dual form for 2');
    expect(find.textContaining('مهمة متكررة واحدة'), findsOneWidget);
  });
}
