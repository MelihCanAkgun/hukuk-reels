import {test, afterEach} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import worker, {tokenHash} from '../src/worker.js';

const tokens = ['a'.repeat(43), 'b'.repeat(43)];
const testToken = 'c'.repeat(43);
const realNow = Date.now;
afterEach(() => { Date.now = realNow; });
const BASE = Date.UTC(2026, 11, 9, 12, 0, 0);
const setNow = ms => { Date.now = () => ms; };

async function setup({withTestPlayer = false} = {}) {
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  if (!db.prepare('PRAGMA table_info(garden_moves)').all().some(c => c.name === 'dir'))
    db.exec(readFileSync(new URL('../migrations/0024_garden_dir.sql', import.meta.url), 'utf8'));
  for (let i = 0; i < 2; i++) {
    db.prepare('INSERT INTO players(id, token_hash, name, active) VALUES (?, ?, ?, 1)')
      .run(i + 1, await tokenHash(tokens[i]), ['mqcan', 'ari'][i]);
  }
  const env = {
    APP_ORIGIN: 'https://app.example',
    APP_URL: 'https://app.example/',
    ...(withTestPlayer ? {TEST_PLAYER_HASH: await tokenHash(testToken)} : {}),
    DB: {
      prepare(sql) {
        let args = [];
        const stmt = db.prepare(sql);
        return {
          bind(...v) { args = v; return this; },
          async first() { return stmt.get(...args) || null; },
          async all() { return {results: stmt.all(...args)}; },
          async run() { return stmt.run(...args); },
        };
      },
    },
  };
  async function call(path, data, {id = 0, token, method} = {}) {
    const auth = token === null ? null : (token ?? tokens[id]);
    const headers = {Origin: env.APP_ORIGIN};
    if (auth) headers.Authorization = 'Bearer ' + auth;
    const response = await worker.fetch(new Request('https://worker.example' + path, {
      method: method ?? (data === undefined ? 'GET' : 'POST'),
      headers,
      ...(data === undefined ? {} : {body: JSON.stringify(data)}),
    }), env, {waitUntil() {}});
    return {status: response.status, data: await response.json()};
  }
  return {db, env, call};
}

test('migration 0017 creates garden tables idempotently without touching existing rows', () => {
  const db = new DatabaseSync(':memory:');
  db.exec('CREATE TABLE players (id INTEGER PRIMARY KEY); INSERT INTO players(id) VALUES (1), (2);');
  const sql = readFileSync(new URL('../migrations/0017_garden_layout.sql', import.meta.url), 'utf8');
  db.exec(sql);
  db.exec(sql);
  const meta = db.prepare('SELECT id, rev, reset_at FROM garden_meta').all().map(r => ({...r}));
  assert.deepEqual(meta, [{id: 1, rev: 0, reset_at: 0}]);
  assert.throws(() => db.prepare('INSERT INTO garden_meta(id, rev, reset_at) VALUES (2, 0, 0)').run());
});

test('LWW ordering per uid and rev bumping only when applied', async () => {
  setNow(BASE);
  const {call} = await setup();

  let r = await call('/garden');
  assert.equal(r.status, 200);
  assert.deepEqual(r.data, {rev: 0, reset_at: 0, moves: []});

  // İlk taşıma (Oyuncu 1): uygulanır, rev 1 olur.
  r = await call('/garden/move', {uid: 'tree-1', x: 120, y: 80, at: BASE + 1000}, {id: 0});
  assert.equal(r.status, 200);
  assert.deepEqual(r.data, {rev: 1, applied: true});

  // Daha eski ve eşit zaman damgası (Oyuncu 2): uygulanmaz, rev artmaz.
  r = await call('/garden/move', {uid: 'tree-1', x: 10, y: 10, at: BASE + 500}, {id: 1});
  assert.deepEqual(r.data, {rev: 1, applied: false});
  r = await call('/garden/move', {uid: 'tree-1', x: 11, y: 11, at: BASE + 1000}, {id: 1});
  assert.deepEqual(r.data, {rev: 1, applied: false});

  // Daha yeni zaman damgası (Oyuncu 2): kazanır, rev 2 olur.
  r = await call('/garden/move', {uid: 'tree-1', x: 240, y: 150, at: BASE + 2000}, {id: 1});
  assert.deepEqual(r.data, {rev: 2, applied: true});

  // Başka eşya bağımsız ilerler.
  r = await call('/garden/move', {uid: 'bench-0', x: 32, y: 64, at: BASE + 1500}, {id: 0});
  assert.deepEqual(r.data, {rev: 3, applied: true});

  r = await call('/garden');
  assert.deepEqual(r.data, {
    rev: 3,
    reset_at: 0,
    moves: [
      {uid: 'bench-0', x: 32, y: 64, at: BASE + 1500, by: 1},
      {uid: 'tree-1', x: 240, y: 150, at: BASE + 2000, by: 2},
    ],
  });
});

test('validation rejects malformed uid, out-of-range coords and invalid timestamps', async () => {
  setNow(BASE);
  const {call} = await setup();

  // Sınır değerleri kabul edilir.
  const maxUid = 'a'.repeat(48);
  assert.equal((await call('/garden/move', {uid: maxUid, x: -64, y: 4096, at: 1})).status, 200);
  assert.equal((await call('/garden/move', {uid: 'a', x: 4096, y: -64, at: BASE + 5 * 60 * 1000})).status, 200);

  const badPayloads = [
    null,
    [],
    {uid: '', x: 0, y: 0, at: BASE},
    {uid: 'Tree-1', x: 0, y: 0, at: BASE},
    {uid: 'tree_1', x: 0, y: 0, at: BASE},
    {uid: 'tree 1', x: 0, y: 0, at: BASE},
    {uid: 'a'.repeat(49), x: 0, y: 0, at: BASE},
    {uid: 123, x: 0, y: 0, at: BASE},
    {uid: 'tree-1', x: -65, y: 0, at: BASE},
    {uid: 'tree-1', x: 4097, y: 0, at: BASE},
    {uid: 'tree-1', x: 0, y: -65, at: BASE},
    {uid: 'tree-1', x: 0, y: 4097, at: BASE},
    {uid: 'tree-1', x: 1.5, y: 0, at: BASE},
    {uid: 'tree-1', x: '10', y: 0, at: BASE},
    {uid: 'tree-1', x: 0, y: 0, at: 0},
    {uid: 'tree-1', x: 0, y: 0, at: -10},
    {uid: 'tree-1', x: 0, y: 0, at: 1.5},
    {uid: 'tree-1', x: 0, y: 0, at: '100'},
    {uid: 'tree-1', x: 0, y: 0, at: BASE + 5 * 60 * 1000 + 1},
  ];
  for (const payload of badPayloads) {
    assert.equal((await call('/garden/move', payload)).status, 400, JSON.stringify(payload));
  }

  // Yanlış yöntem / bilinmeyen alt yol 404.
  assert.equal((await call('/garden', {})).status, 404);
  assert.equal((await call('/garden/move')).status, 404);
  assert.equal((await call('/garden/reset')).status, 404);
  assert.equal((await call('/garden/other', {})).status, 404);
});

test('reset clears all moves, bumps rev, and rejects stale moves at or before reset_at', async () => {
  setNow(BASE);
  const {call} = await setup();
  await call('/garden/move', {uid: 'tree-1', x: 50, y: 60, at: BASE - 1000}, {id: 0});
  await call('/garden/move', {uid: 'lamp-2', x: 70, y: 80, at: BASE - 500}, {id: 1});

  setNow(BASE + 10000);
  const reset = await call('/garden/reset', {}, {id: 1});
  assert.equal(reset.status, 200);
  assert.deepEqual(reset.data, {rev: 3, reset_at: BASE + 10000});

  const after = await call('/garden');
  assert.deepEqual(after.data, {rev: 3, reset_at: BASE + 10000, moves: []});

  // Sıfırlama öncesi ve tam sıfırlama anındaki taşımalar reddedilir, rev artmaz.
  assert.deepEqual((await call('/garden/move', {uid: 'tree-1', x: 1, y: 2, at: BASE + 9999})).data,
    {rev: 3, applied: false});
  assert.deepEqual((await call('/garden/move', {uid: 'tree-1', x: 1, y: 2, at: BASE + 10000})).data,
    {rev: 3, applied: false});

  // Sıfırlama sonrasındaki yeni taşıma uygulanır.
  assert.deepEqual((await call('/garden/move', {uid: 'tree-1', x: 90, y: 95, at: BASE + 10001})).data,
    {rev: 4, applied: true});
  assert.deepEqual((await call('/garden')).data.moves, [
    {uid: 'tree-1', x: 90, y: 95, at: BASE + 10001, by: 1},
  ]);
});

test('GET /garden?rev=N returns cheap same:true when unchanged and full payload when changed', async () => {
  setNow(BASE);
  const {call} = await setup();

  assert.deepEqual((await call('/garden?rev=0')).data, {rev: 0, same: true});
  // Geçersiz ya da farklı rev tam durumu döner.
  assert.deepEqual((await call('/garden?rev=99')).data, {rev: 0, reset_at: 0, moves: []});
  assert.deepEqual((await call('/garden?rev=abc')).data, {rev: 0, reset_at: 0, moves: []});
  assert.deepEqual((await call('/garden?rev=-1')).data, {rev: 0, reset_at: 0, moves: []});

  await call('/garden/move', {uid: 'oak-1', x: 200, y: 140, at: BASE});
  assert.deepEqual((await call('/garden?rev=0')).data, {
    rev: 1,
    reset_at: 0,
    moves: [{uid: 'oak-1', x: 200, y: 140, at: BASE, by: 1}],
  });
  assert.deepEqual((await call('/garden?rev=1')).data, {rev: 1, same: true});
});

test('auth: requires active player 1 or 2; test player gets empty read and 403 on writes', async () => {
  setNow(BASE);
  const {db, call} = await setup({withTestPlayer: true});
  await call('/garden/move', {uid: 'tree-1', x: 40, y: 50, at: BASE});

  // Yetkisiz / bozuk kod: 401.
  assert.equal((await call('/garden', undefined, {token: null})).status, 401);
  assert.equal((await call('/garden', undefined, {token: 'Z'.repeat(43)})).status, 401);
  assert.equal((await call('/garden/move', {uid: 'a', x: 1, y: 1, at: BASE}, {token: null})).status, 401);
  assert.equal((await call('/garden/reset', {}, {token: null})).status, 401);

  // Pasif oyuncu (adını kaydetmemiş): hem okuma hem yazma 403.
  db.prepare('UPDATE players SET active = 0 WHERE id = 2').run();
  assert.equal((await call('/garden', undefined, {id: 1})).status, 403);
  assert.equal((await call('/garden/move', {uid: 'a', x: 1, y: 1, at: BASE}, {id: 1})).status, 403);
  assert.equal((await call('/garden/reset', {}, {id: 1})).status, 403);

  // Test kimliği (id 0): boş okuma (gerçek veriyi sızdırmaz), yazmalarda 403.
  const read = await call('/garden', undefined, {token: testToken});
  assert.equal(read.status, 200);
  assert.deepEqual(read.data, {rev: 0, reset_at: 0, moves: []});
  assert.deepEqual((await call('/garden?rev=1', undefined, {token: testToken})).data,
    {rev: 0, reset_at: 0, moves: []});
  assert.equal((await call('/garden/move', {uid: 'tree-1', x: 1, y: 1, at: BASE + 5000}, {token: testToken})).status, 403);
  assert.equal((await call('/garden/reset', {}, {token: testToken})).status, 403);

  // Gerçek oyuncuların verisi etkilenmedi.
  assert.deepEqual((await call('/garden')).data.moves, [
    {uid: 'tree-1', x: 40, y: 50, at: BASE, by: 1},
  ]);
});

test('0024 eski taşımalara boş yön ekler', () => {
  const db = new DatabaseSync(':memory:');
  db.exec('CREATE TABLE players(id INTEGER PRIMARY KEY); INSERT INTO players VALUES (1)');
  db.exec(readFileSync(new URL('../migrations/0017_garden_layout.sql', import.meta.url), 'utf8'));
  db.exec("INSERT INTO garden_moves(uid,x,y,at,by_player) VALUES ('bench-1',3,4,10,1)");
  db.exec(readFileSync(new URL('../migrations/0024_garden_dir.sql', import.meta.url), 'utf8'));
  assert.deepEqual({...db.prepare('SELECT x,y,dir FROM garden_moves').get()}, {x:3,y:4,dir:null});
  db.close();
});

test('yön doğrulanır, eski istemci taşırken korunur, son taşıma kazanır', async () => {
  const {call} = await setup();
  const move = (at, dir) => call('/garden/move', {uid:'bench-1', x:at, y:10, at, dir});
  const get = async () => (await call('/garden')).data.moves[0];
  for (const dir of [-1, 4, 0.5, '2', null, false]) assert.equal((await move(1, dir)).status, 400);
  await move(2);
  assert.equal('dir' in await get(), false);
  await move(4, 3);
  await move(5);
  await move(3, 1);
  assert.equal((await get()).dir, 3);
  assert.equal((await get()).x, 5);
  await move(6, 0);
  assert.equal((await get()).dir, 0);
});
