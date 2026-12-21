import {test, afterEach} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import worker, {tokenHash} from '../src/worker.js';
import {OBSTACLE_REWARD, OBSTACLE_MAX, OBSTACLE_EVERY_MS} from '../src/obstacles.js';
import {EARN_MAX, EARN_DAILY_CAP, SHOP_ITEMS, GROWTH, grownMs, canWater, isGrown,
  seasonOfMonth, istanbulDay, WATER_SPAN_MS, WATER_COOLDOWN_MS, UPGRADABLE, INSTANT_UPGRADE, BUILDERS, MAX_LEVEL,
  upgradeCost, upgradeMs, rushCost, PRODUCERS, STORE_HOURS, COLLECT_DAILY_CAP, produceRate, storeCap,
  storedAmount} from '../src/wallet.js';

const tokens = ['a'.repeat(43), 'b'.repeat(43)];
const testToken = 'c'.repeat(43);
const realNow = Date.now;
afterEach(() => { Date.now = realNow; });
const H = 3600 * 1000;
// 2026-12-09 12:00 Istanbul (kış).
const BASE = Date.UTC(2026, 11, 9, 9, 0, 0);
const setNow = ms => { Date.now = () => ms; };
const dart = f => readFileSync(new URL('../../' + f, import.meta.url), 'utf8');

async function setup() {
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  if (!db.prepare('PRAGMA table_info(garden_moves)').all().some(c => c.name === 'dir'))
    db.exec(readFileSync(new URL('../migrations/0024_garden_dir.sql', import.meta.url), 'utf8'));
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
  const earn = (source, amount, id = 0, ref) =>
    call('/wallet/earn', {source, amount, id: ref ?? `ref-${++n}-${Math.random().toString(36).slice(2)}`}, {id});
  return {db, env, call, earn};
}

test('parity: earn table matches shop_contract.dart', () => {
  const src = dart('lib/features/shop/shop_contract.dart');
  const block = src.match(/kEarnMaxPerEvent = \{([^}]*)\}/)[1];
  const dartMax = Object.fromEntries([...block.matchAll(/EarnSource\.(\w+):\s*(\d+)/g)].map(m => [m[1], Number(m[2])]));
  assert.deepEqual(EARN_MAX, dartMax);
  assert.equal(EARN_DAILY_CAP, Number(src.match(/kEarnDailyCap = (\d+)/)[1]));
});

test('parity: prices and seasons match shop_catalog.dart', () => {
  const src = dart('lib/features/shop/shop_catalog.dart');
  const dartItems = [...src.matchAll(/ShopItem\('(\w+)',\s*(\d+),\s*ShopCategory\.\w+((?:,\s*[^)]*?)?)\),/g)].map(m => {
    const v = m[3].match(/variant:\s*(\d+)/), s = m[3].match(/seasons:\s*\{([\d, ]+)\}/);
    return [m[1], Number(m[2]), v ? Number(v[1]) : null, s ? s[1].split(',').map(Number) : null];
  });
  assert.equal(dartItems.length, (src.match(/ShopItem\('/g) || []).length);
  assert.deepEqual(SHOP_ITEMS, dartItems);
});

test('parity: growth specs and season boundaries match Dart', () => {
  const g = dart('lib/features/garden/garden_growth.dart');
  const dartGrowth = Object.fromEntries([...g.matchAll(/'(\w+)': GrowthSpec\((\d+), (\d+)\)/g)].map(m => [m[1], [Number(m[2]), Number(m[3])]]));
  assert.deepEqual(GROWTH, dartGrowth);
  assert.equal(WATER_SPAN_MS, 24 * H);
  assert.match(g, /kWaterCooldownMs = 10 \* _hour/);
  assert.match(g, /kWaterSpanMs = 24 \* _hour/);
  const t = dart('lib/features/garden/garden_time.dart');
  assert.match(t, /m == 12 \|\| m <= 2/);
  assert.match(t, /m <= 5/);
  assert.match(t, /m <= 8/);
  // 0 ilkbahar, 1 yaz, 2 sonbahar, 3 kış.
  assert.deepEqual([1, 2, 3, 5, 6, 8, 9, 11, 12].map(seasonOfMonth), [3, 3, 0, 0, 1, 1, 2, 2, 3]);
});

test('growth math vectors (port of PlantState)', () => {
  const t0 = 1_000_000_000_000;
  assert.equal(grownMs([t0], t0 + 10 * H), 10 * H);
  assert.equal(grownMs([t0], t0 + 50 * H), 24 * H);
  assert.equal(grownMs([t0, t0 + 10 * H], t0 + 100 * H), 34 * H); // örtüşme tek sayılır
  assert.equal(grownMs([t0, t0 + 30 * H], t0 + 100 * H), 48 * H);
  assert.equal(grownMs([t0 + 5 * H], t0), 0);
  assert.equal(isGrown('flowers', [t0], t0 + 24 * H), true);
  assert.equal(isGrown('oak', [t0], t0 + 24 * H), false);
  assert.equal(isGrown('bench', [], t0), true); // büyümeyen tür
  assert.equal(canWater('oak', t0, [t0], t0 + 10 * H - 1), false);
  assert.equal(canWater('oak', t0, [t0], t0 + 10 * H), true);
  assert.equal(canWater('flowers', t0, [t0], t0 + 24 * H), false);
  assert.equal(WATER_COOLDOWN_MS, 10 * H);
});

test('earn: clamp, daily cap, rollover, idempotency, daily gift', async () => {
  setNow(BASE);
  const {call, earn} = await setup();
  assert.equal((await earn('block', 99999)).data.granted, 150); // olay üst sınırı
  for (let i=0; i<4; i++) assert.equal((await earn('subway', 999)).data.granted, 400);
  assert.equal((await earn('subway', 999)).data.granted, 250); // günlük 2000'e kalan
  const r = await earn('subway', 50);
  assert.deepEqual([r.data.granted, r.data.earned_today, r.data.gold], [0, 2000, 2000]);
  // Öteki oyuncunun sınırı ayrı, ama kumbara ortak.
  const p2 = await earn('tower', 100, 1);
  assert.deepEqual([p2.data.granted, p2.data.earned_today, p2.data.gold], [100, 100, 2100]);
  // Günlük hediye sınır dışı, günde bir kez.
  assert.equal((await earn('daily', 15)).data.granted, 15);
  assert.equal((await earn('daily', 15)).data.granted, 0);
  assert.equal((await call('/wallet')).data.earned_today, 2000);
  // Ertesi gün (Istanbul) sınır yenilenir, hediye de.
  setNow(BASE + 24 * H);
  assert.equal((await earn('subway', 300)).data.granted, 300);
  assert.equal((await earn('daily', 15)).data.granted, 15);
  assert.equal((await call('/wallet')).data.earned_today, 300);
  // Gün dönümü Istanbul saatiyle: 20:59 UTC hâlâ aynı gün, 21:00 UTC ertesi gün.
  assert.notEqual(istanbulDay(Date.UTC(2026, 11, 9, 20, 59)), istanbulDay(Date.UTC(2026, 11, 9, 21, 0)));
});

test('kazanç kimliği ödüllerden ve diğer oyuncudan bağımsız, eski tekrarlar güvenli', async () => {
  const {db,earn} = await setup();
  db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at,ref) VALUES(1,7,'earn:block','',0,'legacy-id')");
  assert.equal((await earn('block',10,0,'legacy-id')).data.granted,7);
  const results = await Promise.all([0,0,1].map(id => earn('tower',20,id,'glevel-10')));
  assert.deepEqual(results.map(r => r.data.granted),[20,20,20]);
  assert.equal(db.prepare("SELECT COUNT(*) n FROM wallet_ledger WHERE ref='glevel-10'").get().n,0);
  assert.equal(db.prepare('SELECT SUM(delta) n FROM wallet_ledger').get().n,47);
});

test('earn: idempotency id, validation and test identity', async () => {
  setNow(BASE);
  const {call, earn, db} = await setup();
  const a = await earn('flappy', 40, 0, 'same-id-0001');
  const b = await earn('flappy', 40, 0, 'same-id-0001');
  assert.equal(a.data.granted, 40);
  assert.equal(b.data.granted, 40);
  assert.equal(b.data.gold, 40); // iki kez eklenmedi
  assert.equal(db.prepare('SELECT COUNT(*) c FROM wallet_ledger').get().c, 1);
  // Sınırdan dolayı 0 verilen istek ertesi gün aynı kimlikle para vermez.
  for (let i=0; i<5; i++) await earn('subway', 400);
  const z = await earn('subway', 50, 0, 'zero-id-0001');
  assert.equal(z.data.granted, 0);
  setNow(BASE + 30 * H);
  assert.equal((await earn('subway', 50, 0, 'zero-id-0001')).data.granted, 0);
  assert.equal((await earn('nope', 5)).status, 400);
  assert.equal((await earn('flappy', 0)).status, 400);
  assert.equal((await earn('flappy', 1.5)).status, 400);
  assert.equal((await call('/wallet/earn', {source: 'flappy', amount: 5, id: 'x'})).status, 400);
  assert.equal((await call('/wallet/earn', {source: 'flappy', amount: 5, id: 'long-enough-id'}, {token: testToken})).status, 403);
  assert.deepEqual((await call('/wallet', undefined, {token: testToken})).data, {gold: 0, earned_today: 0, inventory: [], history: []});
  assert.equal((await call('/wallet', undefined, {token: null})).status, 401);
});

test('buy: price from server table, balance never negative, concurrent buys', async () => {
  setNow(BASE);
  const {call, earn, db} = await setup();
  assert.equal((await call('/shop/buy', {kind: 'rock', variant: 0})).status, 409); // 0 altın
  await earn('tower', 150);
  await earn('flappy', 200); // 350 toplam
  const r = await call('/shop/buy', {kind: 'lamp', variant: 0}, {id: 1});
  assert.equal(r.status, 200);
  assert.equal(r.data.gold, 260);
  assert.deepEqual([r.data.item.kind, r.data.item.price, r.data.item.bought_by, r.data.item.placed_uid], ['lamp', 90, 2, null]);
  assert.equal((await call('/shop/buy', {kind: 'windmill', variant: 0})).status, 409);
  assert.equal((await call('/shop/buy', {kind: 'nothing', variant: 0})).status, 404);
  assert.equal((await call('/shop/buy', {kind: 'picketFence', variant: 5})).status, 404); // varyant listede yok
  assert.equal((await call('/shop/buy', {kind: 'rock', variant: -1})).status, 400);
  assert.equal(db.prepare('SELECT COUNT(*) c FROM inventory').get().c, 1);
  // Bakiye 260: aynı anda 4 x 100 altınlık alış -> yalnız ikisi geçer.
  const rs = await Promise.all([0, 1, 0, 1].map(id => call('/shop/buy', {kind: 'scarecrow', variant: 0}, {id})));
  assert.equal(rs.filter(x => x.status === 200).length, 2);
  assert.equal(rs.filter(x => x.status === 409).length, 2);
  const g = (await call('/wallet')).data;
  assert.equal(g.gold, 60);
  assert.equal(g.inventory.length, 3);
  assert.ok(db.prepare('SELECT MIN(s) m FROM (SELECT SUM(delta) OVER (ORDER BY id) s FROM wallet_ledger)').get().m >= 0);
  assert.equal(g.history[0].reason, 'buy:scarecrow');
});

test('buy: count buys several at once, all or nothing', async () => {
  setNow(BASE);
  const {call, earn, db} = await setup();
  await earn('subway', 100);
  const r = await call('/shop/buy', {kind: 'picketFence', variant: 1, count: 5});
  assert.equal(r.status, 200);
  assert.equal(r.data.gold, 40);
  assert.equal(r.data.items.length, 5);
  assert.deepEqual(new Set(r.data.items.map(i => [i.kind, i.variant, i.price].join())), new Set(['picketFence,1,12']));
  assert.equal(r.data.item.id, r.data.items[0].id);
  // 40 altın: 4 adet (48) yetmez, hiçbiri alınmaz.
  assert.equal((await call('/shop/buy', {kind: 'picketFence', variant: 1, count: 4})).status, 409);
  assert.equal(db.prepare('SELECT COUNT(*) c FROM inventory').get().c, 5);
  for (const count of [0, -1, 51, 1.5, '3']) {
    assert.equal((await call('/shop/buy', {kind: 'rock', variant: 0, count})).status, 400, String(count));
  }
  const g = (await call('/wallet')).data;
  assert.equal(g.gold, 40);
  assert.equal(g.history[0].delta, -60);
  // Satış adet başına: 12'nin yarısı.
  assert.equal((await call('/shop/sell', {id: r.data.items[2].id})).data.refund, 6);
});

test('buy: season lock follows Istanbul date', async () => {
  const {call, earn} = await setup();
  for (let i = 0; i < 4; i++) { setNow(BASE + i * 24 * H); await earn('subway', 400); }
  setNow(BASE + 3 * 24 * H); // aralık = kış
  assert.equal((await call('/shop/buy', {kind: 'snowman', variant: 0})).status, 200);
  assert.equal((await call('/shop/buy', {kind: 'parasol', variant: 0})).status, 409);
  assert.equal((await call('/shop/buy', {kind: 'tulipBed', variant: 0})).status, 409);
  // 28 Şubat 21:00 UTC = 1 Mart Istanbul -> ilkbahar.
  setNow(Date.UTC(2027, 1, 28, 20, 59));
  assert.equal((await call('/shop/buy', {kind: 'tulipBed', variant: 0})).status, 409);
  setNow(Date.UTC(2027, 1, 28, 21, 0));
  assert.equal((await call('/shop/buy', {kind: 'tulipBed', variant: 0})).status, 200);
  assert.equal((await call('/shop/buy', {kind: 'snowman', variant: 0})).status, 409);
});

test('place / stash / sell rules, garden moves carry kind and variant', async () => {
  setNow(BASE);
  const {call, earn, db} = await setup();
  await earn('subway', 400);
  const bought = (await call('/shop/buy', {kind: 'gnome', variant: 1})).data.item;
  const rev0 = (await call('/garden')).data.rev;
  assert.equal((await call('/shop/place', {id: bought.id, x: 10, y: 20}, {token: testToken})).status, 403);
  assert.equal((await call('/shop/place', {id: bought.id, x: 99999, y: 20})).status, 400);
  assert.equal((await call('/shop/place', {id: 999, x: 1, y: 2})).status, 404);
  const p = await call('/shop/place', {id: bought.id, x: 10, y: 20}, {id: 1});
  assert.equal(p.status, 200);
  assert.equal(p.data.uid, 'shop-' + bought.id);
  assert.equal((await call('/shop/place', {id: bought.id, x: 11, y: 20})).status, 409); // zaten bahçede
  const g = (await call('/garden')).data;
  assert.equal(g.rev, rev0 + 1);
  assert.deepEqual(g.moves.map(({uid, x, y, kind, variant, by}) => ({uid, x, y, kind, variant, by})),
    [{uid: 'shop-' + bought.id, x: 10, y: 20, kind: 'gnome', variant: 1, by: 2}]);
  assert.equal(g.plants, undefined); // gnome büyümez
  assert.equal((await call('/wallet')).data.inventory[0].placed_uid, 'shop-' + bought.id);
  // Yerleştirilmişse satılamaz.
  assert.equal((await call('/shop/sell', {id: bought.id})).status, 409);
  // Taşıma çalışır; çantaya alınca satır silinir ve gecikmiş taşıma geri getirmez.
  const mv = await call('/garden/move', {uid: 'shop-' + bought.id, x: 50, y: 60, at: Date.now() + 1000});
  assert.equal(mv.data.applied, true);
  assert.equal((await call('/garden')).data.moves[0].kind, 'gnome');
  assert.equal((await call('/shop/stash', {uid: 'shop-' + bought.id})).status, 200);
  assert.equal((await call('/shop/stash', {uid: 'shop-' + bought.id})).status, 409);
  assert.equal((await call('/shop/stash', {uid: 'tree-1'})).status, 400);
  assert.deepEqual((await call('/garden')).data.moves, []);
  assert.equal((await call('/garden/move', {uid: 'shop-' + bought.id, x: 1, y: 1, at: Date.now() + 5000})).data.applied, false);
  assert.deepEqual((await call('/garden')).data.moves, []);
  // Çantadaki satılır: yarı fiyat (40 -> 20).
  const before = (await call('/wallet')).data.gold;
  const s = await call('/shop/sell', {id: bought.id}, {id: 1});
  assert.equal(s.data.gold, before + 20);
  assert.equal((await call('/shop/sell', {id: bought.id})).status, 404);
  assert.equal(db.prepare('SELECT COUNT(*) c FROM inventory').get().c, 0);
  // Tek sayılı fiyat yukarı yuvarlanır (15 -> 8).
  const odd = (await call('/shop/buy', {kind: 'stump', variant: 0})).data.item;
  assert.equal((await call('/shop/sell', {id: odd.id})).data.refund, 8);
});

test('garden reset returns placed items to the bag', async () => {
  setNow(BASE);
  const {call, earn} = await setup();
  await earn('subway', 400);
  const it = (await call('/shop/buy', {kind: 'bench', variant: 0})).data.item;
  await call('/shop/place', {id: it.id, x: 5, y: 5});
  await call('/garden/reset', {});
  const w = (await call('/wallet')).data;
  assert.equal(w.inventory.length, 1);
  assert.equal(w.inventory[0].placed_uid, null);
  assert.deepEqual((await call('/garden')).data.moves, []);
});

test('growth: plant on first place, water rules, stash keeps plant, sell deletes it', async () => {
  setNow(BASE);
  const {call, earn, db} = await setup();
  await earn('subway', 400);
  const oak = (await call('/shop/buy', {kind: 'oak', variant: 0})).data.item;
  const uid = 'shop-' + oak.id;
  assert.equal((await call('/garden/water', {uid})).status, 404); // dikilmeden sulanmaz
  await call('/shop/place', {id: oak.id, x: 30, y: 40});
  const g = (await call('/garden')).data;
  assert.deepEqual(g.plants, [{uid, kind: 'oak', planted_at: BASE, waterings: [BASE]}]);
  const rev = g.rev;
  // Bekleme süresi dolmadan sulama sayılmaz, rev artmaz.
  setNow(BASE + 10 * H - 1);
  let w = await call('/garden/water', {uid}, {id: 1});
  assert.equal(w.data.watered, false);
  assert.equal(w.data.rev, rev);
  setNow(BASE + 10 * H);
  w = await call('/garden/water', {uid}, {id: 1});
  assert.equal(w.data.watered, true);
  assert.deepEqual(w.data.plant.waterings, [BASE, BASE + 10 * H]);
  assert.equal(w.data.rev, rev + 1);
  assert.equal((await call('/garden/water', {uid})).data.watered, false); // öteki oyuncu da bekler
  assert.equal((await call('/garden/water', {uid}, {token: testToken})).status, 403);
  // Çantaya alınca bitki satırı kalır; tekrar dikince devam eder (yeniden başlamaz).
  await call('/shop/stash', {uid});
  assert.equal(db.prepare('SELECT COUNT(*) c FROM garden_plants').get().c, 1);
  setNow(BASE + 12 * H);
  await call('/shop/place', {id: oak.id, x: 31, y: 41});
  assert.deepEqual(JSON.parse(db.prepare('SELECT waterings FROM garden_plants').get().waterings), [BASE, BASE + 10 * H]);
  // Tam boy olunca sulama kabul edilmez (ağaç: 7 gün).
  db.prepare('UPDATE garden_plants SET waterings = ?').run(JSON.stringify([BASE, ...[1, 2, 3, 4, 5, 6, 7].map(d => BASE + d * 24 * H)]));
  setNow(BASE + 8 * 24 * H);
  assert.equal((await call('/garden/water', {uid})).data.watered, false);
  // Satış bitkiyi siler (önce çantaya).
  await call('/shop/stash', {uid});
  await call('/shop/sell', {id: oak.id});
  assert.equal(db.prepare('SELECT COUNT(*) c FROM garden_plants').get().c, 0);
  assert.equal((await call('/garden')).data.plants, undefined);
});

test('migration 0018 creates the wallet tables and the move columns', () => {
  const db = new DatabaseSync(':memory:');
  db.exec('CREATE TABLE players (id INTEGER PRIMARY KEY); INSERT INTO players(id) VALUES (1);');
  db.exec(readFileSync(new URL('../migrations/0017_garden_layout.sql', import.meta.url), 'utf8'));
  db.exec(readFileSync(new URL('../migrations/0018_wallet.sql', import.meta.url), 'utf8'));
  db.prepare("INSERT INTO garden_moves(uid, x, y, at, by_player, kind, variant) VALUES ('shop-1', 1, 2, 3, 1, 'gnome', 1)").run();
  db.prepare("INSERT INTO inventory(kind, price, bought_by, at, placed_uid) VALUES ('a', 1, 1, 1, 'shop-1')").run();
  assert.throws(() => db.prepare("INSERT INTO inventory(kind, price, bought_by, at, placed_uid) VALUES ('b', 1, 1, 1, 'shop-1')").run());
});

test('upgrade: costs gold, uses one of two builders, finishes by time; fences are instant', async () => {
  setNow(BASE);
  const {db, call} = await setup();
  db.prepare("INSERT INTO wallet_ledger(player, delta, reason, day, at) VALUES (1, 5000, 'earn:test', '2026-12-09', 0)").run();
  const buy = async kind => (await call('/shop/buy', {kind, variant: 0})).data.item;
  const well = await buy('well'), lamp = await buy('lamp'), bench = await buy('bench'), fence = await buy('picketFence');
  assert.equal(well.level, 1);
  // 2. düzey: alış fiyatı kadar, süre fiyatla (kuyu 300 → 5 sa).
  let r = await call('/shop/upgrade', {id: well.id});
  assert.equal(r.status, 200);
  assert.equal(r.data.cost, 300);
  assert.equal(r.data.item.level, 2);
  assert.equal(r.data.item.upgrade_until, BASE + 300 * 60000);
  assert.equal(r.data.item.upgrade_by, 1); // ustası çalışan oyuncu
  assert.equal((await call('/shop/upgrade', {id: well.id})).status, 409); // zaten sürüyor
  assert.equal((await call('/shop/upgrade', {id: lamp.id}, {id: 1})).status, 200); // ikinci usta
  r = await call('/shop/upgrade', {id: bench.id});
  assert.equal(r.status, 409);
  assert.match(r.data.error, /usta/);
  // Çit usta beklemez, anında yükselir.
  r = await call('/shop/upgrade', {id: fence.id});
  assert.equal(r.status, 200);
  assert.equal(r.data.item.upgrade_until, null);
  // Lamba (90) 90 dk sonra biter; usta boşalır.
  setNow(BASE + 91 * 60000);
  assert.equal((await call('/shop/upgrade', {id: bench.id})).status, 200);
  // Hızlandırma: kalan süre / 6 dk altın.
  const before = (await call('/wallet')).data.gold;
  r = await call('/shop/rush', {id: well.id});
  assert.equal(r.status, 200);
  assert.equal(r.data.cost, Math.ceil((300 - 91) / 6));
  assert.equal(r.data.item.upgrade_until, null);
  assert.equal((await call('/wallet')).data.gold, before - r.data.cost);
  assert.equal((await call('/shop/rush', {id: well.id})).status, 409);
  // 3. seviye iki kat; 5. seviyeden öte yok.
  r = await call('/shop/upgrade', {id: well.id});
  assert.equal(r.data.cost, 600);
  assert.equal(r.data.item.level, 3);
  await call('/shop/rush', {id: well.id});
  db.prepare('UPDATE inventory SET level = 5 WHERE id = ?').run(well.id);
  assert.equal((await call('/shop/upgrade', {id: well.id})).status, 409);
  db.prepare('UPDATE inventory SET level = 3 WHERE id = ?').run(well.id);
  // Yükseltilemeyen tür.
  const rock = await buy('rock');
  assert.equal((await call('/shop/upgrade', {id: rock.id})).status, 409);
  // Satış: alış + yükseltmelerin yarısı (300 + 300 + 600) / 2.
  r = await call('/shop/sell', {id: well.id});
  assert.equal(r.data.refund, 600);
  // Altın yetmezse hiçbir şey değişmez.
  db.prepare("INSERT INTO wallet_ledger(player, delta, reason, day, at) VALUES (1, ?, 'spend:test', '2026-12-09', 0)")
    .run(-(await call('/wallet')).data.gold);
  const gz = db.prepare("INSERT INTO inventory(kind, price, bought_by, at) VALUES ('gazebo', 750, 1, 0) RETURNING id").get();
  assert.equal((await call('/shop/upgrade', {id: gz.id})).status, 409);
  assert.equal(db.prepare('SELECT level FROM inventory WHERE id = ?').get(gz.id).level, 1);
});

test('migration 0019 adds level columns with level 1 default', () => {
  const db = new DatabaseSync(':memory:');
  db.exec('CREATE TABLE players (id INTEGER PRIMARY KEY); INSERT INTO players(id) VALUES (1);');
  for (const m of ['0017_garden_layout', '0018_wallet', '0019_upgrades'])
    db.exec(readFileSync(new URL(`../migrations/${m}.sql`, import.meta.url), 'utf8'));
  db.prepare("INSERT INTO inventory(kind, price, bought_by, at) VALUES ('well', 300, 1, 1)").run();
  assert.deepEqual({...db.prepare('SELECT level, upgrade_until FROM inventory').get()}, {level: 1, upgrade_until: null});
});

test('parity: upgrade rules match upgrades.dart', () => {
  const src = dart('lib/features/shop/upgrades.dart');
  const set = name => new Set([...src.match(new RegExp(name + ' = \\{([^}]*)\\}'))[1].matchAll(/'(\w+)'/g)].map(m => m[1]));
  assert.deepEqual(set('kUpgradableKinds'), UPGRADABLE);
  assert.deepEqual(set('kInstantUpgradeKinds'), INSTANT_UPGRADE);
  assert.equal(Number(src.match(/kUpgradeBuilders = (\d+)/)[1]), BUILDERS);
  assert.equal(Number(src.match(/kMaxItemLevel = (\d+)/)[1]), MAX_LEVEL);
  // Dart formülleri birkaç örnekte aynı sonucu vermeli (Dart testinde de aynı sayılar).
  assert.deepEqual([upgradeCost(12, 2), upgradeCost(300, 3), upgradeCost(3, 2), upgradeCost(80, 4), upgradeCost(80, 5)], [12, 600, 5, 320, 560]);
  assert.deepEqual([upgradeMs('well', 300, 2), upgradeMs('gazebo', 750, 3), upgradeMs('hedge', 18, 3),
    upgradeMs('bench', 80, 4), upgradeMs('bench', 80, 5), upgradeMs('gazebo', 750, 5)].map(x => x / 60000), [300, 720, 0, 240, 320, 1440]);
  assert.equal(rushCost(61 * 60000), 11);
});

test('collect: placed apiary fills over time, level raises rate, daily cap keeps the rest stored', async () => {
  setNow(BASE);
  const {db, call} = await setup();
  db.prepare("INSERT INTO wallet_ledger(player, delta, reason, day, at) VALUES (1, 5000, 'earn:test', '2026-12-09', 0)").run();
  const buy = async kind => (await call('/shop/buy', {kind, variant: 0})).data.item;
  const hive = await buy('apiary'), rock = await buy('rock');
  assert.equal((await call('/shop/collect', {id: hive.id})).status, 409); // çantada
  assert.equal((await call('/shop/place', {id: hive.id, x: 100, y: 100})).status, 200);
  assert.equal((await call('/shop/collect', {id: hive.id})).status, 409); // henüz boş
  assert.equal((await call('/shop/collect', {id: rock.id})).status, 409); // üretmez
  // 3 saatte 2*3 = 6 altın.
  setNow(BASE + 3 * H);
  let r = await call('/shop/collect', {id: hive.id}, {id: 1});
  assert.equal(r.status, 200);
  assert.equal(r.data.amount, 6);
  assert.equal(r.data.item.collected_at, BASE + 3 * H);
  assert.equal((await call('/shop/collect', {id: hive.id})).status, 409);
  // Depo 8 saatte dolar; 20 saat beklemek 16'dan fazla vermez.
  setNow(BASE + 23 * H);
  r = await call('/shop/collect', {id: hive.id});
  assert.equal(r.data.amount, storeCap('apiary', 1));
  assert.equal(r.data.amount, 16);
  // 3. düzey saatte 4: iki kovan, sınır 60'ta keser, kalan depoda kalır.
  db.prepare('UPDATE inventory SET level = 3 WHERE id = ?').run(hive.id);
  const hive2 = await buy('apiary');
  await call('/shop/place', {id: hive2.id, x: 140, y: 100});
  db.prepare('UPDATE inventory SET level = 3 WHERE id = ?').run(hive2.id);
  setNow(BASE + 37 * H); // yeni gün (İstanbul 2026-12-11 01:00)
  const day2 = (await call('/wallet')).data.collected_today;
  assert.equal(day2, 0);
  r = await call('/shop/collect', {id: hive.id});
  assert.equal(r.data.amount, 32);
  r = await call('/shop/collect', {id: hive2.id});
  assert.equal(r.data.amount, COLLECT_DAILY_CAP - 32);
  assert.equal(r.data.collected_today, COLLECT_DAILY_CAP);
  // Alınamayan 4 altın depoda: collected_at 1 saat geride.
  assert.equal(r.data.item.collected_at, BASE + 36 * H);
  r = await call('/shop/collect', {id: hive2.id});
  assert.equal(r.status, 409);
  assert.match(r.data.error, /sınır/);
  // Ağaç tam boy olmadan meyve vermez.
  const tree = await buy('fruitTree');
  await call('/shop/place', {id: tree.id, x: 200, y: 140});
  setNow(BASE + 60 * H);
  r = await call('/shop/collect', {id: tree.id});
  assert.match(r.data.error, /büyüyünce/);
  assert.equal(storedAmount('cherry', 2, H, 3 * H), Math.floor(2 * produceRate('cherry', 2)));
});

test('parity: producer rules match collectors.dart', () => {
  const src = dart('lib/features/shop/collectors.dart');
  const block = src.match(/kProducers = \{([^}]*)\}/)[1];
  const d = Object.fromEntries([...block.matchAll(/'(\w+)': \(GardenResource\.(\w+), (\d+)\)/g)]
    .map(m => [m[1], [m[2], Number(m[3])]]));
  assert.deepEqual(d, PRODUCERS);
  assert.equal(STORE_HOURS, Number(src.match(/kStoreHours = (\d+)/)[1]));
  assert.equal(COLLECT_DAILY_CAP, Number(src.match(/kCollectDailyCap = (\d+)/)[1]));
});

test('migration 0020 adds collected_at, 0022 backfills placed producers', () => {
  const db = new DatabaseSync(':memory:');
  db.exec('CREATE TABLE inventory(id INTEGER PRIMARY KEY, kind TEXT, placed_uid TEXT)');
  db.exec(`INSERT INTO inventory(id, kind, placed_uid) VALUES
    (1, 'apiary', 'shop-1'), (2, 'apiary', NULL), (3, 'lamp', 'shop-3'), (4, 'cherry', 'shop-4')`);
  db.exec(readFileSync(new URL('../migrations/0020_collectors.sql', import.meta.url), 'utf8'));
  assert.ok(db.prepare('PRAGMA table_info(inventory)').all().some(c => c.name === 'collected_at'));
  // 0020 zaten uygulanmış veritabanında da 0022 çalışır; ikinci kez zararsız.
  const backfill = readFileSync(new URL('../migrations/0022_collectors_backfill.sql', import.meta.url), 'utf8');
  db.exec(backfill);
  db.exec('UPDATE inventory SET collected_at = 5 WHERE id = 1');
  db.exec(backfill);
  assert.equal(db.prepare('SELECT collected_at c FROM inventory WHERE id = 1').get().c, 5);
  db.exec('UPDATE inventory SET collected_at = 1800000000000 WHERE id = 1');
  // Önceden bahçeye konmuş üreticiler yayın anından birikmeye başlar.
  const at = Object.fromEntries(db.prepare('SELECT id, collected_at FROM inventory').all()
    .map(r => [r.id, r.collected_at]));
  assert.ok(at[1] > 1.7e12 && at[4] > 1.7e12);
  assert.equal(at[2], null); // çantada
  assert.equal(at[3], null); // üretici değil
});

test('adopt: village item becomes a free shop item in place; upgrade, stash, sell and replant rules', async () => {
  setNow(BASE);
  const {db, call} = await setup();
  db.prepare("INSERT INTO wallet_ledger(player, delta, reason, day, at) VALUES (1, 5000, 'earn:test', '2026-12-09', 0)").run();
  let r = await call('/shop/adopt', {uid: 'plaza-lamp-nw', kind: 'lamp', variant: 0, x: 182, y: 180});
  assert.equal(r.status, 200);
  const lamp = r.data.item;
  assert.equal(r.data.uid, 'shop-' + lamp.id);
  assert.equal(lamp.placed_uid, r.data.uid);
  assert.equal(lamp.price, 90); // pazardaki fiyat: yükseltme bedeli ondan
  assert.equal(r.data.gold, 5000); // sahiplenmek bedava
  // Bahçede: köy kopyası gizli, yerinde market eşyası.
  r = await call('/garden');
  assert.deepEqual(r.data.adopted, ['plaza-lamp-nw']);
  const mv = r.data.moves.find(m => m.uid === lamp.placed_uid);
  assert.deepEqual([mv.x, mv.y, mv.kind], [182, 180, 'lamp']);
  // İkinci kez, hediye yatağı, bilinmeyen tür, bozuk kimlik: reddedilir.
  assert.equal((await call('/shop/adopt', {uid: 'plaza-lamp-nw', kind: 'lamp', x: 1, y: 1}, {id: 1})).status, 409);
  assert.equal((await call('/shop/adopt', {uid: 'bed-0', kind: 'bed', x: 1, y: 1})).status, 409);
  assert.equal((await call('/shop/adopt', {uid: 'x-1', kind: 'dragon', x: 1, y: 1})).status, 409);
  // Köyde olmayan kimlik ya da başka tür istemek bedava eşya üretmez.
  assert.equal((await call('/shop/adopt', {uid: 'fake-1', kind: 'windmill', x: 1, y: 1})).status, 409);
  r = await call('/shop/adopt', {uid: 'front-hedge-r', kind: 'windmill', variant: 0, x: 1, y: 1});
  assert.equal(r.status, 200);
  assert.equal(r.data.item.kind, 'hedge');
  assert.equal(r.data.item.variant, 1);
  assert.equal(r.data.item.price, 22);
  assert.equal(r.data.item.free, true);
  assert.equal((await call('/shop/adopt', {uid: 'shop-9', kind: 'lamp', x: 1, y: 1})).status, 400);
  // Yükseltme pazar fiyatıyla; satışta yalnız yükseltmenin yarısı döner.
  r = await call('/shop/upgrade', {id: lamp.id});
  assert.equal(r.status, 200);
  assert.equal(r.data.cost, 90);
  setNow(BASE + 91 * 60000);
  assert.equal((await call('/shop/stash', {uid: lamp.placed_uid})).status, 200);
  r = await call('/shop/sell', {id: lamp.id});
  assert.equal(r.status, 200);
  assert.equal(r.data.refund, 45);
  // Seviye 1'de bedava eşya satılınca altın vermez.
  r = await call('/shop/adopt', {uid: 'field-lamp', kind: 'lamp', x: 168, y: 210});
  const lamp2 = r.data.item;
  await call('/shop/stash', {uid: lamp2.placed_uid});
  assert.equal((await call('/shop/sell', {id: lamp2.id})).data.refund, 0);
  // Köydeki tam boy ağaç çantadan yeniden konunca fidana dönmez.
  r = await call('/shop/adopt', {uid: 'border-oak-1', kind: 'oak', x: 50, y: 60});
  const oak = r.data.item;
  await call('/shop/stash', {uid: oak.placed_uid});
  assert.equal((await call('/shop/place', {id: oak.id, x: 70, y: 80})).status, 200);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM garden_plants WHERE uid = ?').get('shop-' + oak.id).n, 0);
  // Arı kovanı sahiplenince birikim o andan başlar.
  r = await call('/shop/adopt', {uid: 'orchard-apiary-1', kind: 'apiary', x: 90, y: 90});
  assert.ok(r.data.item.collected_at > 0);
  // Köyden sahiplenilen kiraz büyümüş sayılır: meyvesi toplanabilir.
  r = await call('/shop/adopt', {uid: 'border-cherry-1', x: 20, y: 168});
  const cherry = r.data.item;
  setNow(BASE + 5 * 3600000);
  assert.equal((await call('/shop/collect', {id: cherry.id})).status, 200);
  // Sıfırlamada sahiplenilenler çantaya döner, köy kopyası geri gelmez.
  await call('/garden/reset', {});
  r = await call('/garden');
  assert.ok(r.data.adopted.includes('orchard-apiary-1'));
});

test('migration 0023 adds garden_adopted and inventory.free', () => {
  const db = new DatabaseSync(':memory:');
  db.exec('CREATE TABLE inventory(id INTEGER PRIMARY KEY, kind TEXT, price INTEGER)');
  db.exec("INSERT INTO inventory VALUES (1, 'lamp', 90)");
  db.exec(readFileSync(new URL('../migrations/0023_adopted.sql', import.meta.url), 'utf8'));
  assert.equal(db.prepare('SELECT free FROM inventory WHERE id = 1').get().free, 0);
  db.exec("INSERT INTO garden_adopted VALUES ('lamp-1', 1, 5)");
  assert.throws(() => db.exec("INSERT INTO garden_adopted VALUES ('lamp-1', 2, 6)"));
});

test('obstacles: spawn is rate limited and capped, clearing pays once and shows in /garden', async () => {
  setNow(BASE);
  const {call} = await setup();
  const spawn = (kind, x = 10) => call('/garden/obstacle/spawn', {kind, variant: 1, x, y: 50});
  assert.equal((await spawn('volcano')).status, 400);
  let r = await spawn('weeds');
  assert.equal(r.status, 200);
  const first = r.data.id;
  assert.equal((await spawn('stones')).status, 409); // 6 saat dolmadı
  for (let i = 1; i < OBSTACLE_MAX + 2; i++) {
    setNow(BASE + i * OBSTACLE_EVERY_MS);
    r = await spawn('stones', 10 + i);
    assert.equal(r.status, i < OBSTACLE_MAX ? 200 : 409); // en çok 5
  }
  let g = (await call('/garden')).data;
  assert.equal(g.obstacles.length, OBSTACLE_MAX);
  assert.deepEqual(g.obstacles[0], {id: first, kind: 'weeds', variant: 1, x: 10, y: 50});
  const before = (await call('/wallet')).data.gold;
  r = await call('/garden/obstacle/clear', {id: first}, {id: 1});
  assert.equal(r.status, 200);
  assert.equal(r.data.amount, OBSTACLE_REWARD.weeds);
  assert.equal(r.data.gold, before + OBSTACLE_REWARD.weeds);
  assert.equal((await call('/garden/obstacle/clear', {id: first})).status, 409);
  g = (await call('/garden')).data;
  assert.equal(g.obstacles.length, OBSTACLE_MAX - 1);
  // Sıfırlama engelleri de kaldırır.
  await call('/garden/reset', {});
  assert.equal((await call('/garden')).data.obstacles, undefined);
});

test('parity: obstacle rules match garden_obstacles.dart', () => {
  const src = dart('lib/features/garden/garden_obstacles.dart');
  const block = src.match(/kObstacleRewards = \{([^}]*)\}/)[1];
  const d = Object.fromEntries([...block.matchAll(/'(\w+)': (\d+)/g)].map(m => [m[1], Number(m[2])]));
  assert.deepEqual(d, OBSTACLE_REWARD);
  assert.equal(OBSTACLE_MAX, Number(src.match(/kObstacleMax = (\d+)/)[1]));
  assert.equal(OBSTACLE_EVERY_MS / 3600000, Number(src.match(/kObstacleEveryHours = (\d+)/)[1]));
});

test('satılan eşyanın kimliği yeniden verilince yeni eşya yükseltilebilir', async () => {
  setNow(BASE);
  const {db, call} = await setup();
  db.prepare("INSERT INTO wallet_ledger(player, delta, reason, day, at, ref) VALUES (1, 5000, 'earn:test', '2026-12-09', 0, 'seed')").run();
  const old = (await call('/shop/buy', {kind: 'lamp', variant: 0})).data.item;
  assert.equal((await call('/shop/upgrade', {id: old.id})).status, 200);
  assert.equal((await call('/shop/rush', {id: old.id})).status, 200);
  assert.equal((await call('/shop/sell', {id: old.id})).status, 200);
  setNow(BASE + 1000);
  const fresh = (await call('/shop/buy', {kind: 'lamp', variant: 0})).data.item;
  assert.equal(fresh.id, old.id); // SQLite en büyük kimliği yeniden verir
  assert.equal((await call('/shop/upgrade', {id: fresh.id})).status, 200);
  assert.equal((await call('/shop/rush', {id: fresh.id})).status, 200);
});

test('adoption and placement store facing atomically, stash remembers it, reset clears it', async () => {
  const {call} = await setup();
  const pos = {x: 15, y: 20};
  const a = await call('/shop/adopt', {uid: 'front-hedge-r', ...pos, dir: 3});
  const {uid, item: {id}} = a.data;
  const facing = async () => (await call('/garden')).data.moves.find(m => m.uid === uid)?.dir;
  assert.equal(await facing(), 3);
  assert.equal((await call('/shop/stash', {uid})).data.stash_dir, 3);
  assert.equal((await call('/wallet')).data.inventory[0].stash_dir, 3);
  assert.equal((await call('/shop/place', {id, ...pos, dir: 4})).status, 400);
  assert.equal((await call('/shop/place', {id, ...pos, dir: 1})).status, 200);
  assert.equal(await facing(), 1);
  await call('/shop/stash', {uid});
  await call('/shop/place', {id, ...pos}); // eski istemci
  assert.equal(await facing(), 1);
  await call('/shop/stash', {uid});
  await call('/shop/place', {id, ...pos, dir: 0});
  assert.equal(await facing(), 0);
  await call('/garden/reset', {});
  assert.equal((await call('/wallet')).data.inventory[0].stash_dir, undefined);
});

test('stale group confirmations cannot buy another level or rush a different build', async () => {
  const {call, db} = await setup();
  db.prepare("INSERT INTO wallet_ledger(player, delta, reason, day, at) VALUES (1, 5000, 'earn:test', '2026-12-09', 0)").run();
  const fence = (await call('/shop/buy', {kind: 'picketFence', variant: 0})).data.item;
  const {id, at, level} = fence;
  const confirmed = {id, at, level, placed_uid: null};
  const r = await call('/shop/upgrade', confirmed);
  assert.equal(r.status, 200);
  assert.equal((await call('/shop/upgrade', confirmed, {id: 1})).status, 409);
  assert.equal((await call('/shop/upgrade', {id, level: 2, at: at - 1})).status, 409);
  assert.equal((await call('/wallet')).data.gold, r.data.gold);
  const lamp = (await call('/shop/buy', {kind: 'lamp', variant: 0})).data.item;
  await call('/shop/upgrade', {id: lamp.id});
  assert.equal((await call('/shop/rush', {id: lamp.id, level: 3})).status, 409);
});

test('0025 preserves existing placed and bagged inventory', () => {
  const db = new DatabaseSync(':memory:');
  db.exec("CREATE TABLE inventory(id INTEGER PRIMARY KEY, placed_uid TEXT); INSERT INTO inventory VALUES (1, 'shop-1'), (2, NULL)");
  db.exec(readFileSync(new URL('../migrations/0025_stash_dir.sql', import.meta.url), 'utf8'));
  assert.deepEqual(db.prepare('SELECT * FROM inventory ORDER BY id').all().map(r => ({...r})), [
    {id: 1, placed_uid: 'shop-1', stash_dir: null}, {id: 2, placed_uid: null, stash_dir: null},
  ]);
});
