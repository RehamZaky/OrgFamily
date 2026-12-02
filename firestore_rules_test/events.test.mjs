// Release audit finding D, events part (2026-11-23): events take only the
// fields the app uploads and are never hard-deleted. Every member reads
// events; only the Owner or the creating account (createdByUid, recorded
// by the app, never changed) may change one, including marking it deleted
// or restoring it. An event with no creator is the Owner's.
import { after, afterEach, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { deleteDoc, doc, getDoc, setDoc, updateDoc, serverTimestamp, Timestamp } from 'firebase/firestore';
import { createTestEnv, familyDoc, futureTimestamp } from './helpers.mjs';

const F = 'families/fam-1';
const OWNER = 'owner-uid';
const ADULT = 'adult-uid'; // joined via invite
const OTHER = 'other-adult-uid'; // another joined adult
const STRANGER = 'stranger-uid';

let env;
const fs = (uid) => env.authenticatedContext(uid).firestore();
const ev = (id) => `${F}/events/${id}`;

// An event exactly as EventSyncAdapter + SyncEngine upload it.
function event(title, createdByUid, extra = {}) {
  return {
    title, description: null, startAt: new Date('2026-12-01T17:00:00Z'), endAt: null,
    location: null, category: 'school', colorValue: null, memberIds: ['m-owner'],
    createdAt: new Date('2026-11-20'), createdByUid, deletedAt: null,
    updatedAt: serverTimestamp(), ...extra,
  };
}

before(async () => { env = await createTestEnv('events'); });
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
    const stored = (title, by) => ({ ...event(title, by), updatedAt: Timestamp.now() });
    await setDoc(doc(db, ev('adults')), stored('Swimming', ADULT));
    await setDoc(doc(db, ev('owners')), stored('Dentist', OWNER));
    await setDoc(doc(db, ev('legacy')), stored('Old event', null)); // before creators
  });
});

describe('creating', () => {
  test('any member creates an event as themselves (full or minimal)', async () => {
    await assertSucceeds(setDoc(doc(fs(ADULT), ev('n1')), event('Trip', ADULT, {
      description: 'Pack early', endAt: new Date('2026-12-03'), location: 'Alex', colorValue: 4280391411,
    })));
    await assertSucceeds(setDoc(doc(fs(OWNER), ev('n2')), event('Party', OWNER)));
    await assertSucceeds(setDoc(doc(fs(OTHER), ev('n3')),
      { title: 'Minimal', startAt: new Date('2026-12-05'), createdByUid: OTHER }));
  });

  test('nobody can record another account as the creator', async () => {
    await assertFails(setDoc(doc(fs(ADULT), ev('x1')), event('Fake', OWNER)));
    await assertFails(setDoc(doc(fs(OWNER), ev('x2')), event('Fake', ADULT)));
  });

  test('only the Owner may upload an event with no creator (made before syncing)', async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), ev('pre')), event('Before sync', null)));
    await assertFails(setDoc(doc(fs(ADULT), ev('pre2')), event('Before sync', null)));
  });

  test('a new category name is accepted (no fixed list)', async () => {
    await assertSucceeds(setDoc(doc(fs(ADULT), ev('n4')), event('Concert', ADULT, { category: 'concerts' })));
  });
});

describe('changing, marking deleted, restoring', () => {
  test('the creator edits, marks deleted and restores their event', async () => {
    await assertSucceeds(setDoc(doc(fs(ADULT), ev('adults')), event('Swimming lesson', ADULT, { location: 'Club' })));
    await assertSucceeds(updateDoc(doc(fs(ADULT), ev('adults')), { deletedAt: new Date(), updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(fs(ADULT), ev('adults')), { deletedAt: null, updatedAt: serverTimestamp() }));
  });

  test("the Owner edits, marks deleted and restores anyone's event", async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), ev('adults')), event('Swimming (moved)', ADULT)));
    await assertSucceeds(updateDoc(doc(fs(OWNER), ev('adults')), { deletedAt: new Date(), updatedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(fs(OWNER), ev('adults')), { deletedAt: null, updatedAt: serverTimestamp() }));
  });

  test("another adult can neither edit, mark deleted nor restore someone else's event", async () => {
    await assertFails(setDoc(doc(fs(OTHER), ev('adults')), event('Hijacked', ADULT)));
    await assertFails(updateDoc(doc(fs(OTHER), ev('adults')), { title: 'Hijacked' }));
    await assertFails(updateDoc(doc(fs(OTHER), ev('adults')), { deletedAt: new Date(), updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(fs(ADULT), ev('owners')), { deletedAt: new Date(), updatedAt: serverTimestamp() }));
  });

  test('an event with no creator is the Owner\'s to change', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), ev('legacy')), { title: 'Mine now' }));
    await assertSucceeds(updateDoc(doc(fs(OWNER), ev('legacy')), { title: 'Old event (kept)' }));
  });

  test('the creator never changes — not even by the Owner, and it cannot be claimed', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), ev('adults')), { createdByUid: OTHER }));
    await assertFails(updateDoc(doc(fs(OWNER), ev('adults')), { createdByUid: OWNER }));
    await assertFails(updateDoc(doc(fs(ADULT), ev('legacy')), { createdByUid: ADULT }));
    await assertFails(updateDoc(doc(fs(OWNER), ev('legacy')), { createdByUid: OWNER }));
  });

  test('createdAt never changes', async () => {
    await assertFails(updateDoc(doc(fs(OWNER), ev('owners')), { createdAt: new Date('2020-01-01') }));
  });
});

describe('reading and hard deletes', () => {
  test('every member reads every event; strangers cannot read or write', async () => {
    await assertSucceeds(getDoc(doc(fs(OTHER), ev('adults'))));
    await assertSucceeds(getDoc(doc(fs(ADULT), ev('owners'))));
    await assertFails(getDoc(doc(fs(STRANGER), ev('adults'))));
    await assertFails(setDoc(doc(fs(STRANGER), ev('s1')), event('Intruder', STRANGER)));
  });

  test('no hard delete, even by the creator or the Owner', async () => {
    await assertFails(deleteDoc(doc(fs(ADULT), ev('adults'))));
    await assertFails(deleteDoc(doc(fs(OWNER), ev('adults'))));
  });
});

describe('shape', () => {
  test('an unknown field or a large blob is refused', async () => {
    await assertFails(setDoc(doc(fs(ADULT), ev('y1')), event('Party', ADULT, { secret: 'x' })));
    await assertFails(updateDoc(doc(fs(ADULT), ev('adults')), { junk: 'x'.repeat(100000) }));
  });

  test('a missing title or start, or wrong types, are refused', async () => {
    await assertFails(setDoc(doc(fs(ADULT), ev('y2')), { startAt: new Date(), createdByUid: ADULT }));
    await assertFails(setDoc(doc(fs(ADULT), ev('y3')), { title: 'No start', createdByUid: ADULT }));
    await assertFails(setDoc(doc(fs(ADULT), ev('y4')), event(42, ADULT)));
    await assertFails(setDoc(doc(fs(ADULT), ev('y5')), event('Bad start', ADULT, { startAt: 'tomorrow' })));
    await assertFails(setDoc(doc(fs(ADULT), ev('y6')), event('Bad end', ADULT, { endAt: 'later' })));
    await assertFails(setDoc(doc(fs(ADULT), ev('y7')), event('Bad members', ADULT, { memberIds: 'm-owner' })));
    await assertFails(setDoc(doc(fs(ADULT), ev('y8')), event('Bad deleted', ADULT, { deletedAt: true })));
    await assertFails(setDoc(doc(fs(ADULT), ev('y9')), event('Bad colour', ADULT, { colorValue: 'red' })));
  });

  test('oversized text is refused', async () => {
    await assertFails(setDoc(doc(fs(ADULT), ev('z1')), event('x'.repeat(1001), ADULT)));
    await assertFails(setDoc(doc(fs(ADULT), ev('z2')), event('Long', ADULT, { description: 'x'.repeat(10001) })));
    await assertFails(setDoc(doc(fs(ADULT), ev('z3')), event('Many', ADULT, { memberIds: Array(101).fill('m') })));
  });
});
