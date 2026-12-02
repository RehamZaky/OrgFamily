import 'package:drift/drift.dart';

import 'sync_outbox_table.dart';

/// The cloud version (server `updatedAt`) of each synced item that this
/// phone last adopted — written whenever a cloud version is applied here,
/// including the read-back after this phone's own upload. Lets an upload
/// tell "someone else changed it since this phone last synced" from "this
/// phone's own previous upload", using server time only, so a phone whose
/// clock is off never discards its own edits. See
/// `SyncEngine._keepNewerCloudVersion`. Local only, never synced.
class SyncVersions extends Table {
  IntColumn get entityType => intEnum<SyncEntityType>()();
  TextColumn get entityId => text()();
  /// Microseconds since epoch, exactly as the server gave it — a
  /// date-time column would round to whole seconds and make the same
  /// version look older than itself.
  IntColumn get cloudUpdatedAtMicros => integer()();

  @override
  Set<Column> get primaryKey => {entityType, entityId};
}
