import {test, afterEach} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import worker, {tokenHash} from '../src/worker.js';
import * as rules from '../src/farm_rules.js';
import {makeOrder} from '../src/farm.js';

const tokens = ['a'.repeat(43), 'b'.repeat(43)];
const testToken = 'c'.repeat(43);
const realNow = Date.now;
afterEach(() => { Date.now = realNow; });
const BASE = Date.UTC(2026, 11, 9, 9, 0, 0);
const setNow = ms => { Date.now = () => ms; };
const dart = f => readFileSync(new URL('../../' + f, import.meta.url), 'utf8');

async function setup() {
  let hook;
  const beforeBatch = fn => { hook = fn; };
  setNow(BASE);
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  for (let i = 0; i < 2; i++)
    db.prepare('INSERT INTO players(id, token_hash, name, active) VALUES (?, ?, ?, 1)')
      .run(i + 1, await tokenHash(tokens[i]), ['mqcan', 'ari'][i]);
  const env = {
    APP_ORIGIN: 'https://app.example', APP_URL: 'https://app.example/',
    TEST_PLAYER_HASH: await tokenHash(testToken),
    DB: {
      async batch(stmts) {
        const run = hook;
        hook = null;
        run?.(db);
        db.exec('BEGIN');
        try {
          const results = stmts.map(s => s.execute());
          db.exec('COMMIT');
          return results;
        } catch (e) {
          db.exec('ROLLBACK');
          throw e;
        }
      },
      prepare(sql) {
        let args = [];
        const stmt = db.prepare(sql);
        return {
          bind(...v) { args = v; return this; },
          async first() { return stmt.get(...args) || null; },
          execute() { return {results: stmt.all(...args)}; },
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
  const place = (kind, id = 1, level = 1) => db.prepare(`INSERT INTO inventory
    (id,kind,price,bought_by,at,placed_uid,level,free) VALUES(?,?,0,1,?,?,?,1)`)
    .run(id, kind, BASE, 'shop-' + id, level);
  const fund = () => db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,5000,'test','',0)");
  const post = async (action, data, id = 0) => {
    const r = await call('/farm/' + action, data, {id});
    assert.equal(r.status, 200, JSON.stringify(r.data));
    return r.data;
  };
  return {db, call, place, fund, post, beforeBatch};
}

const uid = 'shop-1', wheat = {uid, recipe: 'wheat', near: []};

test('ortak tarla, tohum, sulama, kapasite ve eşzamanlı hasat', async () => {
  const {db, call, place, fund, post} = await setup();
  place('cropPlot');
  assert.equal((await call('/farm/start', wheat)).data.error, 'Yeterli altın yok.');
  fund();
  db.exec("INSERT INTO garden_moves(uid,x,y,at,by_player) VALUES ('shop-1',82,192,0,1)");
  const s = await post('start', {...wheat, near: ['scarecrow','apiary','x']});
  assert.deepEqual([s.spent, s.gold, s.capacity, s.jobs[0].yield, s.jobs[0].by], [1,4999,40,4,1]);
  assert.equal((await call('/farm/start', wheat)).status, 409);
  assert.equal((await call('/farm/harvest', {uid})).status, 409);
  setNow(BASE + 8000);
  const w = await post('water', {uid}, 1);
  assert.equal(w.jobs[0].ready_at, BASE + 218000);
  assert.equal(w.jobs[0].watered, true);
  assert.deepEqual((await post('water', {uid})).jobs, w.jobs);
  setNow(w.jobs[0].ready_at);
  db.exec("INSERT INTO farm_goods VALUES ('egg',37)");
  assert.equal((await call('/farm/harvest', {uid})).data.error, 'Ambar dolu.');
  place('barn', 2, 2);
  const results = await Promise.all([0,1].map(id => call('/farm/harvest', {uid}, {id})));
  assert.deepEqual(results.map(r => r.status).sort(), [200,409]);
  const h = results.find(r => r.status === 200).data;
  assert.deepEqual(h.gained, {wheat: 4});
  assert.equal(h.capacity, 130);
  assert.deepEqual((await call('/farm')).data.goods, {wheat: 4, egg: 37});
  assert.equal(db.prepare("SELECT SUM(delta) n FROM wallet_ledger WHERE reason='farm:seed'").get().n, -1);
});

test('işleme tüm malzemeleri birlikte harcar', async () => {
  const {db, place, call, post} = await setup();
  place('stoneOven');
  db.exec("UPDATE farm_meta SET xp=30; INSERT INTO farm_goods VALUES ('egg',1),('carrot',3),('wheat',1)");
  const cake = {...wheat, recipe: 'carrotCake'};
  assert.equal((await call('/farm/start', cake)).data.error, 'Malzeme yetmiyor.');
  db.exec("UPDATE farm_goods SET qty=2 WHERE good='wheat'");
  const s = await post('start', cake);
  assert.deepEqual(s.goods, {});
  assert.equal((await call('/farm/water', {uid})).status, 409);
  setNow(s.jobs[0].ready_at);
  assert.deepEqual((await post('harvest', {uid})).goods, {carrotCake: 1});
});

test('sipariş, satış, ortak günlük sınır, bekleme ve atlama', async () => {
  const {db, call, post} = await setup();
  const [a,b] = await Promise.all([call('/farm'),call('/farm')]);
  assert.deepEqual(a.data.orders, b.data.orders);
  assert.equal(a.data.orders.length, 3);
  db.exec("UPDATE farm_orders SET items='{\"wheat\":2}',gold=5,charm=1; INSERT INTO farm_goods VALUES ('pumpkinPie',50)");
  assert.equal((await call('/farm/order', {slot: 0})).status, 409);
  db.exec("INSERT INTO farm_goods VALUES ('wheat',20)");
  assert.equal((await post('sell', {good: 'pumpkinPie',qty: 49})).paid, 980);
  assert.equal((await post('sell', {good: 'wheat',qty: 18})).paid, 18);
  const results = await Promise.all([0,1].map(id => call('/farm/order', {slot: 0}, {id})));
  assert.deepEqual(results.map(r => r.status).sort(), [200,409]);
  const s = results.find(r => r.status === 200).data;
  assert.deepEqual([s.paid,s.gold,s.farm_gold_today,s.charm,s.xp], [2,1000,1000,1,1]);
  assert.deepEqual(s.goods, {pumpkinPie: 1});
  assert.deepEqual(s.orders[0].items, {});
  assert.equal(s.orders[0].ready_at, BASE + rules.ORDER_NEXT_MS);
  assert.equal((await call('/farm/sell', {good:'pumpkinPie',qty:1})).data.error,'Bugünlük çiftlik kazancı doldu.');
  db.exec("UPDATE farm_goods SET qty=2 WHERE good='wheat'");
  const zero = await post('order', {slot: 1});
  assert.deepEqual([zero.paid,zero.xp], [0,2]);
  const skip = await post('order/skip', {slot: 2});
  assert.equal(skip.orders[2].ready_at, BASE + rules.ORDER_SKIP_MS);
  setNow(BASE + rules.ORDER_NEXT_MS);
  const next = (await call('/farm')).data;
  assert.ok(next.orders[0].gold > 0);
  assert.deepEqual(next.orders[2].items, {});
  setNow(BASE + 86400000);
  assert.equal((await post('sell', {good:'pumpkinPie',qty:1})).paid, 20);
});

test('market seviye ve çanta dahil adet sınırı', async () => {
  const {db, call, fund} = await setup();
  fund();
  const buy = (kind, count = 1) => call('/shop/buy', {kind, variant: 0, count});
  assert.equal((await buy('chickenCoop')).data.error, 'Bahçe seviyesi 2 gerekli.');
  assert.equal((await buy('cropPlot', 4)).status, 200);
  assert.equal((await call('/shop/place', {id:1,x:100,y:100})).status, 200);
  assert.equal((await buy('cropPlot')).data.error, 'En çok 4 tane alabilirsin.');
  db.exec('UPDATE farm_meta SET xp=30');
  assert.equal((await buy('cropPlot')).status, 200);
  assert.equal((await buy('chickenCoop', 2)).status, 200);
  assert.equal((await buy('stoneOven', 3)).status, 409);
  assert.equal((await buy('barn', 2)).status, 409);
});

test('yükseltme, yakınlık, çantada saklama ve satma', async () => {
  const {db, call, place, fund, post} = await setup();
  place('cropPlot');
  fund();
  for (const near of [null, [1], 'well', ['a','b','c','d']])
    assert.equal((await call('/farm/start', {...wheat, near})).status, 400);
  assert.equal((await call('/farm/start', {...wheat, recipe:'corn'})).status, 409);
  assert.equal((await call('/farm/start', {...wheat, recipe:'egg'})).status, 400);
  db.exec('UPDATE inventory SET upgrade_until=' + (BASE+1));
  assert.equal((await call('/farm/start', wheat)).data.error, 'Yükseltme sürüyor.');
  setNow(BASE+1);
  place('toolShed', 2, 3);
  db.exec('UPDATE farm_meta SET xp=30');
  const s = await post('start', {...wheat, near:['well']});
  assert.equal(s.jobs[0].watered, true);
  assert.equal(s.jobs[0].ready_at-s.now, Math.round(300000*0.88*0.98*0.75));
  assert.equal((await call('/shop/stash', {uid})).status, 200);
  setNow(s.jobs[0].ready_at);
  assert.equal((await call('/farm/harvest', {uid})).status, 409);
  assert.equal((await call('/shop/place', {id:1,x:100,y:100})).status, 200);
  assert.deepEqual((await call('/farm')).data.jobs, s.jobs);
  await call('/shop/stash', {uid});
  assert.equal((await call('/shop/sell', {id:1})).status, 200);
  assert.deepEqual((await call('/farm')).data.jobs, []);
});

test('0026 boş ve mevcut veritabanında verileri korur', () => {
  const migration = dart('backend/migrations/0026_farm.sql');
  const schema = dart('backend/schema.sql');
  assert.ok(schema.includes(migration));
  for (const existing of [false,true]) {
    const db = new DatabaseSync(':memory:');
    if (existing) db.exec(schema.replace(migration, '') +
      "INSERT INTO inventory(kind,price,bought_by,at) VALUES('bench',80,1,0)");
    db.exec(migration);
    assert.equal(db.prepare('SELECT xp FROM farm_meta').get().xp, 0);
    db.exec('UPDATE farm_meta SET xp=12');
    db.exec(migration);
    assert.equal(db.prepare('SELECT xp FROM farm_meta').get().xp, 12);
    if (existing) assert.equal(db.prepare('SELECT price FROM inventory').get().price, 80);
    assert.throws(() => db.exec("INSERT INTO farm_goods VALUES ('egg',-1)"), /CHECK/);
    db.close();
  }
});

test('tohumlu sipariş üretimi açık tarif ve değer sınırlarında kalır', () => {
  let seed = 42;
  const rng = () => ((seed = (Math.imul(seed,1664525)+1013904223) >>> 0) / 2 ** 32);
  for (const kinds of [new Set(), rules.FARM_BUILDINGS]) {
    for (let i=0; i<1500; i++) {
      const level = i % 30 + 1;
      const {items,gold,charm} = makeOrder(rng,level,kinds);
      let worth=0, volume=0;
      assert.ok(Object.keys(items).length <= rules.ORDER_MAX_KINDS);
      for (const [id,n] of Object.entries(items)) {
        const r = rules.RECIPE_BY_ID[id];
        assert.ok(r.unlock <= level);
        assert.ok(n >= 1 && n <= rules.ORDER_MAX_QTY);
        volume += n;
        worth += n*rules.GOOD_VALUE[id];
      }
      assert.ok(volume <= rules.STORE_BASE && worth > 0);
      assert.deepEqual([gold,charm], [rules.orderGold(worth),rules.orderCharm(worth)]);
    }
  }
});

test('sipariş düzeyi, ara ürünler ve büyüme önerisi', () => {
  const small = makeOrder(() => 0, 1, new Set());
  assert.deepEqual(small, {items:{wheat:2}, gold:5, charm:1});
  const rows = [{kind:'barn', completed:5}, {kind:'stoneOven', completed:5}];
  const large = makeOrder(() => 0, 6, rows);
  assert.deepEqual(large, makeOrder(() => 0, 6, rows));
  assert.equal(Object.keys(large.items).length, 4);
  assert.ok(large.gold > small.gold && large.charm > small.charm);
  assert.ok(large.items.egg);
  const plain = makeOrder(() => 0, 6, rows, false);
  assert.ok(plain.items.bread);
  assert.ok(!plain.items.egg && !plain.items.carrotCake && !plain.items.strawberryCake);
  assert.equal(makeOrder(() => 0, 30, [{kind:'barn',completed:5}]).items.wheat, 12);
});

test('eski açık sipariş aynı içerik ve kayıtlı ödülle tamamlanır', async () => {
  const {db,call,post} = await setup();
  db.exec(`INSERT INTO farm_orders(slot,items,gold,charm,ready_at) VALUES (0,'{"pumpkinPie":3}',182,5,123);
    INSERT INTO farm_goods VALUES ('pumpkinPie',3)`);
  const old = (await call('/farm')).data.orders[0];
  assert.deepEqual(old, {slot:0,items:{pumpkinPie:3},gold:182,charm:5,ready_at:123});
  const s = await post('order',{slot:0,ready_at:123});
  assert.deepEqual([s.paid,s.charm,s.goods],[182,5,{}]);
});

test('öneri eşiğinde üçte bir oranı ve tek eksik yapı sınırı', () => {
  let suggested = 0;
  for (let i=0; i<300; i++) {
    const {items} = makeOrder(() => i/300,6,['cropPlot']);
    const extra = Object.keys(items).filter(id=>!rules.RECIPE_BY_ID[id].isCrop);
    if (extra.length) suggested++;
    assert.ok(extra.length <= 1);
    for (const id of extra) {
      const r = rules.RECIPE_BY_ID[id];
      assert.ok(Object.keys(r.inputs).every(k=>rules.RECIPE_BY_ID[k].isCrop));
    }
  }
  assert.equal(suggested,100);
});

test('en yüksek tamamlanmış ve menzildeki korkuluk geçerlidir', async () => {
  const {db,place,post,fund} = await setup();
  fund();
  place('cropPlot');
  place('scarecrow',2,3);
  place('scarecrow',3,5);
  db.exec(`INSERT INTO garden_moves(uid,x,y,at,by_player) VALUES
    ('shop-1',100,100,0,1),('shop-2',172,100,0,1),('shop-3',204,100,0,1);
    UPDATE inventory SET upgrade_until=${BASE+1} WHERE id=3`);
  assert.equal((await post('start',wheat)).jobs[0].yield,5);
  db.exec('DELETE FROM farm_jobs');
  setNow(BASE+1);
  assert.equal((await post('start',wheat)).jobs[0].yield,6);
});

test('korkuluk sahiplenilir, yükselir ve yalnız menzilde etkiler', async () => {
  const {db,call,place,post,fund} = await setup();
  fund();
  place('cropPlot');
  db.exec("INSERT INTO garden_moves(uid,x,y,at,by_player) VALUES ('shop-1',146,192,0,1)");
  assert.equal((await call('/shop/adopt',{uid:'field-scarecrow',x:42,y:192})).status,200);
  assert.equal((await call('/shop/upgrade',{id:2})).status,200);
  db.exec("UPDATE inventory SET level=5,upgrade_until=NULL WHERE id=2");
  assert.equal((await post('start',wheat)).jobs[0].yield,6);
  db.exec("DELETE FROM farm_jobs; UPDATE garden_moves SET x=147 WHERE uid='shop-1'");
  assert.equal((await post('start',{...wheat,near:['scarecrow']})).jobs[0].yield,3);
});

test('ekim sırasında tarla taşınırsa eski menzil kullanılmaz ve tohum ücreti alınmaz', async () => {
  const {db,call,place,fund,beforeBatch} = await setup();
  place('cropPlot');
  fund();
  db.exec("INSERT INTO garden_moves(uid,x,y,at,by_player) VALUES ('shop-1',82,192,0,1)");
  beforeBatch(db => db.exec("UPDATE garden_moves SET x=83 WHERE uid='shop-1'"));
  assert.equal((await call('/farm/start', wheat)).status,409);
  assert.equal((await call('/farm')).data.gold,5000);
});

test('sipariş ve hasat hesapları Dart örnekleriyle aynı', () => {
  const d = rules.orderDifficulty(8,6,5);
  assert.deepEqual([d,rules.orderKinds(d),rules.orderQty(d),rules.orderVolume(40,true)], [16,4,7,36]);
  assert.equal(rules.orderBatch(d, rules.RECIPE_BY_ID.bread,true,0),5);
  assert.equal(rules.orderBatch(d, rules.RECIPE_BY_ID.wheat,false,0.9),5);
  assert.deepEqual([rules.orderGold(100),rules.orderCharm(100)],[162,5]);
  assert.deepEqual([1,2,3,4,5].map(rules.scarecrowBonus),[1,1,2,2,3]);
});

test('Dart eşitliği: ürünler, tariflerin tüm alanları, yapılar ve kurallar', () => {
  const src = dart('lib/features/farm/farm_rules.dart').replace(/\/\/.*$/gm,'');
  const crop = src.match(/kCropPlot = '([^']+)'/)[1];
  assert.equal(rules.CROP_PLOT, crop);
  const goods = [...src.matchAll(/FarmGood\('([^']+)', '([^']+)', (\d+)\)/g)]
    .map(([,id,label,v]) => [id,label,+v]);
  assert.deepEqual(rules.FARM_GOODS, goods);
  const map = str => Object.fromEntries([...str.matchAll(/'([^']+)':\s*(\d+)/g)].map(([,k,v]) => [k,+v]));
  const recipes = [...src.matchAll(/FarmRecipe\((kCropPlot|'\w+'), '(\w+)', (\d+), (\d+), (\d+)([^)]*)\)/g)]
    .map(([,kind,id,out,min,unlock,opts]) => {
      const building = kind === 'kCropPlot' ? crop : kind.slice(1,-1);
      return {id,output:id,building,isCrop:building===crop,out:+out,minutes:+min,unlock:+unlock,
        inputs:map(opts),seedGold:Number(opts.match(/seedGold: (\d+)/)?.[1] ?? 0),
        flowering:opts.includes('flowering: true')};
    });
  assert.deepEqual(rules.FARM_RECIPES, recipes);
  const block = name => src.split(name + ' = {')[1].split('};')[0].replace('kCropPlot', "'"+crop+"'");
  assert.deepEqual(rules.FARM_BUILDINGS,new Set([...block('kFarmBuildings').matchAll(/'(\w+)'/g)].map(m=>m[1])));
  assert.deepEqual(rules.FARM_KIND_UNLOCK,map(block('kFarmKindUnlock')));
  assert.deepEqual(rules.FARM_AURAS,Object.fromEntries(
    [...block('kFarmAuras').matchAll(/'(\w+)': \((\d+), (\d+)\)/g)].map(([,k,a,b])=>[k,[+a,+b]])));
  assert.deepEqual(rules.BARN_CAPACITY,JSON.parse(src.match(/kBarnCapacity = (\[.*?\])/)[1]));
  assert.match(src, /_min = 60 \* 1000;/);
  for (const [name,key] of Object.entries({StoreBase:'STORE_BASE',WaterMul:'WATER_MUL',
    ShedPerLevel:'SHED_PER_LEVEL',BlessPerLevel:'BLESS_PER_LEVEL',BuildingPerLevel:'BUILDING_PER_LEVEL',
    MinJobMs:'MIN_JOB_MS',OrderNextMs:'ORDER_NEXT_MS',OrderSkipMs:'ORDER_SKIP_MS',
    FarmGoldDailyCap:'FARM_GOLD_DAILY_CAP',OrderMaxKinds:'ORDER_MAX_KINDS',OrderMaxQty:'ORDER_MAX_QTY',
    OrderStarGold:'ORDER_STAR_GOLD',OrderPushMin:'ORDER_PUSH_MIN'})) {
    const expr = src.split('k'+name+' = ')[1].split(';')[0];
    assert.equal(rules[key],expr.replace('_min','60000').split('*').reduce((n,v)=>n*Number(v),1),name);
  }
  const compact = src.replace(/\s+/g,' ');
  for (const formula of ['kCropPlot => math.min(16, 4 + (gardenLevel - 1) ~/ 2)',
    "'chickenCoop' => 2", "'stoneOven' => 2", "'barn' => 1", '_ => 1 << 20',
    '3 + (gardenLevel >= 5 ? 1 : 0) + (gardenLevel >= 10 ? 1 : 0)',
    '(worth * 1.5).round() + 2','1 + worth ~/ 25','?.value ?? 0) ~/ 2',
    'buildingLevel.clamp(1, 5) ~/ 2','nearApiary && r.flowering','mul *= kWaterMul',
    'kShedPerLevel * shedLevel.clamp(0, 5)','kBlessPerLevel * (gardenLevel - 1).clamp(0, 29)',
    'kBuildingPerLevel * (buildingLevel - 1).clamp(0, 4)']) assert.ok(compact.includes(formula), formula);
  for (let l=1;l<=30;l++) {
    assert.equal(rules.orderSlots(l),3+(l>=5)+(l>=10));
    for (const [kind,n] of Object.entries({cropPlot:Math.min(16,4+Math.floor((l-1)/2)),
      chickenCoop:2,stoneOven:2,barn:1,windmill:1<<20})) assert.equal(rules.farmKindLimit(kind,l),n);
  }
  for (const [id,b,g,s,water,expected] of [
    ['wheat',1,1,1,false,3],['tomato',5,4,3,true,7],['bread',3,8,5,true,1]]) {
    const r = rules.RECIPE_BY_ID[id];
    const ms = r.minutes*60000*(1-0.04*s)*(1-0.01*(g-1))*(r.isCrop ? (water?0.75:1) : 1-0.08*(b-1));
    assert.equal(rules.jobMs(r,{buildingLevel:b,gardenLevel:g,shedLevel:s,watered:water}),Math.round(ms));
    assert.equal(rules.jobYield(r,{buildingLevel:b,nearScarecrow:water,nearApiary:water}),expected);
  }
});

test('misafir ortak çiftliği göremez veya değiştiremez', async () => {
  const {call, place, fund} = await setup();
  fund();
  place('cropPlot');
  const guest = {token:testToken};
  const state = (await call('/farm', undefined, guest)).data;
  assert.deepEqual([state.gold,state.orders,state.jobs], [0,[],[]]);
  assert.equal((await call('/farm/start', wheat, guest)).status, 403);
  assert.equal((await call('/farm', undefined, {token:null})).status, 401);
  assert.equal((await call('/farm')).data.gold, 5000);
});

test('eşzamanlı satışlar kalan günlük payı aşamaz', async () => {
  const {db, call, post} = await setup();
  db.exec("INSERT INTO farm_goods VALUES ('pumpkinPie',53)");
  for (const qty of [0,1.5,1000,'1']) {
    const r = await call('/farm/sell',{good:'pumpkinPie',qty});
    assert.deepEqual([r.status,r.data.status],[400,400]);
  }
  assert.equal((await call('/farm/sell',{good:'pumpkinPie',qty:54})).status,409);
  await post('sell',{good:'pumpkinPie',qty:49});
  const results = await Promise.all([0,1].map(id =>
    call('/farm/sell',{good:'pumpkinPie',qty:2},{id})));
  assert.deepEqual(results.map(r=>r.status).sort(),[200,409]);
  const state = (await call('/farm')).data;
  assert.deepEqual([state.gold,state.farm_gold_today,state.goods], [1000,1000,{pumpkinPie:2}]);
});

test('yalnız bitmiş ambar ve kulübe düzeyi geçerli, çantadaki ambar sayılmaz', async () => {
  const {db, place, fund, post, call} = await setup();
  fund();
  place('cropPlot');
  place('toolShed', 2, 3);
  place('barn', 3, 2);
  db.exec(`UPDATE inventory SET upgrade_until=${BASE + 600000} WHERE id>1;
    INSERT INTO farm_goods VALUES('egg',89)`);
  const s = await post('start', wheat);
  assert.equal(s.jobs[0].ready_at, BASE + 276000);
  assert.equal(s.capacity, 90);
  setNow(s.jobs[0].ready_at);
  assert.equal((await call('/farm/harvest', {uid})).status, 409);
  setNow(BASE + 600000);
  assert.equal((await post('harvest', {uid})).capacity, 130);
  await call('/shop/stash', {uid:'shop-3'});
  assert.equal((await call('/farm')).data.capacity, 40);
});

test('sulama sırasında çantaya alınan tarla değişmez', async () => {
  const {db, place, fund, post, call, beforeBatch} = await setup();
  fund();
  place('cropPlot');
  await post('start', wheat);
  beforeBatch(db => db.exec('UPDATE inventory SET placed_uid=NULL'));
  assert.equal((await call('/farm/water', {uid})).status, 409);
  assert.equal(db.prepare('SELECT watered FROM farm_jobs').get().watered, 0);
});

test('yerleşim yarışında eski seviyeden ekim, alış, teslim ve atlama yapılamaz', async () => {
  const {db, place, fund, call, beforeBatch} = await setup();
  fund();
  place('cropPlot');
  place('bench', 2);
  db.exec("UPDATE inventory SET free=0,price=10000 WHERE id=2; INSERT INTO farm_goods VALUES('wheat',8)");
  await call('/farm');
  db.exec(`UPDATE farm_orders SET items='{"wheat":2}'`);
  for (const [path, body] of [['/farm/start',{...wheat, recipe:'corn'}],
    ['/shop/buy',{kind:'chickenCoop',variant:0}], ['/farm/order',{slot:3}], ['/farm/order/skip',{slot:3}]]) {
    db.exec("UPDATE inventory SET placed_uid='shop-2' WHERE id=2");
    beforeBatch(db => db.exec('UPDATE inventory SET placed_uid=NULL WHERE id=2'));
    assert.equal((await call(path, body)).status, 409, path);
  }
  const s = (await call('/farm')).data;
  assert.deepEqual([s.gold,s.goods,s.jobs,s.xp],[5000,{wheat:8},[],0]);
  assert.equal(db.prepare('SELECT items FROM farm_orders WHERE slot=3').get().items,'{"wheat":2}');
});

test('yanıt aynı anda gelen puanı, yeni yuvayı ve ambarı birlikte gösterir', async () => {
  const {place, call, beforeBatch} = await setup();
  await call('/farm');
  beforeBatch(db => {
    place('barn');
    db.exec('UPDATE farm_meta SET xp=92');
  });
  const s = (await call('/farm')).data;
  assert.deepEqual([s.capacity,s.xp,s.orders.length],[90,92,4]);
});

test('satış sırasında yükseltilen yapının işi ve yeni değeri korunur', async () => {
  const {db, place, fund, post, call, beforeBatch} = await setup();
  fund();
  place('cropPlot');
  await post('start', wheat);
  await call('/shop/stash', {uid});
  beforeBatch(db => db.exec('UPDATE inventory SET level=2'));
  assert.equal((await call('/shop/sell',{id:1})).status,409);
  assert.equal(db.prepare('SELECT level FROM inventory').get().level,2);
  assert.equal(db.prepare('SELECT count(*) n FROM farm_jobs').get().n,1);
});

test('satış kimliği eşzamanlı ve sonraki tekrarlarda bir kez harcanır', async () => {
  const {db, post, call} = await setup();
  db.exec("INSERT INTO farm_goods VALUES('wheat',12)");
  const sale = {good:'wheat',qty:3,request_id:'retry-123'};
  const pair = await Promise.all([post('sell',sale),post('sell',sale)]);
  assert.deepEqual(pair.map(s => s.paid),[3,3]);
  const s = await post('sell',sale);
  assert.deepEqual([s.paid,s.goods,s.gold],[3,{wheat:9},3]);
  assert.equal((await call('/farm/sell',{...sale,request_id:42})).status,400);
  assert.equal((await post('sell',sale,1)).gold,6);
});

test('revizyon yazılamazsa para, iş, sipariş, puan ve ürün geri alınır', async () => {
  const {db, call, fund, place} = await setup();
  place('cropPlot');
  fund();
  await call('/farm');
  db.exec(`INSERT INTO farm_goods VALUES('wheat',3);
    UPDATE farm_orders SET items='{"wheat":2}';
    CREATE TRIGGER fail_rev BEFORE UPDATE ON garden_meta BEGIN SELECT RAISE(ABORT,'rev'); END`);
  for (const [action,data] of [['start',wheat],['order',{slot:0}],['sell',{good:'wheat',qty:2}]]) {
    const r = await call('/farm/'+action,data);
    assert.deepEqual([r.status,r.data.status],[500,500]);
  }
  const s = (await call('/farm')).data;
  assert.deepEqual([s.gold,s.jobs,s.goods,s.xp,s.orders[0].items],[5000,[],{wheat:3},0,{wheat:2}]);
});

test('geçersiz kimlik, yuva ve oturum hatalarının gövdesi HTTP durumunu taşır', async () => {
  const {call} = await setup();
  for (const uid of ['shop-0','shop-01','shop-1234567890123456',1,null])
    assert.equal((await call('/farm/start',{...wheat,uid})).data.status,400);
  for (const slot of [-1,1.5,'1',3])
    assert.equal((await call('/farm/order',{slot})).data.status,400);
  assert.equal((await call('/farm',undefined,{token:null})).data.status,401);
  assert.equal((await call('/farm/start',{...wheat,near:['x'.repeat(4100)]})).data.status,413);
});

test('iki yapı son tohumu veya aynı girdileri iki kez harcayamaz', async () => {
  for (const recipe of ['wheat','flour']) {
    const {db, place, call} = await setup();
    for (const id of [1,2]) place(recipe === 'wheat' ? 'cropPlot' : 'windmill', id);
    db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,1,'test','',0); INSERT INTO farm_goods VALUES('wheat',3)");
    const both = await Promise.all([0,1].map(id =>
      call('/farm/start',{uid:'shop-'+(id+1),recipe,near:[]},{id})));
    assert.deepEqual(both.map(r => r.status).sort(),[200,409]);
    const s = (await call('/farm')).data;
    assert.deepEqual([s.jobs.length,s.gold,s.goods],recipe === 'wheat' ? [1,0,{wheat:3}] : [1,1,{}]);
  }
});

test('yenilenen sipariş eski ready_at ile teslim edilemez veya atlanamaz', async () => {
  const {db, call, post} = await setup();
  const old = {slot:0, ready_at:(await call('/farm')).data.orders[0].ready_at};
  await post('order/skip',old);
  setNow(BASE + rules.ORDER_SKIP_MS);
  const next = (await call('/farm')).data.orders[0];
  for (const [good,n] of Object.entries(next.items))
    db.prepare('INSERT INTO farm_goods VALUES(?,?)').run(good,n);
  for (const path of ['/farm/order','/farm/order/skip']) {
    assert.equal((await call(path,old)).status,409);
    assert.equal((await call(path,{slot:0,ready_at:-1})).status,400);
  }
  assert.deepEqual((await call('/farm')).data.goods,next.items);
  assert.equal((await post('order',{slot:0,ready_at:next.ready_at})).paid,next.gold);
});

test('sipariş yenilenirken yerleşim değişirse yeni seviye ve yanıt saati kullanılır', async () => {
  const {place, call, db, beforeBatch} = await setup();
  place('bench');
  db.exec('UPDATE inventory SET price=10000,free=0');
  beforeBatch(db => {
    db.exec('UPDATE inventory SET placed_uid=NULL');
    setNow(BASE + 50);
  });
  const s = (await call('/farm')).data;
  assert.deepEqual([s.orders.length,s.now],[3,BASE+50]);
  assert.equal(db.prepare('SELECT count(*) n FROM farm_orders').get().n,3);
});

test('Arazi alımı ortak, tek ödemeli, seviyeye ve komşuya bağlı', async () => {
  const {db, call, fund, beforeBatch} = await setup();
  const buy = (id, opts) => call('/garden/land/buy', {id}, opts);
  assert.equal((await buy('meadow',{token:testToken})).status,403);
  assert.equal((await buy('unknown')).status,400);
  assert.match((await buy('meadow')).data.error,/seviyesi/);
  db.exec('UPDATE farm_meta SET xp=225');
  assert.match((await buy('sunny')).data.error,/Çayır/);
  assert.match((await buy('meadow')).data.error,/Altın/);
  fund();
  beforeBatch(db=>db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,-5000,'test','',0)"));
  assert.equal((await buy('meadow')).status,409);
  fund();
  const both = await Promise.all([buy('meadow'), buy('meadow',{id:1})]);
  assert.deepEqual(both.map(r=>r.status).sort(),[200,409]);
  assert.deepEqual(both.find(r=>r.status===200).data,{gold:4600,lands:['meadow']});
  assert.deepEqual({...db.prepare("SELECT reason,delta FROM wallet_ledger WHERE ref='land-meadow'").get()},
    {reason:'land:meadow',delta:-400});
  assert.equal(db.prepare('SELECT rev FROM garden_meta').get().rev,1);
  assert.equal((await buy('sunny')).data.gold,3200);
  for (const path of ['/garden/progress','/wallet'])
    assert.deepEqual((await call(path,undefined,{id:1})).data.lands,['meadow','sunny']);
});

test('Tarla ve kümes yalnız sahipli arazinin iş başlangıcındaki avantajını alır', async () => {
  for (const [id,x,y,recipe,amount,watered,mul] of [
    [null,500,170,'wheat',3,false,1],['fertile',500,170,'wheat',3,false,0.8],
    ['creek',500,350,'wheat',3,true,0.75],['blossom',650,350,'tomato',4,false,1],
    ['meadow',500,80,'egg',3,false,1],['sunny',650,80,'egg',2,false,0.85]]) {
    const {db, place, fund, post} = await setup();
    const r = rules.RECIPE_BY_ID[recipe];
    place(r.building);
    fund();
    db.exec("UPDATE farm_meta SET xp=225; INSERT INTO farm_goods(good,qty) VALUES('wheat',2)");
    if (id) db.prepare('INSERT INTO garden_lands(id,bought_at) VALUES(?,1)').run(id);
    db.prepare("INSERT INTO garden_moves(uid,x,y,at,by_player) VALUES('shop-1',?,?,1,1)").run(x,y);
    const job = (await post('start',{uid,recipe,near:[]})).jobs[0];
    assert.equal(job.yield,amount);
    assert.equal(job.watered,watered);
    assert.equal(job.ready_at-BASE,Math.round(rules.jobMs(r,{gardenLevel:8,buildingLevel:1,shedLevel:1})*mul));
  }
});

test('Kilitli araziye taşıma ve kovanlı ağacın balı', async () => {
  const {db,call} = await setup();
  const move = () => call('/garden/move',{uid:'hive-tree',x:650,y:350,at:BASE});
  assert.equal((await move()).status,409);
  db.exec("INSERT INTO garden_lands(id,bought_at) VALUES('blossom',1)");
  assert.equal((await move()).status,200);
  const [tree] = (await call('/wallet')).data.inventory;
  setNow(BASE+8*3600000);
  assert.equal((await call('/shop/collect',{id:tree.id})).data.amount,20);
  assert.equal((await call('/garden/reset',{})).status,200);
  assert.deepEqual((await call('/wallet')).data.inventory,[]);
  assert.deepEqual((await call('/garden/progress')).data.lands,['blossom']);
});

test('Köy ağacı meyve bahçesinde üretir, sahiplenince birikimi korunur', async () => {
  const {db,call} = await setup();
  db.exec("INSERT INTO garden_lands(id,bought_at) VALUES('orchard',1)");
  const tree = {uid:'orchard-tree-r0c0',x:700,y:200,at:BASE};
  assert.equal((await call('/garden/move',tree)).data.applied,true);
  assert.equal((await call('/garden/move',tree)).data.applied,false);
  const [original] = (await call('/wallet')).data.inventory;
  assert.equal(original.collected_at,BASE);
  setNow(BASE+2*3600000);
  const {data} = await call('/shop/adopt',tree);
  assert.equal(data.item.collected_at,BASE);
  assert.equal((await call('/wallet')).data.inventory.length,1);
  assert.equal((await call('/shop/collect',{id:data.item.id})).data.amount,5);
  assert.equal((await call('/shop/stash',{uid:data.uid})).status,200);
});

test('Yer değiştirirken eski arazi avantajıyla iş başlatılamaz', async () => {
  const {db,call,place,fund,beforeBatch} = await setup();
  place('cropPlot');
  fund();
  db.exec("INSERT INTO garden_lands(id,bought_at) VALUES('fertile',1); INSERT INTO garden_moves(uid,x,y,at,by_player) VALUES('shop-1',500,200,1,1)");
  beforeBatch(db=>db.exec("UPDATE garden_moves SET x=100 WHERE uid='shop-1'"));
  assert.equal((await call('/farm/start',wheat)).status,409);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM farm_jobs').get().n,0);
  assert.equal(db.prepare('SELECT SUM(delta) n FROM wallet_ledger').get().n,5000);
});

test('Kilitli arazi çanta, bina, toplayıcı, sahiplenme ve engel için kapalı', async () => {
  const {db, call, place} = await setup();
  const pos = {x:500,y:400};
  place('cropPlot');
  place('apiary',2);
  db.exec('UPDATE inventory SET placed_uid=NULL');
  for (const id of [1,2]) {
    assert.equal((await call('/shop/place',{id,...pos})).status,409);
    assert.equal((await call('/shop/place',{id,x:100,y:id*80})).status,200);
    assert.equal((await call('/garden/move',{uid:'shop-'+id,...pos,at:BASE+1})).status,409);
  }
  assert.equal((await call('/shop/adopt',{uid:'orchard-apiary-1',...pos})).status,409);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM garden_moves WHERE x=100').get().n,2);
  const spawn = x => call('/garden/obstacle/spawn',{kind:'weeds',variant:0,x,y:400});
  assert.equal((await spawn(500)).status,409);
  assert.equal((await spawn(784)).status,400);
  db.exec("INSERT INTO garden_lands(id,bought_at) VALUES('creek',1),('blossom',2)");
  assert.equal((await spawn(700)).status,200);
});
