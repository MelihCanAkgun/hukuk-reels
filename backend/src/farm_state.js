// Çiftliğin ortak durumu: okuma, vadesi gelen istekleri yenileme ve
// sözleşme yanıtı (lib/features/farm/farm_state.dart).
import {NO_ROOM} from './wood.js';
import {batch, istanbulDay} from './wallet.js';
import {readGarden, contextSQL, placementSQL} from './progress.js';
import {MACHINES, FARM_RECIPES, storeCapacity, orderSlots, visitorSlots, FARM_GOLD_DAILY_CAP,
  BALLOON_LEVEL, BALLOON_STAY_MS, BALLOON_AWAY_MS, balloonBonusGold, balloonBonusCharm,
  dailyChestGold, RECIPE_BY_ID, ANIMAL_BUILDINGS, FRUIT_BUILDINGS, FARM_SETTINGS, calendarSeason, fruitGrows,
  MERCHANT_LEVEL, MERCHANT_STAY_MS, MERCHANT_AWAY_MIN_MS, MERCHANT_AWAY_MAX_MS} from './farm_rules.js';
import {makeOrder, makeVisitor, makeCrates, makeDaily, makeOffers, repairDaily, producible} from './farm_requests.js';

const random = () => crypto.getRandomValues(new Uint32Array(1))[0] / 2 ** 32;

export const highest = (garden, kind, base) =>
  garden.placed.reduce((n, r) => r.kind === kind ? Math.max(n, r.completed) : n, base);
export const capacity = garden => storeCapacity(highest(garden, 'barn', 0));

/** Günlük sınıra giren çiftlik altını; tek bağ: gün. */
export const earnedSQL = `(SELECT COALESCE(SUM(delta),0) FROM wallet_ledger
  WHERE day=? AND reason IN ('farm:order','farm:sell','farm:visitor','farm:balloon'))`;
/** Ambarda yer kaplayan toplam (odun sayılmaz). */
export const storedSQL = `(SELECT COALESCE(SUM(qty),0) FROM farm_goods
  WHERE good NOT IN (${[...NO_ROOM].map(good => `'${good}'`)}))`;
export const goldSQL = '(SELECT COALESCE(SUM(delta),0) FROM wallet_ledger)';

/** Ayar satırı ya da varsayılanlar. */
export const settingsOf = row => ({
  ...Object.fromEntries(Object.entries(FARM_SETTINGS).map(([key, [first]]) => [key, row?.[key] ?? first])),
  merchant: row ? !!row.merchant : true, by: row?.by_player ?? null, at: row?.at ?? 0});
/** Etkin mevsim ve ayara göre ürünün yetişip yetişmediği: grows(ürün). */
export function growsAt(settings, now) {
  const season = settings.season === 'auto' ? calendarSeason(Number(istanbulDay(now).slice(5, 7))) : settings.season;
  return good => fruitGrows(good, settings.fruit, season);
}
/** Tüccar gidince ne zaman döner. */
export const merchantReturn = left =>
  left + MERCHANT_AWAY_MIN_MS + Math.floor(random() * (MERCHANT_AWAY_MAX_MS - MERCHANT_AWAY_MIN_MS));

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

// ---- Ortak yazmalar ----

/** Ambarda yeterli ürün var mı; bağ: {ürün: adet} JSON. */
export const covered = `NOT EXISTS (SELECT 1 FROM json_each(?) i LEFT JOIN farm_goods g ON g.good=i.key
  WHERE COALESCE(g.qty,0)<i.value)`;
export const consume = (db, items) => db.prepare(`UPDATE farm_goods SET
  qty=qty-(SELECT value FROM json_each(?) WHERE key=good)
  WHERE good IN (SELECT key FROM json_each(?)) AND ${won}`).bind(items, items);
export const addXp = (db, xp) => db.prepare(`UPDATE farm_meta SET xp=xp+? WHERE id=1 AND ${won}`).bind(xp);
export const addGoods = (db, items) => db.prepare(`INSERT INTO farm_goods(good,qty) SELECT key,value FROM json_each(?)
  WHERE ${won} ON CONFLICT(good) DO UPDATE SET qty=qty+excluded.qty`).bind(JSON.stringify(items));
export const spend = (db, player, cost, reason, now) => db.prepare(`INSERT INTO wallet_ledger(player,delta,reason,day,at,ref)
  SELECT ?,?,?,?,?,? WHERE ${won}`)
  .bind(player.id, -cost, reason, istanbulDay(now), now, 'farm-' + crypto.randomUUID());

/** Sayaçlar. good:<ürün> yalnız toplamda tutulur, günlük görevlerde yoktur. */
export function count(db, now, stats, extra = '') {
  const daily = Object.fromEntries(Object.entries(stats).filter(([k]) => !k.startsWith('good:')));
  return [
    db.prepare(`INSERT INTO farm_stats(key,n) SELECT key,value FROM json_each(?) WHERE ${won} ${extra}
      ON CONFLICT(key) DO UPDATE SET n=n+excluded.n`).bind(JSON.stringify(stats)),
    db.prepare(`INSERT INTO farm_day_stats(day,key,n) SELECT ?,key,value FROM json_each(?) WHERE ${won} ${extra}
      ON CONFLICT(day,key) DO UPDATE SET n=n+excluded.n`).bind(istanbulDay(now), JSON.stringify(daily)),
  ];
}

/** Satırları tek deyimde yazar: `tablo(sütunlar)` ve aynı sıradaki değerler. */
export function insertRows(db, target, rows) {
  const columns = rows[0].map((_, i) => `json_extract(value,'$[${i}]')`).join(',');
  return db.prepare(`INSERT OR REPLACE INTO ${target} SELECT ${columns} FROM json_each(?) WHERE ${won}`)
    .bind(JSON.stringify(rows));
}

const machineRecipes = JSON.stringify(FARM_RECIPES.filter(r => MACHINES.has(r.building)).map(r => r.id));
const inMachines = 'recipe IN (SELECT value FROM json_each(?))';

/** Süren işlerden gelecek hayvan ve meyve ürünü (günlük görev bekleyebilir). */
function comingUp(s) {
  const out = {animal: 0, fruit: 0, craft: s.queue.reduce((n, q) => n + q.yield, 0)};
  for (const j of s.jobs) {
    const {building} = RECIPE_BY_ID[j.recipe] ?? {};
    if (ANIMAL_BUILDINGS.has(building)) out.animal += j.yield;
    if (FRUIT_BUILDINGS.has(building)) out.fruit += j.yield;
  }
  return out;
}

// Vadesi gelen sipariş, ziyaretçi, balon, tüccar ve günlük görevler. Ayar,
// mevsim, seviye ya da yapı değiştiği için artık üretilemeyen istekler de
// beklemeden yenilenir.
function renewals(env, s, garden, now, day) {
  const db = env.DB, writes = [], orders = [];
  const {level, placed} = garden, kinds = new Set(placed.map(r => r.kind));
  const settings = settingsOf(s.settings), grows = growsAt(settings, now), mode = settings.orders;
  const possible = good => producible(good, level, kinds, grows);
  const board = Array.from({length: orderSlots(level)}, (_, slot) => s.orders.find(o => o.slot === slot))
    .map(o => o && {...o, items: JSON.parse(o.items)});
  const keep = o => o && (Object.keys(o.items).length ? Object.keys(o.items).every(possible) : o.ready_at > now);
  board.forEach((old, slot) => {
    if (keep(old)) return;
    const last = s.last.find(o => o.slot === slot);
    // Yenilenecek siparişin özelliği sayılmaz; kalan ve yeni gelenlerinki sayılır.
    const themed = !board.some((o, i) => o?.theme && (i < slot || keep(o)));
    const o = makeOrder(random, level, placed, {mode, grows, themed, avoid: last ? Object.keys(JSON.parse(last.items)) : []});
    board[slot] = {...o, slot, ready_at: now};
    orders.push([slot, JSON.stringify(o.items), o.gold, o.charm, now, o.theme]);
  });
  if (orders.length) writes.push(
    insertRows(db, 'farm_orders(slot,items,gold,charm,ready_at,theme)', orders),
    insertRows(db, 'farm_order_last(slot,items)', orders.map(o => o.slice(0, 2))));
  const arrivals = [];
  const visitors = s.visitors.map(v => ({...v}));
  for (let slot = 0; slot < visitorSlots(level); slot++) {
    const i = visitors.findIndex(v => v.slot === slot), old = visitors[i];
    if (old && (old.qty > 0 ? old.until > now && possible(old.good) : old.at > now)) continue;
    const v = {slot, ...makeVisitor(random, level, placed, {grows, present: visitors, now})};
    if (old) visitors[i] = v; else visitors.push(v);
    arrivals.push([slot, v.who, v.good, v.qty, v.gold, v.charm, v.at, v.until]);
  }
  if (arrivals.length)
    writes.push(insertRows(db, 'farm_visitors(slot,who,good,qty,gold,charm,at,until)', arrivals));
  let crates = level >= BALLOON_LEVEL && s.balloon && now < s.balloon.until ? s.crates : [];
  if (level >= BALLOON_LEVEL && (!s.balloon || now >= s.balloon.until + BALLOON_AWAY_MS)) {
    const trip = (s.balloon?.trip ?? 0) + 1;
    crates = makeCrates(random, level, placed, {grows, avoid: s.crates.map(c => c.good)});
    writes.push(
      db.prepare(`INSERT OR REPLACE INTO farm_balloon(id,trip,at,until,bonus_gold,bonus_charm)
        SELECT 1,?,?,?,?,? WHERE ${won}`)
        .bind(trip, now, now + BALLOON_STAY_MS, balloonBonusGold(level), balloonBonusCharm(level)),
      insertRows(db, 'farm_crates(trip,idx,good,qty,gold,charm)',
        crates.map(c => [trip, c.idx, c.good, c.qty, c.gold, c.charm])));
  } else {
    // Dolu sandığa dokunulmaz; boş kalan yenisini öteki sandıklardan farklı seçer.
    const stale = crates.filter(c => c.by_player === null && !possible(c.good));
    if (stale.length) {
      const fresh = makeCrates(random, level, placed, {grows, avoid: crates.map(c => c.good)});
      const swap = new Map(stale.map((c, i) => [c.idx, {...fresh[i], idx: c.idx, trip: c.trip, by_player: null}]));
      crates = crates.map(c => swap.get(c.idx) ?? c);
      writes.push(insertRows(db, 'farm_crates(trip,idx,good,qty,gold,charm)',
        [...swap.values()].map(c => [c.trip, c.idx, c.good, c.qty, c.gold, c.charm])));
    }
  }
  // Tüccarın süresi ilk görüldüğü anda başlar; kimse yokken gelip gitmez.
  if (settings.merchant && level >= MERCHANT_LEVEL && (!s.merchant || now >= s.merchant.next_at)) {
    const trip = (s.merchant?.trip ?? 0) + 1, until = now + MERCHANT_STAY_MS;
    const demands = [...board.filter(o => o.ready_at <= now).map(o => o.items),
      ...visitors.filter(v => v.slot < visitorSlots(level) && v.qty > 0).map(v => ({[v.good]: v.qty})),
      ...crates.filter(c => (c.by_player ?? null) === null).map(c => ({[c.good]: c.qty}))];
    writes.push(
      db.prepare(`INSERT OR REPLACE INTO farm_merchant(id,trip,at,until,next_at) SELECT 1,?,?,?,? WHERE ${won}`)
        .bind(trip, now, until, merchantReturn(until)),
      insertRows(db, 'farm_offers(trip,idx,good,qty,price,deal,needed)',
        makeOffers(random, level, {goods: s.goods, demands})
          .map(o => [trip, o.idx, o.good, o.qty, o.price, +o.deal, +o.needed])),
      db.prepare(`DELETE FROM farm_offers WHERE trip<? AND ${won}`).bind(trip));
  }
  if (!s.daily) writes.push(
    db.prepare(`INSERT INTO farm_daily(day,quests,chest_gold) SELECT ?,?,? WHERE ${won}`)
      .bind(day, JSON.stringify(makeDaily(day, level, placed, grows)), dailyChestGold(level)),
    // Dünün sayaçları gece yarısını geçen ödül alımı için kalır.
    db.prepare(`DELETE FROM farm_day_stats WHERE day<? AND ${won}`).bind(istanbulDay(now - 86400000)));
  else {
    const quests = JSON.parse(s.daily.quests);
    const locked = new Set(quests.map(q => q.idx).filter(idx => s.claims.has(`daily:${day}:${idx}`)));
    const fixed = repairDaily(random, quests, level, placed, {grows, done: s.today, coming: comingUp(s), locked});
    if (fixed) writes.push(db.prepare(`UPDATE farm_daily SET quests=? WHERE day=? AND ${won}`)
      .bind(JSON.stringify(fixed), day));
  }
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
    [settings], [merchant], offers, [wallet]] = await batch(env, [
    all(contextSQL), all('SELECT good,qty FROM farm_goods WHERE qty>0'), all('SELECT * FROM farm_jobs ORDER BY uid'),
    all('SELECT * FROM farm_queue ORDER BY ready_at,id'), all('SELECT * FROM farm_orders ORDER BY slot'),
    all('SELECT * FROM farm_order_last'), all('SELECT * FROM farm_visitors ORDER BY slot'),
    all('SELECT * FROM farm_balloon'),
    all('SELECT * FROM farm_crates WHERE trip=(SELECT trip FROM farm_balloon) ORDER BY idx'),
    all('SELECT key,n FROM farm_stats'), all('SELECT key,n FROM farm_day_stats WHERE day=?', day),
    all('SELECT * FROM farm_daily WHERE day=?', day),
    all("SELECT id FROM farm_claims WHERE id LIKE 'story:%' OR id LIKE 'badge:%' OR id IN (?,?,?,?)",
      `chest:${day}`, ...[0, 1, 2].map(i => `daily:${day}:${i}`)),
    all('SELECT * FROM farm_settings'), all('SELECT * FROM farm_merchant'),
    all('SELECT * FROM farm_offers WHERE trip=(SELECT trip FROM farm_merchant) ORDER BY idx'),
    all(`SELECT ${earnedSQL} AS farm_gold_today, ${goldSQL} AS gold,
      COALESCE((SELECT rev FROM garden_meta WHERE id=1),0) AS rev`, day),
  ]);
  return {context, goods: object(goods, 'good', 'qty'), jobs, queue, orders, last, visitors, balloon, crates,
    stats: object(stats, 'key', 'n'), today: object(today, 'key', 'n'), daily,
    claims: new Set(claims.map(c => c.id)), settings, merchant, offers, wallet};
}

const jobJson = ({by_player, notified, watered, ...job}) => ({...job, watered: !!watered, by: by_player});

function render(s, garden, now, day) {
  const {level} = garden, {rev, ...wallet} = s.wallet;
  const first = s.queue.filter((q, i) => s.queue.findIndex(o => o.uid === q.uid) === i)
    .map(({id, ...q}) => jobJson(q));
  const b = level >= BALLOON_LEVEL ? s.balloon : null, here = !!b && now < b.until;
  const settings = settingsOf(s.settings);
  const m = settings.merchant && level >= MERCHANT_LEVEL ? s.merchant : null, trading = !!m && now < m.until;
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
    settings,
    merchant: m && {trip: trading ? m.trip : m.trip + 1, here: trading, at: trading ? m.at : m.next_at,
      until: trading ? m.until : m.next_at + MERCHANT_STAY_MS,
      offers: trading ? s.offers.map(({trip, by_player, deal, needed, ...o}) =>
        ({...o, deal: !!deal, needed: !!needed, by: by_player})) : []},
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
  visitors: [], balloon: null, settings: settingsOf(), merchant: null, stats: {}, story: 0,
  daily: {day: istanbulDay(now), quests: [], chest_gold: 0, chest_claimed: false}, badges: {},
  farm_gold_today: 0, gold_cap: FARM_GOLD_DAILY_CAP, xp: 0, gold: 0});
