import { readFileSync } from 'node:fs';
import { after, before, describe, test } from 'node:test';
import assert from 'node:assert/strict';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { arrayUnion, collection, doc, getDoc, getDocs, query, setDoc, updateDoc, where, writeBatch } from 'firebase/firestore';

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
    await setDoc(doc(db, 'topics/topicHomeMove'), {
      ownerId: 'bob', authorName: 'Bob', title: 'Adopted in B',
      circleId: 'b', origCircleId: 'b',
    });
    await setDoc(doc(db, 'topics/topicHomePrivate'), {
      ownerId: 'bob', authorName: 'Bob', title: 'Adopted, now private',
      circleId: null, origCircleId: 'b',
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
    const future = new Date(Date.now() + 10 * 24 * 60 * 60 * 1000);
    await setDoc(doc(db, 'invites/CODE11'), {
      circleId: 'a', origCircleName: 'A', inviterId: 'alice',
      origInviterName: 'Alice', emailLower: 'carol@example.com',
      status: 'pending', expiresAt: future, usedBy: null, usedAt: null,
    });
    await setDoc(doc(db, 'invites/CODE22'), {
      circleId: 'a', origCircleName: 'A', inviterId: 'alice',
      origInviterName: 'Alice', emailLower: 'dave@example.com',
      status: 'pending', expiresAt: future, usedBy: null, usedAt: null,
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

  test('adopted item cannot move circles, even through private', async () => {
    const bobDb = env.authenticatedContext('bob').firestore();
    // Direct move B -> A denied.
    await assertFails(updateDoc(doc(bobDb, 'topics/topicHomeMove'), {
      circleId: 'a',
    }));
    // Going private is allowed.
    await assertSucceeds(updateDoc(doc(bobDb, 'topics/topicHomeMove'), {
      circleId: null,
    }));
    // Resharing to a different circle denied; original allowed.
    await assertFails(updateDoc(doc(bobDb, 'topics/topicHomePrivate'), {
      circleId: 'a',
    }));
    await assertSucceeds(updateDoc(doc(bobDb, 'topics/topicHomePrivate'), {
      circleId: 'b',
    }));
    // origCircleId itself cannot be rewritten by the owner.
    await assertFails(updateDoc(doc(bobDb, 'topics/topicHomePrivate'), {
      origCircleId: 'a',
    }));
  });

  test('first adoption stamps origCircleId once', async () => {
    const bobDb = env.authenticatedContext('bob').firestore();
    await assertSucceeds(updateDoc(doc(bobDb, 'topics/topicB'), {
      origCircleId: 'b',
    }));
    await assertFails(updateDoc(doc(bobDb, 'topics/topicB'), {
      origCircleId: 'a',
    }));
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

  test('member can list shared topics for their circle, non-member cannot', async () => {
    const bobDb = env.authenticatedContext('bob').firestore();
    const snap = await assertSucceeds(
      getDocs(query(collection(bobDb, 'topics'), where('circleId', 'in', ['b']))),
    );
    assert.deepEqual(snap.docs.map((d) => d.id), ['topicB']);
    const aliceDb = env.authenticatedContext('alice').firestore();
    await assertFails(
      getDocs(query(collection(aliceDb, 'topics'), where('circleId', 'in', ['b']))),
    );
  });

  test('circle admin can list pending invites for their circle', async () => {
    const aliceDb = env.authenticatedContext('alice').firestore();
    const snap = await assertSucceeds(
      getDocs(query(collection(aliceDb, 'invites'), where('circleId', '==', 'a'))),
    );
    assert.deepEqual(snap.docs.map((d) => d.id).sort(), ['CODE11', 'CODE22']);
  });

  test('invite is readable only by circle admin and invited email', async () => {
    const carolDb = env.authenticatedContext('carol', {
      email: 'carol@example.com', email_verified: true,
    }).firestore();
    await assertSucceeds(getDoc(doc(carolDb, 'invites/CODE11')));
    const bobDb = env.authenticatedContext('bob', {
      email: 'bob@example.com', email_verified: true,
    }).firestore();
    await assertFails(getDoc(doc(bobDb, 'invites/CODE11')));
  });

  test('self-join without a valid invite is denied', async () => {
    const eveDb = env.authenticatedContext('eve', {
      email: 'eve@example.com', email_verified: true,
    }).firestore();
    await assertFails(updateDoc(doc(eveDb, 'circles/a'), {
      memberIds: arrayUnion('eve'), joinCode: 'CODE22',
    }));
  });

  test('invited verified email can join once with the code', async () => {
    const carolDb = env.authenticatedContext('carol', {
      email: 'carol@example.com', email_verified: true,
    }).firestore();
    const batch = writeBatch(carolDb);
    batch.update(doc(carolDb, 'invites/CODE11'), {
      status: 'used', usedBy: 'carol', usedAt: new Date(),
    });
    batch.update(doc(carolDb, 'circles/a'), {
      memberIds: arrayUnion('carol'), joinCode: 'CODE11',
    });
    await assertSucceeds(batch.commit());
    // The same code cannot join a second account.
    const malloryDb = env.authenticatedContext('mallory', {
      email: 'carol@example.com', email_verified: true,
    }).firestore();
    await assertFails(updateDoc(doc(malloryDb, 'circles/a'), {
      memberIds: arrayUnion('mallory'), joinCode: 'CODE11',
    }));
  });

  test('owner can revoke a pending invite', async () => {
    const aliceDb = env.authenticatedContext('alice').firestore();
    await assertSucceeds(updateDoc(doc(aliceDb, 'invites/CODE22'), {
      status: 'revoked',
    }));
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
