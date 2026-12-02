import 'package:drift/drift.dart';

import 'sync_outbox_table.dart';

/// A change Firestore refused for good (permission-denied) — kept so the
/// person never loses it silently, after the family's cloud version was
/// restored on this phone. See `SyncEngine._recoverRejected` and
/// docs/security/P0-remediation-plan.md (phase E). Local only, never synced.
class SyncRejections extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get familyId => text()();
  IntColumn get entityType => intEnum<SyncEntityType>()();
  TextColumn get entityId => text()();

  /// The account that made the change.
  TextColumn get originUid => text().nullable()();

  /// This phone's version at the moment of the refusal (every queued edit
  /// included), as JSON of the fields it tried to upload. Null if the
  /// entity no longer existed locally.
  TextColumn get fieldsJson => text().nullable()();

  /// True when the family's cloud version replaced this phone's copy;
  /// false when there was none (a new item the cloud refused — it stays on
  /// this phone only).
  BoolColumn get cloudRestored => boolean()();

  TextColumn get errorCode => text()();
  DateTimeColumn get rejectedAt => dateTime()();

  /// Set when the person has dealt with it (dismissed, or saved it again
  /// as their own). Kept, not deleted, so it's never lost by accident.
  DateTimeColumn get resolvedAt => dateTime().nullable()();
}
