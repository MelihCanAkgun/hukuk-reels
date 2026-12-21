// Büyük çiftlik güncellemesi: toplu işlem, kuyruk, hızlandırma, ziyaretçi,
// balon, görev defteri, eski istemci ve 0029 göçü.
import {test, afterEach} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync, readdirSync} from 'node:fs';
import {setup, setNow, BASE, testToken} from './farm_env.js';
import * as rules from '../src/farm_rules.js';
import {makeOrder, makeVisitor, makeCrates, makeDaily, producible} from '../src/farm_requests.js';

afterEach(() => setNow(null));
const MIN = 60000, DAY = 86400000;
const xp = (db, n) => db.prepare('UPDATE farm_meta SET xp=?').run(n);
const goods = (db, items) => {
  db.exec('DELETE FROM farm_goods');
  for (const [k, n] of Object.entries(items)) db.prepare('INSERT INTO farm_goods VALUES(?,?)').run(k, n);
};
const statuses = rows => rows.map(r => r.status).sort();
const plots = n => Array.from({length: n}, (_, i) => ({uid: 'shop-' + (i + 1), near: []}));
const sum = (db, reason) => db.prepare('SELECT COALESCE(SUM(delta),0) n FROM wallet_ledger WHERE reason=?').get(reason).n;

test('toplu ekim, sulama ve hasat: olmayanlar atlanır, sayaçlar gerçek işi sayar', async () => {
  const {db, place, fund, post, call} = await setup();
  fund();
  for (const id of [1, 2, 3]) place('cropPlot', id);
  place('bench', 4);
  await post('start', {uid: 'shop-2', recipe: 'wheat', near: []});
  const s = await post('plant', {recipe: 'carrot', plots: [...plots(4), {uid: 'shop-9', near: []}]});
  assert.deepEqual(s.done, {'shop-1': {good: 'carrot', qty: 3}, 'shop-3': {good: 'carrot', qty: 3}});
  assert.equal(s.skipped, 'Yapı meşgul.');
  assert.deepEqual([s.spent, s.gold, s.stats.plant, s.jobs.length], [4, 4995, 3, 3]);
  const w = await post('water', {uids: ['shop-1', 'shop-9', 'shop-2']}, 1);
  assert.deepEqual([Object.keys(w.done), w.skipped, w.stats.water], [['shop-1', 'shop-2'], 'Yapı bahçede değil.', 2]);
  assert.equal(w.jobs[0].ready_at, BASE + 20 * MIN * 0.96 * 0.75);
  assert.equal((await call('/farm/water', {uids: ['shop-1']})).data.error, 'Ekin zaten sulandı.');
  setNow(BASE + 15 * MIN);
  const h = await post('harvest', {uids: ['shop-1', 'shop-2', 'shop-3']});
  assert.deepEqual([h.gained, h.goods, h.skipped], [{carrot: 3, wheat: 3}, {carrot: 3, wheat: 3}, 'Henüz hazır değil.']);
  assert.deepEqual([h.stats.harvest, h.stats['good:carrot'], h.charm, h.xp], [6, 3, 1, 1]);
  assert.equal((await call('/farm/harvest', {uids: ['shop-1', 'shop-2']})).status, 409);
});

test('toplu istek sınırları: 40 kayıt gövdeye sığar, fazlası ve yineleneni reddedilir', async () => {
  const {db, place, fund, post, call} = await setup();
  fund();
  for (let id = 1; id <= 40; id++) place('cropPlot', id);
  const near = ['well', 'scarecrow', 'apiary'];
  const all = plots(40).map(p => ({...p, near}));
  for (const bad of [[], plots(41), [...plots(1), ...plots(1)], [{uid: 'x', near: []}], [{uid: 'shop-1'}], [null], 'x'])
    assert.equal((await call('/farm/plant', {recipe: 'wheat', plots: bad})).status, 400);
  assert.equal((await call('/farm/plant', {recipe: 'egg', plots: plots(1)})).status, 400);
  for (const uids of [[], ['shop-1', 'shop-1'], plots(41).map(p => p.uid), [1], 'shop-1'])
    for (const path of ['harvest', 'water']) assert.equal((await call('/farm/' + path, {uids})).status, 400);
  assert.equal((await post('plant', {recipe: 'wheat', plots: all})).spent, 40);
  setNow(BASE + 5 * MIN);
  const h = await post('harvest', {uids: all.map(p => p.uid)});
  assert.deepEqual([h.goods.wheat, h.skipped, h.jobs.length], [48, 'Ambar dolu.', 24]);
  db.exec('DELETE FROM wallet_ledger; DELETE FROM farm_jobs');
  db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,3,'t','',0)");
  const poor = await post('plant', {recipe: 'wheat', plots: plots(5)});
  assert.deepEqual([poor.gold, poor.jobs.length, poor.skipped], [0, 3, 'Yeterli altın yok.']);
});

test('iki oyuncu aynı tarlaları birlikte eker ve biçer: her tarla bir kez', async () => {
  const {db, place, fund, call} = await setup();
  fund();
  for (let id = 1; id <= 6; id++) place('cropPlot', id);
  const both = (path, a, b = a) => Promise.all([call(path, a), call(path, b, {id: 1})]);
  const p = await both('/farm/plant', {recipe: 'wheat', plots: plots(4)}, {recipe: 'wheat', plots: plots(6).slice(2)});
  assert.deepEqual(statuses(p), [200, 200]);
  assert.equal(p[0].data.spent + p[1].data.spent, 6);
  assert.equal(sum(db, 'farm:seed'), -6);
  setNow(BASE + 5 * MIN);
  const h = await both('/farm/harvest', {uids: plots(4).map(p => p.uid)}, {uids: plots(6).slice(2).map(p => p.uid)});
  assert.equal(h.reduce((n, r) => n + r.data.gained.wheat, 0), 18);
  const s = (await call('/farm')).data;
  assert.deepEqual([s.goods, s.stats.harvest, s.stats.plant, s.jobs], [{wheat: 18}, 18, 6, []]);
});

test('kuyruk sırayla pişer, boyu yapı düzeyine bağlı, hazır işler birlikte toplanır', async () => {
  const {db, place, call, post} = await setup();
  place('stoneOven');
  xp(db, 30);
  goods(db, {wheat: 20});
  const bread = {uid: 'shop-1', recipe: 'bread', near: []}, ms = rules.jobMs(rules.RECIPE_BY_ID.bread,
    {buildingLevel: 1, gardenLevel: 3, shedLevel: 1});
  const a = await post('start', bread);
  assert.deepEqual(a.queues, [{id: 1, uid: 'shop-1', recipe: 'bread', started_at: BASE, ready_at: BASE + ms, yield: 1, by: 1}]);
  setNow(BASE + 1000);
  const b = await post('start', bread, 1);
  assert.deepEqual([b.queues[1].started_at, b.queues[1].ready_at, b.queues[1].by], [BASE + ms, BASE + 2 * ms, 2]);
  assert.deepEqual(b.goods, {wheat: 14});
  // Eski istemci atölyede yalnız ilk işi görür.
  assert.deepEqual(b.jobs, [{uid: 'shop-1', recipe: 'bread', started_at: BASE, ready_at: BASE + ms, watered: false, yield: 1, by: 1}]);
  assert.equal((await call('/farm/start', bread)).data.error, 'Kuyruk dolu.');
  db.exec('UPDATE inventory SET level=2');
  await post('start', bread);
  assert.equal((await call('/farm/harvest', {uid: 'shop-1'})).data.error, 'Henüz hazır değil.');
  setNow(BASE + 2 * ms);
  const h = await post('harvest', {uid: 'shop-1'});
  assert.deepEqual([h.gained, h.done, h.queues.length, h.stats.craft], [{bread: 2}, {'shop-1': {good: 'bread', qty: 2}}, 1, 2]);
  // Boşalan kuyruk şimdi başlar.
  setNow(BASE + 10 * ms);
  await post('harvest', {uids: ['shop-1']});
  assert.equal((await post('start', bread)).queues[0].started_at, BASE + 10 * ms);
});

test('son kuyruk yeri ve son malzeme iki oyuncudan yalnız birine gider', async () => {
  const {db, place, call} = await setup();
  place('windmill');
  const start = () => Promise.all([0, 1].map(id => call('/farm/start', {uid: 'shop-1', recipe: 'flour', near: []}, {id})));
  goods(db, {wheat: 6});
  assert.deepEqual(statuses(await start()), [200, 200]);
  let s = (await call('/farm')).data;
  assert.deepEqual([s.queues.length, s.goods, s.queues[1].started_at], [2, {}, s.queues[0].ready_at]);
  db.prepare('DELETE FROM farm_queue WHERE id=1').run();
  goods(db, {wheat: 6});
  assert.deepEqual(statuses(await start()), [200, 409]);
  s = (await call('/farm')).data;
  assert.deepEqual([s.queues.length, s.goods], [2, {wheat: 3}]);
});

test('ambara sığmayan kuyruk işi bekler, toplama yarışını bir oyuncu kazanır', async () => {
  const {db, place, call, post} = await setup();
  place('windmill');
  goods(db, {wheat: 6});
  for (let i = 0; i < 2; i++) await post('start', {uid: 'shop-1', recipe: 'flour', near: []});
  setNow(BASE + 40 * MIN);
  goods(db, {egg: 47});
  const both = await Promise.all([0, 1].map(id => call('/farm/harvest', {uids: ['shop-1']}, {id})));
  assert.deepEqual(statuses(both), [200, 409]);
  const s = both.find(r => r.status === 200).data;
  assert.deepEqual([s.gained, s.skipped, s.queues.length], [{flour: 2}, 'Ambar dolu.', 1]);
  assert.equal(both.find(r => r.status === 409).data.error, 'Ambar dolu.');
});

test('hızlandırma: kuyruk öne kayar, bedel bir kez alınır', async () => {
  const {db, place, fund, call, post} = await setup();
  place('windmill');
  place('cropPlot', 2);
  goods(db, {wheat: 6});
  const flour = {uid: 'shop-1', recipe: 'flour', near: []};
  await post('start', flour);
  const s = await post('start', flour);
  const [a, b] = s.queues, now = BASE + MIN;
  setNow(now);
  assert.equal((await call('/farm/rush', {uid: 'shop-1'})).data.error, 'Yeterli altın yok.');
  fund();
  assert.equal((await call('/farm/rush', {uid: 'shop-1', id: b.id})).data.error, 'Bu iş henüz başlamadı.');
  const both = await Promise.all([0, 1].map(id => call('/farm/rush', {uid: 'shop-1', id: a.id}, {id})));
  assert.deepEqual(statuses(both), [200, 409]);
  const r = both.find(r => r.status === 200).data, cost = rules.farmRushCost(a.ready_at - now);
  assert.deepEqual([r.spent, r.gold, sum(db, 'farm:rush')], [cost, 5000 - cost, -cost]);
  assert.deepEqual(r.queues.map(q => [q.started_at, q.ready_at]),
    [[BASE, now], [now, now + b.ready_at - b.started_at]]);
  await post('start', {uid: 'shop-2', recipe: 'carrot', near: []});
  assert.equal((await post('rush', {uid: 'shop-2'})).spent, 2);
  assert.equal((await call('/farm/rush', {uid: 'shop-2'})).data.error, 'İş zaten hazır.');
  // Altınla bitirilen iş puan vermez: ek, bitir, sat döngüsü puan basmasın.
  const picked = await post('harvest', {uid: 'shop-2'});
  assert.deepEqual([picked.gained, picked.charm], [{carrot: 3}, 0]);
  for (const bad of [{}, {uid: 'shop-1', id: 'x'}]) assert.equal((await call('/farm/rush', bad)).status, 400);
});

test('hayvan, meyve ve arazi avantajı; yem eski işleri bozmaz', async () => {
  const {db, place, post} = await setup();
  place('chickenCoop', 1, 2);
  place('appleTree', 2);
  xp(db, 225);
  db.exec(`INSERT INTO garden_lands(id,bought_at) VALUES('orchard',1),('meadow',1);
    INSERT INTO garden_moves(uid,x,y,at,by_player) VALUES('shop-1',500,80,1,1),('shop-2',700,200,1,1)`);
  goods(db, {feed: 1});
  assert.deepEqual((await post('start', {uid: 'shop-1', recipe: 'egg', near: []})).goods, {});
  await post('start', {uid: 'shop-2', recipe: 'apple', near: []});
  setNow(BASE + 180 * MIN);
  const h = await post('harvest', {uids: ['shop-1', 'shop-2']});
  assert.deepEqual([h.gained, h.stats.animal, h.stats.fruit], [{egg: 4, apple: 4}, 4, 4]);
  assert.equal(h.charm, rules.jobXp(rules.RECIPE_BY_ID.egg) + rules.jobXp(rules.RECIPE_BY_ID.apple));
});

test('kuyu ve dere kenarı ekim anında sulama sayacını artırır', async () => {
  const {db, place, fund, post, call} = await setup();
  fund();
  for (let id = 1; id <= 4; id++) place('cropPlot', id);
  db.exec(`INSERT INTO garden_lands(id,bought_at) VALUES('creek',1);
    INSERT INTO garden_moves(uid,x,y,at,by_player) VALUES('shop-3',500,350,1,1)`);
  const one = await post('start', {uid: 'shop-1', recipe: 'wheat', near: ['well']});
  assert.deepEqual([one.stats.plant, one.stats.water], [1, 1]);
  const many = await post('plant', {recipe: 'wheat', plots: [{uid: 'shop-1', near: ['well']},
    {uid: 'shop-2', near: ['well']}, {uid: 'shop-3', near: []}, {uid: 'shop-4', near: ['scarecrow']}]});
  assert.deepEqual([many.stats.plant, many.stats.water], [4, 3]);
  assert.equal(db.prepare("SELECT n FROM farm_day_stats WHERE key='water'").get().n, 3);
  // Zaten sulanmış tarla ikinci kez sayılmaz, elle sulanan sayılır.
  assert.equal((await post('water', {uid: 'shop-1'})).stats.water, 3);
  assert.equal((await call('/farm/water', {uids: ['shop-2']})).status, 409);
  assert.equal((await post('water', {uids: ['shop-2', 'shop-4']})).stats.water, 4);
});

test('meyve hasat anında kendiliğinden yeniden büyür, yarış yeni işi toplamaz', async () => {
  const {db, place, call, post, beforeBatch} = await setup();
  place('appleTree');
  place('barn', 2);
  xp(db, 225);
  const apple = rules.RECIPE_BY_ID.apple;
  const ms = (buildingLevel, perk) => rules.jobMs(apple, {buildingLevel, gardenLevel: 8, shedLevel: 1, perk});
  assert.equal((await call('/farm/harvest', {uid: 'shop-1'})).data.error, 'İş bulunamadı.');
  await post('start', {uid: 'shop-1', recipe: 'apple', near: []});
  // Büyürken yükseldi ve araziye taşındı: süren iş aynı kalır, sıradaki yenisiyle başlar.
  db.exec(`UPDATE inventory SET level=2 WHERE id=1; INSERT INTO garden_lands(id,bought_at) VALUES('orchard',1);
    INSERT INTO garden_moves(uid,x,y,at,by_player) VALUES('shop-1',700,200,1,1)`);
  const now = BASE + 200 * MIN;
  setNow(now);
  const both = await Promise.all([0, 1].map(id => call('/farm/harvest', id ? {uid: 'shop-1'} : {uids: ['shop-1']}, {id})));
  assert.deepEqual(statuses(both), [200, 409]);
  assert.equal(both.find(r => r.status === 409).data.error, 'Henüz hazır değil.');
  const s = both.find(r => r.status === 200).data;
  assert.deepEqual([s.gained, s.stats.fruit, s.jobs.length], [{apple: 3}, 3, 1]);
  assert.deepEqual([s.jobs[0].started_at, s.jobs[0].ready_at, s.jobs[0].yield], [now, now + ms(2), 5]);
  assert.equal((await call('/farm/start', {uid: 'shop-1', recipe: 'apple', near: []})).data.error, 'Yapı meşgul.');
  // Tarla/hayvan/meyve hızlandırması kimliksizdir; ambar doluyken iş yerinde kalır.
  db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,500,'t','',0)");
  await post('rush', {uid: 'shop-1'});
  goods(db, {egg: 118});
  assert.equal((await call('/farm/harvest', {uid: 'shop-1'})).data.error, 'Ambar dolu.');
  assert.equal((await call('/farm')).data.jobs[0].started_at, now);
  // Hasat sırasında taşınırsa yeni iş eski arazinin avantajını almaz.
  goods(db, {});
  beforeBatch(db => db.exec("UPDATE garden_moves SET x=100 WHERE uid='shop-1'"));
  const moved = await post('harvest', {uid: 'shop-1'});
  assert.deepEqual([moved.gained, moved.jobs[0].yield], [{apple: 5}, 4]);
  assert.deepEqual((await call('/farm')).data.goods, {apple: 5});
});

test('ziyaretçi: seviye 1 buğday ya da havuç ister, bir kez uğurlanır, sonra yenisi gelir', async () => {
  const {db, place, call, post} = await setup();
  place('windmill');
  const v = (await call('/farm')).data.visitors;
  assert.equal(v.length, 1);
  assert.ok(['wheat', 'carrot'].includes(v[0].good));
  assert.deepEqual([v[0].at, v[0].until], [BASE, BASE + rules.VISITOR_STAY_MS]);
  const key = {slot: 0, at: v[0].at};
  assert.equal((await call('/farm/visitor', key)).data.error, 'Malzeme yetmiyor.');
  goods(db, {[v[0].good]: 20});
  assert.equal((await call('/farm/visitor', {slot: 0, at: 5})).status, 409);
  assert.equal((await call('/farm/visitor', {slot: 0})).status, 400);
  const both = await Promise.all([0, 1].map(id => call('/farm/visitor', key, {id})));
  assert.deepEqual(statuses(both), [200, 409]);
  const s = both.find(r => r.status === 200).data;
  assert.deepEqual([s.paid, s.charm, s.xp, s.farm_gold_today, s.stats.visitor],
    [v[0].gold, v[0].charm, v[0].charm, v[0].gold, 1]);
  assert.deepEqual([s.visitors[0].qty, s.visitors[0].who, s.visitors[0].at], [0, '', BASE + rules.VISITOR_NEXT_MS]);
  setNow(BASE + rules.VISITOR_NEXT_MS);
  const next = (await call('/farm')).data.visitors[0];
  assert.notEqual(next.good, v[0].good);
  assert.notEqual(next.who, v[0].who);
  const skipped = await post('visitor/skip', {slot: 0, at: next.at});
  assert.equal(skipped.visitors[0].at, next.at + rules.VISITOR_SKIP_MS);
  assert.equal(skipped.stats.visitor, 1);
  setNow(next.at + rules.VISITOR_SKIP_MS);
  const last = (await call('/farm')).data.visitors[0];
  setNow(last.until);
  assert.equal((await call('/farm/visitor', {slot: 0, at: last.at})).status, 409);
  assert.equal((await call('/farm')).data.visitors[0].at, last.until);
});

test('günlük altın sınırı ziyaretçi ve sandığı kapsar, ikramiye ve görevi kapsamaz', async () => {
  const {db, call, post} = await setup();
  xp(db, 92);
  const s = (await call('/farm')).data;
  db.prepare("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,1499,'farm:sell','2026-12-09',0)").run();
  db.exec("UPDATE farm_visitors SET good='wheat',qty=1,gold=9,charm=2; UPDATE farm_crates SET good='wheat',qty=1,gold=9");
  goods(db, {wheat: 20});
  const v = await post('visitor', {slot: 0, at: BASE});
  assert.deepEqual([v.paid, v.charm, v.farm_gold_today], [1, 2, 1500]);
  let last;
  for (let idx = 0; idx < 6; idx++) last = await post('balloon/fill', {trip: 1, idx});
  assert.deepEqual([last.paid, last.bonus.gold, last.gold, last.farm_gold_today],
    [0, s.balloon.bonus_gold, 1500 + s.balloon.bonus_gold, 1500]);
  // Oyun kazancının günlük sınırı ödülü yutmaz.
  db.exec("INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,2000,'earn:subway','2026-12-09',0); INSERT INTO farm_stats VALUES('plant',4)");
  assert.equal((await post('claim', {kind: 'story', idx: 0})).paid, 10);
  assert.equal(sum(db, 'reward:quest'), 10);
  assert.equal((await call('/wallet')).data.earned_today, 2000);
});

test('balon: sandık yarışları tek ödeme, son sandık tek ikramiye, sonra yeni sefer', async () => {
  const {db, call, post, place} = await setup();
  assert.equal((await call('/farm')).data.balloon, null);
  xp(db, 92);
  const b = (await call('/farm')).data.balloon;
  assert.deepEqual([b.trip, b.here, b.at, b.until, b.bonus_gold, b.bonus_charm, b.crates.length],
    [1, true, BASE, BASE + rules.BALLOON_STAY_MS, 90, 7, 6]);
  assert.equal((await call('/farm/balloon/fill', {trip: 1, idx: 0})).data.error, 'Malzeme yetmiyor.');
  place('barn', 1, 5);
  goods(db, Object.fromEntries(b.crates.map(c => [c.good, 60])));
  const fill = (idx, id = 0, trip = 1) => call('/farm/balloon/fill', {trip, idx}, {id});
  const same = await Promise.all([fill(0), fill(0, 1)]);
  assert.deepEqual(statuses(same), [200, 409]);
  assert.equal(same.find(r => r.status === 409).data.error, 'Bu sandık dolu.');
  for (const idx of [1, 2, 3]) assert.equal((await fill(idx)).data.bonus, undefined);
  const ends = await Promise.all([fill(4), fill(5, 1)]);
  assert.deepEqual(statuses(ends), [200, 200]);
  assert.deepEqual(ends.map(r => r.data.bonus).filter(Boolean), [{gold: 90, charm: 7}]);
  const s = (await call('/farm')).data;
  assert.equal(s.gold, 90 + b.crates.reduce((n, c) => n + c.gold, 0));
  assert.equal(s.xp, 92 + 7 + b.crates.reduce((n, c) => n + c.charm, 0));
  assert.deepEqual([s.stats.crate, s.stats.balloon, s.balloon.here, s.balloon.crates], [6, 1, false, []]);
  assert.equal(s.balloon.at, BASE + rules.BALLOON_AWAY_MS);
  assert.equal((await fill(0)).status, 409);
  setNow(s.balloon.at);
  const next = (await call('/farm')).data.balloon;
  assert.deepEqual([next.trip, next.here], [2, true]);
  assert.equal((await fill(0)).data.error, 'Balon gitmiş.');
  // Dolmadan giden balon.
  setNow(next.until);
  assert.equal((await fill(0, 0, 2)).data.error, 'Balon gitmiş.');
  const gone = (await call('/farm')).data.balloon;
  assert.deepEqual([gone.trip, gone.here, gone.at], [2, false, next.until + rules.BALLOON_AWAY_MS]);
  for (const bad of [{trip: 1, idx: 6}, {trip: 'x', idx: 0}, {idx: 0}])
    assert.equal((await call('/farm/balloon/fill', bad)).status, 400);
});

test('dosyalar sırayla, yerleştirilmiş yapıyla ve bir kez alınır', async () => {
  const {db, place, call, post} = await setup();
  const story = (idx, id = 0) => call('/farm/claim', {kind: 'story', idx}, {id});
  assert.equal((await story(0)).data.error, 'Bu görev henüz bitmedi.');
  db.exec("INSERT INTO farm_stats VALUES('plant',4),('water',3),('harvest',12),('order',1),('visitor',1)");
  assert.equal((await story(1)).status, 409);
  const both = await Promise.all([story(0), story(0, 1)]);
  assert.deepEqual(statuses(both), [200, 409]);
  assert.equal(both.find(r => r.status === 409).data.error, 'Bu ödül zaten alındı.');
  for (let i = 1; i < 5; i++) assert.equal((await story(i)).data.story, i + 1);
  place('feedMill');
  await call('/shop/stash', {uid: 'shop-1'});
  assert.equal((await story(5)).status, 409);
  db.exec("UPDATE inventory SET placed_uid='shop-1'");
  assert.equal((await story(5)).data.paid, 30);
  assert.equal((await story(5)).status, 409);
  assert.equal((await call('/farm')).data.story, 6);
  assert.equal((await story(rules.STORY_STEPS.length)).status, 400);
});

test('rozet kademeleri sırayla ve bir kez', async () => {
  const {db, call} = await setup();
  db.exec("INSERT INTO farm_stats VALUES('harvest',1000)");
  const badge = (idx, id = 'harvest') => call('/farm/claim', {kind: 'badge', id, idx});
  assert.equal((await badge(1)).status, 409);
  assert.deepEqual(statuses(await Promise.all([badge(0), badge(0)])), [200, 409]);
  const r = await badge(1);
  assert.deepEqual([r.data.paid, r.data.badges, r.data.gold], [75, {harvest: 2}, 100]);
  assert.equal((await badge(2)).status, 409);
  for (const args of [[3], [0, 'yok'], ['x'], [undefined]]) assert.equal((await badge(...args)).status, 400);
  assert.equal((await call('/farm/claim', {kind: 'x', idx: 0})).status, 400);
});

test('günlük görevler: bugünkü artış, sabit hedef, sandık ve gün dönümü', async () => {
  const {db, call, post} = await setup();
  db.exec("INSERT INTO farm_stats VALUES('harvest',500)");
  const {daily} = (await call('/farm')).data;
  assert.equal(daily.day, '2026-12-09');
  assert.equal(new Set(daily.quests.map(q => q.stat)).size, 3);
  assert.ok(daily.quests.every(q => q.done === 0 && !q.claimed));
  xp(db, 225);
  assert.deepEqual((await call('/farm')).data.daily, daily);
  const claim = (data, id = 0) => call('/farm/claim', {day: daily.day, ...data}, {id});
  assert.equal((await claim({kind: 'daily', idx: 0})).status, 409);
  for (const q of daily.quests)
    db.prepare('INSERT INTO farm_day_stats VALUES(?,?,?)').run(daily.day, q.stat, q.target);
  assert.equal((await claim({kind: 'chest'})).data.error, 'Önce günün görevlerini tamamlayın.');
  assert.deepEqual(statuses(await Promise.all([0, 1].map(id => claim({kind: 'daily', idx: 0}, id)))), [200, 409]);
  for (const idx of [1, 2]) await post('claim', {kind: 'daily', day: daily.day, idx});
  // Istanbul gece yarısı: dünkü sandık hâlâ alınır, yeni görevler başlar.
  setNow(Date.UTC(2026, 11, 9, 21, 0, 0));
  assert.deepEqual(statuses(await Promise.all([0, 1].map(id => claim({kind: 'chest'}, id)))), [200, 409]);
  const s = (await call('/farm')).data;
  assert.equal(s.gold, daily.chest_gold + daily.quests.reduce((n, q) => n + q.gold, 0));
  assert.deepEqual([s.daily.day, s.daily.chest_claimed], ['2026-12-10', false]);
  assert.ok(s.daily.quests.every(q => q.done === 0));
  setNow(BASE + 2 * DAY);
  assert.equal((await claim({kind: 'chest'})).data.error, 'Bu görevlerin günü geçti.');
});

test('istekler üretilebilen ya da ambardaki ürünü ister, art arda aynısı gelmez', () => {
  let seed = 7;
  const rng = () => ((seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 2 ** 32);
  const sets = [[], ['cropPlot', 'windmill'], ['feedMill', 'chickenCoop', 'stoneOven', 'appleTree'], [...rules.FARM_BUILDINGS]];
  const stock = {sweater: 2};
  const fine = (id, qty, level, kinds) => assert.ok(id !== 'feed' && qty >= 1 &&
    (producible(id, level, kinds) || qty <= (stock[id] || 0)), `${id} ${qty} ${level}`);
  for (let i = 0; i < 800; i++) {
    const level = i % 30 + 1, placed = sets[i % 4], kinds = new Set(placed);
    const first = makeOrder(rng, level, placed, {stock});
    const next = makeOrder(rng, level, placed, {stock, avoid: Object.keys(first.items)});
    for (const o of [first, next]) for (const [id, n] of Object.entries(o.items)) fine(id, n, level, kinds);
    assert.notDeepEqual(Object.keys(first.items), Object.keys(next.items));
    const v = makeVisitor(rng, level, placed, {stock, now: 0});
    fine(v.good, v.qty, level, kinds);
    assert.notEqual(makeVisitor(rng, level, placed, {stock, present: [v], now: 0}).good, v.good);
    const crates = makeCrates(rng, level, placed, {stock});
    crates.forEach((c, n) => {
      fine(c.good, c.qty, level, kinds);
      if (n) assert.notEqual(c.good, crates[n - 1].good);
    });
  }
  // Fırın var ama yumurta zinciri yok: ekmek istenir, kek istenmez.
  assert.ok(producible('bread', 9, new Set(['stoneOven'])));
  assert.ok(!producible('carrotCake', 9, new Set(['stoneOven', 'chickenCoop'])));
});

test('günlük seçim belirlenimci, tekrarsız ve bahçeye uygun', () => {
  const picks = new Set();
  for (let i = 0; i < 200; i++) {
    const day = new Date(BASE + i * DAY).toISOString().slice(0, 10), level = i % 30 + 1;
    const a = makeDaily(day, level, []);
    assert.deepEqual(a, makeDaily(day, level, []));
    assert.equal(new Set(a.map(q => q.stat)).size, rules.DAILY_COUNT);
    for (const q of a) {
      assert.ok(!['craft', 'animal', 'fruit'].includes(q.stat));
      assert.ok(rules.DAILY_POOL.find(p => p.stat === q.stat).minLevel <= level);
    }
    makeDaily(day, 30, [...rules.FARM_BUILDINGS]).forEach(q => picks.add(q.stat));
  }
  assert.equal(picks.size, rules.DAILY_POOL.length);
});

test('satılan atölyenin kuyruğu silinir, çantadaki atölyeninki korunur', async () => {
  const {db, place, call, post} = await setup();
  place('windmill');
  goods(db, {wheat: 3});
  await post('start', {uid: 'shop-1', recipe: 'flour', near: []});
  await call('/shop/stash', {uid: 'shop-1'});
  assert.equal((await call('/farm')).data.queues.length, 1);
  assert.equal((await call('/shop/sell', {id: 1})).status, 200);
  assert.equal((await call('/farm')).data.queues.length, 0);
});

test('revizyon yazılamazsa yeni işlemlerin hiçbiri iz bırakmaz', async () => {
  const {db, place, fund, call} = await setup();
  place('windmill');
  place('cropPlot', 2);
  fund();
  xp(db, 92);
  const s = (await call('/farm')).data;
  goods(db, Object.fromEntries([...s.balloon.crates, ...s.visitors, {good: 'wheat'}].map(g => [g.good, 20])));
  db.exec(`INSERT INTO farm_queue(uid,recipe,started_at,ready_at,yield,by_player) VALUES('shop-1','flour',0,1,2,1);
    INSERT INTO farm_stats VALUES('plant',4); UPDATE inventory SET level=1;
    CREATE TRIGGER fail_rev BEFORE UPDATE ON garden_meta BEGIN SELECT RAISE(ABORT,'rev'); END`);
  const tables = ['wallet_ledger', 'farm_goods', 'farm_jobs', 'farm_queue', 'farm_visitors', 'farm_crates', 'farm_stats',
    'farm_day_stats', 'farm_claims', 'farm_meta', 'farm_ops', 'farm_balloon'];
  const dump = () => tables.map(t => db.prepare('SELECT * FROM ' + t).all());
  db.exec("UPDATE farm_goods SET qty=5"); // hasada yer
  for (const v of s.visitors) db.prepare('UPDATE farm_visitors SET qty=1 WHERE slot=?').run(v.slot);
  db.exec('UPDATE farm_crates SET qty=1');
  const before = dump();
  for (const [path, data] of [['plant', {recipe: 'wheat', plots: [{uid: 'shop-2', near: []}]}],
    ['start', {uid: 'shop-1', recipe: 'flour', near: []}], ['harvest', {uids: ['shop-1']}],
    ['visitor', {slot: 0, at: BASE}], ['visitor/skip', {slot: 0, at: BASE}], ['balloon/fill', {trip: 1, idx: 0}],
    ['claim', {kind: 'story', idx: 0}]])
    assert.equal((await call('/farm/' + path, data)).status, 500, path);
  assert.deepEqual(dump(), before);
});

test('misafir boş sözleşme gövdesi görür, yeni uçlara yazamaz', async () => {
  const {call} = await setup();
  const guest = {token: testToken}, mine = (await call('/farm')).data, s = (await call('/farm', undefined, guest)).data;
  assert.deepEqual(Object.keys(s).sort(), Object.keys(mine).sort());
  for (const path of ['plant', 'rush', 'visitor', 'visitor/skip', 'balloon/fill', 'claim'])
    assert.equal((await call('/farm/' + path, {}, guest)).status, 403);
});

const migrations = () => readdirSync(new URL('../migrations/', import.meta.url)).filter(f => f.endsWith('.sql')).sort();
const sql = f => readFileSync(new URL('../migrations/' + f, import.meta.url), 'utf8');

test('0029: dolu eski veritabanında yalnız atölye işleri kuyruğa taşınır', () => {
  const schema = readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'), m = sql('0029_farm_big.sql');
  assert.ok(schema.includes(m));
  assert.equal(migrations().at(-1), '0029_farm_big.sql');
  const db = new DatabaseSync(':memory:');
  db.exec(schema.replace(m, ''));
  assert.throws(() => db.prepare('SELECT * FROM farm_queue'));
  db.exec(`INSERT INTO players(id,token_hash,name,active) VALUES(1,'a','A',1),(2,'b','B',1);
    INSERT INTO wallet_ledger(player,delta,reason,day,at) VALUES(1,777,'earn:block','2026-12-20',5);
    INSERT INTO inventory(kind,price,bought_by,at,placed_uid,level) VALUES('stoneOven',260,1,0,'shop-1',3);
    INSERT INTO garden_moves(uid,x,y,at,by_player) VALUES('shop-1',5,6,7,1);
    INSERT INTO farm_goods VALUES('wheat',9),('egg',4);
    INSERT INTO farm_orders VALUES(0,'{"egg":2}',9,1,100);
    INSERT INTO garden_lands VALUES('meadow',3,'1');
    UPDATE farm_meta SET xp=140;
    INSERT INTO farm_jobs(uid,recipe,started_at,ready_at,watered,yield,by_player,notified) VALUES
      ('shop-1','pumpkinPie',10,900,0,1,2,1),('shop-2','flour',10,500,0,2,1,0),('shop-3','roastedCorn',10,600,0,1,1,0),
      ('shop-4','wheat',10,400,1,5,1,1),('shop-5','egg',10,300,0,2,2,0)`);
  const tables = db.prepare("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'").all().map(r => r.name);
  const dump = () => Object.fromEntries(tables.map(t => [t, db.prepare(`SELECT * FROM ${t}`).all()]));
  const before = dump();
  db.exec(m);
  const after = dump();
  const moved = db.prepare('SELECT * FROM farm_queue ORDER BY id').all();
  assert.deepEqual(moved.map(({id, ...q}) => ({...q})), before.farm_jobs
    .filter(j => rules.MACHINES.has(rules.RECIPE_BY_ID[j.recipe].building))
    .sort((a, b) => a.ready_at - b.ready_at).map(({watered, ...j}) => ({...j})));
  assert.equal(moved.length + after.farm_jobs.length, before.farm_jobs.length);
  assert.deepEqual(after.farm_jobs.map(j => j.uid), ['shop-4', 'shop-5']);
  delete before.farm_jobs; delete after.farm_jobs;
  assert.deepEqual(after, before);
  db.exec(m); // ikinci kez çalışsa da kopyalamaz
  assert.equal(db.prepare('SELECT COUNT(*) n FROM farm_queue').get().n, 3);
  db.close();
});

test('göç ile yayın arasında eski sunucunun başlattığı atölye işi kaybolmaz', async () => {
  const {db, place, call, post} = await setup();
  place('stoneOven');
  place('windmill', 2);
  db.exec(`INSERT INTO farm_jobs(uid,recipe,started_at,ready_at,watered,yield,by_player)
    VALUES('shop-1','bread',${BASE - 9},${BASE - 1},0,1,2),('shop-2','flour',${BASE - 9},${BASE - 1},0,2,1)`);
  assert.deepEqual((await post('harvest', {uid: 'shop-1'})).gained, {bread: 1});
  const s = (await call('/farm')).data;
  assert.deepEqual([s.queues.length, s.jobs.length], [1, 1]);
  assert.equal(db.prepare('SELECT COUNT(*) n FROM farm_jobs').get().n, 0);
  assert.deepEqual((await post('harvest', {uid: 'shop-2'}, 1)).goods, {bread: 1, flour: 2});
});
