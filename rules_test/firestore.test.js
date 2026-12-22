// One test per row of the "Expected results" tables in ../firestore.rules.
import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import {
  collectionGroup,
  doc,
  getDocs,
  serverTimestamp,
  Timestamp,
  updateDoc,
} from 'firebase/firestore';
import { clients, del, get, initEnv, list, seed, set, without } from './helpers.js';

let env;
let db;

before(async () => {
  env = await initEnv('firestore');
  db = clients(env, 'firestore');
});
beforeEach(() => env.clearFirestore());
after(() => env.cleanup());

const update = (client, path, data) => updateDoc(doc(client, path), data);
const at = (iso) => Timestamp.fromDate(new Date(iso));
const fromNow = (ms) => Timestamp.fromMillis(Date.now() + ms);
const DAY = 24 * 60 * 60 * 1000;

// Seeds `path` as alice's, then checks bob, an admin and a signed-out
// caller can neither read, list, write nor delete it.
async function othersDenied(path, data) {
  await seed(env, { [path]: data });
  const parent = path.slice(0, path.lastIndexOf('/'));
  for (const client of [db.bob, db.admin, db.signedOut]) {
    await assertFails(get(client, path));
    await assertFails(list(client, parent));
    await assertFails(set(client, path, data));
    await assertFails(del(client, path));
  }
}

describe('catalog', () => {
  const paths = {
    'exercises/{id}': ['exercises/bench_press', { name: 'Bench press', loggingType: 'weight_reps' }],
    'exercises/{id}/animation/x': ['exercises/bench_press/animation/main', { frames: 48, fps: 30 }],
    'animationKits/{id}': ['animationKits/barbell', { name: 'Barbell', version: 3 }],
    'programs/{id}': ['programs/ppl', { name: 'Push Pull Legs', premium: false }],
  };
  for (const [label, [path, data]] of Object.entries(paths)) {
    test(`${label}: signed out: read deny, write deny`, async () => {
      await assertFails(get(db.signedOut, path));
      await assertFails(set(db.signedOut, path, data));
    });

    test(`${label}: any signed-in user, guests included: read allow, write deny`, async () => {
      await seed(env, { [path]: data });
      for (const client of [db.alice, db.guest]) {
        await assertSucceeds(get(client, path));
        await assertFails(set(client, path, data));
        await assertFails(del(client, path));
      }
    });

    test(`${label}: admin claim: read allow, write allow`, async () => {
      await assertSucceeds(set(db.admin, path, data));
      await assertSucceeds(get(db.admin, path));
      await assertSucceeds(set(db.admin, path, { ...data, updated: true }));
      await assertSucceeds(del(db.admin, path));
    });
  }
});

describe('programs/{id}/detail/x', () => {
  const detail = { days: [{ name: 'Push', exercises: ['bench_press'] }] };
  const free = ['absent', 'false'];
  const premium = ['true', 'null', 'string', 'zero'];
  const path = (id) => `programs/${id}/detail/main`;

  beforeEach(() =>
    seed(env, {
      'programs/absent': { name: 'Free' },
      'programs/false': { name: 'Free', premium: false },
      'programs/true': { name: 'Premium', premium: true },
      'programs/null': { name: 'Premium', premium: null },
      'programs/string': { name: 'Premium', premium: 'false' },
      'programs/zero': { name: 'Premium', premium: 0 },
      ...Object.fromEntries(
        [...free, ...premium].map((id) => [path(id), detail]),
      ),
    }),
  );

  test('signed out: read deny, write deny', async () => {
    for (const id of [...free, ...premium]) {
      await assertFails(get(db.signedOut, path(id)));
      await assertFails(set(db.signedOut, path(id), detail));
    }
  });

  test('signed in, program premium absent or exactly false: read allow, write deny', async () => {
    for (const client of [db.alice, db.guest]) {
      for (const id of free) {
        await assertSucceeds(get(client, path(id)));
        await assertFails(set(client, path(id), detail));
      }
    }
  });

  test('signed in, program premium any other value, no active entitlement: read deny, write deny', async () => {
    const entitlements = [
      null,
      { premium: false, expiresAt: fromNow(DAY) },
      { premium: 'true', expiresAt: fromNow(DAY) },
      { expiresAt: fromNow(DAY) },
      { premium: true },
      { premium: true, expiresAt: fromNow(-DAY) },
    ];
    for (const entitlement of entitlements) {
      if (entitlement) await seed(env, { 'entitlements/alice': entitlement });
      for (const id of premium) {
        await assertFails(get(db.alice, path(id)));
        await assertFails(set(db.alice, path(id), detail));
      }
    }
  });

  test('signed in, program premium any other value, entitlement premium true and expiresAt > now: read allow, write deny', async () => {
    await seed(env, {
      'entitlements/alice': {
        premium: true,
        expiresAt: fromNow(DAY),
        productId: 'premium_yearly',
      },
    });
    for (const id of premium) {
      await assertSucceeds(get(db.alice, path(id)));
      await assertFails(set(db.alice, path(id), detail));
    }
  });

  test('signed in, program does not exist, no active entitlement: read deny, write deny', async () => {
    await assertFails(get(db.alice, path('missing')));
    await assertFails(set(db.alice, path('missing'), detail));
  });

  test('admin claim, any program: read allow, write allow', async () => {
    for (const id of [...free, ...premium, 'missing']) {
      await assertSucceeds(get(db.admin, path(id)));
      await assertSucceeds(set(db.admin, path(id), detail));
      await assertSucceeds(del(db.admin, path(id)));
    }
  });
});

describe('entitlements/{uid}', () => {
  const entitlement = () => ({
    premium: true,
    expiresAt: fromNow(DAY),
    productId: 'premium_yearly',
  });

  test('owner: read allow, write deny', async () => {
    await seed(env, { 'entitlements/alice': entitlement() });
    await assertSucceeds(get(db.alice, 'entitlements/alice'));
  });

  test('anyone else, admins included: read deny', async () => {
    await seed(env, { 'entitlements/alice': entitlement() });
    for (const client of [db.bob, db.guest, db.admin, db.signedOut]) {
      await assertFails(get(client, 'entitlements/alice'));
    }
  });

  test('any client create/update/delete, whatever the fields: deny', async () => {
    for (const client of [db.alice, db.admin]) {
      await assertFails(set(client, 'entitlements/alice', entitlement()));
      await assertFails(set(client, 'entitlements/alice', { note: 'x' }));
    }
    await seed(env, { 'entitlements/alice': entitlement() });
    for (const client of [db.alice, db.admin]) {
      await assertFails(update(client, 'entitlements/alice', { expiresAt: fromNow(365 * DAY) }));
      await assertFails(del(client, 'entitlements/alice'));
    }
  });
});

describe('admin-only reads', () => {
  const paths = {
    'announcements/{id}': ['announcements/a1', { title: 'New programs', sentAt: at('2026-11-01T09:00:00Z') }],
    'dashboard/{id}': ['dashboard/summary', { users: 120, premium: 14 }],
  };
  for (const [label, [path, data]] of Object.entries(paths)) {
    test(`${label}: admin claim: read allow, write deny`, async () => {
      await seed(env, { [path]: data });
      await assertSucceeds(get(db.admin, path));
      await assertFails(set(db.admin, path, data));
      await assertFails(del(db.admin, path));
    });

    test(`${label}: anyone else: read deny, write deny`, async () => {
      await seed(env, { [path]: data });
      for (const client of [db.alice, db.guest, db.signedOut]) {
        await assertFails(get(client, path));
        await assertFails(set(client, path, data));
      }
    });
  }
});

test('revenueEvents/{id}, dashboardRevenue/{day}: anyone, admins included: read deny, write deny', async () => {
  const docs = {
    'revenueEvents/e1': { type: 'INITIAL_PURCHASE', priceUsd: 39.99 },
    'dashboardRevenue/2026-11-01': { revenueUsd: 39.99 },
  };
  await seed(env, docs);
  for (const [path, data] of Object.entries(docs)) {
    for (const client of [db.admin, db.alice, db.signedOut]) {
      await assertFails(get(client, path));
      await assertFails(set(client, path, data));
    }
  }
});

describe('generator', () => {
  const options = { goals: ['strength', 'hypertrophy'], daysPerWeek: [2, 3, 4, 5, 6] };

  test('generator/options: signed out: read deny, write deny', async () => {
    await seed(env, { 'generator/options': options });
    await assertFails(get(db.signedOut, 'generator/options'));
    await assertFails(set(db.signedOut, 'generator/options', options));
  });

  test('generator/options: any signed-in user, guests included: read allow, write deny', async () => {
    await seed(env, { 'generator/options': options });
    for (const client of [db.alice, db.guest]) {
      await assertSucceeds(get(client, 'generator/options'));
      await assertFails(set(client, 'generator/options', options));
    }
  });

  test('generator/options: admin claim: read allow, write deny', async () => {
    await seed(env, { 'generator/options': options });
    await assertSucceeds(get(db.admin, 'generator/options'));
    await assertFails(set(db.admin, 'generator/options', options));
  });

  test('generator/rules, generator/rules/versions/{n}: anyone, admins included: read deny, write deny', async () => {
    const docs = {
      'generator/rules': { version: 3 },
      'generator/rules/versions/3': { publishedAt: at('2026-11-01T09:00:00Z') },
    };
    await seed(env, docs);
    for (const [path, data] of Object.entries(docs)) {
      for (const client of [db.admin, db.alice, db.signedOut]) {
        await assertFails(get(client, path));
        await assertFails(set(client, path, data));
      }
    }
  });
});

describe('users/{uid}/devices/{id}', () => {
  const id = '0123456789abcdef0123456789abcdef';
  const path = `users/alice/devices/${id}`;
  const device = () => ({
    model: 'iPhone16,2',
    platform: 'ios',
    osVersion: '19.1',
    appVersion: '1.4.0 (42)',
    lastSeenAt: serverTimestamp(),
  });

  test('owner: create/update only, validated, id 32 lowercase hex: read deny, write allow', async () => {
    await assertSucceeds(set(db.alice, path, device()));
    await assertSucceeds(set(db.alice, path, { ...device(), pushToken: 'fcm-token:abc123' }));
    await assertSucceeds(update(db.alice, path, { appVersion: '1.5.0 (50)', lastSeenAt: serverTimestamp() }));
    await assertSucceeds(set(db.guest, `users/guest/devices/${id}`, device()));

    await assertFails(get(db.alice, path));
    await assertFails(list(db.alice, 'users/alice/devices'));
    await assertFails(del(db.alice, path));

    for (const badId of [id.toUpperCase(), id.slice(1), `${id}0`, 'install-1']) {
      await assertFails(set(db.alice, `users/alice/devices/${badId}`, device()));
    }
    for (const bad of [
      without(device(), 'model'),
      without(device(), 'lastSeenAt'),
      { ...device(), platform: 'web' },
      { ...device(), model: 'x'.repeat(101) },
      { ...device(), osVersion: 19 },
      { ...device(), pushToken: '' },
      { ...device(), pushToken: 'x'.repeat(4097) },
      { ...device(), lastSeenAt: Timestamp.now() },
      { ...device(), locale: 'en_US' },
    ]) {
      await assertFails(set(db.alice, path, bad));
    }
    await assertFails(set(db.bob, path, device()));
    await assertFails(set(db.signedOut, path, device()));
  });

  test('admin claim: read allow, write deny', async () => {
    await seed(env, { [path]: { ...device(), lastSeenAt: Timestamp.now() } });
    await assertSucceeds(get(db.admin, path));
    await assertSucceeds(list(db.admin, 'users/alice/devices'));
    await assertFails(set(db.admin, path, device()));
    await assertFails(del(db.admin, path));
  });
});

describe('users/{uid}/** (any path not named)', () => {
  test('the owner included, at any depth: read deny, write deny', async () => {
    const message = {
      uid: 'alice',
      message: 'The rest timer stops.',
      source: 'profile',
      appVersion: '1.0.0 (1)',
      platform: 'ios',
      osVersion: '18.0',
      deviceModel: 'iPhone17,1',
      locale: 'en_US',
      status: 'open',
    };
    const docs = {
      'users/alice/settings/units': { weight: 'kg' },
      'users/alice/plans/p1/weeks/w1': { done: true },
      'users/alice/plans/p1/feedback/f1': message,
      'users/alice/workouts/w1/feedback/f1': message,
      'users/alice/feedback/f1/feedback/f1': message,
      'users/alice/plans/p1/devices/0123456789abcdef0123456789abcdef': { model: 'iPhone17,1' },
    };
    await seed(env, docs);
    for (const [path, data] of Object.entries(docs)) {
      const written = data === message ? { ...data, createdAt: serverTimestamp() } : data;
      for (const client of [db.alice, db.bob, db.signedOut]) {
        await assertFails(get(client, path));
        await assertFails(list(client, path.slice(0, path.lastIndexOf('/'))));
        await assertFails(set(client, path, written));
        await assertFails(set(client, `${path}x`, written));
        await assertFails(del(client, path));
      }
    }
    await assertFails(set(db.guest, 'users/guest/settings/units', { weight: 'lb' }));
    await assertFails(
      set(db.guest, 'users/guest/plans/p1/feedback/f1', {
        ...message,
        uid: 'guest',
        createdAt: serverTimestamp(),
      }),
    );
  });
});

test('anything else: anyone: read deny, write deny', async () => {
  const docs = { 'misc/x': { a: 1 }, 'programs/ppl/reviews/r1': { stars: 5 } };
  await seed(env, docs);
  for (const [path, data] of Object.entries(docs)) {
    for (const client of [db.admin, db.alice, db.signedOut]) {
      await assertFails(get(client, path));
      await assertFails(set(client, path, data));
    }
  }
});

describe('users/{uid}', () => {
  const path = 'users/alice';
  const user = { name: 'Alice', unit: 'kg' };
  const withSchedule = (schedule) => ({
    ...user,
    activeProgram: { programId: 'ppl', startedAt: at('2026-11-02T00:00:00Z'), schedule },
  });

  test('read, delete own document: allow', async () => {
    await seed(env, { [path]: user });
    await assertSucceeds(get(db.alice, path));
    await assertSucceeds(del(db.alice, path));
  });

  test('create/update without activeProgram, or one without schedule: allow', async () => {
    await assertSucceeds(set(db.alice, path, user));
    await assertSucceeds(update(db.alice, path, { name: 'Alice B' }));
    await assertSucceeds(
      update(db.alice, path, { activeProgram: { programId: 'ppl', weekdays: [1, 3, 5] } }),
    );
    await assertSucceeds(set(db.guest, 'users/guest', { activeProgram: { programId: 'ppl' } }));
  });

  test('... with schedule a map of 1-7 entries, keys "1"-"7", each value an int 0-6: allow', async () => {
    await assertSucceeds(set(db.alice, path, withSchedule({ 1: 0 })));
    await assertSucceeds(set(db.alice, path, withSchedule({ 1: 0, 3: 1, 5: 2 })));
    await assertSucceeds(
      update(db.alice, path, {
        'activeProgram.schedule': { 1: 0, 2: 1, 3: 2, 4: 3, 5: 4, 6: 5, 7: 6 },
      }),
    );
  });

  test('schedule empty, not a map, a key outside "1"-"7", a value not an int or outside 0-6: deny', async () => {
    for (const schedule of [{}, [0, 1, 2], 'mon', { 0: 0 }, { 8: 0 }, { mon: 0 }, { 1: '0' }, { 1: 1.5 }, { 1: -1 }, { 1: 7 }]) {
      await assertFails(set(db.alice, path, withSchedule(schedule)));
    }
    await seed(env, { [path]: user });
    await assertFails(update(db.alice, path, withSchedule({ 1: 7 })));
  });

  test('progressionSteps absent or a map of at most 1000 entries: allow', async () => {
    await assertSucceeds(set(db.alice, path, { ...user, progressionSteps: {} }));
    await assertSucceeds(set(db.alice, path, { ...user, progressionSteps: { ex_bench: 2.5 } }));
    await assertSucceeds(update(db.alice, path, { 'progressionSteps.ex_squat': 5 }));
    const steps = Object.fromEntries(Array.from({ length: 1000 }, (_, i) => [`ex_${i}`, 2.5]));
    await assertSucceeds(set(db.alice, path, { ...user, progressionSteps: steps }));
  });

  test('progressionSteps not a map or with more than 1000 entries: deny', async () => {
    for (const steps of [2.5, 'ex_bench', [2.5], null]) {
      await assertFails(set(db.alice, path, { ...user, progressionSteps: steps }));
    }
    const steps = Object.fromEntries(Array.from({ length: 1001 }, (_, i) => [`ex_${i}`, 2.5]));
    await assertFails(set(db.alice, path, { ...user, progressionSteps: steps }));
  });

  test("any request for another user's document, or signed out: deny", async () => {
    await seed(env, { [path]: user });
    for (const client of [db.bob, db.admin, db.signedOut]) {
      await assertFails(get(client, path));
      await assertFails(set(client, path, user));
      await assertFails(del(client, path));
    }
  });
});

describe('users/{uid}/cardio/{id}', () => {
  const path = 'users/alice/cardio/c1';
  const cardio = () => ({ type: 'run', date: at('2026-11-01T07:30:00Z'), durationS: 1800 });

  test('read, list, delete own session: allow', async () => {
    await seed(env, { [path]: cardio() });
    await assertSucceeds(get(db.alice, path));
    await assertSucceeds(list(db.alice, 'users/alice/cardio'));
    await assertSucceeds(del(db.alice, path));
  });

  test('create/update: type string, date timestamp, durationS 1-86400: allow', async () => {
    await assertSucceeds(set(db.alice, path, cardio()));
    await assertSucceeds(update(db.alice, path, { durationS: 1 }));
    await assertSucceeds(update(db.alice, path, { durationS: 86400 }));
    await assertSucceeds(set(db.guest, 'users/guest/cardio/c1', cardio()));
  });

  test('... plus numeric distanceKm/calories/avgHeartRate/incline: allow', async () => {
    await assertSucceeds(
      set(db.alice, path, { ...cardio(), distanceKm: 5.2, calories: 410, avgHeartRate: 152, incline: 1.5 }),
    );
  });

  test('... plus note string of at most 500 characters: allow', async () => {
    await assertSucceeds(set(db.alice, path, { ...cardio(), note: 'x'.repeat(500) }));
  });

  test('... plus fields the app does not know (kept by edits): allow', async () => {
    await assertSucceeds(set(db.alice, path, { ...cardio(), cadence: 172, source: 'watch' }));
  });

  test('missing type, date or durationS: deny', async () => {
    for (const key of ['type', 'date', 'durationS']) {
      await assertFails(set(db.alice, path, without(cardio(), key)));
    }
  });

  test('type not a string, date not a timestamp: deny', async () => {
    await assertFails(set(db.alice, path, { ...cardio(), type: 3 }));
    await assertFails(set(db.alice, path, { ...cardio(), date: '2026-11-01' }));
    await assertFails(set(db.alice, path, { ...cardio(), date: Date.now() }));
  });

  test('durationS 0, negative, above 86400 or not a number: deny', async () => {
    for (const durationS of [0, -60, 86401, '1800']) {
      await assertFails(set(db.alice, path, { ...cardio(), durationS }));
    }
  });

  test('an optional number field holding a string or other non-number: deny', async () => {
    for (const key of ['distanceKm', 'calories', 'avgHeartRate', 'incline']) {
      await assertFails(set(db.alice, path, { ...cardio(), [key]: '5' }));
      await assertFails(set(db.alice, path, { ...cardio(), [key]: null }));
    }
  });

  test('note not a string, or longer than 500 characters: deny', async () => {
    await assertFails(set(db.alice, path, { ...cardio(), note: 42 }));
    await assertFails(set(db.alice, path, { ...cardio(), note: 'x'.repeat(501) }));
  });

  test("any request for another user's sessions, or signed out: deny", async () => {
    await othersDenied(path, cardio());
  });
});

describe('users/{uid}/bodyEntries/{id}', () => {
  const path = 'users/alice/bodyEntries/b1';
  const entry = () => ({ date: at('2026-11-01T08:00:00Z') });

  test('read, list, delete own entry: allow', async () => {
    await seed(env, { [path]: entry() });
    await assertSucceeds(get(db.alice, path));
    await assertSucceeds(list(db.alice, 'users/alice/bodyEntries'));
    await assertSucceeds(del(db.alice, path));
  });

  test('create/update: date timestamp: allow', async () => {
    await assertSucceeds(set(db.alice, path, entry()));
    await assertSucceeds(update(db.alice, path, { date: at('2026-11-02T08:00:00Z') }));
  });

  test('... plus numeric weightKg, measurements map, photos map: allow', async () => {
    await assertSucceeds(
      set(db.alice, path, {
        ...entry(),
        weightKg: 72.4,
        measurements: { waist: 81.5, chest: 99, leftUpperArm: 34 },
        photos: { front: 'users/alice/photos/b1/front-1761984000000.jpg' },
      }),
    );
    await assertSucceeds(set(db.alice, path, { ...entry(), measurements: {}, photos: {} }));
  });

  test('... plus keys the app does not know in either map: allow', async () => {
    await assertSucceeds(
      set(db.alice, path, {
        ...entry(),
        measurements: { waist: 81.5, wrist: '16' },
        photos: { front: 'a.jpg', side: 3 },
      }),
    );
  });

  test('... plus fields the app does not know (kept by edits): allow', async () => {
    await assertSucceeds(set(db.alice, path, { ...entry(), bodyFatPct: 18.5 }));
  });

  test('missing date, or date not a timestamp: deny', async () => {
    await assertFails(set(db.alice, path, { weightKg: 72.4 }));
    await assertFails(set(db.alice, path, { date: '2026-11-01' }));
  });

  test('weightKg not a number, measurements or photos not a map: deny', async () => {
    await assertFails(set(db.alice, path, { ...entry(), weightKg: '72.4' }));
    await assertFails(set(db.alice, path, { ...entry(), measurements: [81.5] }));
    await assertFails(set(db.alice, path, { ...entry(), photos: 'front.jpg' }));
  });

  test('a known measurement not a number, a known pose not a string: deny', async () => {
    await assertFails(set(db.alice, path, { ...entry(), measurements: { waist: '81.5' } }));
    await assertFails(set(db.alice, path, { ...entry(), measurements: { rightCalf: null } }));
    await assertFails(set(db.alice, path, { ...entry(), photos: { back: 1 } }));
  });

  test("any request for another user's entries, or signed out: deny", async () => {
    await othersDenied(path, entry());
  });
});

describe('users/{uid}/programs/{id}', () => {
  const path = 'users/alice/programs/p1';
  const program = () => ({
    name: 'Push Pull Legs',
    days: [
      { name: 'Push', exercises: ['bench_press'] },
      { name: 'Pull', exercises: ['barbell_row'] },
      { name: 'Legs', exercises: ['back_squat'] },
    ],
    origin: 'own',
  });

  test('read, list, delete own program: allow', async () => {
    await seed(env, { [path]: program() });
    await assertSucceeds(get(db.alice, path));
    await assertSucceeds(list(db.alice, 'users/alice/programs'));
    await assertSucceeds(del(db.alice, path));
  });

  test('create/update: name string of 1-60 characters, days a list of 1-7 entries, origin "own", "catalog" or "generated": allow', async () => {
    for (const origin of ['own', 'catalog', 'generated']) {
      await assertSucceeds(set(db.alice, path, { ...program(), origin }));
    }
    await assertSucceeds(set(db.alice, path, { ...program(), name: 'x', days: [{}] }));
    await assertSucceeds(
      set(db.alice, path, { ...program(), name: 'x'.repeat(60), days: Array(7).fill({}) }),
    );
    await assertSucceeds(
      update(db.alice, path, { name: 'PPL', length: 1, days: [{}], updatedAt: serverTimestamp() }),
    );
  });

  test('... plus premium true or false: allow', async () => {
    await assertSucceeds(set(db.alice, path, { ...program(), premium: true }));
    await assertSucceeds(set(db.alice, path, { ...program(), premium: false }));
  });

  test('... plus fields the app does not know (kept by edits): allow', async () => {
    await assertSucceeds(set(db.alice, path, { ...program(), catalogId: 'ppl', weeks: 8 }));
  });

  test('missing name, days or origin: deny', async () => {
    for (const key of ['name', 'days', 'origin']) {
      await assertFails(set(db.alice, path, without(program(), key)));
    }
  });

  test('premium not a boolean: deny', async () => {
    for (const premium of ['true', 1, null]) {
      await assertFails(set(db.alice, path, { ...program(), premium }));
    }
  });

  test('name empty, longer than 60 characters or not a string: deny', async () => {
    for (const name of ['', 'x'.repeat(61), 7]) {
      await assertFails(set(db.alice, path, { ...program(), name }));
    }
  });

  test('days empty, more than 7 entries or not a list: deny', async () => {
    for (const days of [[], Array(8).fill({}), { 0: {} }]) {
      await assertFails(set(db.alice, path, { ...program(), days }));
    }
  });

  test('origin any other value: deny', async () => {
    for (const origin of ['shared', 'Own', null]) {
      await assertFails(set(db.alice, path, { ...program(), origin }));
    }
  });

  test("any request for another user's programs, or signed out: deny", async () => {
    await othersDenied(path, program());
  });
});

describe('users/{uid}/workouts/{id}', () => {
  const path = 'users/alice/workouts/w1';
  const exercise = { exerciseId: 'bench_press', sets: [{ weightKg: 60, reps: 8 }] };
  const workout = () => ({
    startedAt: at('2026-11-01T10:00:00Z'),
    finishedAt: at('2026-11-01T11:05:00Z'),
    name: 'Push',
    exercises: [exercise],
    exerciseIds: ['bench_press'],
  });

  test('read, list, delete own workout: allow', async () => {
    await seed(env, { [path]: workout() });
    await assertSucceeds(get(db.alice, path));
    await assertSucceeds(list(db.alice, 'users/alice/workouts'));
    await assertSucceeds(del(db.alice, path));
  });

  test('create/update: timestamps, finishedAt not before startedAt, name 1-100, exercises and exerciseIds lists of 1-40: allow', async () => {
    await assertSucceeds(set(db.alice, path, workout()));
    await assertSucceeds(update(db.alice, path, { finishedAt: workout().startedAt }));
    await assertSucceeds(
      set(db.alice, path, {
        ...workout(),
        name: 'x'.repeat(100),
        exercises: Array(40).fill(exercise),
        exerciseIds: Array(40).fill('bench_press'),
      }),
    );
  });

  test('... plus programId string, dayIndex int 0-6, note string of at most 1000 characters: allow', async () => {
    for (const dayIndex of [0, 6]) {
      await assertSucceeds(
        set(db.alice, path, { ...workout(), programId: 'ppl', dayIndex, note: 'x'.repeat(1000) }),
      );
    }
  });

  test('missing startedAt, finishedAt, name, exercises or exerciseIds: deny', async () => {
    for (const key of ['startedAt', 'finishedAt', 'name', 'exercises', 'exerciseIds']) {
      await assertFails(set(db.alice, path, without(workout(), key)));
    }
  });

  test('finishedAt before startedAt, either not a timestamp: deny', async () => {
    await assertFails(set(db.alice, path, { ...workout(), finishedAt: at('2026-11-01T09:59:59Z') }));
    await assertFails(set(db.alice, path, { ...workout(), startedAt: '2026-11-01T10:00:00Z' }));
    await assertFails(set(db.alice, path, { ...workout(), finishedAt: Date.now() }));
  });

  test('name empty, longer than 100 characters or not a string: deny', async () => {
    for (const name of ['', 'x'.repeat(101), 1]) {
      await assertFails(set(db.alice, path, { ...workout(), name }));
    }
  });

  test('exercises or exerciseIds empty, above 40 entries or not a list: deny', async () => {
    for (const exercises of [[], Array(41).fill(exercise), exercise]) {
      await assertFails(set(db.alice, path, { ...workout(), exercises }));
    }
    for (const exerciseIds of [[], Array(41).fill('bench_press'), 'bench_press']) {
      await assertFails(set(db.alice, path, { ...workout(), exerciseIds }));
    }
  });

  test('programId not a string, dayIndex not an int or outside 0-6: deny', async () => {
    await assertFails(set(db.alice, path, { ...workout(), programId: 3 }));
    for (const dayIndex of [1.5, '1', -1, 7]) {
      await assertFails(set(db.alice, path, { ...workout(), dayIndex }));
    }
  });

  test('note not a string, or longer than 1000 characters: deny', async () => {
    await assertFails(set(db.alice, path, { ...workout(), note: ['x'] }));
    await assertFails(set(db.alice, path, { ...workout(), note: 'x'.repeat(1001) }));
  });

  test('any other field: deny', async () => {
    await assertFails(set(db.alice, path, { ...workout(), volumeKg: 2400 }));
    await seed(env, { [path]: workout() });
    await assertFails(update(db.alice, path, { updatedAt: serverTimestamp() }));
  });

  test("any request for another user's workouts, or signed out: deny", async () => {
    await othersDenied(path, workout());
  });
});

describe('users/{uid}/exerciseStats/{exerciseId}', () => {
  const path = 'users/alice/exerciseStats/bench_press';
  const point = { at: at('2026-11-01T11:00:00Z'), e1rm: 75 };
  const stats = () => ({
    records: { heaviestWeight: 70, bestE1rm: 78.5 },
    history: [point],
  });

  test('read, list, delete own stats: allow', async () => {
    await seed(env, { [path]: stats() });
    await assertSucceeds(get(db.alice, path));
    await assertSucceeds(list(db.alice, 'users/alice/exerciseStats'));
    await assertSucceeds(del(db.alice, path));
  });

  test('create/update: records map, history list of at most 1000 points, optional last map: allow', async () => {
    await assertSucceeds(set(db.alice, path, stats()));
    await assertSucceeds(
      set(db.alice, path, {
        records: {
          heaviestWeight: 70,
          bestE1rm: 78.5,
          bestSetVolume: 560,
          mostReps: 12,
          longestDuration: 60,
        },
        last: { at: point.at, sets: [{ weightKg: 70, reps: 5 }] },
        history: Array(1000).fill(point),
      }),
    );
    await assertSucceeds(set(db.alice, path, { records: {}, history: [] }));
    await assertSucceeds(update(db.alice, path, { 'records.mostReps': 15 }));
  });

  test('records with a key other than the five known ones: deny', async () => {
    await assertFails(set(db.alice, path, { ...stats(), records: { heaviestWeight: 70, bestPace: 300 } }));
  });

  test('records not a map, last not a map, history not a list or above 1000 points, or missing records or history: deny', async () => {
    await assertFails(set(db.alice, path, { ...stats(), records: [70] }));
    await assertFails(set(db.alice, path, { ...stats(), last: [point] }));
    await assertFails(set(db.alice, path, { ...stats(), history: { 0: point } }));
    await assertFails(set(db.alice, path, { ...stats(), history: Array(1001).fill(point) }));
    await assertFails(set(db.alice, path, without(stats(), 'records')));
    await assertFails(set(db.alice, path, without(stats(), 'history')));
  });

  test('any other field: deny', async () => {
    await assertFails(set(db.alice, path, { ...stats(), exerciseId: 'bench_press' }));
  });

  test("any request for another user's stats, or signed out: deny", async () => {
    await othersDenied(path, stats());
  });
});

describe('users/{uid}/customExercises/{id}', () => {
  const id = 'custom_abcdefghij0123456789';
  const path = `users/alice/customExercises/${id}`;
  const custom = () => ({
    name: 'Landmine press',
    loggingType: 'weight_reps',
    mainMuscles: ['front_delt'],
    secondaryMuscles: ['triceps', 'oblique'],
    equipment: ['landmine', 'barbell'],
  });

  test('read, list, delete own custom exercise: allow', async () => {
    await seed(env, { [path]: custom() });
    await assertSucceeds(get(db.alice, path));
    await assertSucceeds(list(db.alice, 'users/alice/customExercises'));
    await assertSucceeds(del(db.alice, path));
  });

  test('create/update, id custom_ + 20 letters or digits, name 1-60, known codes, lists may be empty: allow', async () => {
    await assertSucceeds(set(db.alice, path, custom()));
    await assertSucceeds(update(db.alice, path, { name: 'x'.repeat(60), secondaryMuscles: [], equipment: [] }));
    await assertSucceeds(
      set(db.alice, 'users/alice/customExercises/custom_ABCDEFGHIJKLMNOPQRST', {
        ...custom(),
        name: 'x',
        loggingType: 'duration',
        equipment: ['bodyweight'],
      }),
    );
  });

  test('... plus note string of 1-500 characters: allow', async () => {
    await assertSucceeds(set(db.alice, path, { ...custom(), note: 'x' }));
    await assertSucceeds(set(db.alice, path, { ...custom(), note: 'x'.repeat(500) }));
  });

  test('id without the custom_ prefix or not an auto id: deny', async () => {
    for (const badId of [
      'abcdefghij0123456789',
      'own_abcdefghij0123456789',
      'custom_abcdefghij012345678',
      'custom_abcdefghij01234567890',
      'custom_abcdefghij012345678_',
    ]) {
      await assertFails(set(db.alice, `users/alice/customExercises/${badId}`, custom()));
    }
  });

  test('a field missing (note excepted) or any other field: deny', async () => {
    for (const key of ['name', 'loggingType', 'mainMuscles', 'secondaryMuscles', 'equipment']) {
      await assertFails(set(db.alice, path, without(custom(), key)));
    }
    await assertFails(set(db.alice, path, { ...custom(), createdAt: serverTimestamp() }));
  });

  test('name empty, longer than 60 or not a string: deny', async () => {
    for (const name of ['', 'x'.repeat(61), ['Landmine press']]) {
      await assertFails(set(db.alice, path, { ...custom(), name }));
    }
  });

  test('unknown loggingType, muscle or equipment code: deny', async () => {
    await assertFails(set(db.alice, path, { ...custom(), loggingType: 'distance' }));
    await assertFails(set(db.alice, path, { ...custom(), mainMuscles: ['chest'] }));
    await assertFails(set(db.alice, path, { ...custom(), secondaryMuscles: ['neck'] }));
    await assertFails(set(db.alice, path, { ...custom(), equipment: ['treadmill'] }));
  });

  test('no main muscle; a muscle twice, or both main and secondary: deny', async () => {
    await assertFails(set(db.alice, path, { ...custom(), mainMuscles: [] }));
    await assertFails(set(db.alice, path, { ...custom(), mainMuscles: ['pec', 'pec'] }));
    await assertFails(set(db.alice, path, { ...custom(), secondaryMuscles: ['triceps', 'triceps'] }));
    await assertFails(set(db.alice, path, { ...custom(), secondaryMuscles: ['front_delt'] }));
  });

  test('equipment twice, or bodyweight with anything else: deny', async () => {
    await assertFails(set(db.alice, path, { ...custom(), equipment: ['dumbbell', 'dumbbell'] }));
    await assertFails(set(db.alice, path, { ...custom(), equipment: ['bodyweight', 'bench'] }));
  });

  test('note empty, longer than 500 or not a string: deny', async () => {
    for (const note of ['', 'x'.repeat(501), 5]) {
      await assertFails(set(db.alice, path, { ...custom(), note }));
    }
  });

  test("any request for another user's custom exercises, or signed out: deny", async () => {
    await othersDenied(path, custom());
  });
});

describe('users/{uid}/feedback/{id}', () => {
  const path = 'users/alice/feedback/f1';
  const feedback = () => ({
    uid: 'alice',
    message: 'The rest timer stops when the screen locks.',
    source: 'profile',
    appVersion: '1.4.0 (42)',
    platform: 'ios',
    osVersion: '19.1',
    deviceModel: 'iPhone16,2',
    locale: 'en_US',
    status: 'open',
    createdAt: serverTimestamp(),
  });
  const stored = (extra) => ({ ...feedback(), createdAt: at('2026-11-01T12:00:00Z'), ...extra });

  test('create: uid equal to the path\'s, message 1-2000, source profile or rating, details at most 100, status "open", createdAt the server time: allow', async () => {
    await assertSucceeds(set(db.alice, path, feedback()));
    await assertSucceeds(
      set(db.alice, 'users/alice/feedback/f2', {
        ...feedback(),
        message: 'x'.repeat(2000),
        source: 'rating',
        locale: 'x'.repeat(100),
      }),
    );
    await assertSucceeds(
      set(db.alice, 'users/alice/feedback/f3', { ...feedback(), message: 'x', appVersion: '' }),
    );
    await assertSucceeds(set(db.guest, 'users/guest/feedback/f1', { ...feedback(), uid: 'guest' }));
  });

  test('... plus email string of 3-254 characters: allow', async () => {
    await assertSucceeds(set(db.alice, path, { ...feedback(), email: 'a@b' }));
    await assertSucceeds(
      set(db.alice, 'users/alice/feedback/f2', { ...feedback(), email: `${'x'.repeat(242)}@example.com` }),
    );
  });

  test('a field missing (email excepted) or any other field: deny', async () => {
    for (const key of Object.keys(feedback())) {
      await assertFails(set(db.alice, path, without(feedback(), key)));
    }
    await assertFails(set(db.alice, path, { ...feedback(), rating: 5 }));
  });

  test('uid of another user; message empty, too long or not a string: deny', async () => {
    await assertFails(set(db.alice, path, { ...feedback(), uid: 'bob' }));
    for (const message of ['', 'x'.repeat(2001), 42]) {
      await assertFails(set(db.alice, path, { ...feedback(), message }));
    }
    await assertFails(set(db.bob, path, { ...feedback(), uid: 'bob' }));
    await assertFails(set(db.signedOut, path, feedback()));
  });

  test('another source; a detail too long or not a string: deny', async () => {
    await assertFails(set(db.alice, path, { ...feedback(), source: 'settings' }));
    for (const key of ['appVersion', 'platform', 'osVersion', 'deviceModel', 'locale']) {
      await assertFails(set(db.alice, path, { ...feedback(), [key]: 'x'.repeat(101) }));
      await assertFails(set(db.alice, path, { ...feedback(), [key]: 19 }));
    }
  });

  test('status other than "open"; createdAt not the server time: deny', async () => {
    for (const status of ['closed', 'replied']) {
      await assertFails(set(db.alice, path, { ...feedback(), status }));
    }
    await assertFails(set(db.alice, path, { ...feedback(), createdAt: Timestamp.now() }));
  });

  test("read, list, update or delete of the owner's own messages: deny", async () => {
    await seed(env, { [path]: stored() });
    await assertFails(get(db.alice, path));
    await assertFails(list(db.alice, 'users/alice/feedback'));
    await assertFails(update(db.alice, path, { message: 'Edited' }));
    await assertFails(update(db.alice, path, { status: 'closed' }));
    await assertFails(del(db.alice, path));
  });

  test('admin: read, list (collection group `feedback`): allow', async () => {
    await seed(env, { [path]: stored(), 'users/bob/feedback/f1': stored({ uid: 'bob' }) });
    await assertSucceeds(get(db.admin, path));
    await assertSucceeds(list(db.admin, 'users/alice/feedback'));
    await assertSucceeds(getDocs(collectionGroup(db.admin, 'feedback')));
  });

  test('admin: update changing only status, to "open" or "closed": allow', async () => {
    await seed(env, { [path]: stored() });
    await assertSucceeds(update(db.admin, path, { status: 'closed' }));
    await assertSucceeds(update(db.admin, path, { status: 'open' }));
  });

  test('... to "replied" when the message has lastReplyAt: allow', async () => {
    await seed(env, { [path]: stored({ status: 'closed', lastReplyAt: at('2026-11-02T09:00:00Z') }) });
    await assertSucceeds(update(db.admin, path, { status: 'replied' }));
  });

  test('... to "replied" without lastReplyAt, or to any other status: deny', async () => {
    await seed(env, { [path]: stored() });
    await assertFails(update(db.admin, path, { status: 'replied' }));
    for (const status of ['pending', 'Closed', null]) {
      await assertFails(update(db.admin, path, { status }));
    }
  });

  test('admin: update of any other field; create; delete: deny', async () => {
    await seed(env, { [path]: stored({ lastReplyAt: at('2026-11-02T09:00:00Z') }) });
    await assertFails(update(db.admin, path, { message: 'Edited' }));
    await assertFails(update(db.admin, path, { status: 'closed', message: 'Edited' }));
    await assertFails(update(db.admin, path, { lastReplyAt: serverTimestamp() }));
    await assertFails(set(db.admin, 'users/alice/feedback/f2', feedback()));
    await assertFails(del(db.admin, path));
  });

  test("admin: read, list the message's replies: allow", async () => {
    const reply = { body: 'Fixed in 1.4.1, thanks!', sentAt: at('2026-11-02T09:00:00Z') };
    await seed(env, { [path]: stored(), [`${path}/replies/r1`]: reply });
    await assertSucceeds(get(db.admin, `${path}/replies/r1`));
    await assertSucceeds(list(db.admin, `${path}/replies`));
  });

  test('anyone, admins and the owner included: write a reply; the owner: read a reply: deny', async () => {
    const reply = { body: 'Fixed in 1.4.1, thanks!', sentAt: at('2026-11-02T09:00:00Z') };
    await seed(env, { [path]: stored(), [`${path}/replies/r1`]: reply });
    for (const client of [db.admin, db.alice, db.bob]) {
      await assertFails(set(client, `${path}/replies/r2`, reply));
      await assertFails(update(client, `${path}/replies/r1`, { body: 'Edited' }));
      await assertFails(del(client, `${path}/replies/r1`));
    }
    await assertFails(get(db.alice, `${path}/replies/r1`));
    await assertFails(list(db.alice, `${path}/replies`));
  });
});
