// Bahçe ayarları, mevsim kuralı, yenilenen istekler, özel siparişler,
// tüccar, tüccar bildirimi ve 0030 göçü.
import {test, afterEach} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync, readdirSync} from 'node:fs';
import {setup, setNow, BASE, testToken} from './farm_env.js';
import * as rules from '../src/farm_rules.js';
import {gardenPushTick} from '../src/garden_push.js';
import {makeOrder, makeVisitor, makeCrates, makeDaily, makeOffers, repairDaily, producible} from '../src/farm_requests.js';

afterEach(() => setNow(null));
const MIN = 60000, HOUR = 60 * MIN;
const ALL = [...rules.FARM_BUILDINGS, 'barn'];
const xp = (db, n) => db.prepare('UPDATE farm_meta SET xp=?').run(n);
const goods = (db, items) => {
  db.exec('DELETE FROM farm_goods');
  for (const [k, n] of Object.entries(items)) db.prepare('INSERT INTO farm_goods VALUES(?,?)').run(k, n);
};
const statuses = rows => rows.map(r => r.status).sort();
const seeded = (seed = 7) => () => ((seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 2 ** 32);
const rev = db => db.prepare('SELECT rev FROM garden_meta').get()?.rev ?? 0;
const DEFAULTS = {season: 'auto', weather: 'auto', fruit: 'always', orders: 'balanced', merchant: true, by: null, at: 0};

/** Bütün yapıları kurulu, 30. seviye bahçe. */
async function full() {
  const t = await setup();
  xp(t.db, 5000);
  ALL.forEach((kind, i) => t.place(kind, i + 1, 5));
  t.fund();
  return t;
}
/** Açık sipariş, ziyaretçi ve boş sandıkların bütün ürünleri. */
const asked = s => [...s.orders.flatMap(o => Object.keys(o.items)), ...s.visitors.filter(v => v.qty).map(v => v.good),
  ...(s.balloon?.crates ?? []).filter(c => c.by === null).map(c => c.good)];
const needsFruit = good => rules.FRUIT_SEASONS[good] !== undefined ||
  Object.keys(rules.RECIPE_BY_ID[good].inputs).some(needsFruit);

test('ayarlar: varsayılan, tek alan, geçersiz değer ve partnerin gördüğü sürüm', async () => {
  const {db, call, post} = await setup();
  assert.deepEqual((await call('/farm')).data.settings, DEFAULTS);
  const before = rev(db);
  const s = await post('settings', {season: 'summer'}, 1);
  assert.deepEqual(s.settings, {...DEFAULTS, season: 'summer', by: 2, at: BASE});
  assert.ok(rev(db) > before && s.goods && s.orders.length);
  setNow(BASE + 5);
  assert.deepEqual((await post('settings', {weather: 'wet', merchant: false})).settings,
    {...DEFAULTS, season: 'summer', weather: 'wet', merchant: false, by: 1, at: BASE + 5});
  for (const bad of [{}, {season: 'yaz'}, {season: null}, {merchant: 1}, {merchant: 'no'}, {orders: ['easy']},
    {season: 'winter', fruit: 'x'}, {by: 2}])
    assert.equal((await call('/farm/settings', bad)).status, 400, JSON.stringify(bad));
  assert.equal((await call('/farm')).data.settings.season, 'summer');
  assert.equal((await call('/farm/settings', {season: 'auto'}, {token: testToken})).status, 403);
  assert.deepEqual((await call('/farm', undefined, {token: testToken})).data.settings, DEFAULTS);
});

test('iki oyuncunun aynı anda değiştirdiği farklı ayarlar birbirini silmez', async () => {
  const {call} = await setup();
  const both = await Promise.all([call('/farm/settings', {season: 'spring'}),
    call('/farm/settings', {orders: 'master'}, {id: 1})]);
  assert.deepEqual(statuses(both), [200, 200]);
  const {settings} = (await call('/farm')).data;
  assert.deepEqual([settings.season, settings.orders], ['spring', 'master']);
});

test('meyve: mevsimi değilse başlamaz, büyüyen toplanır ama yeniden başlamaz', async () => {
  const {db, place, call, post} = await setup(); // BASE aralık
  xp(db, 225);
  place('appleTree', 1);
  place('berryBush', 2);
  const start = (uid, recipe) => call('/farm/start', {uid, recipe, near: []});
  await post('start', {uid: 'shop-1', recipe: 'apple', near: []});
  await post('settings', {fruit: 'season'});
  assert.equal((await start('shop-2', 'raspberry')).data.error, 'Bu mevsimde meyve vermez.');
  setNow(BASE + 5 * HOUR);
  const h = await post('harvest', {uids: ['shop-1']});
  assert.deepEqual([h.gained, h.jobs], [{apple: 3}, []]);
  assert.equal((await start('shop-1', 'apple')).data.error, 'Bu mevsimde meyve vermez.');
  await post('settings', {season: 'autumn'});
  assert.equal((await start('shop-2', 'raspberry')).status, 409);
  assert.equal((await start('shop-1', 'apple')).status, 200);
  setNow(BASE + 10 * HOUR);
  assert.equal((await post('harvest', {uid: 'shop-1'})).jobs.length, 1);
});

test('ekim ve hasat sırasında mevsim değişirse karar yeniden verilir', async () => {
  const {db, place, call, post, beforeBatch} = await setup();
  xp(db, 225);
  place('appleTree', 1);
  const winter = db => db.exec(`INSERT OR REPLACE INTO farm_settings VALUES(1,'winter','auto','season','balanced',1,1,1)`);
  await call('/farm');
  beforeBatch(winter);
  assert.equal((await call('/farm/start', {uid: 'shop-1', recipe: 'apple', near: []})).status, 409);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM farm_jobs').get().n, 0);
  db.exec('DELETE FROM farm_settings');
  await post('start', {uid: 'shop-1', recipe: 'apple', near: []});
  setNow(BASE + 5 * HOUR);
  await call('/farm');
  beforeBatch(winter);
  const h = await post('harvest', {uid: 'shop-1'});
  assert.deepEqual([h.gained, h.jobs], [{apple: 3}, []]);
});

test('takvim mevsimi İstanbul ayından, ay değişince istekler kendiliğinden yenilenir', async () => {
  const t = await full();
  const march = Date.UTC(2027, 1, 28, 21, 0, 0); // İstanbul 1 Mart 00.00
  setNow(march - 1);
  await t.post('settings', {fruit: 'season'});
  const start = () => t.call('/farm/start', {uid: 'shop-' + (ALL.indexOf('berryBush') + 1), recipe: 'raspberry', near: []});
  assert.equal((await start()).status, 409);
  setNow(march);
  assert.equal((await start()).status, 200);
  // Yaz sonu istenen elma ve ahududu kış gelince panodan kalkar.
  setNow(Date.UTC(2027, 10, 30, 20, 59, 0));
  await t.call('/farm');
  t.db.exec(`UPDATE farm_orders SET items='{"applePie":1}'; UPDATE farm_visitors SET good='apple',qty=2`);
  assert.ok(asked((await t.call('/farm')).data).some(needsFruit));
  setNow(Date.UTC(2027, 10, 30, 21, 0, 0));
  assert.ok(!asked((await t.call('/farm')).data).some(needsFruit));
});

test('ayar değişince yapılamayan sipariş, ziyaretçi ve boş sandık beklemeden yenilenir', async () => {
  const t = await full();
  const first = (await t.call('/farm')).data;
  t.db.exec(`UPDATE farm_orders SET items='{"appleJam":1}',theme='winter' WHERE slot<2;
    UPDATE farm_orders SET items='{"wheat":3}',theme=NULL WHERE slot>=2;
    UPDATE farm_visitors SET good='raspberry',qty=2 WHERE slot=0; UPDATE farm_visitors SET good='egg',qty=1 WHERE slot>0;
    UPDATE farm_crates SET good='berryJam',qty=1; UPDATE farm_crates SET by_player=2 WHERE idx=0;
    UPDATE farm_crates SET good='wheat',qty=4 WHERE idx=5`);
  setNow(BASE + MIN);
  // Ambarda durması üretilemeyen ürünü istetmez.
  goods(t.db, {apple: 9, raspberry: 9, appleJam: 9, berryJam: 9});
  const s = await t.post('settings', {fruit: 'season'}); // aralık
  assert.ok(!asked(s).some(needsFruit), asked(s).join());
  assert.deepEqual(s.orders.map(o => o.ready_at), first.orders.map((o, i) => i < 2 ? BASE + MIN : BASE));
  assert.ok(s.orders.every(o => Object.keys(o.items).length));
  assert.ok(s.orders.filter(o => o.theme).length <= 1);
  assert.deepEqual([s.visitors[0].at, s.visitors[1].good], [BASE + MIN, 'egg']);
  assert.notEqual(s.visitors[0].who, first.visitors[0].who);
  const c = s.balloon.crates;
  assert.deepEqual([c[0].good, c[0].by, c[5].good, c[5].qty, s.balloon.trip], ['berryJam', 2, 'wheat', 4, 1]);
  assert.equal(new Set(c.map(c => c.good)).size, 6);
  assert.equal((await t.call('/farm/balloon/fill', {trip: 1, idx: 1, good: 'berryJam'})).data.error, 'Sandığın isteği değişti.');
  // Değişmeyen durumda ikinci okuma hiçbir şey yazmaz.
  const n = rev(t.db);
  await t.call('/farm');
  assert.equal(rev(t.db), n);
});

test('yapı çantaya girince ona bağlı istek yenilenir', async () => {
  const t = await full();
  await t.call('/farm');
  t.db.exec(`UPDATE farm_orders SET items='{"scarf":1}'; UPDATE farm_visitors SET good='wool',qty=1`);
  await t.call('/shop/stash', {uid: 'shop-' + (ALL.indexOf('sheepPen') + 1)});
  const usesWool = good => good === 'wool' || Object.keys(rules.RECIPE_BY_ID[good].inputs).some(usesWool);
  assert.ok(!asked((await t.call('/farm')).data).some(usesWool));
});

test('günlük meyve görevi imkânsızlaşınca değişir; alınmış ya da bitmiş görev kalır', async () => {
  const t = await full();
  const {daily} = (await t.call('/farm')).data;
  const quests = [{idx: 0, stat: 'fruit', target: 5, gold: 18}, {idx: 1, stat: 'order', target: 2, gold: 25},
    {idx: 2, stat: 'water', target: 3, gold: 12}];
  const set = () => t.db.prepare('UPDATE farm_daily SET quests=?').run(JSON.stringify(quests));
  set();
  const s = await t.post('settings', {fruit: 'season'});
  assert.notEqual(s.daily.quests[0].stat, 'fruit');
  assert.equal(new Set(s.daily.quests.map(q => q.stat)).size, 3);
  assert.deepEqual(s.daily.quests.slice(1).map(q => q.stat), ['order', 'water']);
  set();
  t.db.prepare("INSERT INTO farm_day_stats VALUES(?,'fruit',5)").run(daily.day);
  assert.equal((await t.call('/farm')).data.daily.quests[0].stat, 'fruit');
  assert.equal((await t.post('claim', {kind: 'daily', day: daily.day, idx: 0})).paid, 18);
  t.db.exec("UPDATE farm_day_stats SET n=0 WHERE key='fruit'");
  assert.equal((await t.call('/farm')).data.daily.quests[0].stat, 'fruit');
});

test('saf istekler: her ayar, mevsim ve yapı kümesinde yalnız üretilebilen, boş havuz yok', () => {
  const rng = seeded();
  const sets = [[], ['cropPlot'], ['stoneOven', 'chickenCoop'], ['feedMill', 'chickenCoop', 'stoneOven', 'appleTree', 'jamPot'], ALL];
  for (let i = 0; i < 3000; i++) {
    const level = i % 30 + 1, placed = sets[i % 5], kinds = new Set(placed);
    const season = rules.FARM_SETTINGS.season[1 + i % 4], fruit = rules.FARM_SETTINGS.fruit[i % 2];
    const mode = rules.FARM_SETTINGS.orders[i % 3];
    const grows = good => rules.fruitGrows(good, fruit, season);
    const fine = (good, qty) => assert.ok(good !== 'feed' && qty >= 1 && qty <= rules.ORDER_MAX_QTY &&
      producible(good, level, kinds, grows), `${good} ${qty} ${level} ${season} ${fruit}`);
    const o = makeOrder(rng, level, placed, {mode, grows, themed: true});
    const entries = Object.entries(o.items);
    assert.ok(entries.length >= 1 && entries.length <= rules.ORDER_MAX_KINDS);
    assert.ok(entries.reduce((n, [, q]) => n + q, 0) <= rules.STORE_BASE);
    const worth = entries.reduce((n, [good, q]) => { fine(good, q); return n + q * rules.GOOD_VALUE[good]; }, 0);
    if (o.theme) {
      const [, , list] = rules.ORDER_THEMES.find(([id]) => id === o.theme);
      assert.ok(entries.length >= 2 && entries.every(([good]) => list.includes(good)));
    }
    assert.equal(o.gold, o.theme ? Math.round(rules.orderGold(worth) * rules.ORDER_THEME_MUL) : rules.orderGold(worth));
    const v = makeVisitor(rng, level, placed, {grows, now: 0});
    fine(v.good, v.qty);
    for (const c of makeCrates(rng, level, placed, {grows})) fine(c.good, c.qty);
    const quests = makeDaily('2026-12-' + i, level, placed, grows);
    if (fruit === 'season' && season === 'winter') assert.ok(quests.every(q => q.stat !== 'fruit'));
    const fixed = repairDaily(rng, [{idx: 0, stat: 'fruit', target: 9, gold: 1}, ...quests.slice(1)], 1, [], {grows});
    assert.ok(fixed.every(q => q && !['fruit', 'craft', 'animal', 'crate'].includes(q.stat)));
  }
});

test('zorluk ayarı aşamayı değiştirir, derin ürünün adedi küçük kalır', () => {
  const depth = mode => {
    const rng = seeded(11);
    let sum = 0, n = 0;
    for (let i = 0; i < 1500; i++) for (const [good, qty] of Object.entries(makeOrder(rng, 12, ALL, {mode}).items)) {
      sum += rules.goodDepth(good);
      n++;
      if (rules.goodDepth(good) >= 3) assert.ok(qty <= 3, `${good} ${qty}`);
    }
    return sum / n;
  };
  const [easy, balanced, master] = ['easy', 'balanced', 'master'].map(depth);
  assert.ok(easy < balanced - 0.3 && balanced < master - 0.3, [easy, balanced, master].join());
});

test('özel sipariş: panoda en çok bir tane, teslimde ve atlamada adı silinir', async () => {
  const t = await full();
  let seen = 0;
  for (let i = 0; i < 40; i++) {
    t.db.exec('DELETE FROM farm_orders; DELETE FROM farm_order_last');
    const {orders} = (await t.call('/farm')).data, n = orders.filter(o => o.theme).length;
    assert.ok(n <= 1);
    seen += n;
  }
  assert.ok(seen > 10);
  t.db.exec("UPDATE farm_orders SET theme=NULL; UPDATE farm_orders SET theme='tea',items='{\"bread\":1}',gold=7 WHERE slot=0");
  goods(t.db, {bread: 1});
  const s = await t.post('order', {slot: 0});
  assert.deepEqual([s.paid, s.orders[0].theme, s.orders[0].items], [7, null, {}]);
});

test('tüccar gözleri: önce eksikler, derin ürünün malzemesi, hepsi farklı, bir fırsat', () => {
  const rng = seeded(3);
  for (let i = 0; i < 1500; i++) {
    const level = 3 + i % 28;
    const demands = i % 3 ? [{weddingCake: 1}, {milk: 3, bread: 2}, {milk: 2}] : [];
    const offers = makeOffers(rng, level, {goods: {milk: 4, flour: 1}, demands});
    assert.equal(offers.length, rules.MERCHANT_OFFERS);
    assert.equal(new Set(offers.map(o => o.good)).size, offers.length);
    assert.equal(offers.filter(o => o.deal).length, 1);
    for (const o of offers) {
      assert.ok(rules.goodDepth(o.good) <= rules.MERCHANT_MAX_DEPTH);
      assert.ok(o.qty >= 1 && o.qty <= rules.merchantMaxQty(o.good));
      assert.equal(o.price, rules.merchantPrice(o.good, o.qty, o.deal));
      assert.ok(o.needed || rules.RECIPE_BY_ID[o.good].unlock <= level);
    }
    // weddingCake (derin) yerine malzemeleri; süt 5 istenir, 4'ü var.
    const needed = offers.filter(o => o.needed);
    assert.equal(needed.length, demands.length ? 5 : 0);
    assert.ok(offers.slice(0, needed.length).every(o => o.needed));
    for (const o of needed) {
      assert.ok(['strawberryCake', 'butter', 'berryJam', 'flour', 'milk', 'bread'].includes(o.good), o.good);
      if (['milk', 'flour', 'strawberryCake', 'berryJam'].includes(o.good)) assert.equal(o.qty, 1);
    }
  }
});

test('tüccar: gelir, eksikleri getirir, gider, kimse görmezse bekler', async () => {
  const t = await full();
  const s = (await t.call('/farm')).data, m = s.merchant;
  assert.deepEqual([m.trip, m.here, m.at, m.until, m.offers.length],
    [1, true, BASE, BASE + rules.MERCHANT_STAY_MS, rules.MERCHANT_OFFERS]);
  assert.deepEqual(Object.keys(m.offers[0]).sort(), ['by', 'deal', 'good', 'idx', 'needed', 'price', 'qty']);
  assert.ok(m.offers.every(o => o.needed && o.by === null));
  setNow(m.until);
  assert.equal((await t.call('/farm/merchant/buy', {trip: 1, idx: 0})).data.error, 'Tüccar gitmiş.');
  const away = (await t.call('/farm')).data.merchant;
  assert.deepEqual([away.trip, away.here, away.offers], [2, false, []]);
  assert.ok(away.at >= m.until + rules.MERCHANT_AWAY_MIN_MS && away.at < m.until + rules.MERCHANT_AWAY_MAX_MS);
  // Günler sonra ilk açılışta yeni gelmiş sayılır.
  const late = away.at + 50 * HOUR;
  setNow(late);
  const back = (await t.call('/farm')).data.merchant;
  assert.deepEqual([back.trip, back.here, back.at, back.until], [2, true, late, late + rules.MERCHANT_STAY_MS]);
  assert.equal(t.db.prepare('SELECT COUNT(*) n FROM farm_offers').get().n, rules.MERCHANT_OFFERS);
  assert.equal((await t.post('settings', {merchant: false})).merchant, null);
  assert.equal((await t.call('/farm/merchant/buy', {trip: 2, idx: 0})).data.error, 'Tüccar gitmiş.');
  assert.equal((await t.post('settings', {merchant: true})).merchant.trip, 2);
});

test('tüccar 3. seviyeden önce uğramaz', async () => {
  const {db, call} = await setup();
  assert.equal((await call('/farm')).data.merchant, null);
  xp(db, 30);
  assert.equal((await call('/farm')).data.merchant.here, true);
});

test('tüccardan alış: eşzamanlı iki istek tek satış, altın ve ambar sınırı, hepsi bitince gider', async () => {
  const t = await full();
  const {merchant: m, gold} = (await t.call('/farm')).data, o = m.offers[0];
  const buy = (idx, id = 0) => t.call('/farm/merchant/buy', {trip: 1, idx}, {id});
  for (const bad of [{}, {trip: 1}, {trip: 'x', idx: 0}, {trip: 1, idx: 5}, {trip: 1, idx: -1}])
    assert.equal((await t.call('/farm/merchant/buy', bad)).status, 400);
  const both = await Promise.all([buy(0), buy(0, 1)]);
  assert.deepEqual(statuses(both), [200, 409]);
  assert.equal(both.find(r => r.status === 409).data.error, 'Bu göz satıldı.');
  const s = both.find(r => r.status === 200).data;
  assert.deepEqual([s.spent, s.gained, s.goods, s.gold, s.stats.merchant],
    [o.price, {[o.good]: o.qty}, {[o.good]: o.qty}, gold - o.price, 1]);
  assert.ok([1, 2].includes(s.merchant.offers[0].by));
  const ledger = t.db.prepare("SELECT delta,ref FROM wallet_ledger WHERE reason='farm:merchant'").all();
  assert.deepEqual(ledger.map(r => ({...r})), [{delta: -o.price, ref: 'farm:offer:1:0'}]);
  goods(t.db, {wheat: s.capacity});
  assert.equal((await buy(1)).data.error, 'Ambar dolu.');
  goods(t.db, {});
  t.db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,-5000,'t','',0)");
  assert.equal((await buy(1)).data.error, 'Yeterli altın yok.');
  t.fund();
  // Farklı iki göz birlikte alınabilir.
  assert.deepEqual(statuses(await Promise.all([buy(1), buy(2, 1)])), [200, 200]);
  assert.equal((await buy(3)).data.merchant.here, true);
  const last = (await buy(4)).data;
  assert.deepEqual([last.merchant.here, last.merchant.trip, last.stats.merchant], [false, 2, 5]);
  assert.ok(last.merchant.at >= BASE + rules.MERCHANT_AWAY_MIN_MS);
});

test('son altın ve son ambar yeri iki göze birden yetmez', async () => {
  const t = await full();
  const {merchant: m, capacity} = (await t.call('/farm')).data;
  t.db.exec('UPDATE farm_offers SET price=100,qty=4');
  const buy = () => Promise.all([0, 1].map(i => t.call('/farm/merchant/buy', {trip: m.trip, idx: i}, {id: i})));
  t.db.exec("DELETE FROM wallet_ledger; INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,150,'t','',0)");
  assert.deepEqual(statuses(await buy()), [200, 409]);
  assert.equal((await t.call('/farm')).data.gold, 50);
  t.db.exec('UPDATE farm_offers SET by_player=NULL; DELETE FROM wallet_ledger');
  t.fund();
  goods(t.db, {wheat: capacity - 5});
  assert.deepEqual(statuses(await buy()), [200, 409]);
  assert.equal(t.db.prepare('SELECT SUM(qty) n FROM farm_goods').get().n, capacity - 1);
});

test('revizyon yazılamazsa ayar ve alış iz bırakmaz', async () => {
  const t = await full();
  await t.call('/farm');
  t.db.exec("CREATE TRIGGER fail_rev BEFORE UPDATE ON garden_meta BEGIN SELECT RAISE(ABORT,'rev'); END");
  const dump = () => ['wallet_ledger', 'farm_goods', 'farm_offers', 'farm_merchant', 'farm_settings', 'farm_stats', 'farm_ops']
    .map(name => t.db.prepare('SELECT * FROM ' + name).all());
  const before = dump();
  assert.equal((await t.call('/farm/merchant/buy', {trip: 1, idx: 0})).status, 500);
  assert.equal((await t.call('/farm/settings', {season: 'summer'})).status, 500);
  assert.deepEqual(dump(), before);
});

test('tüccar bildirimi: dönünce bir kez, eskiyen ve kapatılan haber gitmez', async () => {
  const noon = Date.UTC(2026, 11, 20, 9);
  const start = async (next = noon) => {
    const {db} = await setup();
    db.prepare('INSERT INTO farm_merchant(id,trip,at,until,next_at) VALUES(1,1,0,1,?)').run(next);
    const run = sql => { const st = db.prepare(sql); let a = []; return {bind(...v) { a = v; return this; },
      all: () => ({results: st.all(...a)}), run: () => st.run(...a)}; };
    const env = {APP_URL: 'https://app.example/', DB: {prepare: run, batch: async list => list.map(s => s.all())}};
    return {db, tick: at => gardenPushTick(env, at),
      events: () => db.prepare('SELECT player_id,title,body FROM notifications').all()};
  };
  const a = await start();
  await a.tick(noon - MIN);
  assert.equal(a.events().length, 0);
  await a.tick(noon);
  await a.tick(noon + 30 * MIN);
  assert.deepEqual(a.events().map(e => e.player_id), [1, 2]);
  assert.match(a.events()[0].title, /Tüccar geldi/);
  // Ürünle aynı anda: tek bildirimde birleşir.
  const b = await start();
  b.db.exec(`INSERT INTO farm_jobs(uid,recipe,started_at,ready_at,yield,by_player) VALUES('x','corn',0,${noon},3,1)`);
  await b.tick(noon);
  assert.equal(b.events().length, 2);
  assert.match(b.events()[0].body, /3 mısır.*Tüccar da geldi/);
  // Gece gelen tüccar sabahı bekler; bu arada görülüp gittiyse haber silinir.
  const night = noon + 13 * HOUR, morning = noon + 20 * HOUR;
  const c = await start(night);
  await c.tick(night);
  assert.equal(c.events().length, 0);
  await c.tick(morning);
  assert.equal(c.events().length, 2);
  const d = await start(night);
  await d.tick(night);
  d.db.prepare('UPDATE farm_merchant SET trip=2,until=?,next_at=?,notified=0').run(night + 1, morning + HOUR);
  await d.tick(morning);
  assert.equal(d.events().length, 0);
  const e = await start();
  e.db.exec("INSERT INTO farm_settings VALUES(1,'auto','auto','always','balanced',0,1,1)");
  await e.tick(noon);
  assert.equal(e.events().length, 0);
});

test('0030: eski satırlar korunur, şema göçle aynı sütunları verir', () => {
  const sql = f => readFileSync(new URL('../migrations/' + f, import.meta.url), 'utf8');
  const last = readdirSync(new URL('../migrations/', import.meta.url)).filter(f => f.endsWith('.sql')).sort().at(-1);
  assert.equal(last, '0030_farm_settings.sql');
  const old = new DatabaseSync(':memory:'), fresh = new DatabaseSync(':memory:');
  old.exec(sql('0026_farm.sql') + "INSERT INTO farm_orders VALUES(0,'{\"egg\":2}',9,1,100);" + sql(last));
  fresh.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  assert.deepEqual({...old.prepare('SELECT * FROM farm_orders').get()},
    {slot: 0, items: '{"egg":2}', gold: 9, charm: 1, ready_at: 100, theme: null});
  // Göç ile yayın arasında eski sunucu sipariş yazmayı sürdürür.
  old.exec("INSERT OR REPLACE INTO farm_orders(slot,items,gold,charm,ready_at) VALUES(0,'{}',0,0,5)");
  const columns = (db, t) => db.prepare(`PRAGMA table_info(${t})`).all().map(c => [c.name, c.type, c.notnull, c.pk]);
  for (const t of ['farm_orders', 'farm_settings', 'farm_merchant', 'farm_offers'])
    assert.deepEqual(columns(old, t), columns(fresh, t));
});
