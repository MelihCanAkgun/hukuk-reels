// Çiftliğin ortak durumu: okuma, vadesi gelen istekleri yenileme ve
// sözleşme yanıtı (lib/features/farm/farm_state.dart).
import {batch, istanbulDay} from './wallet.js';
import {readGarden, contextSQL, placementSQL} from './progress.js';
import {MACHINES, FARM_RECIPES, storeCapacity, orderSlots, visitorSlots, FARM_GOLD_DAILY_CAP,
  BALLOON_LEVEL, BALLOON_STAY_MS, BALLOON_AWAY_MS, balloonBonusGold, balloonBonusCharm,
  dailyChestGold} from './farm_rules.js';
import {makeOrder, makeVisitor, makeCrates, makeDaily} from './farm_requests.js';

const random = () => crypto.getRandomValues(new Uint32Array(1))[0] / 2 ** 32;

export const highest = (garden, kind, base) =>
  garden.placed.reduce((n, r) => r.kind === kind ? Math.max(n, r.completed) : n, base);
export const capacity = garden => storeCapacity(highest(garden, 'barn', 0));

/** Günlük sınıra giren çiftlik altını; tek bağ: gün. */
export const earnedSQL = `(SELECT COALESCE(SUM(delta),0) FROM wallet_ledger
  WHERE day=? AND reason IN ('farm:order','farm:sell','farm:visitor','farm:balloon'))`;
export const goldSQL = '(SELECT COALESCE(SUM(delta),0) FROM wallet_ledger)';

/** Bu batch'in koşulu tuttu mu. Yazmaların hepsi buna bağlıdır. */
export const won = 'EXISTS (SELECT 1 FROM farm_ops)';

/**
 * Koşullu, atomik yazma. D1 batch'i tek işlemdir ve sıraya girer: koşul
 * [guard] ile bütün yazmalar arasına başka istek giremez. Koşul tutmazsa hiçbir
 * şey yazılmaz ve null döner; tutarsa yazmaların satırları.
 */
export async function commit(env, [guard, ...args], writes) {
  const db = env.DB;
  const rows = await batch(env, [
    db.prepare(`INSERT INTO farm_ops(id) SELECT 1 WHERE ${guard} RETURNING id`).bind(...args),
    ...writes,
    db.prepare(`UPDATE garden_meta SET rev=rev+1 WHERE id=1 AND ${won}`),
    db.prepare('DELETE FROM farm_ops'),
  ]);
  return rows[0].length === 1 ? rows.slice(1, -2) : null;
}

/** Satırları tek deyimde yazar: `tablo(sütunlar)` ve aynı sıradaki değerler. */
export function insertRows(db, target, rows) {
  const columns = rows[0].map((_, i) => `json_extract(value,'$[${i}]')`).join(',');
  return db.prepare(`INSERT OR REPLACE INTO ${target} SELECT ${columns} FROM json_each(?) WHERE ${won}`)
    .bind(JSON.stringify(rows));
}

const machineRecipes = JSON.stringify(FARM_RECIPES.filter(r => MACHINES.has(r.building)).map(r => r.id));
const inMachines = 'recipe IN (SELECT value FROM json_each(?))';

// Vadesi gelen sipariş, ziyaretçi, balon ve günlük görevler.
function renewals(env, s, garden, now, day) {
  const db = env.DB, stock = s.goods, writes = [], orders = [];
  const {level, placed} = garden;
  for (let slot = 0; slot < orderSlots(level); slot++) {
    const old = s.orders.find(o => o.slot === slot);
    if (old && (old.items !== '{}' || old.ready_at > now)) continue;
    const last = s.last.find(o => o.slot === slot);
    const o = makeOrder(random, level, placed, {stock, avoid: last ? Object.keys(JSON.parse(last.items)) : []});
    orders.push([slot, JSON.stringify(o.items), o.gold, o.charm, now]);
  }
  if (orders.length) writes.push(
    insertRows(db, 'farm_orders(slot,items,gold,charm,ready_at)', orders),
    insertRows(db, 'farm_order_last(slot,items)', orders.map(o => o.slice(0, 2))));
  const arrivals = [];
  const visitors = s.visitors.map(v => ({...v}));
  for (let slot = 0; slot < visitorSlots(level); slot++) {
    const i = visitors.findIndex(v => v.slot === slot), old = visitors[i];
    if (old && (old.qty > 0 ? old.until > now : old.at > now)) continue;
    const v = {slot, ...makeVisitor(random, level, placed, {stock, present: visitors, now})};
    if (old) visitors[i] = v; else visitors.push(v);
    arrivals.push([slot, v.who, v.good, v.qty, v.gold, v.charm, v.at, v.until]);
  }
  if (arrivals.length)
    writes.push(insertRows(db, 'farm_visitors(slot,who,good,qty,gold,charm,at,until)', arrivals));
  if (level >= BALLOON_LEVEL && (!s.balloon || now >= s.balloon.until + BALLOON_AWAY_MS)) {
    const trip = (s.balloon?.trip ?? 0) + 1;
    const crates = makeCrates(random, level, placed, {stock, avoid: s.crates.map(c => c.good)});
    writes.push(
      db.prepare(`INSERT OR REPLACE INTO farm_balloon(id,trip,at,until,bonus_gold,bonus_charm)
        SELECT 1,?,?,?,?,? WHERE ${won}`)
        .bind(trip, now, now + BALLOON_STAY_MS, balloonBonusGold(level), balloonBonusCharm(level)),
      insertRows(db, 'farm_crates(trip,idx,good,qty,gold,charm)',
        crates.map(c => [trip, c.idx, c.good, c.qty, c.gold, c.charm])));
  }
  if (!s.daily) writes.push(
    db.prepare(`INSERT INTO farm_daily(day,quests,chest_gold) SELECT ?,?,? WHERE ${won}`)
      .bind(day, JSON.stringify(makeDaily(day, level, placed)), dailyChestGold(level)),
    // Dünün sayaçları gece yarısını geçen ödül alımı için kalır.
    db.prepare(`DELETE FROM farm_day_stats WHERE day<? AND ${won}`).bind(istanbulDay(now - 86400000)));
  // Göç ile yeni sürümün yayını arasında eski sunucunun başlattığı atölye işleri.
  if (s.jobs.some(j => machineRecipes.includes(`"${j.recipe}"`))) writes.push(
    db.prepare(`INSERT INTO farm_queue(uid,recipe,started_at,ready_at,yield,by_player,notified)
      SELECT uid,recipe,started_at,ready_at,yield,by_player,notified FROM farm_jobs
      WHERE ${inMachines} AND ${won} ORDER BY ready_at,uid`).bind(machineRecipes),
    db.prepare(`DELETE FROM farm_jobs WHERE ${inMachines} AND ${won}`).bind(machineRecipes));
  return writes;
}

const object = (rows, key, value) => Object.fromEntries(rows.map(r => [r[key], r[value]]));

async function read(env, day) {
  const db = env.DB, all = (sql, ...args) => db.prepare(sql).bind(...args);
  const [[context], goods, jobs, queue, orders, last, visitors, [balloon], crates, stats, today, [daily], claims,
    [wallet]] = await batch(env, [
    all(contextSQL), all('SELECT good,qty FROM farm_goods WHERE qty>0'), all('SELECT * FROM farm_jobs ORDER BY uid'),
    all('SELECT * FROM farm_queue ORDER BY ready_at,id'), all('SELECT * FROM farm_orders ORDER BY slot'),
    all('SELECT * FROM farm_order_last'), all('SELECT * FROM farm_visitors ORDER BY slot'),
    all('SELECT * FROM farm_balloon'),
    all('SELECT * FROM farm_crates WHERE trip=(SELECT trip FROM farm_balloon) ORDER BY idx'),
    all('SELECT key,n FROM farm_stats'), all('SELECT key,n FROM farm_day_stats WHERE day=?', day),
    all('SELECT * FROM farm_daily WHERE day=?', day),
    all("SELECT id FROM farm_claims WHERE id LIKE 'story:%' OR id LIKE 'badge:%' OR id IN (?,?,?,?)",
      `chest:${day}`, ...[0, 1, 2].map(i => `daily:${day}:${i}`)),
    all(`SELECT ${earnedSQL} AS farm_gold_today, ${goldSQL} AS gold,
      COALESCE((SELECT rev FROM garden_meta WHERE id=1),0) AS rev`, day),
  ]);
  return {context, goods: object(goods, 'good', 'qty'), jobs, queue, orders, last, visitors, balloon, crates,
    stats: object(stats, 'key', 'n'), today: object(today, 'key', 'n'), daily,
    claims: new Set(claims.map(c => c.id)), wallet};
}

const jobJson = ({by_player, notified, watered, ...job}) => ({...job, watered: !!watered, by: by_player});

function render(s, garden, now, day) {
  const {level} = garden, {rev, ...wallet} = s.wallet;
  const first = s.queue.filter((q, i) => s.queue.findIndex(o => o.uid === q.uid) === i)
    .map(({id, ...q}) => jobJson(q));
  const b = level >= BALLOON_LEVEL ? s.balloon : null, here = !!b && now < b.until;
  const badges = {};
  for (const id of s.claims) if (id.startsWith('badge:')) {
    const badge = id.split(':')[1];
    badges[badge] = (badges[badge] || 0) + 1;
  }
  return {now, capacity: capacity(garden), xp: garden.xp, ...wallet, gold_cap: FARM_GOLD_DAILY_CAP, goods: s.goods,
    jobs: [...s.jobs.map(jobJson), ...first],
    queues: s.queue.map(({by_player, notified, ...q}) => ({...q, by: by_player})),
    orders: s.orders.filter(o => o.slot < orderSlots(level)).map(o => ({...o, items: JSON.parse(o.items)})),
    visitors: s.visitors.filter(v => v.slot < visitorSlots(level))
      .map(v => v.qty > 0 ? v : {...v, who: '', good: ''}),
    balloon: b && {trip: b.trip, here, at: here ? b.at : b.until + BALLOON_AWAY_MS,
      until: here ? b.until : b.until + BALLOON_AWAY_MS + BALLOON_STAY_MS,
      bonus_gold: b.bonus_gold, bonus_charm: b.bonus_charm,
      crates: here ? s.crates.map(({trip, by_player, ...c}) => ({...c, by: by_player})) : []},
    stats: s.stats, story: [...s.claims].filter(id => id.startsWith('story:')).length,
    daily: s.daily ? {day, quests: JSON.parse(s.daily.quests).map(q => ({...q, done: s.today[q.stat] || 0,
      claimed: s.claims.has(`daily:${day}:${q.idx}`)})),
      chest_gold: s.daily.chest_gold, chest_claimed: s.claims.has(`chest:${day}`)}
      : {day, quests: [], chest_gold: 0, chest_claimed: false},
    badges};
}

/** Tek anlık görüntü. Yenileme gerekiyorsa yazar ve baştan okur. */
export async function farmState(env, now) {
  for (let tries = 4; ; tries--) {
    const day = istanbulDay(now), s = await read(env, day);
    now = Math.max(now, Date.now());
    if (tries && istanbulDay(now) !== day) continue;
    const garden = readGarden(s.context, now);
    const writes = tries ? renewals(env, s, garden, now, day) : [];
    if (!writes.length) return render(s, garden, now, day);
    // Her çiftlik işlemi sürümü artırır: okunan durum değiştiyse yazma.
    await commit(env, [`COALESCE((SELECT rev FROM garden_meta WHERE id=1),0)=? AND ${placementSQL}=?`,
      s.wallet.rev, garden.snapshot], writes);
  }
}

export const emptyState = now => ({now, goods: {}, capacity: storeCapacity(0), jobs: [], queues: [], orders: [],
  visitors: [], balloon: null, stats: {}, story: 0,
  daily: {day: istanbulDay(now), quests: [], chest_gold: 0, chest_claimed: false}, badges: {},
  farm_gold_today: 0, gold_cap: FARM_GOLD_DAILY_CAP, xp: 0, gold: 0});
