import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart' hide Expression;
import 'package:drift/drift.dart' hide Query;

import '../local/database.dart';
import '../local/tables/sync_outbox_table.dart';
import 'outbox_failure_policy.dart';
import 'sync_adapter.dart';

/// Drives Firestore sync for every registered [SyncAdapter] — see
/// `docs/architecture.md` "Firestore sync" for the full design this
/// implements: outbox-backed durable push, tombstone-aware last-write-wins
/// pull, and pending-write-aware merging.
///
/// Injected into repositories the same way `NotificationService` already
/// is — always non-null, internally a no-op whenever sync isn't active
/// (no family linked yet, or this platform doesn't support Firebase at
/// all), so call sites never need to null-check it.
class SyncEngine {
  SyncEngine(this._db, FirebaseFirestore firestore, List<SyncAdapter> adapters)
      : _firestore = firestore,
        _adapters = {for (final a in adapters) a.entityType: a};

  /// Told after every change pulled from Firestore is written locally
  /// (entity type, id) — e.g. so task reminders follow changes made on
  /// another phone. Must only *read* and react: never write back.
  void Function(SyncEntityType type, String id)? onRemoteApplied;

  /// [onRemoteApplied] runs here, outside any database transaction: what it
  /// starts outlives the transaction that applied the change, and inside
  /// that zone its later queries (and any queued behind them, such as a
  /// person's own save) would hit a closed transaction.
  final Zone _hookZone = Zone.current;

  Future<void> _applyRemote(SyncAdapter adapter, String id, Map<String, dynamic> data, DateTime updatedAt) async {
    await adapter.applyRemoteUpsert(id, data, updatedAt);
    await _rememberVersion(adapter.entityType, id, updatedAt);
    _hookZone.run(() => onRemoteApplied?.call(adapter.entityType, id));
  }

  /// The cloud version this phone has seen — see SyncVersions.
  Future<void> _rememberVersion(SyncEntityType type, String id, DateTime updatedAt) =>
      _db.into(_db.syncVersions).insertOnConflictUpdate(SyncVersionsCompanion.insert(
            entityType: type,
            entityId: id,
            cloudUpdatedAtMicros: updatedAt.microsecondsSinceEpoch,
          ));

  /// Whether [stored] holds the fields of [uploaded], ignoring the server's
  /// `updatedAt` — i.e. nobody else wrote between this upload and its
  /// read-back.
  static bool _sameFields(Map<String, dynamic> uploaded, Map<String, dynamic> stored) {
    // Dates come back as Timestamps: both sides as plain JSON first.
    String norm(Object? v) => jsonEncode(_jsonSafe(v is DateTime ? Timestamp.fromDate(v) : v));
    return uploaded.keys
        .where((k) => k != 'updatedAt')
        .every((k) => norm(uploaded[k]) == norm(stored[k]));
  }

  /// A permanently-inert engine — every method is a no-op. For a platform
  /// that never calls `Firebase.initializeApp` at all (desktop, see
  /// `lib/core/auth/auth_config.dart`'s `isFirebaseAuthSupportedPlatform`),
  /// so repositories can still take a non-null `SyncEngine` unconditionally
  /// without ever touching `FirebaseFirestore.instance` there.
  SyncEngine.inert(this._db)
      : _firestore = null,
        _adapters = const {};

  final AppDatabase _db;
  final FirebaseFirestore? _firestore;
  final Map<SyncEntityType, SyncAdapter> _adapters;
  final List<StreamSubscription> _subscriptions = [];
  String? _activeFamilyId;

  /// The verified member uid sync is running as — set by [start] together
  /// with [_activeFamilyId]. Only outbox rows this uid made drain on their
  /// own.
  String? _activeUid;

  /// Whoever is signed in right now, syncing or not — recorded as the
  /// origin of changes queued while sync is off. See [setSignedInUid].
  String? _signedInUid;

  /// Bumped by every [start] and [stop]. Async work captures it when it
  /// begins and bails once it changes — comparing only the family id isn't
  /// enough, since [start] can restart the *same* family under a different
  /// account, and a drain or activation still in flight for the previous
  /// account must not carry on (pushing that account's rows, or attaching
  /// a second set of listeners) once someone else is signed in.
  int _session = 0;

  Timer? _listenerRetryTimer;
  int _listenerRetryAttempt = 0;
  final _accessDenied = StreamController<void>.broadcast();
  final _rejectionsRecorded = StreamController<void>.broadcast();

  /// Fires each time a refused change has been preserved in
  /// `sync_rejections` and the family's cloud version restored — the app
  /// tells the person (see `_recoverRejected`).
  Stream<void> get rejectionsRecorded => _rejectionsRecorded.stream;

  // Reentrancy guard for [drainNow] — see its doc comment for why a plain
  // "already running, do nothing" early-return isn't safe here.
  bool _draining = false;
  bool _drainRequestedAgain = false;

  final _listenerErrorChanges = StreamController<String?>.broadcast();
  String? _listenerError;

  String? get activeFamilyId => _activeFamilyId;
  String? get activeUid => _activeUid;

  /// Fires whenever Firestore answers `permission-denied` to a listener or
  /// a push — the signal for the app to re-check this account's family
  /// membership (it may have been revoked) rather than keep trying.
  Stream<void> get accessDenied => _accessDenied.stream;

  /// Kept current by the app on every auth change, so changes made while
  /// sync is off still record who made them.
  void setSignedInUid(String? uid) => _signedInUid = uid;

  /// The error code (e.g. `permission-denied`) that stopped a live
  /// listener for the active family, or null while all are healthy.
  /// Firestore ends a listener's stream after an error, so this stays set
  /// until the next [start]/[stop] rather than clearing on its own.
  String? get listenerError => _listenerError;

  /// Emits whenever [listenerError] changes — for Settings' sync status.
  Stream<String?> get listenerErrorChanges => _listenerErrorChanges.stream;

  void _setListenerError(String? code) {
    if (_listenerError == code) return;
    _listenerError = code;
    _listenerErrorChanges.add(code);
  }

  /// A listener's `onError` — without one, every denied or failed
  /// listener surfaces as an unhandled async exception instead of a sync
  /// status the user can see.
  ///
  /// Firestore ends a listener's stream after an error, so this also tears
  /// the remaining listeners down and schedules all of them to reattach
  /// with backoff — a denial or transient fault must not leave live
  /// updates permanently stopped. (Plain connectivity loss never lands
  /// here: Firestore keeps listeners alive offline and resumes them
  /// itself.) A `permission-denied` additionally fires [accessDenied] so
  /// membership is re-verified; if it really was revoked, the app stops
  /// sync altogether and the pending retry is cancelled by [stop].
  void _onListenerError(Object error) {
    final code = error is FirebaseException ? error.code : 'unknown';
    _setListenerError(code);
    if (code == 'permission-denied') _accessDenied.add(null);
    final familyId = _activeFamilyId;
    if (familyId == null || _listenerRetryTimer != null) return;
    _cancelListeners();
    final session = _session;
    final delay = listenerRetryDelay(_listenerRetryAttempt++);
    _listenerRetryTimer = Timer(delay, () {
      _listenerRetryTimer = null;
      if (_session == session) _attachListeners(familyId);
    });
  }

  /// A snapshot arrived, so the listeners are healthy again.
  void _onListenerHealthy() {
    if (_listenerError == null) return;
    _listenerRetryAttempt = 0;
    _setListenerError(null);
  }

  /// Reattaches errored listeners right away instead of waiting out the
  /// backoff — for app resume, alongside [drainNow].
  void reconnectNow() {
    final familyId = _activeFamilyId;
    if (familyId == null || _listenerRetryTimer == null) return;
    _listenerRetryTimer!.cancel();
    _listenerRetryTimer = null;
    _attachListeners(familyId);
  }

  /// Begins syncing against [familyId]: runs the initial reconciliation
  /// pass if needed, drains the outbox, and only then attaches a live
  /// listener per registered adapter — deliberately in that order, not
  /// listeners-first, since a listener attached before this device's
  /// membership exists remotely (i.e. before the family doc itself has
  /// been pushed) gets permanently denied by Firestore's security rules
  /// rather than just waiting. Idempotent — calling again with the same
  /// [familyId] is a no-op; a different one restarts against it.
  ///
  /// May be called from inside a Drift transaction (`recordLink` does
  /// exactly that) — the async work is dispatched via `Zone.root.run` so
  /// it runs detached from that transaction's zone, since Drift routes
  /// `_db`'s queries to the transaction's own executor for anything
  /// launched inside its zone, even unawaited, and that executor is
  /// invalid the moment the transaction itself closes.
  ///
  /// [uid] must be an account the family admits (its owner or an
  /// invite-joined member) — see `cloudAccessProvider`.
  void start(String familyId, String uid) {
    if (_firestore == null) return;
    if (_activeFamilyId == familyId && _activeUid == uid) return;
    stop();
    _activeFamilyId = familyId;
    _activeUid = uid;
    _signedInUid = uid;
    final session = _session;
    Zone.root.run(() => unawaited(_activateSync(familyId, uid, session)));
  }

  Future<void> _activateSync(String familyId, String uid, int session) async {
    await _runInitialReconciliationIfNeeded(familyId, session);
    await drainNow();
    // A stop()/different start() may have run while the above awaited —
    // don't attach listeners for a session that's no longer the active one.
    if (_session != session) return;
    _attachListeners(familyId);
    await _writeMembershipIndex(familyId, uid);
  }

  void _attachListeners(String familyId) {
    for (final adapter in _adapters.values) {
      _listen(adapter, familyId);
    }
  }

  void _cancelListeners() {
    for (final sub in _subscriptions) {
      unawaited(sub.cancel());
    }
    _subscriptions.clear();
  }

  /// Records `users/{uid}.familyId` — how this account finds its family
  /// again from a new device without another invite (see
  /// `CloudMembershipRepository.findFamily`). Written only once sync is
  /// running, by which point the family doc exists and the rules can
  /// confirm the membership the record claims. Best-effort: a failure is
  /// simply retried the next time sync starts.
  Future<void> _writeMembershipIndex(String familyId, String uid) async {
    try {
      await _firestore!.collection('users').doc(uid).set({
        'familyId': familyId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  /// Detaches every listener and stops draining. Does not touch the
  /// outbox — queued rows stay put and resume once [start] is called again
  /// for the same family (see the "pause on sign-out" behavior in the
  /// Firestore sync plan).
  void stop() {
    _cancelListeners();
    _listenerRetryTimer?.cancel();
    _listenerRetryTimer = null;
    _listenerRetryAttempt = 0;
    _session++;
    _activeFamilyId = null;
    _activeUid = null;
    _setListenerError(null);
  }

  void _listen(SyncAdapter adapter, String familyId) {
    // Only ever called from start(), which already checked _firestore != null.
    if (adapter.isSingleton) {
      final sub = _firestore!
          .collection(adapter.collectionPath(familyId))
          .doc(familyId)
          .snapshots()
          .listen((doc) async {
        _onListenerHealthy();
        if (doc.metadata.hasPendingWrites) return;
        final data = doc.data();
        if (data == null) return;
        try {
          await _mergeIncoming(adapter, familyId, data);
        } catch (_) {
          // A singleton has nothing to "drop siblings" for, but stays
          // consistent with the collection branch below rather than
          // crashing the whole listener over one bad merge.
        }
      }, onError: _onListenerError);
      _subscriptions.add(sub);
      return;
    }
    final sub = _scoped(adapter, familyId).snapshots().listen((snapshot) async {
      _onListenerHealthy();
      for (final change in snapshot.docChanges) {
        // Our own optimistic write echoing back — the eventual
        // server-timestamp round-trip in _pushOne is the authoritative
        // comparison for this entity, not this (possibly racing) snapshot.
        if (change.doc.metadata.hasPendingWrites) continue;
        final data = change.doc.data();
        if (data == null) continue;
        try {
          await _mergeIncoming(adapter, change.doc.id, data);
        } catch (_) {
          // One malformed/unexpected remote document (e.g. a field this
          // build doesn't know how to decode) must not stop every sibling
          // change in the same snapshot batch from being applied — Firestore
          // only redelivers a doc when it changes again, so letting this
          // propagate could lose a legitimate sibling update indefinitely.
        }
      }
    }, onError: _onListenerError);
    _subscriptions.add(sub);
  }

  /// The part of [adapter]'s collection this device keeps in sync — all of
  /// it, unless the adapter is a [WindowedSyncAdapter].
  Query<Map<String, dynamic>> _scoped(SyncAdapter adapter, String familyId) {
    final collection = _firestore!.collection(adapter.collectionPath(familyId));
    return adapter is WindowedSyncAdapter
        ? (adapter as WindowedSyncAdapter).window(collection)
        : collection;
  }

  Future<void> _mergeIncoming(SyncAdapter adapter, String id, Map<String, dynamic> data) async {
    final remoteUpdatedAt = (data['updatedAt'] as Timestamp?)?.toDate();
    // Still resolving its server timestamp — the listener fires again once
    // the write is acknowledged, with a real value.
    if (remoteUpdatedAt == null) return;
    if (await _hasPendingLocalWrite(adapter.entityType, id)) return;
    final local = await adapter.getLocalById(id);
    if (local == null || remoteUpdatedAt.isAfter(adapter.updatedAtOf(local))) {
      await _applyRemote(adapter, id, data, remoteUpdatedAt);
    }
  }

  /// The one-time V1-data upload/download pass — see the Firestore sync
  /// plan's "One shared merge function" section for why this only ever
  /// runs once per family-link, gated by
  /// `FamilyProfile.initialCloudMigrationCompletedAt`, and why after that
  /// flag is set, "missing remotely" is never again treated as "needs
  /// uploading" (that's what stops a deleted row from resurrecting on a
  /// later reconnect). Only marks the flag once every adapter has
  /// succeeded — a failure partway through (e.g. offline mid-pass) leaves
  /// it unset so the next [start] retries the whole thing, rather than
  /// silently skipping whatever didn't finish.
  Future<void> _runInitialReconciliationIfNeeded(String familyId, int session) async {
    if (_firestore == null) return;
    final profile =
        await (_db.select(_db.familyProfile)..where((p) => p.id.equals(1))).getSingleOrNull();
    // Per collection (FamilyProfile.reconciledEntityTypes): a collection
    // that joins sync after the family first linked still gets its own
    // first pass, while collections that finished theirs are never
    // re-reconciled — "missing remotely" must not mean "upload me" again
    // for them, or deletions made elsewhere would resurrect.
    final recorded = profile?.reconciledEntityTypes;
    final done = recorded != null
        ? {...recorded.split(',').where((s) => s.isNotEmpty)}
        // Finished the old all-at-once first pass but has no per-collection
        // record: every collection that pass covered counts as done. Never
        // treat a missing record as "nothing reconciled" — that would
        // re-upload everything local and resurrect deletions.
        : profile?.initialCloudMigrationCompletedAt != null
            ? {...legacyReconciledEntityTypes}
            : <String>{};
    final pending = _adapters.values.where((a) => !done.contains(a.entityType.name)).toList();
    if (pending.isEmpty && profile?.initialCloudMigrationCompletedAt != null) return;
    try {
      for (final adapter in pending) {
        // A stop()/different start() may have run while a previous
        // adapter's pass awaited — bail out rather than keep reconciling
        // (and, worse, recording as reconciled) for a session that's no
        // longer the active one. Re-checked again right before each write
        // below, since the switch could just as easily have happened during
        // the adapter's own awaits.
        if (_session != session) return;
        await _reconcileAdapterFully(adapter, familyId);
        if (_session != session) return;
        done.add(adapter.entityType.name);
        await _db.into(_db.familyProfile).insertOnConflictUpdate(
              FamilyProfileCompanion.insert(
                id: const Value(1),
                reconciledEntityTypes: Value(done.join(',')),
              ),
            );
      }
      if (_session != session) return;
      if (profile?.initialCloudMigrationCompletedAt == null) {
        await _db.into(_db.familyProfile).insertOnConflictUpdate(
              FamilyProfileCompanion.insert(
                id: const Value(1),
                initialCloudMigrationCompletedAt: Value(DateTime.now()),
              ),
            );
      }
    } catch (_) {
      // Whatever didn't finish stays unrecorded — retried the next time
      // start() runs.
    }
  }

  Future<void> _reconcileAdapterFully(SyncAdapter adapter, String familyId) async {
    if (adapter.isSingleton) {
      await _reconcileSingleton(adapter, familyId);
      return;
    }
    final localIds = await adapter.allLocalIds(familyId);
    final remoteSnap = await _scoped(adapter, familyId).get();
    final remoteDocs = {for (final d in remoteSnap.docs) d.id: d.data()};
    // Changes awaiting a member's review stay held: reconciling a
    // collection for the first time (e.g. one a newer version added) must
    // not upload them behind the review's back.
    final uid = _activeUid;
    final held = uid == null
        ? const <String>{}
        : {
            for (final o in await (_db.select(_db.syncOutbox)
                  ..where((o) =>
                      _needsReview(o, familyId, uid) & o.entityType.equalsValue(adapter.entityType)))
                .get())
              o.entityId,
          };

    for (final id in localIds) {
      final remote = remoteDocs.remove(id);
      if (remote == null) {
        if (held.contains(id)) continue;
        // Genuinely never uploaded (this only runs pre-flag) — push it.
        final local = await adapter.getLocalById(id);
        if (local == null) continue;
        final data = Map<String, dynamic>.from(adapter.toFirestoreFields(local));
        data['updatedAt'] = FieldValue.serverTimestamp();
        final upload = _firestore!.collection(adapter.collectionPath(familyId)).doc(id).set(data);
        if (adapter is WindowedSyncAdapter) {
          // A history entry the rules refuse (e.g. about something never
          // uploaded) is skipped, not allowed to fail — and so endlessly
          // retry — the whole collection's reconciliation.
          try {
            await upload;
          } on FirebaseException catch (e) {
            if (e.code != 'permission-denied') rethrow;
          }
        } else {
          await upload;
        }
        continue;
      }
      final remoteUpdatedAt = (remote['updatedAt'] as Timestamp?)?.toDate();
      if (remoteUpdatedAt == null) continue;
      final local = await adapter.getLocalById(id);
      if (local == null || remoteUpdatedAt.isAfter(adapter.updatedAtOf(local))) {
        await _applyRemote(adapter, id, remote, remoteUpdatedAt);
      }
    }
    // Whatever's left has no local counterpart — pull it.
    for (final entry in remoteDocs.entries) {
      final remoteUpdatedAt = (entry.value['updatedAt'] as Timestamp?)?.toDate();
      if (remoteUpdatedAt == null) continue;
      await _applyRemote(adapter, entry.key, entry.value, remoteUpdatedAt);
    }
  }

  /// [_reconcileAdapterFully]'s counterpart for a singleton — a direct
  /// `.doc()` get instead of an unconstrained collection query, for the
  /// same reason [SyncAdapter.isSingleton]'s doc comment explains.
  Future<void> _reconcileSingleton(SyncAdapter adapter, String familyId) async {
    final docRef = _firestore!.collection(adapter.collectionPath(familyId)).doc(familyId);
    final remote = (await docRef.get()).data();
    if (remote == null) {
      final local = await adapter.getLocalById(familyId);
      if (local == null) return;
      final data = Map<String, dynamic>.from(adapter.toFirestoreFields(local));
      data['updatedAt'] = FieldValue.serverTimestamp();
      await docRef.set(data);
      return;
    }
    final remoteUpdatedAt = (remote['updatedAt'] as Timestamp?)?.toDate();
    if (remoteUpdatedAt == null) return;
    // A local edit still waiting to upload (e.g. made offline) wins — it
    // goes up with the next drain, never overwritten by the cloud copy.
    if (await _hasPendingLocalWrite(adapter.entityType, familyId)) return;
    final local = await adapter.getLocalById(familyId);
    if (local == null || remoteUpdatedAt.isAfter(adapter.updatedAtOf(local))) {
      await _applyRemote(adapter, familyId, remote, remoteUpdatedAt);
    }
  }

  /// True if [entityId] has *any* outbox row at all, `failed` included —
  /// not just `pending`/`retrying`. A `failed` local write is still a real
  /// local edit nobody's resolved yet; if this returned false for it, an
  /// incoming remote change would look "safe" to apply over it in
  /// [_mergeIncoming], silently discarding that edit before the user ever
  /// gets a chance to retry it. Blocking the merge instead leaves the
  /// local edit in place — visibly stuck (Settings' "Cloud sync" card
  /// shows it) rather than silently gone — until the user retries and
  /// either it wins for real, or a subsequent legitimate remote update
  /// arrives and there's no longer a failed row to block it.
  Future<bool> _hasPendingLocalWrite(SyncEntityType type, String entityId) async {
    final rows = await (_db.select(_db.syncOutbox)
          ..where((o) => o.entityType.equalsValue(type) & o.entityId.equals(entityId))
          ..limit(1))
        .get();
    return rows.isNotEmpty;
  }

  /// Queues [entityId] to be pushed — call from inside the same
  /// `AppDatabase.transaction()` block as the entity write it describes,
  /// so the two commit atomically (see the Firestore sync plan's
  /// "Durability" section for why).
  ///
  /// While syncing, the row is queued under the syncing account and
  /// drained right away. While *not* syncing but the family is already in
  /// the cloud (signed out, or signed in as an account the family hasn't
  /// admitted), the change is still recorded — as [SyncOutboxStatus.held],
  /// with whoever was signed in as its origin — so it's never silently
  /// lost, but also never uploaded until a member reviews it (see
  /// [uploadHeld]/[discardHeld]). A no-op only when there's no cloud family
  /// to sync to yet: before the first link, the initial reconciliation
  /// pass uploads every local row anyway.
  ///
  /// The follow-up drain is dispatched via `Zone.root.run`, the same
  /// escape [start] uses and for the same reason — this is always called
  /// from inside the caller's transaction, and an unawaited continuation
  /// launched inside that zone would otherwise try to keep using the
  /// transaction's executor after Drift has already closed it.
  Future<void> enqueueUpsert({
    required AppDatabase db,
    required SyncEntityType type,
    required String entityId,
  }) async {
    if (_firestore == null) return;
    final activeFamilyId = _activeFamilyId;
    var familyId = activeFamilyId;
    if (familyId == null) {
      final profile =
          await (db.select(db.familyProfile)..where((p) => p.id.equals(1))).getSingleOrNull();
      if (profile?.familyId == null || profile?.initialCloudMigrationCompletedAt == null) {
        return;
      }
      familyId = profile!.familyId!;
    }
    final syncing = activeFamilyId != null;
    await db.into(db.syncOutbox).insert(
          SyncOutboxCompanion.insert(
            familyId: familyId,
            entityType: type,
            entityId: entityId,
            operation: SyncOperation.upsert,
            status: Value(syncing ? SyncOutboxStatus.pending : SyncOutboxStatus.held),
            originUid: Value(syncing ? _activeUid : _signedInUid),
          ),
        );
    if (syncing) Zone.root.run(() => unawaited(drainNow()));
  }

  /// Rows of the active family that only drain once a member decides to:
  /// [SyncOutboxStatus.held] ones, plus any queued under a different
  /// account than the one syncing now (e.g. the owner's unsent changes on
  /// a shared phone, after someone else signs in). Signing in never makes
  /// another account's changes upload on its own.
  ///
  /// Except another account's family-settings change: only the Owner may
  /// write those (firestore.rules), so offering it to whoever's signed in
  /// now could only fail it for good ("upload") or lose it ("keep on this
  /// phone"). It stays queued, untouched, under the account that made it —
  /// and uploads once that account syncs again.
  Expression<bool> _needsReview($SyncOutboxTable o, String familyId, String uid) =>
      o.familyId.equals(familyId) &
      (o.status.equalsValue(SyncOutboxStatus.held) |
          o.originUid.isNull() |
          o.originUid.equals(uid).not()) &
      _isOtherAccountsSettingsChange(o, uid).not();

  static Expression<bool> _isOtherAccountsSettingsChange($SyncOutboxTable o, String uid) =>
      o.entityType.equalsValue(SyncEntityType.familySettings) &
      o.originUid.isNotNull() &
      o.originUid.equals(uid).not();

  /// Compares each entity awaiting review with its live Firestore version,
  /// so the member decides with the conflicts in view. Needed because an
  /// upload is a plain `.set()` — it would overwrite a newer cloud version,
  /// and a held change can be days old. Reads from the server, never the
  /// cache: throws if Firestore can't be reached, so a stale answer is
  /// never presented as "safe to upload".
  ///
  /// Activity entries are never listed on their own: each describes a
  /// change to some entity, and [resolveReview] applies that entity's
  /// decision to it too — uploading a held task uploads "Kareem added …"
  /// with it; keeping it on the phone keeps the entry local as well.
  Future<List<ReviewItem>> inspectReview() async {
    final familyId = _activeFamilyId;
    final uid = _activeUid;
    if (familyId == null || uid == null) return const [];
    final rows = await (_db.select(_db.syncOutbox)
          ..where((o) => _needsReview(o, familyId, uid))
          ..orderBy([(o) => OrderingTerm.asc(o.createdAt)]))
        .get();
    final seen = <(SyncEntityType, String)>{};
    final items = <ReviewItem>[];
    for (final row in rows) {
      if (row.entityType == SyncEntityType.activity) continue;
      if (!seen.add((row.entityType, row.entityId))) continue;
      final adapter = _adapters[row.entityType];
      if (adapter == null) continue;
      final local = await adapter.getLocalById(row.entityId);
      final remote = await _firestore!
          .collection(adapter.collectionPath(familyId))
          .doc(row.entityId)
          .get(const GetOptions(source: Source.server));
      final remoteUpdatedAt = (remote.data()?['updatedAt'] as Timestamp?)?.toDate();
      final localUpdatedAt = local == null ? null : adapter.updatedAtOf(local);
      items.add(ReviewItem(
        type: row.entityType,
        entityId: row.entityId,
        localUpdatedAt: localUpdatedAt,
        remoteUpdatedAt: remoteUpdatedAt,
        state: compareForReview(localUpdatedAt: localUpdatedAt, remoteUpdatedAt: remoteUpdatedAt),
      ));
    }
    return items;
  }

  /// Applies the member's per-entity decisions from [inspectReview]:
  /// - [ReviewChoice.upload]: the member takes the change on as their own;
  ///   it drains like any other (overwriting the cloud version).
  /// - [ReviewChoice.useCloud]: the cloud version replaces this phone's
  ///   copy, and the change is dropped.
  /// - [ReviewChoice.phoneOnly]: the change is dropped from the queue; the
  ///   edit stays on this phone but never uploads.
  ///
  /// Entities not in [choices] are left awaiting review. Returns once every
  /// decision is applied, reporting each via [onProgress] — the uploads
  /// themselves then carry on in the background like any other drain
  /// (shown in Settings' Cloud sync card), rather than holding the caller
  /// until every push has round-tripped.
  Future<void> resolveReview(
    Map<(SyncEntityType, String), ReviewChoice> choices, {
    void Function(int done, int total)? onProgress,
  }) async {
    final familyId = _activeFamilyId;
    final uid = _activeUid;
    if (familyId == null || uid == null) return;
    var done = 0;
    onProgress?.call(done, choices.length);
    for (final MapEntry(key: (type, entityId), value: choice) in choices.entries) {
      // The entity's own outbox rows, plus those of the activity entries
      // describing changes to it (see [inspectReview]).
      final activityIds = await (_db.selectOnly(_db.familyActivities)
            ..addColumns([_db.familyActivities.id])
            ..where(_db.familyActivities.entityType.equals(type.name) &
                _db.familyActivities.entityId.equals(entityId)))
          .map((r) => r.read(_db.familyActivities.id)!)
          .get();
      Expression<bool> rowsOf($SyncOutboxTable o) =>
          _needsReview(o, familyId, uid) &
          ((o.entityType.equalsValue(type) & o.entityId.equals(entityId)) |
              (o.entityType.equalsValue(SyncEntityType.activity) & o.entityId.isIn(activityIds)));
      // Only the entries that were themselves awaiting review — not this
      // account's own entries about the same entity, which are queued
      // normally and must be left alone.
      final heldActivityIds = await (_db.select(_db.syncOutbox)
            ..where((o) => rowsOf(o) & o.entityType.equalsValue(SyncEntityType.activity)))
          .map((o) => o.entityId)
          .get();
      switch (choice) {
        case ReviewChoice.upload:
          // The member saw the cloud version and chose to replace it: that
          // version is remembered as seen, so the upload check
          // (_keepNewerCloudVersion) doesn't keep the version they replaced
          // — even on a phone whose clock is behind the server's.
          final adapter = _adapters[type];
          final local = adapter == null ? null : await adapter.getLocalById(entityId);
          if (adapter != null && local != null) {
            final seen = await _firestore!
                .collection(adapter.collectionPath(familyId))
                .doc(entityId)
                .get(const GetOptions(source: Source.server));
            final seenAt = (seen.data()?['updatedAt'] as Timestamp?)?.toDate();
            if (seenAt != null) await _rememberVersion(type, entityId, seenAt);
            await adapter.applyRemoteUpsert(entityId, adapter.toFirestoreFields(local), DateTime.now());
          }
          await (_db.update(_db.syncOutbox)..where(rowsOf)).write(
            SyncOutboxCompanion(
              status: const Value(SyncOutboxStatus.pending),
              originUid: Value(uid),
              attemptCount: const Value(0),
              nextRetryAt: const Value(null),
            ),
          );
          // firestore.rules accept an entry only from the account it names,
          // on behalf of that account's own member or an account-less one.
          // Held entries — made under another account, or signed out — are
          // fixed up to match: credited to the account taking them on, and
          // an adult linked to someone else becomes "not known" rather than
          // getting the entry rejected for good.
          final held = await (_db.select(_db.familyActivities)
                ..where((a) => a.id.isIn(heldActivityIds) & a.occurredAt.isNull()))
              .get();
          for (final entry in held) {
            final member = entry.actorMemberId == null
                ? null
                : await (_db.select(_db.familyMembers)
                      ..where((m) => m.id.equals(entry.actorMemberId!)))
                    .getSingleOrNull();
            final keepMember = member == null || member.linkedUid == null || member.linkedUid == uid;
            await (_db.update(_db.familyActivities)..where((a) => a.id.equals(entry.id))).write(
              FamilyActivitiesCompanion(
                actorUid: Value(entry.actorUid == null ? null : uid),
                actorMemberId: Value(keepMember ? entry.actorMemberId : null),
              ),
            );
          }
        case ReviewChoice.useCloud:
          final adapter = _adapters[type];
          if (adapter == null) break;
          final remote = await _firestore!
              .collection(adapter.collectionPath(familyId))
              .doc(entityId)
              .get(const GetOptions(source: Source.server));
          final data = remote.data();
          final remoteUpdatedAt = (data?['updatedAt'] as Timestamp?)?.toDate();
          if (data != null && remoteUpdatedAt != null) {
            await _applyRemote(adapter, entityId, data, remoteUpdatedAt);
          }
          await (_db.delete(_db.syncOutbox)..where(rowsOf)).go();
          // The held change was replaced by the cloud's version, so the held
          // entries describing it go too.
          await (_db.delete(_db.familyActivities)
                ..where((a) => a.id.isIn(heldActivityIds) & a.occurredAt.isNull()))
              .go();
        case ReviewChoice.phoneOnly:
          await (_db.delete(_db.syncOutbox)..where(rowsOf)).go();
      }
      onProgress?.call(++done, choices.length);
    }
    unawaited(drainNow());
  }

  /// "Keep all on this phone": drops every change awaiting review from the
  /// queue. The edits stay in the local database; they just won't upload.
  /// Needs no cloud check, so it works offline too.
  Future<void> discardHeld() async {
    final familyId = _activeFamilyId;
    final uid = _activeUid;
    if (familyId == null || uid == null) return;
    await (_db.delete(_db.syncOutbox)..where((o) => _needsReview(o, familyId, uid))).go();
  }

  /// The manual "Retry" action for the Settings sync status row: `failed`
  /// rows are deliberately excluded from [drainNow]'s automatic sweep (see
  /// "Outbox failure policy" in the Firestore sync plan — they're not
  /// retried forever), so a user-initiated retry has to explicitly put
  /// them back in the running by resetting their status before draining.
  Future<void> retryFailed() async {
    final familyId = _activeFamilyId;
    final uid = _activeUid;
    if (familyId == null || uid == null) return;
    await (_db.update(_db.syncOutbox)
          ..where((o) =>
              o.familyId.equals(familyId) &
              o.originUid.equals(uid) &
              o.status.equalsValue(SyncOutboxStatus.failed)))
        .write(const SyncOutboxCompanion(
      status: Value(SyncOutboxStatus.pending),
      attemptCount: Value(0),
      nextRetryAt: Value(null),
    ));
    await drainNow();
  }

  /// Attempts to push every due outbox row for the active family — call on
  /// boot, on reconnect, and (via [enqueueUpsert]) right after a write, for
  /// the common fast path. Safe to call anytime; a no-op if sync isn't
  /// active or nothing is due yet.
  ///
  /// [start]'s own await and [enqueueUpsert]'s post-write kick can easily
  /// overlap — e.g. a write lands right as `start()` is draining the
  /// backlog. Two overlapping drains would both read the same "due" rows
  /// before either's [_pushOne] removes them, race each other's push of
  /// the same entity, and (since whichever `.set()` reaches the server
  /// last wins, regardless of which local snapshot was actually newer)
  /// can let a staler write clobber a fresher one in Firestore. Only one
  /// drain pass runs at a time; a call that arrives mid-drain doesn't
  /// start a second one but isn't dropped either — it schedules exactly
  /// one more pass right after the current one finishes, so whatever
  /// became due while draining still gets picked up promptly rather than
  /// waiting for some later trigger.
  Future<void> drainNow() async {
    if (_draining) {
      _drainRequestedAgain = true;
      return;
    }
    _draining = true;
    try {
      do {
        _drainRequestedAgain = false;
        await _drainOnce();
      } while (_drainRequestedAgain);
    } finally {
      _draining = false;
    }
  }

  Future<void> _drainOnce() async {
    final familyId = _activeFamilyId;
    final uid = _activeUid;
    final session = _session;
    if (familyId == null || uid == null) return;
    final now = DateTime.now();
    final rows = await (_db.select(_db.syncOutbox)
          ..where((o) =>
              o.familyId.equals(familyId) &
              o.originUid.equals(uid) &
              o.status.isInValues([
                SyncOutboxStatus.pending,
                SyncOutboxStatus.retrying,
                SyncOutboxStatus.rejected,
              ]) &
              (o.nextRetryAt.isNull() | o.nextRetryAt.isSmallerOrEqualValue(now)))
          ..orderBy([(o) => OrderingTerm.asc(o.id)]))
        .get();
    for (final row in rows) {
      // A refusal earlier in this pass may already have taken this row
      // with it (every queued change to the same entity is preserved and
      // dropped together) — never push a row that's gone.
      final current = await (_db.select(_db.syncOutbox)..where((o) => o.id.equals(row.id)))
          .getSingleOrNull();
      if (current == null) continue;
      if (current.status == SyncOutboxStatus.rejected) {
        // Never pushed again; only its recovery (a read) is retried.
        if (_session != session) return;
        await _recoverRejected(current);
        continue;
      }
      // Mirrors _runInitialReconciliationIfNeeded's per-adapter guard — a
      // sign-out, account switch or family switch mid-drain must stop this
      // loop from pushing the previous session's backlog under whoever is
      // signed in now, rather than only checking once before the whole
      // batch was read.
      if (_session != session) return;
      if (row.entityType == SyncEntityType.activity && await _activityWaiting(row)) continue;
      await _pushOne(row);
    }
  }

  /// Whether an activity entry must wait for the change it describes (or
  /// its acting member) to upload first: firestore.rules only accept an
  /// entry about an entity that exists in the cloud. Queue order already
  /// puts the change first (same transaction, lower id); this covers the
  /// change failing or retrying — the entry then stays queued, untouched,
  /// and goes on a later drain instead of being rejected for good.
  Future<bool> _activityWaiting(SyncOutboxData row) async {
    final entry = await (_db.select(_db.familyActivities)
          ..where((a) => a.id.equals(row.entityId)))
        .getSingleOrNull();
    if (entry == null) return false;
    final entityType = SyncEntityType.values.asNameMap()[entry.entityType];
    // Only changes queued *before* the entry: once those have uploaded the
    // entity exists in the cloud, whatever later edits are still queued.
    Expression<bool> queued(SyncEntityType type, String id) =>
        _db.syncOutbox.id.isSmallerThanValue(row.id) &
        _db.syncOutbox.familyId.equals(row.familyId) &
        _db.syncOutbox.entityType.equalsValue(type) &
        _db.syncOutbox.entityId.equals(id);
    final deps = [
      if (entityType != null) queued(entityType, entry.entityId),
      if (entry.actorMemberId != null) queued(SyncEntityType.familyMember, entry.actorMemberId!),
    ];
    if (deps.isEmpty) return false;
    final waiting = await (_db.selectOnly(_db.syncOutbox)
          ..addColumns([_db.syncOutbox.id])
          ..where(deps.reduce((a, b) => a | b))
          ..limit(1))
        .get();
    return waiting.isNotEmpty;
  }

  Future<void> _pushOne(SyncOutboxData row) async {
    final adapter = _adapters[row.entityType];
    if (adapter == null) {
      await _removeOutboxRow(row.id);
      return;
    }
    try {
      final local = await adapter.getLocalById(row.entityId);
      if (local == null) {
        // Nothing to push anymore (shouldn't normally happen — deletes are
        // soft — but never block the queue on it).
        await _removeOutboxRow(row.id);
        return;
      }
      final docRef = _firestore!.collection(adapter.collectionPath(row.familyId)).doc(row.entityId);
      // An entry is written once (firestore.rules refuse any change to
      // it). Not having its server time yet can mean an earlier attempt
      // landed but its read-back didn't, or — for a once-only entry with a
      // deterministic id — another phone recorded it first: either way,
      // take the stored one.
      if (local is FamilyActivity && local.occurredAt == null && await _adoptStored(adapter, row)) {
        return;
      }
      // An upload is stamped with the server's time, so it always looks
      // newest. A change that waited on this phone (offline, signed out,
      // another account signed in) must not overwrite a newer change
      // another phone made meanwhile — e.g. Haitham ticks a chore at 07:31,
      // Kareem's phone uploads its older copy at 07:44 and unticks it.
      // Whoever changed it last wins, not whoever uploaded last.
      // Activity entries are write-once and never conflict.
      if (local is! FamilyActivity && await _keepNewerCloudVersion(adapter, row, local, docRef)) {
        return;
      }
      // Uploads what the phone holds now, not what it held before the check
      // above: a cloud version adopted meanwhile must not be overwritten
      // with the copy read earlier.
      final current = local is FamilyActivity ? local : await adapter.getLocalById(row.entityId) ?? local;
      final data = Map<String, dynamic>.from(adapter.toFirestoreFields(current));
      data['updatedAt'] = FieldValue.serverTimestamp();
      // Only ever reached via drainNow(), which only ever runs once
      // _activeFamilyId is set — which start() only does after confirming
      // _firestore != null.
      await docRef.set(data);
      final snap = await docRef.get();
      final resolved = snap.data();
      final resolvedUpdatedAt = (resolved?['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now();
      // Reconcile the local row's updatedAt to the server-assigned instant
      // (see the plan's "Conflict timestamps" section) via the same code
      // path a genuine remote change would use.
      //
      // Unless the entity changed again locally while this push was in
      // flight (another outbox row for it): applying the read-back then
      // would overwrite that newer change — e.g. undo a delete made right
      // after an add, which the next push would then upload as undeleted.
      // That row's own push brings the server time in instead. Checked and
      // applied in one transaction, so a local write can't land between.
      // The version is still remembered as this phone's own (when the cloud
      // holds exactly what was uploaded), or that push would take it for
      // another phone's newer change and drop the newer edit.
      await _db.transaction(() async {
        final changedSince = await (_db.select(_db.syncOutbox)
              ..where((o) =>
                  o.entityType.equalsValue(row.entityType) &
                  o.entityId.equals(row.entityId) &
                  o.id.equals(row.id).not())
              ..limit(1))
            .get();
        if (changedSince.isEmpty) {
          await _applyRemote(adapter, row.entityId, resolved ?? data, resolvedUpdatedAt);
        } else if (resolved != null && resolved['updatedAt'] is Timestamp && _sameFields(data, resolved)) {
          await _rememberVersion(row.entityType, row.entityId, resolvedUpdatedAt);
        }
        await _removeOutboxRow(row.id);
      });
    } catch (e) {
      // Two phones uploading the same once-only entry at the same moment:
      // the second write lands on an existing entry, which the rules
      // refuse — adopt the first phone's instead of failing for good.
      if (row.entityType == SyncEntityType.activity &&
          e is FirebaseException &&
          e.code == 'permission-denied') {
        try {
          if (await _adoptStored(adapter, row)) return;
        } catch (_) {}
        // An entry the cloud won't take (e.g. about a change it refused):
        // it describes a change, it isn't one, so it's dropped rather than
        // left failing. The person's change itself is handled below.
        _accessDenied.add(null);
        await _db.transaction(() async {
          await _removeOutboxRow(row.id);
          await (_db.delete(_db.familyActivities)
                ..where((a) => a.id.equals(row.entityId) & a.occurredAt.isNull()))
              .go();
        });
        return;
      }
      if (e is FirebaseException && e.code == 'permission-denied') {
        // Refused for good while (as far as this phone knows) still a
        // member: never pushed again. Re-checking membership runs in
        // parallel (accessDenied) — if the account was removed, the
        // recovery read below is refused too and nothing is touched.
        _accessDenied.add(null);
        await (_db.update(_db.syncOutbox)..where((o) => o.id.equals(row.id))).write(
          SyncOutboxCompanion(
            status: const Value(SyncOutboxStatus.rejected),
            attemptCount: Value(row.attemptCount + 1),
            nextRetryAt: const Value(null),
            lastErrorCode: Value(e.code),
            lastErrorMessage: Value(e.toString()),
            lastAttemptAt: Value(DateTime.now()),
          ),
        );
        await _recoverRejected(row);
        return;
      }
      await _recordFailure(row, e);
    }
  }

  /// Finishes a refused change ([SyncOutboxStatus.rejected]) without ever
  /// writing to the cloud:
  /// 1. reads the family's current cloud version from the server — if
  ///    that's refused too (the account was removed) or impossible
  ///    (offline), nothing changes and a later drain tries again;
  /// 2. in one transaction: preserves this phone's version — every queued
  ///    edit to the entity by the same account included — in
  ///    `sync_rejections`, drops those queued edits (and the unsent
  ///    activity entries describing them), and puts the cloud version back
  ///    on this phone. Only ever the version the server holds now, so a
  ///    newer edit made elsewhere is never overwritten. If the cloud has no
  ///    version at all (a new item it refused), the phone's copy stays,
  ///    local only.
  Future<void> _recoverRejected(SyncOutboxData row) async {
    final adapter = _adapters[row.entityType];
    if (adapter == null || _firestore == null) return;
    Map<String, dynamic>? stored;
    DateTime? storedUpdatedAt;
    try {
      final snap = await _firestore
          .collection(adapter.collectionPath(row.familyId))
          .doc(row.entityId)
          .get(const GetOptions(source: Source.server));
      stored = snap.data();
      storedUpdatedAt = (stored?['updatedAt'] as Timestamp?)?.toDate();
    } catch (_) {
      return;
    }
    var recorded = false;
    // All or nothing: if anything here fails, the transaction rolls back,
    // the change stays `rejected` exactly as it was, and a later drain
    // tries the recovery again — it never stops the rest of the queue.
    try {
      await _db.transaction(() async {
      Expression<bool> sameChange($SyncOutboxTable o) =>
          o.familyId.equals(row.familyId) &
          o.entityType.equalsValue(row.entityType) &
          o.entityId.equals(row.entityId) &
          (row.originUid == null ? o.originUid.isNull() : o.originUid.equals(row.originUid!));
      final queued = await (_db.select(_db.syncOutbox)..where(sameChange)).get();
      if (!queued.any((q) => q.id == row.id)) return; // already recovered
      final local = await adapter.getLocalById(row.entityId);
      await _db.into(_db.syncRejections).insert(SyncRejectionsCompanion.insert(
            familyId: row.familyId,
            entityType: row.entityType,
            entityId: row.entityId,
            originUid: Value(row.originUid),
            fieldsJson: Value(local == null ? null : jsonEncode(_jsonSafe(adapter.toFirestoreFields(local)))),
            cloudRestored: stored != null && storedUpdatedAt != null,
            errorCode: row.lastErrorCode ?? 'permission-denied',
            rejectedAt: DateTime.now(),
          ));
      await (_db.delete(_db.syncOutbox)..where(sameChange)).go();
      // Unsent entries describing the refused change ("Haitham renamed …")
      // must not upload as if it had happened.
      final entries = await (_db.select(_db.familyActivities)
            ..where((a) =>
                a.entityType.equals(row.entityType.name) &
                a.entityId.equals(row.entityId) &
                a.occurredAt.isNull()))
          .map((a) => a.id)
          .get();
      if (entries.isNotEmpty) {
        await (_db.delete(_db.syncOutbox)
              ..where((o) =>
                  o.familyId.equals(row.familyId) &
                  o.entityType.equalsValue(SyncEntityType.activity) &
                  o.entityId.isIn(entries)))
            .go();
        await (_db.delete(_db.familyActivities)..where((a) => a.id.isIn(entries))).go();
      }
      if (stored != null && storedUpdatedAt != null) {
        // Through the hook, so reminders follow the restored version.
        await _applyRemote(adapter, row.entityId, stored, storedUpdatedAt);
      }
      recorded = true;
      });
    } catch (_) {
      return;
    }
    if (recorded) _rejectionsRecorded.add(null);
  }

  /// Firestore field values as plain JSON (dates as ISO-8601 strings).
  static Object? _jsonSafe(Object? v) => switch (v) {
        null || String() || num() || bool() => v,
        DateTime() => v.toIso8601String(),
        Timestamp() => v.toDate().toIso8601String(),
        Map() => {for (final e in v.entries) '${e.key}': _jsonSafe(e.value)},
        Iterable() => v.map(_jsonSafe).toList(),
        _ => v.toString(),
      };

  /// Before uploading [row]: keeps the cloud version instead — applies it
  /// locally, drops this entity's queued changes and returns true — when
  /// both hold:
  /// 1. someone else changed it since this phone last adopted a cloud
  ///    version of it ([SyncVersions]; server times only, so this phone's
  ///    own earlier uploads never count, whatever its clock says), and
  /// 2. that change is newer than this phone's edit ([local]'s `updatedAt`)
  ///    — whoever changed it last wins, not whoever uploaded last.
  /// Reads from the server, never the cache; offline it throws and the push
  /// retries later, as before. If the phone's copy changed again while
  /// reading, nothing is touched and the newer edit is uploaded next time.
  Future<bool> _keepNewerCloudVersion(
    SyncAdapter adapter,
    SyncOutboxData row,
    Object local,
    DocumentReference<Map<String, dynamic>> docRef,
  ) async {
    // Read before the cloud: a version adopted while the read is in flight
    // (e.g. the sign-in reconciliation running alongside this drain) must
    // not count as "seen" for this comparison.
    final seen = await (_db.select(_db.syncVersions)
          ..where((v) => v.entityType.equalsValue(row.entityType) & v.entityId.equals(row.entityId)))
        .getSingleOrNull();
    final snap = await docRef.get(const GetOptions(source: Source.server));
    final cloud = snap.data();
    final cloudUpdatedAt = (cloud?['updatedAt'] as Timestamp?)?.toDate();
    if (cloud == null || cloudUpdatedAt == null) return false;
    if (seen != null && cloudUpdatedAt.microsecondsSinceEpoch <= seen.cloudUpdatedAtMicros) return false;
    final localUpdatedAt = adapter.updatedAtOf(local);
    if (!cloudUpdatedAt.isAfter(localUpdatedAt)) return false;
    return _db.transaction(() async {
      final now = await adapter.getLocalById(row.entityId);
      if (now == null || adapter.updatedAtOf(now) != localUpdatedAt) return false;
      await _applyRemote(adapter, row.entityId, cloud, cloudUpdatedAt);
      await (_db.delete(_db.syncOutbox)
            ..where((o) =>
                o.entityType.equalsValue(row.entityType) &
                o.entityId.equals(row.entityId) &
                o.familyId.equals(row.familyId)))
          .go();
      return true;
    });
  }

  /// Replaces the local row with the stored cloud document and drops the
  /// queued push, if the document exists. Reads from the server.
  Future<bool> _adoptStored(SyncAdapter adapter, SyncOutboxData row) async {
    final snap = await _firestore!
        .collection(adapter.collectionPath(row.familyId))
        .doc(row.entityId)
        .get(const GetOptions(source: Source.server));
    final stored = snap.data();
    final storedUpdatedAt = (stored?['updatedAt'] as Timestamp?)?.toDate();
    if (stored == null || storedUpdatedAt == null) return false;
    await _applyRemote(adapter, row.entityId, stored, storedUpdatedAt);
    await _removeOutboxRow(row.id);
    return true;
  }

  Future<void> _removeOutboxRow(int id) =>
      (_db.delete(_db.syncOutbox)..where((o) => o.id.equals(id))).go();

  Future<void> _recordFailure(SyncOutboxData row, Object error) async {
    final kind = classifyOutboxFailure(error);
    final code = error is FirebaseException ? error.code : 'unknown';
    if (code == 'permission-denied') _accessDenied.add(null);
    final attempt = row.attemptCount + 1;
    final now = DateTime.now();
    // Permanent, or an unclassified error that's failed enough times in a
    // row to stop assuming it'll resolve itself — surfaced to the user
    // rather than retried forever (see the plan's "Outbox failure policy").
    if (kind == FailureKind.permanent ||
        (kind == FailureKind.unknown && attempt >= unknownFailureRetryLimit)) {
      await (_db.update(_db.syncOutbox)..where((o) => o.id.equals(row.id))).write(
        SyncOutboxCompanion(
          status: const Value(SyncOutboxStatus.failed),
          attemptCount: Value(attempt),
          lastErrorCode: Value(code),
          lastErrorMessage: Value(error.toString()),
          lastAttemptAt: Value(now),
        ),
      );
      return;
    }
    await (_db.update(_db.syncOutbox)..where((o) => o.id.equals(row.id))).write(
      SyncOutboxCompanion(
        status: const Value(SyncOutboxStatus.retrying),
        attemptCount: Value(attempt),
        nextRetryAt: Value(now.add(backoffForAttempt(row.attemptCount))),
        lastErrorCode: Value(code),
        lastErrorMessage: Value(error.toString()),
        lastAttemptAt: Value(now),
      ),
    );
  }
}

/// How long to wait before reattaching listeners after the [attempt]th
/// consecutive listener error: 5s, 15s, 1m, then every 5m.
Duration listenerRetryDelay(int attempt) {
  const stepsSeconds = [5, 15, 60, 300];
  return Duration(seconds: stepsSeconds[attempt.clamp(0, stepsSeconds.length - 1)]);
}

/// How a change awaiting review compares with its Firestore version.
enum ReviewState {
  /// Not in the cloud at all — uploading only adds it.
  newOnPhone,

  /// This phone's copy changed after the cloud version did.
  phoneNewer,

  /// The cloud changed after this phone's copy — uploading would overwrite
  /// newer information.
  cloudNewer,

  /// Same version on both sides — nothing to upload.
  inSync,

  /// The entity no longer exists on this phone.
  goneLocally,
}

enum ReviewChoice { upload, useCloud, phoneOnly }

class ReviewItem {
  const ReviewItem({
    required this.type,
    required this.entityId,
    required this.state,
    this.localUpdatedAt,
    this.remoteUpdatedAt,
  });

  final SyncEntityType type;
  final String entityId;
  final ReviewState state;
  final DateTime? localUpdatedAt;
  final DateTime? remoteUpdatedAt;

  /// The safe default: upload only what can't overwrite newer cloud data.
  ReviewChoice get defaultChoice => switch (state) {
        ReviewState.newOnPhone || ReviewState.phoneNewer => ReviewChoice.upload,
        ReviewState.cloudNewer || ReviewState.inSync => ReviewChoice.useCloud,
        ReviewState.goneLocally => ReviewChoice.phoneOnly,
      };
}

/// Last-write-wins comparison for [SyncEngine.inspectReview]. Local
/// `updatedAt` is this phone's clock at edit time and the remote one is
/// Firestore's server time, so a tie within a second counts as in sync
/// rather than letting clock skew decide.
ReviewState compareForReview({DateTime? localUpdatedAt, DateTime? remoteUpdatedAt}) {
  if (localUpdatedAt == null) return ReviewState.goneLocally;
  if (remoteUpdatedAt == null) return ReviewState.newOnPhone;
  final diff = localUpdatedAt.difference(remoteUpdatedAt);
  if (diff.abs() < const Duration(seconds: 1)) return ReviewState.inSync;
  return diff.isNegative ? ReviewState.cloudNewer : ReviewState.phoneNewer;
}

/// The collections the original (pre-schema-17) first pass covered — what a
/// family that finished it has reconciled. Must match the schema-17
/// migration in database.dart.
const legacyReconciledEntityTypes = [
  'familyProfile',
  'familyMember',
  'task',
  'event',
  'shoppingList',
  'shoppingItem',
];
