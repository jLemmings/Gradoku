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
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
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
