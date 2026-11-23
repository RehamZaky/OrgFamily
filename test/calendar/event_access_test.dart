import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/core/permissions/family_permissions.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/local/tables/events_table.dart';
import 'package:org_family/data/local/tables/family_members_table.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/repositories/event_repository.dart';
import 'package:org_family/data/sync/adapters/event_sync_adapter.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/calendar/domain/event_access.dart';
import 'package:org_family/features/calendar/screens/event_form_screen.dart';
import 'package:org_family/features/tasks/domain/task_access.dart';
import 'package:org_family/l10n/app_localizations.dart';

import '../fakes/fake_notification_service.dart';

/// Release audit finding D, events part (2026-11-23): an event records its
/// creating account; only that account or the Owner may change or delete
/// it; every member may view it. Mirrors firestore_rules_test/events.test.mjs.
void main() {
  const owner = TaskAccount(uid: 'owner-uid', isOwner: true);
  const adult = TaskAccount(uid: 'adult-uid', isOwner: false);
  const other = TaskAccount(uid: 'other-uid', isOwner: false);

  Event event({String? createdByUid}) => Event(
        id: 'e',
        title: 'E',
        startAt: DateTime(2026, 12, 1),
        category: EventCategory.other,
        createdAt: DateTime(2026),
        createdByUid: createdByUid,
        updatedAt: DateTime(2026),
      );

  group('accountMayChangeEvent', () {
    test('the creator and the Owner may; another adult may not', () {
      final e = event(createdByUid: 'adult-uid');
      expect(accountMayChangeEvent(e, adult), isTrue);
      expect(accountMayChangeEvent(e, owner), isTrue);
      expect(accountMayChangeEvent(e, other), isFalse);
    });

    test('an event with no recorded creator is the Owner\'s', () {
      final e = event();
      expect(accountMayChangeEvent(e, owner), isTrue);
      expect(accountMayChangeEvent(e, adult), isFalse);
    });

    test('a family that does not sync (no account): profile rules only', () {
      expect(accountMayChangeEvent(event(createdByUid: 'adult-uid'), null), isTrue);
      expect(accountMayChangeEvent(event(), null), isTrue);
    });
  });

  group('EventRepository', () {
    late AppDatabase db;
    TaskAccount? account;
    late EventRepository repo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      account = adult;
      repo = EventRepository(db, FakeNotificationService(), SyncEngine.inert(db), account: () => account);
    });
    tearDown(() => db.close());

    Future<Event> stored(String id) =>
        (db.select(db.events)..where((e) => e.id.equals(id))).getSingle();

    Future<void> add(String id) => repo.addEvent(id: id, title: 'Swim', startAt: DateTime(2026, 12, 1));

    test('records the creating account', () async {
      await add('e1');
      expect((await stored('e1')).createdByUid, 'adult-uid');
    });

    test('no account (family not syncing): no creator recorded', () async {
      account = null;
      await add('e1');
      expect((await stored('e1')).createdByUid, isNull);
    });

    test('the creator edits; the creator never changes, whatever the edit carries', () async {
      await add('e1');
      final e = await stored('e1');
      await repo.updateEvent(e.copyWith(title: 'Swim (moved)', createdByUid: const Value('someone-else')));
      final after = await stored('e1');
      expect(after.title, 'Swim (moved)');
      expect(after.createdByUid, 'adult-uid');
    });

    test('the Owner edits and deletes anyone\'s event; the creator stays', () async {
      await add('e1');
      account = owner;
      await repo.updateEvent((await stored('e1')).copyWith(title: 'By Owner'));
      expect((await stored('e1')).createdByUid, 'adult-uid');
      await repo.deleteEvent('e1');
      expect((await stored('e1')).deletedAt, isNotNull);
    });

    test('another adult can neither edit nor delete it', () async {
      await add('e1');
      account = other;
      final e = await stored('e1');
      await expectLater(repo.updateEvent(e.copyWith(title: 'Hijack')), throwsA(isA<FamilyPermissionException>()));
      await expectLater(repo.deleteEvent('e1', actingRole: FamilyRole.adult), throwsA(isA<FamilyPermissionException>()));
      final after = await stored('e1');
      expect(after.title, 'Swim');
      expect(after.deletedAt, isNull);
    });

    test('an event with no creator: only the Owner may change it', () async {
      account = null;
      await add('legacy');
      account = adult;
      await expectLater(repo.updateEvent((await stored('legacy')).copyWith(title: 'Mine')),
          throwsA(isA<FamilyPermissionException>()));
      account = owner;
      await repo.updateEvent((await stored('legacy')).copyWith(title: 'Kept'));
      expect((await stored('legacy')).title, 'Kept');
    });
  });

  group('EventSyncAdapter', () {
    test('uploads and applies createdByUid', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final adapter = EventSyncAdapter(db);
      await adapter.applyRemoteUpsert('e1', {
        'title': 'From cloud', 'startAt': DateTime(2026, 12, 1), 'category': 'other',
        'memberIds': <String>[], 'createdByUid': 'adult-uid',
      }, DateTime(2026, 11, 23));
      final row = await adapter.getLocalById('e1');
      expect(row!.event.createdByUid, 'adult-uid');
      expect(adapter.toFirestoreFields(row)['createdByUid'], 'adult-uid');
    });
  });

  group('event form', () {
    Future<ProviderContainer> open(WidgetTester tester, {required TaskAccount account, String? createdByUid}) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
        notificationServiceProvider.overrideWithValue(FakeNotificationService()),
        taskAccountProvider.overrideWithValue(account),
      ]);
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: EventFormScreen(existing: event(createdByUid: createdByUid)),
        ),
      ));
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('another adult sees why they cannot change it', (tester) async {
      await open(tester, account: other, createdByUid: 'adult-uid');
      expect(find.byKey(const Key('eventLockedNote')), findsOneWidget);
      expect(find.text("Only the event's creator or the Owner can change or delete this event."), findsOneWidget);
    });

    testWidgets('the creator and the Owner see no lock', (tester) async {
      await open(tester, account: adult, createdByUid: 'adult-uid');
      expect(find.byKey(const Key('eventLockedNote')), findsNothing);
      await open(tester, account: owner, createdByUid: 'adult-uid');
      expect(find.byKey(const Key('eventLockedNote')), findsNothing);
    });
  });
}
