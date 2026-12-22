// Marangoz: odun ve altınla yapılan, pazarda satılmayan yapılar.
import {test, afterEach} from 'node:test';
import assert from 'node:assert/strict';
import {setup, setNow, BASE, testToken} from './farm_env.js';
import {WOOD_BUILDS, woodPrice} from '../src/wood.js';
import {charmOf} from '../src/progress.js';
import {SHOP_ITEMS, UPGRADABLE, SELL_BACK} from '../src/wallet.js';

afterEach(() => setNow(null));
const one = (db, sql, ...args) => ({...db.prepare(sql).get(...args)});
const state = db => [one(db, 'SELECT COALESCE(SUM(delta),0) n FROM wallet_ledger').n,
  one(db, "SELECT COALESCE(SUM(qty),0) n FROM farm_goods WHERE good='wood'").n,
  one(db, 'SELECT COUNT(*) n FROM inventory').n,
  one(db, "SELECT COALESCE(SUM(n),0) n FROM farm_stats WHERE key='build'").n];
const stock = (db, n) => db.prepare("INSERT OR REPLACE INTO farm_goods VALUES('wood',?)").run(n);
async function shop({xp = 5000, wood = 5000} = {}) {
  const t = await setup();
  t.fund();
  t.db.prepare('UPDATE farm_meta SET xp=?').run(xp);
  stock(t.db, wood);
  const make = (kind, id = 0) => t.call('/shop/craft', {kind}, {id});
  const refused = async (kind, error, status = 409) => {
    const before = state(t.db), r = await make(kind);
    assert.deepEqual([r.status, r.data.error], [status, error]);
    assert.deepEqual(state(t.db), before);
  };
  return {...t, make, refused};
}

test('her yapı: bedel, yanıt, sayaç ve bahçe + çanta sınırı', async () => {
  const {db, call, make, refused} = await shop();
  for (const build of WOOD_BUILDS) {
    const [kind, wood, cost, , limit] = build;
    for (let i = 0; i < limit; i++) {
      const [gold, logs, items, builds] = state(db);
      const {status, data} = await make(kind, i % 2);
      assert.equal(status, 200, JSON.stringify(data));
      const {id} = data.item;
      assert.deepEqual(data, {gold: gold - cost, spent: cost, wood, item: {id, kind, variant: 0, price: woodPrice(build),
        bought_by: 1 + i % 2, at: BASE, placed_uid: null, level: 1, upgrade_until: null, upgrade_by: null, collected_at: null}});
      assert.deepEqual(state(db), [gold - cost, logs - wood, items + 1, builds + 1]);
      if (i % 2) assert.equal((await call('/shop/place', {id, x: 20, y: 20})).status, 200);
    }
    await refused(kind, `En çok ${limit} tane yapabilirsin.`);
  }
  assert.equal(one(db, "SELECT COUNT(*) n FROM wallet_ledger WHERE reason LIKE 'craft:%' AND ref IS NOT NULL").n,
    WOOD_BUILDS.reduce((n, b) => n + b[4], 0));
});

test('seviye, odun ve altın tam sınırda', async () => {
  const {db, make, refused} = await shop({xp: 9, wood: 7});
  await refused('squirrelHouse', 'Bahçe seviyesi 2 gerekli.');
  await refused('logBench', 'Odun yetmiyor.');
  db.exec('DELETE FROM farm_goods');
  await refused('logBench', 'Odun yetmiyor.');
  stock(db, 8);
  db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,-4991,'test','',0)");
  await refused('logBench', 'Yeterli altın yok.');
  db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,1,'test','',0)");
  assert.equal((await make('logBench')).status, 200);
  assert.deepEqual(state(db), [0, 0, 1, 1]);
});

test('yerleşir, puan verir, çantaya alınır, satılır; pazardan alınmaz, yükseltilmez, kesilmez', async () => {
  const {db, call, make} = await shop({xp: 0});
  const {item} = (await make('logBench')).data, uid = 'shop-' + item.id;
  assert.equal((await call('/shop/place', {id: item.id, x: 30, y: 30})).status, 200);
  assert.equal((await call('/garden/progress')).data.charm, charmOf(item.price, 1));
  assert.equal((await call('/shop/upgrade', {id: item.id})).data.error, 'Bu eşya yükseltilemez.');
  assert.equal((await call('/garden/cut', {uid})).data.error, 'Bu eşya temizlenemez.');
  assert.equal((await call('/shop/stash', {uid})).status, 200);
  assert.equal((await call('/shop/sell', {id: item.id})).data.refund, WOOD_BUILDS[0][2] * SELL_BACK);
  for (const [kind] of WOOD_BUILDS) {
    assert.ok(!SHOP_ITEMS.some(i => i[0] === kind) && !UPGRADABLE.has(kind));
    assert.equal((await call('/shop/buy', {kind, variant: 0})).status, 404);
  }
});

test('aynı anda iki istek: son odun, son altın ve son yer bir kez', async () => {
  const race = async t => (await Promise.all([t.make('treeHouse'), t.make('treeHouse', 1)])).map(r => r.status).sort();
  const limit = await shop();
  assert.deepEqual(await race(limit), [200, 409]);
  assert.deepEqual(state(limit.db), [4750, 4940, 1, 1]);
  const last = await shop({wood: 24});
  const both = await Promise.all([last.make('pergola'), last.make('campTable', 1)]);
  assert.deepEqual(both.map(r => r.status).sort(), [200, 409]);
  assert.equal(both.find(r => r.status === 409).data.error, 'Odun yetmiyor.');
  assert.equal(state(last.db)[2], 1);
});

test('okuma ile yazma arasında odun harcanırsa ya da bahçe değişirse', async () => {
  const t = await shop({xp: 10});
  t.beforeBatch(db => stock(db, 3));
  assert.equal((await t.make('squirrelHouse')).data.error, 'Odun yetmiyor.');
  assert.deepEqual(state(t.db), [5000, 3, 0, 0]);
  stock(t.db, 50);
  // Eşya eklenmesi yalnız yeniden denetim demek; istek yine tamamlanır.
  t.beforeBatch(() => t.place('barn', 9));
  assert.equal((await t.make('squirrelHouse')).status, 200);
});

test('hatalı istek ve yetki', async () => {
  const {call, refused} = await shop();
  for (const kind of [undefined, null, 3, '', 'bench', 'constructor', ['logBench']]) await refused(kind, 'Geçersiz yapı.', 400);
  assert.equal((await call('/shop/craft', {kind: 'logBench'}, {token: testToken})).status, 403);
  assert.equal((await call('/shop/craft', {kind: 'logBench'}, {token: null})).status, 401);
});
