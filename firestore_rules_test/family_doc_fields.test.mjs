// Release audit finding C (2026-11-19): the family doc holds only
// ownerUid, memberUids and the sync engine's updatedAt — no member, not
// even the Owner, can add other fields. The app's own writes
// (FamilyProfileSyncAdapter + SyncEngine: a plain .set() with
// updatedAt = serverTimestamp()) keep working.
import { after, afterEach, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { doc, setDoc, updateDoc, deleteField, serverTimestamp, Timestamp } from 'firebase/firestore';
import { createTestEnv, futureTimestamp } from './helpers.mjs';

const F = 'families/fam-1';
const OWNER = 'owner-uid';
const ADULT = 'adult-uid'; // joined via invite

let env;
const fs = (uid) => env.authenticatedContext(uid).firestore();
// Exactly what the app uploads for the family doc.
const appFamilyDoc = () => ({ ownerUid: OWNER, memberUids: [OWNER], updatedAt: serverTimestamp() });

before(async () => { env = await createTestEnv('family-doc-fields'); });
after(() => env.cleanup());
afterEach(() => env.clearFirestore());

describe('creating the family doc', () => {
  test("the Owner's app upload is accepted", async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), F), appFamilyDoc()));
  });

  test('an extra field is refused', async () => {
    await assertFails(setDoc(doc(fs(OWNER), F), { ...appFamilyDoc(), familyName: 'x' }));
  });
});

describe('updating the family doc', () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      // The live production doc has exactly these three fields.
      await setDoc(doc(db, F), { ownerUid: OWNER, memberUids: [OWNER], updatedAt: Timestamp.now() });
      await setDoc(doc(db, 'invites/INV'), {
        familyId: 'fam-1', createdByUid: OWNER, expiresAt: Timestamp.fromDate(futureTimestamp(7)),
        usedByUid: ADULT, usedAt: Timestamp.now(),
      });
      await setDoc(doc(db, `${F}/joinedUids/${ADULT}`), { inviteCode: 'INV', joinedAt: Timestamp.now() });
    });
  });

  test("the app's re-upload (same fields, server time) is accepted, by the Owner and a joined adult", async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), F), appFamilyDoc()));
    await assertSucceeds(setDoc(doc(fs(ADULT), F), appFamilyDoc()));
  });

  test('a member cannot add a field', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), F), { anything: 'x' }));
    await assertFails(setDoc(doc(fs(ADULT), F), { ...appFamilyDoc(), anything: 'x' }));
  });

  test('not even the Owner can add a field', async () => {
    await assertFails(updateDoc(doc(fs(OWNER), F), { familyName: 'x' }));
  });

  test('a large blob cannot be stored on the family doc', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), F), { junk: 'x'.repeat(100000) }));
  });

  test('updatedAt must be a timestamp', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), F), { updatedAt: 'yesterday' }));
    await assertSucceeds(updateDoc(doc(fs(ADULT), F), { updatedAt: serverTimestamp() }));
  });

  test('removing updatedAt is allowed (nothing the rules rely on)', async () => {
    await assertSucceeds(updateDoc(doc(fs(OWNER), F), { updatedAt: deleteField() }));
  });

  test('ownerUid and memberUids stay unchangeable', async () => {
    await assertFails(updateDoc(doc(fs(OWNER), F), { ownerUid: ADULT }));
    await assertFails(updateDoc(doc(fs(ADULT), F), { memberUids: [OWNER, ADULT] }));
  });
});
