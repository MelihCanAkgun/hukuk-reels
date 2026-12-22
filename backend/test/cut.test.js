// Ağaç kesme, temizlik, fidan ve ambarda yer kaplamayan odun.
import {test, afterEach} from 'node:test';
import assert from 'node:assert/strict';
import {setup, setNow, BASE, testToken} from './farm_env.js';
import {CUT_SPECS, CUT_TREES} from '../src/wood.js';
import {VILLAGE_ITEMS} from '../src/village.js';
import {SHOP_ITEMS, GROWTH} from '../src/wallet.js';
import {OBSTACLE_REWARD} from '../src/obstacles.js';
import * as rules from '../src/farm_rules.js';
import {makeOrder, makeVisitor, makeCrates, makeOffers, producible} from '../src/farm_requests.js';

afterEach(() => setNow(null));
const HOUR = 3600000, DAY = 24 * HOUR;
const one = (db, sql, ...args) => ({...db.prepare(sql).get(...args)});
const gold = db => one(db, 'SELECT COALESCE(SUM(delta),0) n FROM wallet_ledger').n;
const wood = db => one(db, "SELECT COALESCE(SUM(qty),0) n FROM farm_goods WHERE good='wood'").n;
const xp = db => one(db, 'SELECT xp n FROM farm_meta').n;
const rev = db => one(db, 'SELECT rev n FROM garden_meta').n;
const stat = (db, key) => one(db, 'SELECT COALESCE(SUM(n),0) n FROM farm_stats WHERE key=?', key).n;
const village = kind => Object.keys(VILLAGE_ITEMS).find(uid => VILLAGE_ITEMS[uid][0] === kind);
const obstacle = (db, kind) => 'obs-' + one(db, `INSERT INTO garden_obstacles(kind,variant,x,y,spawned_at)
  VALUES(?,1,100,100,1) RETURNING id`, kind).id;
/** Bahçedeki market eşyası. */
const item = (db, kind, {id = 1, free = 0, waterings, level = 1, until = null} = {}) => {
  const uid = 'shop-' + id;
  db.prepare(`INSERT INTO inventory(id,kind,variant,price,bought_by,at,placed_uid,free,level,upgrade_until)
    VALUES(?,?,1,50,1,?,?,?,?,?)`).run(id, kind, BASE, uid, free, level, until);
  db.prepare('INSERT INTO garden_moves(uid,x,y,at,by_player,kind,variant) VALUES(?,10,10,?,1,?,1)').run(uid, BASE, kind);
  if (waterings) db.prepare('INSERT INTO garden_plants VALUES(?,?,?,?)').run(uid, kind, BASE, JSON.stringify(waterings));
  return uid;
};
/** Tam boy olmaya yeten sulamalar. */
const watered = (kind, end = BASE) => Array.from({length: GROWTH[kind][1]}, (_, i) => end - (GROWTH[kind][1] - i) * DAY);
const cutter = ({call}) => (uid, opts) => call('/garden/cut', {uid}, opts);
const refused = async (t, uid, error, status = 409) => {
  const before = JSON.stringify([gold(t.db), wood(t.db), xp(t.db), rev(t.db)]);
  const r = await cutter(t)(uid);
  assert.deepEqual([r.status, r.data.error], [status, error], uid);
  assert.equal(JSON.stringify([gold(t.db), wood(t.db), xp(t.db), rev(t.db)]), before);
};

test('engel: bedel, puan, odun, sayaç ve sürüm; her tür kesilebilir', async () => {
  const t = await setup(), {db} = t;
  t.fund();
  for (const kind of Object.keys(OBSTACLE_REWARD)) {
    const [cost, points, logs] = CUT_SPECS[kind], uid = obstacle(db, kind);
    const before = [gold(db), xp(db), wood(db), rev(db), stat(db, 'clear')];
    const {status, data} = await cutter(t)(uid, {id: 1});
    assert.equal(status, 200, JSON.stringify(data));
    assert.deepEqual(data, {gold: before[0] - cost, spent: cost, xp: points, wood: logs, kind, sapling: null, rev: rev(db)});
    assert.deepEqual([gold(db), xp(db), wood(db), stat(db, 'clear')],
      [before[0] - cost, before[1] + points, before[2] + logs, before[4] + 1]);
    assert.ok(rev(db) > before[3]);
    assert.deepEqual(one(db, 'SELECT cleared_at a, cleared_by b FROM garden_obstacles WHERE id=?', uid.slice(4)), {a: BASE, b: 2});
    assert.deepEqual(one(db, 'SELECT player, delta FROM wallet_ledger WHERE reason=?', 'cut:' + kind), {player: 2, delta: -cost});
    await refused(t, uid, 'Bu eşya bahçede değil.');
  }
  assert.equal(stat(db, 'good:wood'), wood(db));
  assert.equal((await t.call('/garden')).data.obstacles, undefined);
});

test('köy eşyası: gizlenir, taşıması silinir; sıfırlama ve sahiplenme geri getirmez', async () => {
  const t = await setup(), {db, call} = t, uid = village('stump');
  t.fund();
  await call('/garden/move', {uid, x: 90, y: 90, at: BASE - 5});
  assert.equal((await cutter(t)(uid)).status, 200);
  assert.deepEqual(one(db, 'SELECT uid, inv_id FROM garden_adopted'), {uid, inv_id: 0});
  const gone = async () => {
    const {data} = await call('/garden');
    assert.deepEqual(data.adopted, [uid]);
    assert.ok(!data.moves.some(m => m.uid === uid));
  };
  await gone();
  await refused(t, uid, 'Bu eşya bahçede değil.');
  setNow(BASE + 1000);
  assert.equal((await call('/garden/reset', {})).status, 200);
  await gone();
  assert.equal((await call('/shop/adopt', {uid, x: 5, y: 5})).status, 409);
  assert.equal(one(db, 'SELECT COUNT(*) n FROM inventory').n, 0);
});

test('köydeki her ağaç ve fazlalık kesilir, geri kalan hiçbir eşya kesilemez', async () => {
  const t = await setup();
  t.fund();
  const kinds = new Map(Object.entries(VILLAGE_ITEMS).map(([uid, [kind]]) => [kind, uid]));
  for (const [kind, uid] of kinds) {
    if (Object.hasOwn(CUT_SPECS, kind)) assert.equal((await cutter(t)(uid)).status, 200, kind);
    else await refused(t, uid, 'Bu eşya temizlenemez.');
  }
});

test('ağaç: bedelsiz odun ve çantaya bedava fidan', async () => {
  const t = await setup(), {db, call} = t;
  for (const kind of CUT_TREES) {
    const uid = village(kind), before = wood(db);
    const {status, data} = await cutter(t)(uid);
    assert.equal(status, 200);
    assert.deepEqual([data.spent, data.gold, data.xp, data.wood], [0, 0, CUT_SPECS[kind][1], CUT_SPECS[kind][2]]);
    const s = data.sapling;
    assert.deepEqual([s.kind, s.variant, s.price, s.placed_uid, s.free, s.sapling, s.level],
      [kind, VILLAGE_ITEMS[uid][1], SHOP_ITEMS.find(i => i[0] === kind)[1], null, true, true, 1]);
    assert.equal(one(db, 'SELECT free FROM inventory WHERE id=?', s.id).free, 2);
    assert.equal(wood(db), before + CUT_SPECS[kind][2]);
  }
  assert.equal(one(db, "SELECT COUNT(*) n FROM wallet_ledger").n, 0);
  assert.deepEqual((await call('/wallet')).data.inventory.map(i => i.sapling), [true, true, true]);
});

test('fidan: dikilir, sulanır, büyür, yeniden kesilir; puanı ve satış değeri yoktur', async () => {
  const t = await setup(), {db, call} = t;
  const first = (await cutter(t)(village('smallPine'))).data.sapling;
  const placed = await call('/shop/place', {id: first.id, x: 60, y: 60});
  assert.equal(placed.status, 200);
  const {uid} = placed.data;
  assert.deepEqual((await call('/garden')).data.plants, [{uid, kind: 'smallPine', planted_at: BASE, waterings: [BASE]}]);
  assert.equal((await call('/garden/progress')).data.charm, xp(db));
  await refused(t, uid, 'Ağaç daha büyüyor.');
  // Çantaya alınıp yeniden dikilince büyümesi kaldığı yerden sürer; sıfırlama da silmez.
  await call('/shop/stash', {uid});
  await refused(t, uid, 'Bu eşya bahçede değil.');
  await call('/shop/place', {id: first.id, x: 60, y: 60});
  await call('/garden/reset', {});
  assert.equal(one(db, 'SELECT COUNT(*) n FROM inventory WHERE free=2 AND placed_uid IS NULL').n, 1);
  setNow(BASE + HOUR);
  await call('/shop/place', {id: first.id, x: 60, y: 60});
  assert.equal(one(db, 'SELECT planted_at p FROM garden_plants').p, BASE);
  for (let d = 1; d < 3; d++) {
    setNow(BASE + d * DAY);
    assert.equal((await call('/garden/water', {uid})).data.watered, true);
  }
  setNow(BASE + 3 * DAY - 1);
  await refused(t, uid, 'Ağaç daha büyüyor.');
  setNow(BASE + 3 * DAY);
  const {status, data} = await cutter(t)(uid);
  assert.equal(status, 200);
  assert.notEqual(data.sapling.id, first.id);
  for (const table of ['garden_plants', 'garden_moves'])
    assert.equal(one(db, `SELECT COUNT(*) n FROM ${table} WHERE uid=?`, uid).n, 0);
  assert.equal(one(db, 'SELECT COUNT(*) n FROM inventory').n, 1);
  const sold = await call('/shop/sell', {id: data.sapling.id});
  assert.deepEqual([sold.status, sold.data.refund], [200, 0]);
});

test('pazar eşyası: parayla alınandan yalnız tam boy ağaç kesilir', async () => {
  const t = await setup(), {db, call} = t;
  t.fund();
  await refused(t, item(db, 'rock', {id: 1}), 'Bu eşya temizlenemez.');
  await refused(t, item(db, 'oak', {id: 2, waterings: [BASE]}), 'Ağaç daha büyüyor.');
  await refused(t, item(db, 'bench', {id: 3, free: 1}), 'Bu eşya temizlenemez.');
  await refused(t, item(db, 'oak', {id: 4, level: 2, until: BASE + 1}), 'Yükseltme sürüyor.');
  await refused(t, 'shop-99', 'Bu eşya bahçede değil.');
  const oak = await cutter(t)(item(db, 'oak', {id: 5, waterings: watered('oak')}));
  assert.deepEqual([oak.status, oak.data.wood, oak.data.sapling.price, oak.data.sapling.variant], [200, 9, 200, 1]);
  // Parayla alınmıştı: fidanı da alınmış sayılır (puanı ve iadesi korunur), yine sulanıp büyür.
  assert.deepEqual([oak.data.sapling.free, one(db, 'SELECT free FROM inventory WHERE id=?', oak.data.sapling.id).free],
    [undefined, 0]);
  const replanted = (await call('/shop/place', {id: oak.data.sapling.id, x: 60, y: 60})).data.uid;
  await refused(t, replanted, 'Ağaç daha büyüyor.');
  // Köyden çantaya alınıp geri konan: ağaç da taş da kesilir, büyüme kaydı aranmaz.
  assert.equal((await cutter(t)(item(db, 'birch', {id: 16, free: 1}))).status, 200);
  const rock = await cutter(t)(item(db, 'rock', {id: 27, free: 1}));
  assert.deepEqual([rock.status, rock.data.sapling, rock.data.spent], [200, null, 5]);
  assert.equal(one(db, 'SELECT COUNT(*) n FROM inventory WHERE id IN (5,16,27)').n, 0);
  assert.ok(!(await call('/garden')).data.moves.some(m => ['shop-5', 'shop-16', 'shop-27'].includes(m.uid)));
});

test('altın yetmezse hiçbir şey değişmez; ağaç altınsız kesilir', async () => {
  const t = await setup(), {db} = t, stones = obstacle(db, 'stones');
  db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,3,'test','',0)");
  await refused(t, stones, 'Yeterli altın yok.');
  assert.equal(one(db, 'SELECT cleared_at a FROM garden_obstacles').a, null);
  db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(2,1,'test','',0)");
  const r = await cutter(t)(stones);
  assert.deepEqual([r.status, r.data.gold], [200, 0]);
});

test('iki oyuncu aynı anda: biri kazanır, bedel ve odun bir kez', async () => {
  for (const make of [db => obstacle(db, 'branch'), () => village('log'),
    db => item(db, 'oak', {waterings: watered('oak')}), db => item(db, 'stump', {free: 1})]) {
    const t = await setup(), {db} = t, uid = make(db);
    t.fund();
    const both = await Promise.all([cutter(t)(uid), cutter(t)(uid, {id: 1})]);
    assert.deepEqual(both.map(r => r.status).sort(), [200, 409], uid);
    const won = both.find(r => r.status === 200).data;
    assert.deepEqual([gold(db), wood(db), xp(db), stat(db, 'clear')], [5000 - won.spent, won.wood, won.xp, 1]);
    assert.equal(one(db, 'SELECT COUNT(*) n FROM inventory').n, won.sapling ? 1 : 0);
  }
});

test('okuma ile yazma arasında çantaya alınan ya da harcanan altın', async () => {
  const t = await setup(), {db, beforeBatch} = t;
  t.fund();
  const rock = item(db, 'rock', {free: 1});
  beforeBatch(db => { db.exec("UPDATE inventory SET placed_uid=NULL; DELETE FROM garden_moves"); });
  assert.equal((await cutter(t)(rock)).status, 409);
  assert.deepEqual([gold(db), xp(db), one(db, 'SELECT COUNT(*) n FROM inventory').n], [5000, 0, 1]);
  const weeds = obstacle(db, 'weeds');
  beforeBatch(db => { db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,-4999,'test','',0)"); });
  assert.equal((await cutter(t)(weeds)).data.error, 'Yeterli altın yok.');
  assert.deepEqual([gold(db), xp(db)], [1, 0]);
});

test('eski temizleme ucu aynı kalır, kesilen engele ikinci ödül vermez', async () => {
  const t = await setup(), {db, call} = t;
  t.fund();
  const cleared = obstacle(db, 'stones'), other = obstacle(db, 'weeds');
  const r = await call('/garden/obstacle/clear', {id: Number(cleared.slice(4))});
  assert.deepEqual([r.data.amount, r.data.gold, wood(db), xp(db)], [OBSTACLE_REWARD.stones, 5004, 0, 0]);
  await refused(t, cleared, 'Bu eşya bahçede değil.');
  await cutter(t)(other);
  assert.equal((await call('/garden/obstacle/clear', {id: Number(other.slice(4))})).status, 409);
});

test('hatalı istek, yetkisiz oyuncu ve uydurma kimlikler', async () => {
  const t = await setup(), {call} = t;
  for (const uid of [undefined, null, 5, '', 'Shop-1', 'a b', 'x'.repeat(49), ['rock']])
    assert.equal((await call('/garden/cut', {uid})).status, 400, String(uid));
  for (const uid of ['constructor', 'shop-0', 'shop-01', 'obs-999', 'obs-', 'yok-1'])
    assert.equal((await call('/garden/cut', {uid})).status, 409, uid);
  assert.equal((await call('/garden/cut', {uid: 'pond-log'}, {token: testToken})).status, 403);
  assert.equal((await call('/garden/cut', {uid: 'pond-log'}, {token: null})).status, 401);
  assert.equal((await call('/garden/cut', undefined)).status, 404);
});

test('odun ambarda yer kaplamaz ama satılabilir', async () => {
  const t = await setup(), {db, call, post} = t;
  const {capacity} = (await call('/farm')).data;
  t.place('cropPlot', 1);
  t.fund();
  const [{yield: crop}] = (await post('start', {uid: 'shop-1', recipe: 'wheat', near: []})).jobs;
  db.prepare("INSERT INTO farm_goods VALUES('wood',?),('carrot',?)").run(capacity * 3, capacity - crop);
  setNow(BASE + 5 * HOUR);
  assert.deepEqual((await post('harvest', {uid: 'shop-1'})).gained, {wheat: crop});
  await post('start', {uid: 'shop-1', recipe: 'wheat', near: []});
  setNow(BASE + 10 * HOUR);
  assert.equal((await call('/farm/harvest', {uid: 'shop-1'})).data.error, 'Ambar dolu.');
  const sold = await post('sell', {good: 'wood', qty: 10});
  assert.deepEqual([sold.paid, sold.goods.wood], [rules.sellPrice('wood') * 10, capacity * 3 - 10]);
});

test('tüccardan alırken de odun yer kaplamaz', async () => {
  const t = await setup(), {db, call, post} = t;
  db.exec('UPDATE farm_meta SET xp=300');
  t.fund();
  const s = (await call('/farm')).data, offer = s.merchant.offers[0];
  db.prepare("INSERT OR REPLACE INTO farm_goods VALUES('wood',?)").run(s.capacity * 2);
  assert.deepEqual((await post('merchant/buy', {trip: s.merchant.trip, idx: 0})).gained, {[offer.good]: offer.qty});
});

test('sipariş, ziyaretçi, balon ve tüccar odun istemez, satmaz', () => {
  let seed = 11;
  const rng = () => ((seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 2 ** 32);
  const placed = [...rules.FARM_BUILDINGS, 'barn'].map(kind => ({kind, completed: 5}));
  assert.equal(producible('wood', 30, new Set(rules.FARM_BUILDINGS)), false);
  for (let i = 0; i < 400; i++) {
    const level = 1 + i % 30, o = makeOrder(rng, level, placed, {mode: ['easy', 'balanced', 'master'][i % 3], themed: true});
    const goods = [...Object.keys(o.items), makeVisitor(rng, level, placed, {now: BASE}).good,
      ...makeCrates(rng, level, placed).map(c => c.good),
      ...makeOffers(rng, level, {goods: {}, demands: [o.items]}).map(c => c.good)];
    assert.ok(!goods.includes('wood'), goods.join());
  }
});
