// One test per row of the "Expected results" table in ../storage.rules.
import { after, before, beforeEach, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { deleteObject, getMetadata, ref, uploadBytes } from 'firebase/storage';
import { clients, initEnv, jpeg, seedFiles } from './helpers.js';

let env;
let storage;

before(async () => {
  env = await initEnv('storage');
  storage = clients(env, 'storage');
});
beforeEach(() => env.clearStorage());
after(() => env.cleanup());

const MB = 1024 * 1024;
const photo = 'users/alice/photos/entry1/front-1761984000000.jpg';

const read = (client, path) => getMetadata(ref(client, path));
const remove = (client, path) => deleteObject(ref(client, path));
const upload = (client, path, { size = 1024, contentType = 'image/jpeg' } = {}) =>
  uploadBytes(ref(client, path), jpeg(size), { contentType });

test('read, delete as the signed-in user `uid` (guests included): allow', async () => {
  const guestPhoto = 'users/guest/photos/entry1/back-1761984000000.jpg';
  await seedFiles(env, [photo, guestPhoto]);
  await assertSucceeds(read(storage.alice, photo));
  await assertSucceeds(remove(storage.alice, photo));
  await assertSucceeds(read(storage.guest, guestPhoto));
  await assertSucceeds(remove(storage.guest, guestPhoto));
});

test('create/update as `uid`: contentType image/jpeg, under 5 MB: allow', async () => {
  for (const pose of ['front', 'right', 'left', 'back']) {
    await assertSucceeds(upload(storage.alice, `users/alice/photos/entry1/${pose}-1761984000000.jpg`));
  }
  await assertSucceeds(upload(storage.alice, photo, { size: 2 * MB }));
  await assertSucceeds(upload(storage.alice, photo, { size: 5 * MB - 1 }));
  await assertSucceeds(upload(storage.guest, 'users/guest/photos/entry1/front-1.jpg'));
});

test('create/update of any other type, 5 MB or more: deny', async () => {
  for (const contentType of ['image/png', 'image/heic', 'application/octet-stream']) {
    await assertFails(upload(storage.alice, photo, { contentType }));
  }
  await assertFails(upload(storage.alice, photo, { size: 5 * MB }));
  await seedFiles(env, [photo]);
  await assertFails(upload(storage.alice, photo, { contentType: 'image/png' }));
  await assertFails(upload(storage.alice, photo, { size: 5 * MB }));
});

test("any other file name in the entry's folder: deny", async () => {
  for (const name of [
    'front.jpg',
    'side-1761984000000.jpg',
    'Front-1761984000000.jpg',
    'front-1761984000000.jpeg',
    'front-1761984000000.png',
    'front-abc.jpg',
    'front-1761984000000.jpg.tmp',
    'notes.txt',
  ]) {
    await assertFails(upload(storage.alice, `users/alice/photos/entry1/${name}`));
  }
});

test('any request by anyone else, or signed out: deny', async () => {
  await seedFiles(env, [photo]);
  for (const client of [storage.bob, storage.admin, storage.signedOut]) {
    await assertFails(read(client, photo));
    await assertFails(upload(client, photo));
    await assertFails(upload(client, 'users/alice/photos/entry2/front-1.jpg'));
    await assertFails(remove(client, photo));
  }
});

test('any other path: deny', async () => {
  const paths = [
    'users/alice/avatar.jpg',
    'users/alice/photos/front-1761984000000.jpg',
    'users/alice/photos/entry1/sub/front-1761984000000.jpg',
    'users/alice/exports/front-1761984000000.jpg',
    'exercises/bench_press/front-1761984000000.jpg',
  ];
  await seedFiles(env, paths);
  for (const path of paths) {
    for (const client of [storage.alice, storage.admin]) {
      await assertFails(read(client, path));
      await assertFails(upload(client, path));
      await assertFails(remove(client, path));
    }
  }
});
