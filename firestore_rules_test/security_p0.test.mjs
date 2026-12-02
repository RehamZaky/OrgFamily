// P0 security audit — member profiles and tasks (docs/security/).
// Every "attack" test here SUCCEEDS against the rules in production today
// (see the audit report); the proposed rules must make it fail, while the
// legitimate flows (owner management, joining, invite-bound linking,
// second-device recovery, sync's full-document uploads, old-app legacy
// tasks) keep working.
import assert from 'node:assert/strict';
import { after, afterEach, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import {
  doc, getDoc, setDoc, updateDoc, deleteDoc, serverTimestamp, writeBatch,
} from 'firebase/firestore';
import { createTestEnv, familyDoc, futureTimestamp } from './helpers.mjs';

const F = 'families/fam-1';
const OWNER = 'owner-uid';
const ADULT = 'adult-uid'; // joined with an unbound invite, linked to m-adult
const JOINER = 'joiner-uid'; // joined with an invite bound to m-bound, not linked yet
const STRANGER = 'stranger-uid'; // an account in no family

// A member document as FamilyMemberSyncAdapter uploads it.
function member(name, role, linkedUid = null, extra = {}) {
  return {
    name, avatarEmoji: '🙂', colorValue: 1, role, birthday: null, grade: null, school: null,
    notes: null, linkedUid, createdAt: new Date('2026-01-01'), deletedAt: null,
    updatedAt: serverTimestamp(), ...extra,
  };
}

// A task document exactly as TaskSyncAdapter uploads it (+ createdByUid,
// which the proposed client adds; omitted for old app versions).
function task(title, { createdByUid, createdByMemberId = 'm-owner', ...extra } = {}) {
  const d = {
    title, description: null, dueDate: new Date('2026-10-20'), dueTimeMinutes: null,
    priority: 'normal', category: 'other', assigneeId: null, createdByMemberId,
    isCompleted: false, completedAt: null, completedByMemberId: null, recurrence: 'none',
    reminderType: 'dueTime', reminderOffsetMinutes: null, reminderAt: null,
    createdAt: new Date('2026-10-01'), deletedAt: null, updatedAt: serverTimestamp(), ...extra,
  };
  if (createdByUid !== undefined) d.createdByUid = createdByUid;
  return d;
}

let testEnv;
const fs = (uid) => testEnv.authenticatedContext(uid).firestore();
// withSecurityRulesDisabled returns nothing, so the value is captured.
const read = async (path) => {
  let data;
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    data = (await getDoc(doc(ctx.firestore(), path))).data();
  });
  return data;
};

before(async () => { testEnv = await createTestEnv('security-p0'); });
after(() => testEnv.cleanup());
afterEach(() => testEnv.clearFirestore());

beforeEach(async () => {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, F), familyDoc(OWNER));
    await setDoc(doc(db, 'invites/INV-A'), {
      familyId: 'fam-1', createdByUid: OWNER, expiresAt: futureTimestamp(7), usedByUid: ADULT, usedAt: new Date(),
    });
    await setDoc(doc(db, 'invites/INV-B'), {
      familyId: 'fam-1', createdByUid: OWNER, expiresAt: futureTimestamp(7), usedByUid: JOINER, usedAt: new Date(),
      memberId: 'm-bound',
    });
    await setDoc(doc(db, `${F}/joinedUids/${ADULT}`), { inviteCode: 'INV-A', joinedAt: new Date() });
    await setDoc(doc(db, `${F}/joinedUids/${JOINER}`), { inviteCode: 'INV-B', joinedAt: new Date() });
    await setDoc(doc(db, `${F}/members/m-owner`), member('Kareem', 'owner', OWNER));
    await setDoc(doc(db, `${F}/members/m-adult`), member('Haitham', 'adult', ADULT));
    await setDoc(doc(db, `${F}/members/m-unlinked`), member('Mariam', 'adult'));
    await setDoc(doc(db, `${F}/members/m-bound`), member('Reem', 'adult'));
    await setDoc(doc(db, `${F}/members/m-child`), member('Omar', 'child'));
    await setDoc(doc(db, `${F}/tasks/t-owner`), task('Owner task', { createdByUid: OWNER }));
    await setDoc(doc(db, `${F}/tasks/t-adult`), task('Adult task', { createdByUid: ADULT, createdByMemberId: 'm-adult' }));
    await setDoc(doc(db, `${F}/tasks/t-legacy`), task('Legacy task', { createdByMemberId: 'm-adult' }));
    await setDoc(doc(db, `${F}/tasks/t-assigned`), task('For Haitham', { createdByUid: OWNER, assigneeId: 'm-adult' }));
    await setDoc(doc(db, `${F}/tasks/t-child`), task('For Omar', { createdByUid: OWNER, assigneeId: 'm-child' }));
  });
});

const m = (id) => `${F}/members/${id}`;
const t = (id) => `${F}/tasks/${id}`;

describe('P1 member profiles — attacks are refused', () => {
  test('an adult cannot make themselves Owner (role escalation)', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), m('m-adult')), { role: 'owner' }));
    await assertFails(setDoc(doc(fs(ADULT), m('m-adult')), member('Haitham', 'owner', ADULT)));
  });

  test("an adult cannot demote the Owner or change anyone else's profile", async () => {
    await assertFails(updateDoc(doc(fs(ADULT), m('m-owner')), { role: 'adult' }));
    await assertFails(updateDoc(doc(fs(ADULT), m('m-child')), { name: 'Renamed' }));
    await assertFails(updateDoc(doc(fs(ADULT), m('m-owner')), { deletedAt: new Date() }));
  });

  test("an adult cannot change another linked adult's profile in any way", async () => {
    // A second adult with their own account (Mariam), joined by invite.
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, `${F}/joinedUids/adult2-uid`), { inviteCode: 'INV-A', joinedAt: new Date() });
      await setDoc(doc(db, `${F}/members/m-adult2`), member('Mariam', 'adult', 'adult2-uid'));
    });
    const other = doc(fs(ADULT), m('m-adult2'));
    await assertFails(updateDoc(other, { name: 'Renamed' }), 'cosmetic');
    await assertFails(updateDoc(other, { role: 'child' }), 'role');
    await assertFails(updateDoc(other, { role: 'owner' }), 'role to owner');
    await assertFails(updateDoc(other, { linkedUid: ADULT }), 'take over');
    await assertFails(updateDoc(other, { linkedUid: null }), 'unlink');
    await assertFails(updateDoc(other, { deletedAt: new Date() }), 'soft delete');
    await assertFails(deleteDoc(other), 'hard delete');
    await assertFails(setDoc(other, member('Mariam', 'adult', ADULT)), 'full overwrite');
    // …while Mariam herself still edits her own cosmetic fields.
    await assertSucceeds(updateDoc(doc(fs('adult2-uid'), m('m-adult2')), { name: 'Mariam K.' }));
  });

  test("an adult cannot change the family's Owner (ownerUid) or membership list", async () => {
    await assertFails(updateDoc(doc(fs(ADULT), F), { ownerUid: ADULT }));
    await assertFails(updateDoc(doc(fs(ADULT), F), { memberUids: [OWNER, ADULT] }));
  });

  test("an adult cannot take over a linked profile (the Owner's) by rewriting linkedUid", async () => {
    await assertFails(updateDoc(doc(fs(ADULT), m('m-owner')), { linkedUid: ADULT }));
  });

  test('an invited adult cannot claim an arbitrary unlinked profile', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), m('m-unlinked')), { linkedUid: ADULT }));
    await assertFails(updateDoc(doc(fs(JOINER), m('m-unlinked')), { linkedUid: JOINER }), 'not the bound one');
  });

  test('a bound invite never allows claiming a child, or changing anything else while claiming', async () => {
    await assertFails(updateDoc(doc(fs(JOINER), m('m-child')), { linkedUid: JOINER }));
    await assertFails(updateDoc(doc(fs(JOINER), m('m-bound')), { linkedUid: JOINER, role: 'owner' }));
    await assertFails(updateDoc(doc(fs(JOINER), m('m-bound')), { linkedUid: JOINER, name: 'Me' }));
  });

  test('a joining adult cannot create a profile as Owner, as a child, or linked to someone else', async () => {
    await assertFails(setDoc(doc(fs(ADULT), m('m-new')), member('X', 'owner', ADULT)));
    await assertFails(setDoc(doc(fs(ADULT), m('m-new')), member('X', 'child', ADULT)));
    await assertFails(setDoc(doc(fs(ADULT), m('m-new')), member('X', 'adult', OWNER)));
    await assertFails(setDoc(doc(fs(ADULT), m('m-new')), member('X', 'adult', null)));
  });

  test('an adult cannot unlink or relink their own profile, or soft-delete it', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), m('m-adult')), { linkedUid: null }));
    await assertFails(updateDoc(doc(fs(ADULT), m('m-adult')), { linkedUid: STRANGER }));
    await assertFails(updateDoc(doc(fs(ADULT), m('m-adult')), { deletedAt: new Date() }));
  });

  test('even the Owner cannot give the Owner role to an adult\'s account or link a profile to another account', async () => {
    await assertFails(updateDoc(doc(fs(OWNER), m('m-adult')), { role: 'owner' }));
    await assertFails(updateDoc(doc(fs(OWNER), m('m-unlinked')), { linkedUid: STRANGER }));
    await assertFails(updateDoc(doc(fs(OWNER), m('m-child')), { linkedUid: OWNER }), 'children are never linked');
  });

  test('no hard deletes of profiles, by anyone', async () => {
    await assertFails(deleteDoc(doc(fs(OWNER), m('m-child'))));
    await assertFails(deleteDoc(doc(fs(ADULT), m('m-child'))));
  });

  test('unknown fields are refused on a profile', async () => {
    await assertFails(setDoc(doc(fs(OWNER), m('m-x')), { ...member('X', 'adult'), isAdmin: true }));
  });

  test('a stranger and a signed-out caller can neither read nor write profiles', async () => {
    await assertFails(getDoc(doc(fs(STRANGER), m('m-owner'))));
    await assertFails(updateDoc(doc(fs(STRANGER), m('m-owner')), { linkedUid: STRANGER }));
    await assertFails(getDoc(doc(testEnv.unauthenticatedContext().firestore(), m('m-owner'))));
  });

  test('only the Owner may bind an invite to a profile', async () => {
    const invite = (by) => ({
      familyId: 'fam-1', createdByUid: by, expiresAt: futureTimestamp(7), usedByUid: null, memberId: 'm-unlinked',
    });
    await assertFails(setDoc(doc(fs(ADULT), 'invites/INV-ADULT'), invite(ADULT)));
    await assertSucceeds(setDoc(doc(fs(OWNER), 'invites/INV-OWNER'), invite(OWNER)));
  });
});

describe('P1 member profiles — legitimate flows still work', () => {
  test('the Owner adds, edits, re-roles and soft-deletes profiles', async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), m('m-new-child')), member('Lina', 'child')));
    await assertSucceeds(setDoc(doc(fs(OWNER), m('m-new-adult')), member('Sara', 'adult')));
    await assertSucceeds(updateDoc(doc(fs(OWNER), m('m-child')), { name: 'Omar A.', grade: '3' }));
    await assertSucceeds(updateDoc(doc(fs(OWNER), m('m-unlinked')), { role: 'child' }));
    await assertSucceeds(updateDoc(doc(fs(OWNER), m('m-adult')), { deletedAt: new Date() }));
    await assertSucceeds(updateDoc(doc(fs(OWNER), m('m-adult')), { linkedUid: null }), 'unlink');
  });

  test('a new Owner links their own profile (sign-up)', async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), m('m-owner2')), member('Kareem 2', 'owner', OWNER)));
  });

  test('a joining adult sets up their own adult profile (current join flow)', async () => {
    await assertSucceeds(setDoc(doc(fs(ADULT), m('m-self')), member('Haitham', 'adult', ADULT)));
  });

  test('an adult claims exactly the profile their invite was bound to', async () => {
    await assertSucceeds(updateDoc(doc(fs(JOINER), m('m-bound')), { linkedUid: JOINER, updatedAt: serverTimestamp() }));
  });

  test('an adult edits the cosmetic fields of their own profile', async () => {
    await assertSucceeds(updateDoc(doc(fs(ADULT), m('m-adult')), { name: 'Haitham Z', avatarEmoji: '😎' }));
  });

  test('every member reads all profiles (second-device recovery downloads them)', async () => {
    await assertSucceeds(getDoc(doc(fs(ADULT), m('m-owner'))));
    await assertSucceeds(getDoc(doc(fs(JOINER), m('m-child'))));
  });
});

describe('P1 removed members', () => {
  test('the Owner revokes a joined adult; they lose all access', async () => {
    await assertSucceeds(deleteDoc(doc(fs(OWNER), `${F}/joinedUids/${ADULT}`)));
    await assertFails(getDoc(doc(fs(ADULT), t('t-owner'))));
    await assertFails(setDoc(doc(fs(ADULT), t('t-new')), task('After removal', { createdByUid: ADULT })));
    await assertFails(getDoc(doc(fs(ADULT), m('m-owner'))));
  });

  test('nobody but the Owner can revoke, and a joiner cannot revoke themselves or others', async () => {
    await assertFails(deleteDoc(doc(fs(ADULT), `${F}/joinedUids/${JOINER}`)));
    await assertFails(deleteDoc(doc(fs(ADULT), `${F}/joinedUids/${ADULT}`)));
  });
});

describe('P2 tasks — attacks are refused', () => {
  test('a task cannot be created claiming another account as its creator', async () => {
    // OWNER is not linked to m-adult, so this creator can't be verified.
    await assertFails(setDoc(doc(fs(ADULT), t('t-forged')),
      task('Forged', { createdByUid: OWNER, createdByMemberId: 'm-adult' })));
    await assertFails(setDoc(doc(fs(ADULT), t('t-forged2')),
      task('Forged', { createdByUid: STRANGER, createdByMemberId: 'm-unlinked' })));
  });

  test('only the Owner may upload a task with no creator account', async () => {
    await assertFails(setDoc(doc(fs(ADULT), t('t-nocreator')), task('No creator', { createdByMemberId: 'm-adult' })));
  });

  test("an adult who is neither creator nor assignee cannot change a task's content", async () => {
    await assertFails(updateDoc(doc(fs(ADULT), t('t-owner')), { title: 'Hijacked' }));
    await assertFails(updateDoc(doc(fs(ADULT), t('t-owner')), { dueDate: null, dueTimeMinutes: null }), 'remove due date');
    await assertFails(updateDoc(doc(fs(ADULT), t('t-owner')), { assigneeId: 'm-adult' }), 'reassign to self');
    await assertFails(updateDoc(doc(fs(ADULT), t('t-legacy')), { title: 'x' }), 'legacy task, not backfilled');
    await assertFails(updateDoc(doc(fs(JOINER), t('t-adult')), { reminderType: 'none' }), 'another member');
  });

  test('a content edit hidden inside a completion upload is refused', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), t('t-owner')), {
      isCompleted: true, completedAt: new Date(), completedByMemberId: 'm-adult', title: 'Sneaky',
    }));
  });

  test("assigning a task to a profile doesn't let another account edit as that profile", async () => {
    // t-child is assigned to a child (no account): only creator/Owner edit.
    await assertFails(updateDoc(doc(fs(ADULT), t('t-child')), { title: 'x' }));
  });

  test('createdByUid, createdByMemberId and createdAt can never be changed', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), t('t-owner')), { createdByUid: ADULT }));
    await assertFails(updateDoc(doc(fs(ADULT), t('t-owner')), { createdByMemberId: 'm-adult' }));
    await assertFails(updateDoc(doc(fs(ADULT), t('t-owner')), { createdAt: new Date() }));
    await assertFails(updateDoc(doc(fs(OWNER), t('t-adult')), { createdByUid: OWNER }), 'not even the Owner');
  });

  test("an adult cannot soft-delete (or restore) a task another account created", async () => {
    await assertFails(updateDoc(doc(fs(ADULT), t('t-owner')), { deletedAt: new Date() }));
    await testEnv.withSecurityRulesDisabled((ctx) =>
      updateDoc(doc(ctx.firestore(), t('t-owner')), { deletedAt: new Date() }));
    await assertFails(updateDoc(doc(fs(ADULT), t('t-owner')), { deletedAt: null }), 'restore');
  });

  test('a legacy task (no createdByUid) is not deletable by its claimed creator profile\'s adult', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), t('t-legacy')), { deletedAt: new Date() }));
  });

  test('claiming a legacy task by adding createdByUid is refused (only the Owner backfills, verified)', async () => {
    await assertFails(updateDoc(doc(fs(ADULT), t('t-legacy')), { createdByUid: ADULT }));
    await assertFails(updateDoc(doc(fs(OWNER), t('t-legacy')), { createdByUid: OWNER }), 'not the creator profile\'s link');
  });

  test('an old app\'s full upload that drops createdByUid from a new task is refused', async () => {
    await assertFails(setDoc(doc(fs(ADULT), t('t-adult')), task('Adult task edited', { createdByMemberId: 'm-adult' })));
  });

  test('no hard deletes of tasks, by anyone', async () => {
    await assertFails(deleteDoc(doc(fs(OWNER), t('t-owner'))));
    await assertFails(deleteDoc(doc(fs(ADULT), t('t-adult'))));
  });

  test('unknown fields are refused on a task', async () => {
    await assertFails(setDoc(doc(fs(ADULT), t('t-x')), { ...task('X', { createdByUid: ADULT }), isAdmin: true }));
  });

  test('bulk "Delete all" uploads are judged task by task: only allowed ones land', async () => {
    // TaskRepository.deleteOverdue queues one upsert per task; sync uploads
    // each separately. An adult's bulk delete over the Owner's task fails
    // for that task alone.
    await assertSucceeds(updateDoc(doc(fs(ADULT), t('t-adult')), { deletedAt: new Date() }));
    await assertFails(updateDoc(doc(fs(ADULT), t('t-owner')), { deletedAt: new Date() }));
    // And a single batch carrying a forbidden delete is refused as a whole.
    const db = fs(ADULT);
    const batch = writeBatch(db);
    batch.update(doc(db, t('t-legacy')), { title: 'ok' });
    batch.update(doc(db, t('t-owner')), { deletedAt: new Date() });
    await assertFails(batch.commit());
    assert.equal((await read(t('t-legacy'))).title, 'Legacy task', 'nothing in the batch landed');
  });

  test('a stranger can neither read nor write tasks', async () => {
    await assertFails(getDoc(doc(fs(STRANGER), t('t-owner'))));
    await assertFails(setDoc(doc(fs(STRANGER), t('t-s')), task('S', { createdByUid: STRANGER })));
  });
});

describe('P2 tasks — legitimate flows still work', () => {
  test('creating with your own account as creator', async () => {
    await assertSucceeds(setDoc(doc(fs(ADULT), t('t-new')), task('New', { createdByUid: ADULT, createdByMemberId: 'm-adult' })));
  });

  test("a series' next occurrence keeps its creator: the account linked to the creator profile", async () => {
    // Haitham completes Kareem's recurring task; the next copy stays Kareem's.
    await assertSucceeds(setDoc(doc(fs(ADULT), t('t-next')), task('Weekly', { createdByUid: OWNER, createdByMemberId: 'm-owner' })));
  });

  test("the Owner uploads tasks made before the family synced (no creator account)", async () => {
    await assertSucceeds(setDoc(doc(fs(OWNER), t('t-first-upload')), task('Old local task')));
  });

  test('the creator edits their own task (full sync upload)', async () => {
    const a = await read(t('t-adult'));
    await assertSucceeds(setDoc(doc(fs(ADULT), t('t-adult')), {
      ...a, title: 'Adult task (edited)', assigneeId: 'm-child', dueDate: new Date('2026-11-01'),
      dueTimeMinutes: 1020, updatedAt: serverTimestamp(),
    }));
  });

  test("the assignee's account edits a task assigned to them", async () => {
    await assertSucceeds(updateDoc(doc(fs(ADULT), t('t-assigned')), { title: 'Mine now', dueDate: null, dueTimeMinutes: null }));
    // …including handing it to someone else.
    await assertSucceeds(updateDoc(doc(fs(ADULT), t('t-assigned')), { assigneeId: 'm-owner' }));
  });

  test('the Owner edits any task, including legacy ones', async () => {
    await assertSucceeds(updateDoc(doc(fs(OWNER), t('t-adult')), { title: 'Owner edit' }));
    await assertSucceeds(updateDoc(doc(fs(OWNER), t('t-legacy')), { dueDate: new Date('2026-11-02') }));
  });

  test('any member ticks any task done and not done (full sync uploads)', async () => {
    const o = await read(t('t-owner'));
    await assertSucceeds(setDoc(doc(fs(ADULT), t('t-owner')), {
      ...o, isCompleted: true, completedAt: new Date(), completedByMemberId: 'm-child', updatedAt: serverTimestamp(),
    }));
    await assertSucceeds(updateDoc(doc(fs(JOINER), t('t-owner')), {
      isCompleted: false, completedAt: null, completedByMemberId: null,
    }));
    await assertSucceeds(updateDoc(doc(fs(ADULT), t('t-legacy')), { isCompleted: true }), 'legacy too');
  });

  test('the creator soft-deletes their task; the Owner soft-deletes any, including legacy', async () => {
    await assertSucceeds(updateDoc(doc(fs(ADULT), t('t-adult')), { deletedAt: new Date() }));
    await assertSucceeds(updateDoc(doc(fs(OWNER), t('t-owner')), { deletedAt: new Date() }));
    await assertSucceeds(updateDoc(doc(fs(OWNER), t('t-legacy')), { deletedAt: new Date() }));
  });

  test('the Owner backfills a legacy task from its creator profile\'s link; then that adult may edit and delete it', async () => {
    await assertSucceeds(updateDoc(doc(fs(OWNER), t('t-legacy')), { createdByUid: ADULT }));
    await assertSucceeds(updateDoc(doc(fs(ADULT), t('t-legacy')), { title: 'Mine again' }));
    await assertSucceeds(updateDoc(doc(fs(ADULT), t('t-legacy')), { deletedAt: new Date() }));
  });

  test('a re-sent identical upload (sync retry) is accepted, even from a non-editor', async () => {
    const a = await read(t('t-adult'));
    await assertSucceeds(setDoc(doc(fs(ADULT), t('t-adult')), { ...a, updatedAt: serverTimestamp() }));
    const o = await read(t('t-owner'));
    await assertSucceeds(setDoc(doc(fs(ADULT), t('t-owner')), { ...o, updatedAt: serverTimestamp() }));
  });
});
