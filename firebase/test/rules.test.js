import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  doc,
  getCountFromServer,
  getDoc,
  getDocs,
  limit,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-gradoku',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') },
  });
});
beforeEach(() => env.clearFirestore());
after(() => env.cleanup());

const player = (id) => env.authenticatedContext(id).firestore();
const own = (id) => doc(player(id), 'players', id);

// The same shape as FirestoreProgressRepository writes.
const progress = (changes = {}) => ({
  results: { 0: { stars: 3, moves: 4 } },
  resets: 0,
  updatedAt: serverTimestamp(),
  ...changes,
});

test('players can save, read and delete their own progress', async () => {
  await assertSucceeds(getDoc(own('ann')));
  await assertSucceeds(setDoc(own('ann'), progress()));
  await assertSucceeds(setDoc(own('ann'), progress({ resets: 1 })));
  await assertSucceeds(getDoc(own('ann')));
  await assertSucceeds(deleteDoc(own('ann')));
});

test('all 1000 levels fit', async () => {
  const results = Object.fromEntries(
    Array.from({ length: 1000 }, (_, i) => [i, { stars: 3, moves: 240 }]),
  );
  await assertSucceeds(setDoc(own('ann'), progress({ results })));
});

test("players can't touch anyone else's progress", async () => {
  await assertSucceeds(setDoc(own('ann'), progress()));
  const anns = doc(player('bob'), 'players', 'ann');
  await assertFails(getDoc(anns));
  await assertFails(setDoc(anns, progress()));
  await assertFails(deleteDoc(anns));
  await assertFails(getDocs(collection(player('bob'), 'players')));
});

test("nobody can do anything while signed out", async () => {
  const anns = doc(env.unauthenticatedContext().firestore(), 'players', 'ann');
  await assertFails(getDoc(anns));
  await assertFails(setDoc(anns, progress()));
  await assertFails(deleteDoc(anns));
});

test('other collections are closed', async () => {
  await assertFails(setDoc(doc(player('ann'), 'other', 'ann'), progress()));
});

test('progress must have the right shape', async () => {
  const { resets, ...incomplete } = progress();
  for (const data of [
    incomplete,
    progress({ extra: true }),
    progress({ results: 'x' }),
    progress({ resets: -1 }),
    progress({ resets: '1' }),
    progress({ updatedAt: new Date(0) }),
  ]) {
    await assertFails(setDoc(own('ann'), data));
  }
});

test("a reset can't be undone by an older device", async () => {
  await assertSucceeds(setDoc(own('ann'), progress({ resets: 2 })));
  await assertFails(setDoc(own('ann'), progress({ resets: 1 })));
});

const ownEntry = (id) => doc(player(id), 'leaderboard', id);

// The same shape as FirestoreLeaderboardRepository writes.
const entry = (changes = {}) => ({
  color: 31,
  animal: 39,
  stars: 5,
  solved: 2,
  ...changes,
});

const join = async (id) => {
  await assertSucceeds(setDoc(own(id), progress()));
  await assertSucceeds(setDoc(ownEntry(id), entry()));
};

test('players can join, update and leave the leaderboard', async () => {
  await assertSucceeds(getDoc(ownEntry('ann')));
  await join('ann');
  await assertSucceeds(updateDoc(ownEntry('ann'), { stars: 3000, solved: 1000 }));
  await assertSucceeds(setDoc(ownEntry('ann'), entry({ stars: 0, solved: 0 })));
  await assertSucceeds(deleteDoc(ownEntry('ann')));
});

test('everyone signed in sees the leaderboard but only changes their own entry', async () => {
  await join('ann');
  const all = collection(player('bob'), 'leaderboard');
  await assertSucceeds(getDocs(query(all, limit(50))));
  const above = query(all, where('stars', '>', 1));
  await assertSucceeds(getCountFromServer(query(above, limit(1000))));
  await assertFails(getCountFromServer(above));
  await assertFails(getDocs(all));
  await assertFails(getDocs(query(all, limit(1001))));
  await assertSucceeds(setDoc(own('bob'), progress()));
  const anns = doc(player('bob'), 'leaderboard', 'ann');
  await assertFails(setDoc(anns, entry()));
  await assertFails(updateDoc(anns, { stars: 2 }));
  await assertFails(deleteDoc(anns));

  const signedOut = env.unauthenticatedContext().firestore();
  await assertFails(getDocs(query(collection(signedOut, 'leaderboard'), limit(50))));
  await assertFails(getDoc(doc(signedOut, 'leaderboard', 'ann')));
});

test('leaderboard entries must be possible', async () => {
  await join('ann');
  const { stars, ...incomplete } = entry();
  for (const data of [
    incomplete,
    entry({ name: 'anything' }),
    entry({ color: 'red' }),
    entry({ color: 32 }),
    entry({ color: -1 }),
    entry({ animal: 40 }),
    entry({ animal: 1.5 }),
    entry({ stars: 7 }),
    entry({ stars: 1 }),
    entry({ stars: 3003, solved: 1001 }),
    entry({ stars: 0, solved: -1 }),
  ]) {
    await assertFails(setDoc(ownEntry('ann'), data));
  }
});

test('nobody can join without saved progress', async () => {
  await assertFails(setDoc(ownEntry('ann'), entry()));
});

test("deleting an account can't leave its leaderboard entry behind", async () => {
  await join('ann');
  await assertFails(deleteDoc(own('ann')));
  // Also works for players who never joined.
  await assertSucceeds(setDoc(own('bob'), progress()));
  for (const id of ['ann', 'bob']) {
    const db = player(id);
    await assertSucceeds(
      writeBatch(db)
        .delete(doc(db, 'players', id))
        .delete(doc(db, 'leaderboard', id))
        .commit(),
    );
  }
});
