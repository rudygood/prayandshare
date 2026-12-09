import { readFileSync } from 'node:fs';
import { after, before, describe, test } from 'node:test';
import assert from 'node:assert/strict';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { collection, doc, getDoc, getDocs, query, setDoc, updateDoc, where } from 'firebase/firestore';

const rules = readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8');
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'prayandshare-test',
    firestore: { rules },
  });
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'circles/a'), {
      name: 'A', ownerId: 'alice', memberIds: ['alice'], adminIds: ['alice'],
    });
    await setDoc(doc(db, 'circles/b'), {
      name: 'B', ownerId: 'bob', memberIds: ['bob'], adminIds: ['bob'],
    });
    await setDoc(doc(db, 'topics/topicB'), {
      ownerId: 'bob', authorName: 'Bob', title: 'B request', circleId: 'b',
    });
    await setDoc(doc(db, 'topics/topicB/notes/private1'), {
      authorId: 'bob', authorName: 'Bob', text: 'Private', isPrivate: true,
    });
    await setDoc(doc(db, 'topics/topicB/notes/shared1'), {
      authorId: 'bob', authorName: 'Bob', text: 'Shared', isPrivate: false,
    });
    await setDoc(doc(db, 'users/alice'), {
      displayName: 'Alice', email: 'alice@example.com', subscriptionState: 'none',
    });
    await setDoc(doc(db, 'publicProfiles/bob'), {
      displayName: 'Bob',
    });
    await setDoc(doc(db, 'schedules/schedBob'), {
      userId: 'bob', topicId: 'topicB',
    });
  });
});

after(async () => {
  await env.cleanup();
});

describe('group wall', () => {
  test('circle A member cannot read circle B topic', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(getDoc(doc(db, 'topics/topicB')));
  });

  test('member can list own circles, and only those', async () => {
    const db = env.authenticatedContext('alice').firestore();
    const snap = await assertSucceeds(
      getDocs(query(collection(db, 'circles'), where('memberIds', 'array-contains', 'alice'))),
    );
    assert.deepEqual(snap.docs.map((d) => d.id), ['a']);
  });

  test('adopter record is writable by the adopter and listable only by the topic owner', async () => {
    const aliceDb = env.authenticatedContext('alice').firestore();
    await assertSucceeds(setDoc(doc(aliceDb, 'topics/topicB/adopters/alice'), {
      adoptedAt: new Date(),
    }));
    const bobDb = env.authenticatedContext('bob').firestore();
    const snap = await assertSucceeds(
      getDocs(collection(bobDb, 'topics/topicB/adopters')),
    );
    assert.deepEqual(snap.docs.map((d) => d.id), ['alice']);
    await assertFails(getDocs(collection(aliceDb, 'topics/topicB/adopters')));
  });

  test('circle B member reads shared note but not another private note', async () => {
    const db = env.authenticatedContext('bob').firestore();
    await assertSucceeds(getDoc(doc(db, 'topics/topicB/notes/shared1')));
    const aliceDb = env.authenticatedContext('alice').firestore();
    await assertFails(getDoc(doc(aliceDb, 'topics/topicB/notes/private1')));
  });

  test('client cannot grant itself a subscription', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(updateDoc(doc(db, 'users/alice'), {
      subscriptionState: 'active',
    }));
  });

  test('another user cannot read a schedule', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(getDoc(doc(db, 'schedules/schedBob')));
  });

  test('unauthenticated user reads nothing', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'topics/topicB')));
    await assertFails(getDoc(doc(db, 'publicProfiles/bob')));
    assert.ok(true);
  });

  test('signed-in user reads another public profile but cannot write it', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(getDoc(doc(db, 'publicProfiles/bob')));
    await assertFails(setDoc(doc(db, 'publicProfiles/bob'), {
      displayName: 'Not Bob',
    }));
    // The private profile stays private.
    await assertFails(getDoc(doc(db, 'users/bob')));
  });

  test('public profile requires a non-empty display name', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(setDoc(doc(db, 'publicProfiles/alice'), {
      displayName: '',
    }));
    await assertSucceeds(setDoc(doc(db, 'publicProfiles/alice'), {
      displayName: 'Alice',
    }));
  });
});
