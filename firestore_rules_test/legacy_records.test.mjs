// Records an older app uploaded have no `createdByUid` key at all. The
// current app uploads the whole document (`.set()`) with the key present
// and null, which the rules must accept from the Owner, and only from the
// Owner. Payloads here are what the sync adapters + SyncEngine upload:
// every field, full set, never a partial update.
import { after, afterEach, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { deleteDoc, doc, getDoc, setDoc, updateDoc, serverTimestamp, Timestamp } from 'firebase/firestore';
import { createTestEnv, familyDoc, futureTimestamp } from './helpers.mjs';

const F = 'families/fam-1';
const OWNER = 'owner-uid';
const ADULT = 'adult-uid'; // joined; profile is creator and assignee of the legacy task
const OTHER = 'other-adult-uid'; // joined; unrelated to the records
const STRANGER = 'stranger-uid';

let env;
const fs = (uid) => env.authenticatedContext(uid).firestore();

// TaskSyncAdapter.toFirestoreFields as older builds sent it (no createdByUid).
const oldTask = (extra = {}) => ({
  title: 'Old task', description: null, dueDate: null, dueTimeMinutes: null,
  priority: 'medium', category: 'home', assigneeId: 'm-adult', createdByMemberId: 'm-adult',
  isCompleted: false, completedAt: null, completedByMemberId: null, recurrence: 'none',
  reminderType: 'none', reminderOffsetMinutes: null, reminderAt: null,
  createdAt: new Date('2026-10-01'), deletedAt: null, ...extra,
});

// EventSyncAdapter.toFirestoreFields as older builds sent it.
const oldEvent = (extra = {}) => ({
  title: 'Old event', description: null, startAt: new Date('2026-12-01T17:00:00Z'), endAt: null,
  location: null, category: 'school', colorValue: null, memberIds: ['m-adult'],
  createdAt: new Date('2026-10-01'), deletedAt: null, ...extra,
});

const KINDS = [
  { kind: 'tasks', old: oldTask, tick: { isCompleted: true, completedAt: new Date('2026-11-29'), completedByMemberId: 'm-owner' } },
  { kind: 'events', old: oldEvent, tick: null },
];

before(async () => { env = await createTestEnv('legacy-records'); });
after(() => env.cleanup());
afterEach(() => env.clearFirestore());

beforeEach(async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, F), familyDoc(OWNER));
    for (const [uid, code] of [[ADULT, 'INV-A'], [OTHER, 'INV-O']]) {
      await setDoc(doc(db, `invites/${code}`), {
        familyId: 'fam-1', createdByUid: OWNER, expiresAt: Timestamp.fromDate(futureTimestamp(7)),
        usedByUid: uid, usedAt: Timestamp.now(),
      });
      await setDoc(doc(db, `${F}/joinedUids/${uid}`), { inviteCode: code, joinedAt: Timestamp.now() });
    }
    await setDoc(doc(db, `${F}/members/m-owner`), { name: 'Owner', linkedUid: OWNER });
    await setDoc(doc(db, `${F}/members/m-adult`), { name: 'Adult', linkedUid: ADULT });
    for (const { kind, old } of KINDS) {
      await setDoc(doc(db, `${F}/${kind}/legacy`), { ...old(), updatedAt: Timestamp.now() });
      await setDoc(doc(db, `${F}/${kind}/made`), { ...old({ createdByUid: ADULT }), updatedAt: Timestamp.now() });
    }
  });
});

for (const { kind, old, tick } of KINDS) {
  const path = (id) => `${F}/${kind}/${id}`;
  // The app's upload: the whole record, createdByUid always present.
  const upload = (uid, id, createdByUid, extra = {}) =>
    setDoc(doc(fs(uid), path(id)), { ...old(extra), createdByUid, updatedAt: serverTimestamp() });
  const stored = async (id) => {
    let data;
    await env.withSecurityRulesDisabled(async (ctx) => {
      data = (await getDoc(doc(ctx.firestore(), path(id)))).data();
    });
    return data;
  };

  describe(`legacy ${kind}: the Owner`, () => {
    test('edits with the app payload (createdByUid: null)', async () => {
      await assertSucceeds(upload(OWNER, 'legacy', null, { title: 'Edited' }));
    });
    if (tick) {
      test('ticks and unticks', async () => {
        await assertSucceeds(upload(OWNER, 'legacy', null, tick));
        await assertSucceeds(upload(OWNER, 'legacy', null));
      });
    }
    test('soft-deletes and restores', async () => {
      await assertSucceeds(upload(OWNER, 'legacy', null, { deletedAt: new Date('2026-11-29') }));
      await assertSucceeds(upload(OWNER, 'legacy', null));
    });
    test('soft-deletes as the first change', async () => {
      await assertSucceeds(upload(OWNER, 'legacy', null, { deletedAt: new Date('2026-11-29') }));
    });
    test('updates without sending the creator field', async () => {
      await assertSucceeds(setDoc(doc(fs(OWNER), path('legacy')), { ...old({ title: 'Edited' }), updatedAt: serverTimestamp() }));
    });
    test('cannot hard-delete', async () => {
      await assertFails(deleteDoc(doc(fs(OWNER), path('legacy'))));
    });
    test('cannot name a creator while editing', async () => {
      // tasks: the creator profile is the adult's, so naming any other account is no backfill.
      await assertFails(upload(OWNER, 'legacy', OWNER, { title: 'x' }));
      await assertFails(upload(OWNER, 'legacy', OTHER, { title: 'x' }));
    });
    test('the exception does not cover createdAt or unknown fields', async () => {
      await assertFails(upload(OWNER, 'legacy', null, { createdAt: new Date('2026-01-01') }));
      await assertFails(upload(OWNER, 'legacy', null, { extra: 1 }));
    });
  });

  describe(`legacy ${kind}: everyone else gains nothing`, () => {
    for (const [who, uid] of [['the creator/assignee profile\'s adult', ADULT], ['another adult', OTHER], ['a stranger', STRANGER]]) {
      test(`${who} cannot edit, delete${tick ? ', tick' : ''} with the app payload`, async () => {
        await assertFails(upload(uid, 'legacy', null, { title: 'x' }));
        await assertFails(upload(uid, 'legacy', null, { deletedAt: new Date() }));
        await assertFails(upload(uid, 'legacy', null));
        if (tick) await assertFails(upload(uid, 'legacy', null, tick));
      });
      test(`${who} cannot claim it`, async () => {
        await assertFails(updateDoc(doc(fs(uid), path('legacy')), { createdByUid: uid }));
      });
    }
  });

  describe(`${kind} with a recorded creator stay immutable`, () => {
    test('nobody can change, empty or remove the creator', async () => {
      for (const uid of [OWNER, ADULT, OTHER]) {
        await assertFails(upload(uid, 'made', uid === ADULT ? OTHER : uid, { title: 'x' }));
        await assertFails(upload(uid, 'made', null, { title: 'x' }));
        await assertFails(setDoc(doc(fs(uid), path('made')), { ...old({ title: 'x' }), updatedAt: serverTimestamp() }));
      }
      const data = await stored('made');
      if (data.createdByUid !== ADULT) throw new Error('creator changed');
    });
    test('the creator and the Owner still edit; another adult does not', async () => {
      await assertSucceeds(upload(ADULT, 'made', ADULT, { title: 'Mine' }));
      await assertSucceeds(upload(OWNER, 'made', ADULT, { title: 'Owner edit' }));
      await assertFails(upload(OTHER, 'made', ADULT, { title: 'x' }));
    });
  });
}

describe('legacy tasks: existing paths keep working', () => {
  const t = (uid) => doc(fs(uid), `${F}/tasks/legacy`);
  test('the Owner still backfills the creator from the profile link', async () => {
    await assertSucceeds(setDoc(t(OWNER), { ...oldTask(), createdByUid: ADULT, updatedAt: serverTimestamp() }));
  });
  test('after the Owner\'s upload, the normal rules apply: the assignee ticks, another adult cannot edit', async () => {
    await assertSucceeds(setDoc(t(OWNER), { ...oldTask(), createdByUid: null, updatedAt: serverTimestamp() }));
    await assertSucceeds(setDoc(t(ADULT), { ...oldTask({ isCompleted: true }), createdByUid: null, updatedAt: serverTimestamp() }));
    await assertFails(setDoc(t(OTHER), { ...oldTask({ isCompleted: true, title: 'x' }), createdByUid: null, updatedAt: serverTimestamp() }));
  });
});
