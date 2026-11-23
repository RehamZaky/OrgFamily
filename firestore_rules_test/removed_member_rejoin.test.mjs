// Release audit finding A (2026-11-19): a removed adult must not regain
// access through any invite-related path, while normal joining keeps
// working. Removal = the Owner deleting families/{f}/joinedUids/{uid}.
import { after, afterEach, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc, deleteDoc, serverTimestamp, Timestamp, writeBatch } from 'firebase/firestore';
import { createTestEnv, familyDoc, futureTimestamp, pastTimestamp } from './helpers.mjs';

const F = 'families/fam-1';
const OWNER = 'owner-uid';
const ADULT = 'adult-uid'; // joined via INV-ADULT, the one who gets removed
const OTHER = 'other-adult-uid'; // joined via INV-OTHER, stays a member
const NEWBIE = 'new-uid'; // not in the family yet

let env;
const fs = (uid) => env.authenticatedContext(uid).firestore();
const hoursAgo = (h) => Timestamp.fromDate(new Date(Date.now() - h * 60 * 60 * 1000));

// An invite as FamilyInviteRepository creates it.
const invite = (createdByUid, { usedByUid = null, usedAt = null, expiresAt = futureTimestamp(7), familyId = 'fam-1' } = {}) => ({
  familyId, createdByUid, expiresAt: Timestamp.fromDate(expiresAt), usedByUid, usedAt,
});

// The app's two sequential writes: claim the invite, then grant access.
async function join(uid, code) {
  await updateDoc(doc(fs(uid), `invites/${code}`), { usedByUid: uid, usedAt: serverTimestamp() });
  await setDoc(doc(fs(uid), `${F}/joinedUids/${uid}`), { inviteCode: code, joinedAt: Timestamp.now() });
}
const canRead = (uid) => getDoc(doc(fs(uid), `${F}/members/m-owner`));
const removeAdult = () => deleteDoc(doc(fs(OWNER), `${F}/joinedUids/${ADULT}`));

before(async () => { env = await createTestEnv('removed-member-rejoin'); });
after(() => env.cleanup());
afterEach(() => env.clearFirestore());

beforeEach(async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, F), familyDoc(OWNER));
    await setDoc(doc(db, `${F}/members/m-owner`), { name: 'Owner', role: 'owner', linkedUid: OWNER });
    // Both adults joined two hours ago with invites the Owner made.
    await setDoc(doc(db, 'invites/INV-ADULT'), invite(OWNER, { usedByUid: ADULT, usedAt: hoursAgo(2) }));
    await setDoc(doc(db, 'invites/INV-OTHER'), invite(OWNER, { usedByUid: OTHER, usedAt: hoursAgo(2) }));
    await setDoc(doc(db, `${F}/joinedUids/${ADULT}`), { inviteCode: 'INV-ADULT', joinedAt: hoursAgo(2) });
    await setDoc(doc(db, `${F}/joinedUids/${OTHER}`), { inviteCode: 'INV-OTHER', joinedAt: hoursAgo(2) });
  });
});

describe('a removed adult cannot rejoin', () => {
  test('with an invite they made themselves before removal', async () => {
    await assertSucceeds(setDoc(doc(fs(ADULT), 'invites/SELF'), invite(ADULT)));
    await assertSucceeds(removeAdult());
    await assertFails(canRead(ADULT));
    // Neither claiming their own invite nor granting access with it.
    await assertFails(updateDoc(doc(fs(ADULT), 'invites/SELF'), { usedByUid: ADULT, usedAt: serverTimestamp() }));
    await assertFails(setDoc(doc(fs(ADULT), `${F}/joinedUids/${ADULT}`), { inviteCode: 'SELF', joinedAt: Timestamp.now() }));
    await assertFails(canRead(ADULT));
  });

  test('with their own invite even if it was somehow already claimed by them', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'invites/SELF2'), invite(ADULT, { usedByUid: ADULT, usedAt: Timestamp.now() }));
    });
    await assertSucceeds(removeAdult());
    await assertFails(setDoc(doc(fs(ADULT), `${F}/joinedUids/${ADULT}`), { inviteCode: 'SELF2', joinedAt: Timestamp.now() }));
  });

  test('with the old invite they first joined with', async () => {
    await assertSucceeds(removeAdult());
    await assertFails(setDoc(doc(fs(ADULT), `${F}/joinedUids/${ADULT}`), { inviteCode: 'INV-ADULT', joinedAt: Timestamp.now() }));
    await assertFails(canRead(ADULT));
  });

  test('with an invite made by another member, claimed by the removed adult long ago', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'invites/OLD-OTHER'), invite(OTHER, { usedByUid: ADULT, usedAt: hoursAgo(3) }));
    });
    await assertSucceeds(removeAdult());
    await assertFails(setDoc(doc(fs(ADULT), `${F}/joinedUids/${ADULT}`), { inviteCode: 'OLD-OTHER', joinedAt: Timestamp.now() }));
  });

  test('by making a new invite after removal (no longer a member)', async () => {
    await assertSucceeds(removeAdult());
    await assertFails(setDoc(doc(fs(ADULT), 'invites/AFTER'), invite(ADULT)));
  });

  test('by updating or recreating their profile or record', async () => {
    await assertSucceeds(removeAdult());
    await assertFails(setDoc(doc(fs(ADULT), `users/${ADULT}`), { familyId: 'fam-1' }));
    await assertFails(setDoc(doc(fs(ADULT), `${F}/members/m-new`), { name: 'Back', role: 'adult', linkedUid: ADULT }));
  });
});

describe('an invite made by a removed member', () => {
  test('cannot let anyone join, even if they claim it', async () => {
    await assertSucceeds(setDoc(doc(fs(ADULT), 'invites/BY-REMOVED'), invite(ADULT)));
    await assertSucceeds(removeAdult());
    // A stranger holding the code may still mark it used...
    await assertSucceeds(updateDoc(doc(fs(NEWBIE), 'invites/BY-REMOVED'), { usedByUid: NEWBIE, usedAt: serverTimestamp() }));
    // ...but gets no access to the family with it.
    await assertFails(setDoc(doc(fs(NEWBIE), `${F}/joinedUids/${NEWBIE}`), { inviteCode: 'BY-REMOVED', joinedAt: Timestamp.now() }));
    await assertFails(canRead(NEWBIE));
  });
});

describe('legitimate joining keeps working', () => {
  test('a new member joins with an invite from the Owner', async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), 'invites/FROM-OWNER'), invite(OWNER)));
    await assertSucceeds(join(NEWBIE, 'FROM-OWNER'));
    await assertSucceeds(canRead(NEWBIE));
  });

  test('a new member joins with an invite from an active adult member', async () => {
    await assertSucceeds(setDoc(doc(fs(OTHER), 'invites/FROM-OTHER'), invite(OTHER)));
    await assertSucceeds(join(NEWBIE, 'FROM-OTHER'));
    await assertSucceeds(canRead(NEWBIE));
  });

  test('the Owner can invite a removed adult back: a fresh invite works', async () => {
    await assertSucceeds(removeAdult());
    await assertSucceeds(setDoc(doc(fs(OWNER), 'invites/WELCOME-BACK'), invite(OWNER)));
    await assertSucceeds(join(ADULT, 'WELCOME-BACK'));
    await assertSucceeds(canRead(ADULT));
  });

  test('the grant may follow the claim within the hour (app retry)', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'invites/RETRY'), invite(OWNER, { usedByUid: NEWBIE, usedAt: hoursAgo(0.5) }));
    });
    await assertSucceeds(setDoc(doc(fs(NEWBIE), `${F}/joinedUids/${NEWBIE}`), { inviteCode: 'RETRY', joinedAt: Timestamp.now() }));
  });

  test('…but not after the hour, nor once the invite has expired (a new invite is needed)', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'invites/STALE'), invite(OWNER, { usedByUid: NEWBIE, usedAt: hoursAgo(2) }));
      await setDoc(doc(ctx.firestore(), 'invites/EXPIRED'),
        invite(OWNER, { usedByUid: NEWBIE, usedAt: Timestamp.now(), expiresAt: pastTimestamp(1) }));
    });
    await assertFails(setDoc(doc(fs(NEWBIE), `${F}/joinedUids/${NEWBIE}`), { inviteCode: 'STALE', joinedAt: Timestamp.now() }));
    await assertFails(setDoc(doc(fs(NEWBIE), `${F}/joinedUids/${NEWBIE}`), { inviteCode: 'EXPIRED', joinedAt: Timestamp.now() }));
  });

  test('an invite claimed by its own maker never grants access (even an active member)', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'invites/OWNER-SELF'), invite(OWNER, { usedByUid: OWNER, usedAt: Timestamp.now() }));
    });
    await assertFails(setDoc(doc(fs(OWNER), `${F}/joinedUids/${OWNER}`), { inviteCode: 'OWNER-SELF', joinedAt: Timestamp.now() }));
  });

  test('a member cannot claim their own invite', async () => {
    await assertSucceeds(setDoc(doc(fs(OTHER), 'invites/OWN'), invite(OTHER)));
    await assertFails(updateDoc(doc(fs(OTHER), 'invites/OWN'), { usedByUid: OTHER, usedAt: serverTimestamp() }));
  });
});

describe('the claim and the grant cannot be combined or split to skip a check', () => {
  test('claim + grant in one batch is refused (the grant must see an already-claimed invite)', async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), 'invites/BATCH'), invite(OWNER)));
    const db = fs(NEWBIE);
    const batch = writeBatch(db);
    batch.update(doc(db, 'invites/BATCH'), { usedByUid: NEWBIE, usedAt: serverTimestamp() });
    batch.set(doc(db, `${F}/joinedUids/${NEWBIE}`), { inviteCode: 'BATCH', joinedAt: serverTimestamp() });
    await assertFails(batch.commit());
    await assertFails(canRead(NEWBIE));
    // The normal two steps still work.
    await assertSucceeds(join(NEWBIE, 'BATCH'));
  });

  test('a grant without claiming is refused', async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), 'invites/UNCLAIMED'), invite(OWNER)));
    await assertFails(setDoc(doc(fs(NEWBIE), `${F}/joinedUids/${NEWBIE}`), { inviteCode: 'UNCLAIMED', joinedAt: Timestamp.now() }));
  });

  test("a grant using someone else's claim is refused", async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), 'invites/THEIRS'), invite(OWNER)));
    await assertSucceeds(updateDoc(doc(fs(NEWBIE), 'invites/THEIRS'), { usedByUid: NEWBIE, usedAt: serverTimestamp() }));
    await assertSucceeds(removeAdult());
    await assertFails(setDoc(doc(fs(ADULT), `${F}/joinedUids/${ADULT}`), { inviteCode: 'THEIRS', joinedAt: Timestamp.now() }));
  });

  test('a claimed invite cannot be changed afterwards, and a deleted one grants nothing', async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), 'invites/LATER'), invite(OWNER)));
    await assertSucceeds(updateDoc(doc(fs(NEWBIE), 'invites/LATER'), { usedByUid: NEWBIE, usedAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(fs(NEWBIE), 'invites/LATER'), { usedAt: serverTimestamp() }));
    await assertSucceeds(deleteDoc(doc(fs(OWNER), 'invites/LATER')));
    await assertFails(setDoc(doc(fs(NEWBIE), `${F}/joinedUids/${NEWBIE}`), { inviteCode: 'LATER', joinedAt: Timestamp.now() }));
  });
});

