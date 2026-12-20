import {test, afterEach} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import worker, {tokenHash} from '../src/worker.js';
import {CHARM_LEVEL_MUL, GARDEN_MAX_LEVEL, GARDEN_LEVEL_THRESHOLDS, GARDEN_LEVEL_TITLES,
  charmOf, gardenLevelFor, rewardOf, thresholdOf, titleOf} from '../src/progress.js';

const tokens = ['a'.repeat(43), 'b'.repeat(43)];
const testToken = 'c'.repeat(43);
const realNow = Date.now;
afterEach(() => { Date.now = realNow; });
const BASE = Date.UTC(2026, 11, 9, 9, 0, 0);
const setNow = ms => { Date.now = () => ms; };
const dart = f => readFileSync(new URL('../../' + f, import.meta.url), 'utf8');

async function setup() {
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  for (let i = 0; i < 2; i++)
    db.prepare('INSERT INTO players(id, token_hash, name, active) VALUES (?, ?, ?, 1)')
      .run(i + 1, await tokenHash(tokens[i]), ['mqcan', 'ari'][i]);
  const env = {
    APP_ORIGIN: 'https://app.example', APP_URL: 'https://app.example/',
    TEST_PLAYER_HASH: await tokenHash(testToken),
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
    const headers = {Origin: env.APP_ORIGIN};
    const auth = token === null ? null : (token ?? tokens[id]);
    if (auth) headers.Authorization = 'Bearer ' + auth;
    const r = await worker.fetch(new Request('https://worker.example' + path, {
      method: method ?? (data === undefined ? 'GET' : 'POST'), headers,
      ...(data === undefined ? {} : {body: JSON.stringify(data)}),
    }), env, {waitUntil() {}});
    return {status: r.status, data: await r.json()};
  }
  let n = 0;
  /** Envantere doğrudan eşya ekler (placed ise bahçede). */
  const item = (price, {level = 1, placed = true, free = 0, upgradeUntil = null} = {}) => {
    const id = ++n;
    db.prepare(`INSERT INTO inventory(id, kind, variant, price, bought_by, at, placed_uid, level, upgrade_until, free)
      VALUES (?, 'bench', 0, ?, 1, ?, ?, ?, ?, ?)`)
      .run(id, price, BASE, placed ? 'shop-' + id : null, level, upgradeUntil, free);
    return id;
  };
  return {db, call, item, env};
}

test('parity: charm multipliers, thresholds and titles match garden_progress.dart', () => {
  const src = dart('lib/features/garden/garden_progress.dart');
  const list = name => src.match(new RegExp(name + ' = \\[([^\\]]*)\\]'))[1];
  const nums = name => list(name).replace(/\/\/.*$/gm, '').split(',').map(s => s.trim()).filter(Boolean).map(Number);
  assert.deepEqual(CHARM_LEVEL_MUL, nums('kCharmLevelMul'));
  assert.deepEqual(GARDEN_LEVEL_THRESHOLDS, nums('kGardenLevelThresholds'));
  assert.deepEqual(GARDEN_LEVEL_TITLES, [...list('kGardenLevelTitles').matchAll(/'([^']*)'/g)].map(m => m[1]));
  assert.equal(GARDEN_MAX_LEVEL, Number(src.match(/kGardenMaxLevel = (\d+)/)[1]));
  assert.equal(GARDEN_LEVEL_THRESHOLDS.length, GARDEN_MAX_LEVEL);
  assert.equal(GARDEN_LEVEL_TITLES.length, GARDEN_MAX_LEVEL);
  // Formüller Dart'ta aynı biçimde yazılı.
  assert.match(src, /math\.max\(1, math\.sqrt\(math\.max\(0, price\)\)\.round\(\)\)/);
  assert.match(src, /free \? full - base : full/);
  assert.match(src, /15 \+ 5 \* level/);
  // Eşikler belgelenen formülden.
  GARDEN_LEVEL_THRESHOLDS.forEach((t, i) => assert.equal(t, Math.round(10 * Math.pow(i, 1.6))));
});

test('rules: sample vectors (same as test/garden_progress_test.dart)', () => {
  assert.equal(charmOf(12, 1), 3); // çit
  assert.equal(charmOf(80, 1), 9); // bank
  assert.equal(charmOf(80, 5), 41); // 9 × 4.6
  assert.equal(charmOf(300, 3), 41); // kuyu: 17 × 2.4
  assert.equal(charmOf(1200, 1), 35); // yel değirmeni
  assert.equal(charmOf(0, 1), 1);
  assert.equal(charmOf(80, 1, true), 0); // bedava köy eşyası
  assert.equal(charmOf(80, 2, true), 5); // 14 − 9
  assert.equal(charmOf(80, 9), 41); // düzey sınırı
  assert.deepEqual([0, 9, 10, 29, 30, 2186, 2187, 99999].map(gardenLevelFor), [1, 1, 2, 2, 3, 29, 30, 30]);
  assert.deepEqual([1, 2, 10, 30, 31].map(rewardOf), [0, 25, 65, 165, 0]);
  let total = 0;
  for (let l = 2; l <= 30; l++) total += rewardOf(l);
  assert.equal(total, 2755);
  assert.equal(thresholdOf(2), 10);
  assert.equal(titleOf(1), 'Tohum');
  assert.equal(titleOf(30), 'Aşk Bahçesi');
});

test('GET /garden/progress counts only placed items, finished levels, free bonus', async () => {
  setNow(BASE);
  const {call, item} = await setup();
  let r = await call('/garden/progress');
  assert.equal(r.status, 200);
  assert.deepEqual([r.data.charm, r.data.level, r.data.title, r.data.claimable], [0, 1, 'Tohum', []]);
  assert.deepEqual(r.data.next, {level: 2, need: 10, left: 10, reward: 25, title: 'Filiz'});
  item(80); // 9
  item(80, {placed: false}); // çantada: 0
  item(80, {free: 1}); // bedava 1. düzey: 0
  item(80, {free: 1, level: 2}); // 5
  item(80, {level: 3, upgradeUntil: BASE + 1000}); // 2. düzey sayılır: 14
  item(144, {level: 2, upgradeUntil: BASE - 1}); // bitti: 12 × 1.6 = 19
  r = await call('/garden/progress');
  assert.equal(r.data.charm, 9 + 5 + 14 + 19);
  assert.equal(r.data.level, 3);
  assert.deepEqual(r.data.claimable, [2, 3]);
  assert.deepEqual(r.data.claimed, []);
});

test('POST /garden/progress/claim: reached only, once per couple, gold credited', async () => {
  setNow(BASE);
  const {db, call, item} = await setup();
  item(1200); // 35 puan: seviye 3
  let r = await call('/garden/progress/claim', {level: 4});
  assert.equal(r.status, 409);
  assert.match(r.data.error, /henüz/);
  for (const bad of [1, 31, 'x', 2.5, null]) {
    r = await call('/garden/progress/claim', {level: bad});
    assert.equal(r.status, 400, String(bad));
  }
  r = await call('/garden/progress/claim', {level: 2});
  assert.equal(r.status, 200);
  assert.deepEqual([r.data.granted, r.data.gold, r.data.claimed, r.data.claimable], [25, 25, [2], [3]]);
  // Partner aynı seviyeyi alamaz.
  r = await call('/garden/progress/claim', {level: 2}, {id: 1});
  assert.equal(r.status, 409);
  assert.match(r.data.error, /zaten/);
  r = await call('/garden/progress/claim', {level: 3}, {id: 1});
  assert.deepEqual([r.data.granted, r.data.gold, r.data.claimed], [30, 55, [2, 3]]);
  const rows = db.prepare("SELECT player, delta, reason, day, ref FROM wallet_ledger ORDER BY id").all()
    .map(x => ({...x}));
  assert.deepEqual(rows, [
    {player: 1, delta: 25, reason: 'reward:glevel', day: '2026-12-09', ref: 'glevel-2'},
    {player: 2, delta: 30, reason: 'reward:glevel', day: '2026-12-09', ref: 'glevel-3'},
  ]);
  // Ödül kumbaraya geçti (GET /wallet de görür).
  assert.equal((await call('/wallet')).data.gold, 55);
  // Eşya çantaya alınınca seviye düşer ama alınan ödül kalır.
  db.prepare('UPDATE inventory SET placed_uid = NULL').run();
  r = await call('/garden/progress');
  assert.deepEqual([r.data.level, r.data.claimed, r.data.claimable], [1, [2, 3], []]);
});

test('progress: guest sees empty summary, cannot claim; unknown path 404', async () => {
  const {call} = await setup();
  let r = await call('/garden/progress', undefined, {token: testToken});
  assert.equal(r.status, 200);
  assert.equal(r.data.level, 1);
  r = await call('/garden/progress/claim', {level: 2}, {token: testToken});
  assert.equal(r.status, 403);
  r = await call('/garden/progress', undefined, {token: null});
  assert.equal(r.status, 401);
  r = await call('/garden/progress/nope');
  assert.equal(r.status, 404);
});

test('sipariş puanı iki oyuncunun seviyesine ve ödülüne eklenir', async () => {
  const {db, call, item} = await setup();
  item(9);
  db.exec('UPDATE farm_meta SET xp=7');
  const get = (await call('/garden/progress')).data;
  assert.deepEqual([get.charm, get.farm_xp, get.level], [10, 7, 2]);
  const claim = (await call('/garden/progress/claim', {level: 2}, {id: 1})).data;
  assert.deepEqual([claim.granted, claim.charm, claim.farm_xp], [25, 10, 7]);
});

test('ödül yazılmadan önce çantaya taşınan eşya eski seviyeyi açmaz', async () => {
  const {db, env, call, item} = await setup();
  item(9);
  db.exec('UPDATE farm_meta SET xp=7');
  const prepare = env.DB.prepare;
  env.DB.prepare = sql => {
    if (sql.includes('INSERT INTO wallet_ledger')) db.exec('UPDATE inventory SET placed_uid=NULL');
    return prepare(sql);
  };
  assert.equal((await call('/garden/progress/claim',{level:2})).status,409);
  assert.equal(db.prepare('SELECT count(*) n FROM wallet_ledger').get().n,0);
});
