import 'package:drift/drift.dart';

/// Single-row table for family-level (not per-member) settings — today just
/// the photo shown in the home screen header, next to the individual
/// per-member photos already stored on [FamilyMembers].
class FamilyProfile extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get photoPath => text().nullable()();
  // A stable id for this family, generated once when the first
  // Owner/Adult member links a Firebase account (see
  // family_members_table.dart's `linkedUid`) — reused as the future
  // Firestore `families/{familyId}` document id, never regenerated.
  TextColumn get familyId => text().nullable()();
  // The linked Owner's Firebase uid specifically — set only once the
  // member who links has local `role == owner`, not just whoever links
  // first (an Adult can link before the Owner does). See
  // docs/architecture.md "Family identity and authentication".
  TextColumn get ownerUid => text().nullable()();
  // The uid that joined this family on *this device* by claiming an
  // invite (see `FamilyProfileRepository.recordJoin`/`markJoined`). Local
  // only, never synced. Together with [ownerUid] it decides which signed-in
  // account may sync: Firestore only admits the owner or an invite-joined
  // uid, so any other account on this device must not start sync at all.
  // See `activeSyncFamilyIdProvider` and docs/architecture.md "Family
  // invitations".
  TextColumn get joinedUid => text().nullable()();

  /// When the Owner removed this device's joined account from the family
  /// (Firestore refused it after it had joined). Local only, never synced.
  /// While set, this phone keeps the family's data as a read-only copy:
  /// sync is off and the app refuses changes (P0 decision, 2026-11-15).
  /// Cleared if the account joins again with a new invite.
  DateTimeColumn get removedAt => dateTime().nullable()();

  /// Comma-separated `SyncEntityType` names whose one-time initial
  /// reconciliation has completed. Per collection, so a collection that
  /// starts syncing after the family first linked (e.g. responsibilities)
  /// still gets its own first pass — uploading what was only local until
  /// then — without re-running (and risking resurrections in) collections
  /// that finished theirs long ago. Local-only, never synced.
  TextColumn get reconciledEntityTypes => text().nullable()();
  /// Firestore sync bookkeeping — see `tasks_table.dart`'s `updatedAt` doc
  /// comment. No `deletedAt`: this singleton row is never deleted, only
  /// ever upserted.
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  /// Set once, only after the one-time initial reconciliation pass has
  /// succeeded for *every* synced collection (not per-collection — see
  /// `docs/architecture.md` "Firestore sync"). Local-only, never synced to
  /// Firestore. Before this is set, a local row with no remote counterpart
  /// is genuine pre-cloud V1 data to push; after, "missing remotely" is
  /// never re-interpreted as "needs uploading" again, which is what stops
  /// a deleted row from being resurrected on a later reconnect.
  DateTimeColumn get initialCloudMigrationCompletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
