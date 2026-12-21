import {test} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import worker, {deliver, tokenHash} from '../src/worker.js';
import {gardenPushTick} from '../src/garden_push.js';

const minute = 60000, noon = Date.UTC(2026, 11, 20, 9);
const read = path => readFileSync(new URL('../' + path, import.meta.url), 'utf8');
const token = 'a'.repeat(43);

async function setup(t) {
  const db = new DatabaseSync(':memory:');
  t.after(() => db.close());
  db.exec(read('schema.sql'));
  db.prepare("INSERT INTO players(id,name,token_hash,active) VALUES(1,'A',?,1),(2,'B','b',1)")
    .run(await tokenHash(token));
  const env = {APP_ORIGIN: 'https://app.example', APP_URL: 'https://app.example/game/', DB: {
    prepare(sql) {
      const stmt = db.prepare(sql);
      let args = [];
      return {
        bind(...values) { args = values; return this; },
        first() { return stmt.get(...args); },
        all() { return {results: stmt.all(...args)}; },
        run() { return stmt.run(...args); },
      };
    },
    async batch(statements) {
      db.exec('BEGIN');
      try {
        const result = statements.map(s => s.all());
        db.exec('COMMIT');
        return result;
      } catch (e) {
        db.exec('ROLLBACK');
        throw e;
      }
    },
  }};
  let n = 0;
  const job = (recipe, at = noon, qty = 3) => db.prepare(
    'INSERT INTO farm_jobs(uid,recipe,started_at,ready_at,yield,by_player) VALUES(?,?,0,?,?,1)')
    .run(String(++n), recipe, at, qty);
  const events = () => db.prepare('SELECT * FROM notifications ORDER BY id').all();
  const tick = (at = noon) => gardenPushTick(env, at);
  const call = on => worker.fetch(new Request('https://worker.example/garden/' +
    (on === undefined ? 'progress' : 'push'), {
    headers: {Origin: env.APP_ORIGIN, Authorization: 'Bearer ' + token},
    ...(on === undefined ? {} : {method: 'POST', body: JSON.stringify({on})}),
  }), env, {waitUntil() {}});
  return {db, env, job, tick, events, call};
}

test('Ürünler miktara göre birleşir, iki oyuncuya birer kez gider', async t => {
  const {job, tick, events, db, env} = await setup(t);
  job('corn'); job('corn'); job('bread', noon, 1);
  await Promise.all([tick(), tick()]);
  await tick(noon + 21 * minute);
  assert.deepEqual(events().map(e => e.player_id), [1, 2]);
  assert.equal(events()[0].body, '6 mısır ve 1 ekmek seni bekliyor.');
  db.exec("INSERT INTO subscriptions VALUES('a',1,'{}'),('b',2,'{}')");
  t.mock.method(Date, 'now', () => noon);
  const sent = [];
  await deliver(env, async (_, data) => { sent.push(data); return 201; });
  assert.equal(sent.length, 2);
  assert.equal(sent[0].tag, 'garden');
  assert.equal(sent[0].url, env.APP_URL + '?bahce=1');
});

test('Atölye kuyruğu iş başına değil, bitince tek bildirim verir', async t => {
  const {db, tick, events} = await setup(t);
  const add = (uid, recipe, at) => db.prepare(`INSERT INTO farm_queue(uid,recipe,started_at,ready_at,yield,by_player)
    VALUES(?,?,0,?,1,1)`).run(uid, recipe, at);
  add('shop-1', 'bread', noon - 30 * minute);
  add('shop-1', 'bread', noon);
  add('shop-1', 'applePie', noon + 30 * minute);
  add('shop-2', 'cheese', noon + 60 * minute);
  await tick(noon);
  assert.equal(events().length, 0);
  await Promise.all([tick(noon + 30 * minute), tick(noon + 30 * minute)]);
  assert.deepEqual(events().map(e => e.player_id), [1, 2]);
  assert.match(events()[0].body, /2 ekmek/);
  assert.match(events()[0].body, /1 elmalı turta/);
  assert.doesNotMatch(events()[0].body, /peynir/);
  await tick(noon + 55 * minute);
  assert.equal(events().length, 2);
  // Toplanmadan eklenen yeni iş yalnız kendini bildirir.
  add('shop-1', 'bread', noon + 60 * minute);
  await tick(noon + 60 * minute);
  assert.equal(events()[2].body, '1 ekmek ve 1 peynir seni bekliyor.');
});

test('Çevrimiçi oyuncu eski olayı almaz, 20 dakika sınırı kişiye özeldir', async t => {
  const {db, job, tick, events} = await setup(t);
  db.prepare('UPDATE players SET last_seen=? WHERE id=1').run(noon / 1000 - 179);
  job('corn');
  await tick();
  job('wheat', noon + 5 * minute);
  await tick(noon + 5 * minute);
  job('bread', noon + 10 * minute, 1);
  await tick(noon + 19 * minute);
  assert.deepEqual(events().map(e => e.player_id), [2, 1]);
  assert.doesNotMatch(events()[1].body, /mısır/);
  await tick(noon + 20 * minute);
  assert.match(events()[2].body, /3 buğday ve 1 ekmek/);
  await tick(noon + 25 * minute);
  assert.equal(events()[3].body, '1 ekmek seni bekliyor.');
});

test('Türkiye saatiyle gece bekler, 08.00’de son 12 saati toplar', async t => {
  const {job, tick, events} = await setup(t);
  const midnight = noon + 12 * 60 * minute;
  const morning = midnight + 8 * 60 * minute;
  job('carrot', noon); job('corn', midnight); job('wheat', morning - minute);
  await tick(midnight);
  await tick(morning - minute);
  assert.equal(events().length, 0);
  await tick(morning);
  assert.equal(events().length, 2);
  assert.match(events()[0].body, /mısır/);
  assert.match(events()[0].body, /buğday/);
  assert.doesNotMatch(events()[0].body, /havuç/);
});

test('Yükseltme bitiş anında kayıtlı seviyeyi kullanır, yeni süre tekrar bildirilir', async t => {
  const {db, tick, events, job} = await setup(t);
  db.prepare(`INSERT INTO inventory(kind,price,bought_by,at,level,upgrade_until)
    VALUES('chickenCoop',0,1,0,2,?),('barn',0,2,0,3,NULL)`).run(noon);
  await tick(noon - 1);
  assert.equal(events().length, 0);
  await tick();
  assert.equal(events()[0].title, 'Kümes 2. seviyeye yükseldi! 🔨');
  const later = noon + 60 * minute;
  db.prepare('UPDATE inventory SET level=4,upgrade_until=?').run(later);
  job('corn', later);
  await tick(later);
  await tick(later + 20 * minute);
  assert.equal(events().length, 4);
  assert.match(events()[2].body, /mısır.*Kümes 4.*Ambar 4/);
});

test('Tercih doğrulanır ve yalnız ilgili oyuncunun bildirimini kapatır', async t => {
  const {job, tick, events, call} = await setup(t);
  assert.equal((await (await call()).json()).garden_push, true);
  assert.equal((await call(1)).status, 400);
  assert.equal((await (await call(false)).json()).garden_push, false);
  assert.equal((await (await call()).json()).garden_push, false);
  job('corn');
  await tick();
  await call(true);
  await tick(noon + 30 * minute);
  assert.deepEqual(events().map(e => e.player_id), [2]);
});

test('0027 eski işleri sessizce işaretler, gelecektekileri bırakır', () => {
  const db = new DatabaseSync(':memory:');
  db.exec(`CREATE TABLE players(id INTEGER PRIMARY KEY);
    CREATE TABLE notifications(id INTEGER PRIMARY KEY);
    CREATE TABLE inventory(id INTEGER PRIMARY KEY, upgrade_until INTEGER);
    INSERT INTO inventory VALUES(1,1),(2,9999999999999);
    ${read('migrations/0026_farm.sql')}
    INSERT INTO farm_jobs VALUES('a','corn',0,1,0,3,1),('b','corn',0,9999999999999,0,3,1);
    ${read('migrations/0027_garden_push.sql')}`);
  assert.deepEqual(db.prepare('SELECT notified FROM farm_jobs ORDER BY uid').all().map(r => r.notified), [1,0]);
  assert.deepEqual(db.prepare('SELECT upgrade_notified FROM inventory ORDER BY id').all().map(r => r.upgrade_notified), [1,null]);
  db.close();
});

test('Geciken teslimde son oturum ve gerçek gönderim saati dikkate alınır', async t => {
  const {job, db, env, tick, events} = await setup(t);
  job('corn');
  await tick();
  const later = noon + 10 * minute;
  db.exec("INSERT INTO subscriptions VALUES('a',1,'{}'),('b',2,'{}')");
  db.prepare('UPDATE players SET last_seen=? WHERE id=2').run(later / 1000);
  t.mock.method(Date, 'now', () => later);
  let count = 0;
  await deliver(env, async () => { count++; return 201; });
  assert.equal(count, 1);
  assert.equal(events()[1].delivery_status, 'skipped');
  job('bread', later, 1);
  await tick(noon + 20 * minute);
  assert.deepEqual(events().map(e => e.player_id), [1, 2, 2]);
  await tick(later + 20 * minute);
  assert.deepEqual(events().map(e => e.player_id), [1, 2, 2, 1]);
});
