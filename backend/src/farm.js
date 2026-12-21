// Ortak çiftliğin işlemleri. Her işlem aynı kalıptadır: durumu oku, kuralları
// burada hesapla, commit() ile okunanın değişmediği koşuluna bağlı tek atomik
// batch yaz. Koşul tutmazsa (partner araya girdi) baştan okunur; böylece aynı
// ürün, altın ya da ödül iki kez verilemez.
import {landAt, ownedLands} from './lands.js';
import {istanbulDay} from './wallet.js';
import {gardenContext, placementSQL} from './progress.js';
import {FARM_RECIPES, FARM_BUILDINGS, RECIPE_BY_ID, GOOD_VALUE, MACHINES, ANIMAL_BUILDINGS, FRUIT_BUILDINGS,
  jobMs, jobYield, jobXp, farmRushCost, queueSlots, wateredReadyAt, orderSlots, auraRadius,
  ORDER_NEXT_MS, ORDER_SKIP_MS, sellPrice, FARM_GOLD_DAILY_CAP, visitorSlots, VISITOR_NEXT_MS, VISITOR_SKIP_MS,
  BALLOON_LEVEL, BALLOON_CRATES, STORY_STEPS, BADGES, BADGE_GOLD, FARM_SETTINGS,
  MERCHANT_LEVEL, MERCHANT_OFFERS} from './farm_rules.js';
import {farmState, emptyState, commit, insertRows, won, highest, capacity, earnedSQL, goldSQL,
  settingsOf, growsAt, merchantReturn} from './farm_state.js';
export {makeOrder} from './farm_requests.js';

const fail = (message, status = 409) => { throw Object.assign(new Error(message), {status}); };
const CHANGED = 'Bahçe değişti. Tekrar dene.';
export const MAX_BULK = 40;
const TRIES = 5;

const UID = /^shop-[1-9]\d{0,14}$/;
const JOB_COLUMNS = 'farm_jobs(uid,recipe,started_at,ready_at,watered,yield,by_player,notified)';
const UID_LIST = 'uid IN (SELECT value FROM json_each(?))';
const integer = (v, message) => { if (!Number.isSafeInteger(v) || v < 0) fail(message, 400); };

/** Toplu isteğin kimlikleri: 1..40, geçerli ve yinelenmeyen. */
function checkUids(uids) {
  if (!Array.isArray(uids) || !uids.length || uids.length > MAX_BULK) fail('Geçersiz liste.', 400);
  if (uids.some(uid => typeof uid !== 'string' || !UID.test(uid))) fail('Geçersiz yapı.', 400);
  if (new Set(uids).size !== uids.length) fail('Aynı yapı iki kez gönderildi.', 400);
  return uids;
}
function building(garden, uid) {
  const row = garden.placed.find(r => r.placed_uid === uid && uid === 'shop-' + r.id);
  if (!row || !FARM_BUILDINGS.has(row.kind)) fail('Yapı bahçede değil.');
  return row;
}

/** Her öğeyi dener. Kural hatası (409) yalnız o öğeyi atlatır; ilki saklanır. */
function eachItem(items, fn) {
  let skipped;
  const kept = [];
  for (const item of items) {
    try { kept.push(...[fn(item)].flat()); } catch (e) {
      if (e.status !== 409) throw e;
      skipped ??= e.message;
    }
  }
  if (!kept.length) fail(skipped);
  return {kept, skipped};
}

// ---- Ortak yazmalar ----

const covered = `NOT EXISTS (SELECT 1 FROM json_each(?) i LEFT JOIN farm_goods g ON g.good=i.key
  WHERE COALESCE(g.qty,0)<i.value)`;
const consume = (db, items) => db.prepare(`UPDATE farm_goods SET
  qty=qty-(SELECT value FROM json_each(?) WHERE key=good)
  WHERE good IN (SELECT key FROM json_each(?)) AND ${won}`).bind(items, items);
// notified=2: altınla bitirildi. Bildirim gerekmez, aşk puanı da vermez
// (yoksa ek, bitir, sat döngüsü sınırsız puan basardı).
const RUSHED = 2;
const addXp = (db, xp) => db.prepare(`UPDATE farm_meta SET xp=xp+? WHERE id=1 AND ${won}`).bind(xp);
const spend = (db, player, cost, reason, now) => db.prepare(`INSERT INTO wallet_ledger(player,delta,reason,day,at,ref)
  SELECT ?,?,?,?,?,? WHERE ${won}`)
  .bind(player.id, -cost, reason, istanbulDay(now), now, 'farm-' + crypto.randomUUID());

/** Sayaçlar. good:<ürün> yalnız toplamda tutulur, günlük görevlerde yoktur. */
function count(db, now, stats, extra = '') {
  const daily = Object.fromEntries(Object.entries(stats).filter(([k]) => !k.startsWith('good:')));
  return [
    db.prepare(`INSERT INTO farm_stats(key,n) SELECT key,value FROM json_each(?) WHERE ${won} ${extra}
      ON CONFLICT(key) DO UPDATE SET n=n+excluded.n`).bind(JSON.stringify(stats)),
    db.prepare(`INSERT INTO farm_day_stats(day,key,n) SELECT ?,key,value FROM json_each(?) WHERE ${won} ${extra}
      ON CONFLICT(day,key) DO UPDATE SET n=n+excluded.n`).bind(istanbulDay(now), JSON.stringify(daily)),
  ];
}

// ---- Ekim ve üretim ----

const positionsSQL = `(SELECT json_group_array(json_array(uid,x,y)) FROM
  (SELECT uid,x,y FROM garden_moves WHERE ${UID_LIST} ORDER BY uid))`;
// Köydeki ilk korkuluk sahiplenilince yerini envanter kaydı alır.
// Süren yükseltmede yalnız tamamlanmış düzey geçerlidir.
const guardsSQL = `(SELECT json_group_array(json_array(lvl,x,y)) FROM (
  SELECT 'field-scarecrow' AS uid, COALESCE(m.x,42) AS x, COALESCE(m.y,192) AS y, 1 AS lvl
    FROM (SELECT 'field-scarecrow' AS uid) v LEFT JOIN garden_moves m USING(uid)
    WHERE NOT EXISTS (SELECT 1 FROM garden_adopted WHERE uid=v.uid)
  UNION ALL
  SELECT m.uid,m.x,m.y,i.level-CASE WHEN i.upgrade_until>? THEN 1 ELSE 0 END
    FROM inventory i JOIN garden_moves m ON m.uid=i.placed_uid WHERE i.kind='scarecrow'
  ORDER BY uid))`;

function checkNear(near) {
  if (!Array.isArray(near) || near.length > 3 || near.some(k => typeof k !== 'string'))
    fail('Geçersiz komşuluk.', 400);
}

const readPositions = json => new Map(JSON.parse(json).map(([uid, x, y]) => [uid, [x, y]]));
/** Yapının durduğu arazinin avantajı; arazi alınmamışsa null. */
function perkAt(at, owned) {
  const land = at && landAt(...at);
  return land && owned.has(land.id) ? land.perk : null;
}
const duration = (r, row, garden, perk, watered = false) => jobMs(r, {buildingLevel: row.completed,
  gardenLevel: garden.level, shedLevel: highest(garden, 'toolShed', 1), watered, perk});

/** Mevsim ve meyve kuralı; ekim ya da hasat sırasında değişirse baştan hesaplanır. */
const seasonSQL = `COALESCE((SELECT json_array(season,fruit) FROM farm_settings WHERE id=1),'')`;
async function readSeason(db, now) {
  const {row} = await db.prepare(`SELECT ${seasonSQL} AS row`).first();
  const [season, fruit] = row ? JSON.parse(row) : [];
  return {row, grows: growsAt(settingsOf(row ? {season, fruit} : null), now)};
}

/** [plots] = [{uid, near}]. [bulk] değilse yer değişikliğinde yeniden denenmez. */
async function plant(env, player, {recipe, plots}, now, bulk) {
  const r = typeof recipe === 'string' && FARM_RECIPES.find(r => r.id === recipe);
  if (!r || (bulk && !r.isCrop)) fail('Geçersiz tarif.', 400);
  const uids = JSON.stringify(checkUids(plots.map(p => p?.uid)));
  for (const p of plots) checkNear(p.near);
  const db = env.DB;
  let before;
  for (let i = 0; i < TRIES; i++) {
    const garden = await gardenContext(env, now), season = await readSeason(db, now);
    if (!season.grows(r.id)) fail('Bu mevsimde meyve vermez.');
    const layout = await db.prepare(`SELECT ${positionsSQL} AS positions, ${guardsSQL} AS guards, ${goldSQL} AS gold,
      (SELECT json_group_array(uid) FROM farm_jobs WHERE ${UID_LIST}) AS busy`).bind(uids, now, uids).first();
    const place = garden.snapshot + layout.positions + (r.isCrop ? layout.guards : '');
    // Tek ekimde oyuncunun gördüğü yer değiştiyse eski görüntüye göre başlatma.
    if (!bulk && before !== undefined && before !== place) fail(CHANGED);
    before = place;
    const positions = readPositions(layout.positions);
    const guards = JSON.parse(layout.guards), busy = new Set(JSON.parse(layout.busy));
    const owned = new Set(await ownedLands(db));
    let gold = layout.gold;
    const {kept, skipped} = eachItem(plots, ({uid, near}) => {
      const row = building(garden, uid);
      if (row.upgrade_until > now) fail('Yükseltme sürüyor.');
      if (row.kind !== r.building) fail('Geçersiz tarif.', bulk ? 409 : 400);
      if (garden.level < r.unlock) fail(`Bahçe seviyesi ${r.unlock} gerekli.`);
      if (!r.isMachine && busy.has(uid)) fail('Yapı meşgul.');
      if (gold < r.seedGold) fail('Yeterli altın yok.');
      gold -= r.seedGold;
      const at = positions.get(uid), perk = perkAt(at, owned);
      const watered = r.isCrop && (perk === 'creek' || near.includes('well'));
      const scarecrowLevel = !at ? 0 : guards.reduce((best, [lvl, x, y]) =>
        (x - at[0]) ** 2 + (y - at[1]) ** 2 <= auraRadius('scarecrow', lvl) ** 2 ? Math.max(best, lvl) : best, 0);
      return {uid, watered, level: row.completed,
        ms: duration(r, row, garden, perk, watered),
        amount: jobYield(r, {buildingLevel: row.completed, nearScarecrow: scarecrowLevel > 0, scarecrowLevel,
          perk, nearApiary: near.includes('apiary')})};
    });

    const guard = [`${placementSQL}=? AND ${positionsSQL}=? AND ${seasonSQL}=?`,
      garden.snapshot, uids, layout.positions, season.row];
    const and = (sql, ...args) => { guard[0] += ' AND ' + sql; guard.push(...args); };
    const writes = [], cost = kept.length * r.seedGold;
    if (r.isMachine) {
      // Yeni iş, sıradaki son iş bitince (kuyruk boşsa ya da hazırsa hemen) başlar.
      const [{uid, level, ms, amount}] = kept, inputs = JSON.stringify(r.inputs);
      const tail = `(SELECT json_array(COUNT(*),COALESCE(MAX(ready_at),0)) FROM farm_queue WHERE uid=?)`;
      const {q} = await db.prepare(`SELECT ${tail} AS q`).bind(uid).first(), [size, end] = JSON.parse(q);
      if (size >= queueSlots(level)) fail('Kuyruk dolu.');
      const begin = Math.max(now, end);
      and(`${tail}=? AND ${covered}`, uid, q, inputs);
      writes.push(db.prepare(`INSERT INTO farm_queue(uid,recipe,started_at,ready_at,yield,by_player)
        SELECT ?,?,?,?,?,? WHERE ${won}`).bind(uid, r.id, begin, begin + ms, amount, player.id), consume(db, inputs));
    } else {
      const inputs = JSON.stringify(r.inputs);
      and(`NOT EXISTS (SELECT 1 FROM farm_jobs WHERE ${UID_LIST}) AND ${covered} AND ${goldSQL}>=?`,
        JSON.stringify(kept.map(k => k.uid)), inputs, cost);
      if (r.isCrop) and(`${guardsSQL}=?`, now, layout.guards);
      writes.push(insertRows(db, JOB_COLUMNS,
        kept.map(k => [k.uid, r.id, now, now + k.ms, +k.watered, k.amount, player.id, 0])), consume(db, inputs));
      // Kuyu ya da derenin suladığı tarla da sulanmış sayılır; sulama görevi kilitlenmesin.
      const wet = kept.filter(k => k.watered).length;
      if (r.isCrop) writes.push(spend(db, player, cost, 'farm:seed', now),
        ...count(db, now, {plant: kept.length, ...(wet ? {water: wet} : {})}));
    }
    if (await commit(env, guard, writes)) return {...(cost ? {spent: cost} : {}), ...(bulk ? {skipped,
      done: Object.fromEntries(kept.map(k => [k.uid, {good: r.id, qty: k.amount}]))} : {})};
    if (!r.isCrop && !(await db.prepare(`SELECT ${covered} AS ok`).bind(JSON.stringify(r.inputs)).first()).ok)
      fail('Malzeme yetmiyor.');
  }
  fail(CHANGED);
}

// ---- Hasat, sulama, hızlandırma ----

/** Okunan işler (tarla/hayvan/meyve) hâlâ aynı mı: bağlar [işler, adet]. */
const sameJobs = `(SELECT COUNT(*) FROM json_each(?) w JOIN farm_jobs j ON j.uid=json_extract(w.value,'$.uid')
  AND j.recipe=json_extract(w.value,'$.recipe') AND j.started_at=json_extract(w.value,'$.started_at')
  AND j.ready_at=json_extract(w.value,'$.ready_at') AND j.watered=json_extract(w.value,'$.watered')
  AND j.yield=json_extract(w.value,'$.yield'))=?`;
/** Okunan kuyruk işleri hâlâ aynı mı: bağlar [işler, adet]. */
const sameBatches = `(SELECT COUNT(*) FROM json_each(?) w JOIN farm_queue q ON q.id=json_extract(w.value,'$.id')
  AND q.uid=json_extract(w.value,'$.uid') AND q.ready_at=json_extract(w.value,'$.ready_at'))=?`;

async function work(db, uids) {
  const list = JSON.stringify(uids);
  const {results: jobs} = await db.prepare(`SELECT * FROM farm_jobs WHERE ${UID_LIST}`).bind(list).all();
  const {results: queue} = await db.prepare(`SELECT * FROM farm_queue WHERE ${UID_LIST} ORDER BY ready_at,id`)
    .bind(list).all();
  return {jobs, queue};
}

function harvestStats(rows) {
  const stats = {};
  const add = (key, n) => { stats[key] = (stats[key] || 0) + n; };
  for (const row of rows) {
    const r = RECIPE_BY_ID[row.recipe];
    add(r.isCrop ? 'harvest' : MACHINES.has(r.building) ? 'craft' : ANIMAL_BUILDINGS.has(r.building) ? 'animal'
      : 'fruit', row.yield);
    add('good:' + r.output, row.yield);
  }
  return stats;
}

/**
 * Biçilen meyvenin sıradaki işi hasat anında kendiliğinden başlar (yükseltme
 * sürse de; o zaman tamamlanmış düzeyle). Mevsimi geçmiş meyve [picked] içinde
 * gelmez, dalı boş kalır. Satırlar ve okunan konumlar.
 */
async function regrow(db, player, garden, picked, now) {
  const uids = JSON.stringify(picked.map(j => j.uid));
  const {positions} = await db.prepare(`SELECT ${positionsSQL} AS positions`).bind(uids).first();
  const at = readPositions(positions), owned = new Set(await ownedLands(db));
  return {uids, positions, rows: picked.map(j => {
    const r = RECIPE_BY_ID[j.recipe], row = building(garden, j.uid), perk = perkAt(at.get(j.uid), owned);
    return [j.uid, r.id, now, now + duration(r, row, garden, perk), 0,
      jobYield(r, {buildingLevel: row.completed, perk}), player.id, 0];
  })};
}

async function harvest(env, player, uids, now) {
  const db = env.DB;
  for (let i = 0; i < TRIES; i++) {
    const garden = await gardenContext(env, now), {jobs, queue} = await work(db, uids);
    const stored = (await db.prepare('SELECT COALESCE(SUM(qty),0) AS n FROM farm_goods').first()).n;
    let room = capacity(garden) - stored, full = false;
    // Sığan işler alınır. Sığmayanlar yerinde bekler.
    const {kept, skipped} = eachItem(uids, uid => {
      building(garden, uid);
      const all = [...jobs, ...queue].filter(j => j.uid === uid);
      if (!all.length) fail('İş bulunamadı.');
      const ready = all.filter(j => j.ready_at <= now);
      if (!ready.length) fail('Henüz hazır değil.');
      const fits = ready.filter(j => j.yield <= room && ((room -= j.yield), true));
      if (fits.length < ready.length) full = true;
      if (!fits.length) fail('Ambar dolu.');
      return fits;
    });
    const plain = kept.filter(j => j.id === undefined), batches = kept.filter(j => j.id !== undefined);
    const gained = {}, done = {};
    let charm = 0;
    for (const j of kept) {
      const {output} = RECIPE_BY_ID[j.recipe];
      gained[output] = (gained[output] || 0) + j.yield;
      if (j.notified !== RUSHED) charm += jobXp(RECIPE_BY_ID[j.recipe]);
      // Karışık kuyrukta ilk ürün gösterilir; tamamı gained içindedir.
      const d = done[j.uid] ??= {good: output, qty: 0};
      if (d.good === output) d.qty += j.yield;
    }
    const total = kept.reduce((n, j) => n + j.yield, 0);
    const season = await readSeason(db, now);
    const picked = plain.filter(j => FRUIT_BUILDINGS.has(RECIPE_BY_ID[j.recipe].building) && season.grows(j.recipe));
    const next = picked.length ? await regrow(db, player, garden, picked, now) : null;
    const ok = await commit(env, [`${next ? positionsSQL + '=? AND ' : ''}${seasonSQL}=? AND ${placementSQL}=? AND ${sameJobs}
      AND ${sameBatches} AND (SELECT COALESCE(SUM(qty),0) FROM farm_goods)+?<=?`, ...(next ? [next.uids, next.positions] : []), season.row, garden.snapshot, JSON.stringify(plain), plain.length,
      JSON.stringify(batches), batches.length, total, capacity(garden)], [
      db.prepare(`DELETE FROM farm_jobs WHERE ${UID_LIST} AND ${won}`).bind(JSON.stringify(plain.map(j => j.uid))),
      ...(next ? [insertRows(db, JOB_COLUMNS, next.rows)] : []),
      db.prepare(`DELETE FROM farm_queue WHERE id IN (SELECT value FROM json_each(?)) AND ${won}`)
        .bind(JSON.stringify(batches.map(j => j.id))),
      db.prepare(`INSERT INTO farm_goods(good,qty) SELECT key,value FROM json_each(?) WHERE ${won}
        ON CONFLICT(good) DO UPDATE SET qty=qty+excluded.qty`).bind(JSON.stringify(gained)),
      addXp(db, charm), ...count(db, now, harvestStats(kept)),
    ]);
    if (ok) return {gained, charm, done,
      ...(skipped || full ? {skipped: skipped ?? 'Ambar dolu.'} : {})};
  }
  fail(CHANGED);
}

async function water(env, uids, now, bulk) {
  const db = env.DB;
  for (let i = 0; i < TRIES; i++) {
    const garden = await gardenContext(env, now), {jobs, queue} = await work(db, uids);
    // Eski istemcinin tekrarı: sulanmış ekin hata değildir.
    if (!bulk && jobs[0]?.watered && building(garden, uids[0])) return {};
    const {kept, skipped} = eachItem(uids, uid => {
      building(garden, uid);
      const job = jobs.find(j => j.uid === uid);
      if (!job) fail(queue.some(j => j.uid === uid) ? 'Yalnız ekinler sulanabilir.' : 'İş bulunamadı.');
      if (!RECIPE_BY_ID[job.recipe].isCrop) fail('Yalnız ekinler sulanabilir.');
      if (job.watered) fail('Ekin zaten sulandı.');
      if (job.ready_at <= now) fail('Ekin zaten hazır.');
      return job;
    });
    const next = JSON.stringify(Object.fromEntries(kept.map(j => [j.uid, wateredReadyAt(j.ready_at, now)])));
    const ok = await commit(env, [`${placementSQL}=? AND ${sameJobs}`,
      garden.snapshot, JSON.stringify(kept), kept.length], [
      db.prepare(`UPDATE farm_jobs SET watered=1, ready_at=(SELECT value FROM json_each(?) WHERE key=farm_jobs.uid)
        WHERE uid IN (SELECT key FROM json_each(?)) AND ${won}`).bind(next, next),
      ...count(db, now, {water: kept.length}),
    ]);
    if (ok) return bulk ? {skipped,
      done: Object.fromEntries(kept.map(j => [j.uid, {good: j.recipe, qty: j.yield}]))} : {};
  }
  fail(CHANGED);
}

/** Süren işi bitirir. Kuyrukta arkadaki işler de kalan süre kadar öne kayar. */
async function rush(env, player, {uid, id}, now) {
  checkUids([uid]);
  if (id !== undefined) integer(id, 'Geçersiz iş.');
  const db = env.DB, asked = now, began = Date.now();
  for (let i = 0; i < TRIES; i++) {
    // Ortak bu arada bitirdiyse eski saatle "5 ms kaldı" sanılmasın.
    now = asked + Date.now() - began;
    const garden = await gardenContext(env, now), {jobs, queue} = await work(db, [uid]);
    building(garden, uid);
    const job = id === undefined ? [...jobs, ...queue].find(j => j.ready_at > now) : queue.find(j => j.id === id);
    if (!job) fail(id === undefined && jobs.length + queue.length ? 'İş zaten hazır.' : 'İş bulunamadı.');
    if (job.ready_at <= now) fail('İş zaten hazır.');
    if (job.started_at > now) fail('Bu iş henüz başlamadı.');
    const left = job.ready_at - now, cost = farmRushCost(left), queued = job.id !== undefined;
    const writes = [spend(db, player, cost, 'farm:rush', now)];
    if (queued) writes.push(
      db.prepare(`UPDATE farm_queue SET started_at=started_at-?, ready_at=ready_at-? WHERE uid=? AND started_at>=?
        AND id<>? AND ${won}`).bind(left, left, uid, job.ready_at, job.id),
      db.prepare(`UPDATE farm_queue SET ready_at=?, notified=${RUSHED} WHERE id=? AND ${won}`).bind(now, job.id));
    else writes.push(db.prepare(`UPDATE farm_jobs SET ready_at=?, notified=${RUSHED} WHERE uid=? AND ${won}`).bind(now, uid));
    if (await commit(env, [`${placementSQL}=? AND ${queued ? sameBatches : sameJobs} AND ${goldSQL}>=?`,
      garden.snapshot, JSON.stringify([job]), 1, cost], writes)) return {spent: cost};
    if ((await db.prepare(`SELECT ${goldSQL} AS gold`).first()).gold < cost) fail('Yeterli altın yok.');
  }
  fail(CHANGED);
}

// ---- Ambardan ödeme: sipariş, satış, ziyaretçi, sandık ----

/**
 * Ürünleri düşer, günlük sınırdan kalan kadar altın ve [charm] puan verir.
 * {paid, rows: [writes] satırları}, koşul tutmadıysa null döner.
 */
async function pay(env, player, {items, price, charm = 0, reason, ref, stats, guard}, now, writes = []) {
  const db = env.DB, day = istanbulDay(now), goods = JSON.stringify(items);
  const [sql, ...args] = guard;
  const rows = await commit(env, [`${covered} AND ${sql}`, goods, ...args], [
    db.prepare(`INSERT INTO wallet_ledger(player,delta,reason,day,at,ref)
      SELECT ?,MIN(?,MAX(0,?-${earnedSQL})),?,?,?,? WHERE ${won} RETURNING delta`)
      .bind(player.id, price, FARM_GOLD_DAILY_CAP, day, reason, day, now, ref),
    consume(db, goods),
    ...(charm ? [addXp(db, charm)] : []),
    ...(stats ? count(db, now, stats) : []),
    ...writes,
  ]);
  return rows && {paid: rows[0][0].delta, rows: rows.slice(rows.length - writes.length)};
}
const stocked = async (db, items) =>
  !!(await db.prepare(`SELECT ${covered} AS ok`).bind(JSON.stringify(items)).first()).ok;

async function sell(env, player, {good, qty, request_id}, now) {
  if (typeof good !== 'string' || !Object.hasOwn(GOOD_VALUE, good)
    || !Number.isSafeInteger(qty) || qty < 1 || qty > 999) fail('Geçersiz ürün veya adet.', 400);
  // Aynı satışın ağ hatasından sonra tekrarı için isteğe bağlı istemci kimliği.
  if (request_id !== undefined && (typeof request_id !== 'string' || !/^[A-Za-z0-9_-]{8,64}$/.test(request_id)))
    fail('Geçersiz kimlik.', 400);
  const db = env.DB, day = istanbulDay(now);
  const ref = request_id ? `farm:sell:${player.id}:${request_id}` : 'farm-' + crypto.randomUUID();
  const done = await pay(env, player, {items: {[good]: qty}, price: sellPrice(good) * qty, reason: 'farm:sell', ref,
    guard: [`${earnedSQL}<? AND NOT EXISTS (SELECT 1 FROM wallet_ledger WHERE ref=?)`, day, FARM_GOLD_DAILY_CAP, ref],
  }, now);
  if (done) return {paid: done.paid};
  const previous = await db.prepare('SELECT delta FROM wallet_ledger WHERE ref=?').bind(ref).first();
  if (previous) return {paid: previous.delta};
  if ((await db.prepare(`SELECT ${earnedSQL} AS n`).bind(day).first()).n >= FARM_GOLD_DAILY_CAP)
    fail('Bugünlük çiftlik kazancı doldu.');
  fail('Malzeme yetmiyor.');
}

async function order(env, player, {slot, ready_at}, now, garden, skip) {
  const db = env.DB;
  if (!Number.isSafeInteger(slot) || slot < 0 || slot >= orderSlots(garden.level)) fail('Geçersiz sipariş.', 400);
  // Eski istemciler yalnız yuvayı gönderir. ready_at verilirse aynı
  // yuvaya sonradan gelen başka bir siparişe dokunma.
  if (ready_at !== undefined) integer(ready_at, 'Geçersiz sipariş.');
  const o = await db.prepare("SELECT * FROM farm_orders WHERE slot=? AND items<>'{}' AND ready_at<=?")
    .bind(slot, now).first();
  if (!o || (ready_at !== undefined && ready_at !== o.ready_at)) fail('Sipariş açık değil.');
  const guard = [`${placementSQL}=? AND EXISTS (SELECT 1 FROM farm_orders WHERE slot=? AND items=? AND ready_at=?)`,
    garden.snapshot, slot, o.items, o.ready_at];
  const clear = db.prepare(`UPDATE farm_orders SET items='{}',gold=0,charm=0,theme=NULL,ready_at=? WHERE slot=? AND ${won}`)
    .bind(now + (skip ? ORDER_SKIP_MS : ORDER_NEXT_MS), slot);
  if (skip) {
    if (!await commit(env, guard, [clear])) fail('Sipariş açık değil.');
    return {};
  }
  const items = JSON.parse(o.items);
  const done = await pay(env, player, {items, price: o.gold, charm: o.charm, reason: 'farm:order',
    ref: 'farm-' + crypto.randomUUID(), stats: {order: 1}, guard}, now, [clear]);
  if (done) return {paid: done.paid, charm: o.charm};
  if ((await gardenContext(env, now)).snapshot !== garden.snapshot) fail(CHANGED);
  fail(await stocked(db, items) ? 'Sipariş açık değil.' : 'Malzeme yetmiyor.');
}

async function visitor(env, player, {slot, at}, now, garden, skip) {
  integer(slot, 'Geçersiz ziyaretçi.');
  integer(at, 'Geçersiz ziyaretçi.');
  const db = env.DB;
  const v = slot < visitorSlots(garden.level) && await db.prepare(
    'SELECT * FROM farm_visitors WHERE slot=? AND at=? AND qty>0 AND at<=? AND until>?').bind(slot, at, now, now).first();
  if (!v) fail('Ziyaretçi gitmiş.');
  const guard = ['EXISTS (SELECT 1 FROM farm_visitors WHERE slot=? AND at=? AND who=? AND good=? AND qty=?)',
    slot, at, v.who, v.good, v.qty];
  // who ve good kalır: yerine gelen başka biri olsun, başka ürün istesin.
  const next = now + (skip ? VISITOR_SKIP_MS : VISITOR_NEXT_MS);
  const leave = db.prepare(`UPDATE farm_visitors SET qty=0,gold=0,charm=0,at=?,until=? WHERE slot=? AND ${won}`)
    .bind(next, next, slot);
  if (skip) {
    if (!await commit(env, guard, [leave])) fail('Ziyaretçi gitmiş.');
    return {};
  }
  const items = {[v.good]: v.qty};
  const done = await pay(env, player, {items, price: v.gold, charm: v.charm, reason: 'farm:visitor',
    ref: `farm:visitor:${slot}:${at}`, stats: {visitor: 1}, guard}, now, [leave]);
  if (done) return {paid: done.paid, charm: v.charm};
  fail(await stocked(db, items) ? 'Ziyaretçi gitmiş.' : 'Malzeme yetmiyor.');
}

async function fillCrate(env, player, {trip, idx, good}, now, garden) {
  integer(trip, 'Geçersiz sandık.');
  if (!Number.isSafeInteger(idx) || idx < 0 || idx >= BALLOON_CRATES) fail('Geçersiz sandık.', 400);
  const db = env.DB, here = 'EXISTS (SELECT 1 FROM farm_balloon WHERE trip=? AND until>?)';
  const crate = garden.level >= BALLOON_LEVEL && await db.prepare(`SELECT c.*,b.bonus_gold,b.bonus_charm
    FROM farm_crates c JOIN farm_balloon b USING(trip) WHERE c.trip=? AND c.idx=? AND b.until>?`)
    .bind(trip, idx, now).first();
  if (!crate) fail('Balon gitmiş.');
  if (crate.by_player !== null) fail('Bu sandık dolu.');
  // İsteğe bağlı: oyuncunun gördüğü ürün. Sandık arada yenilendiyse başka ürün alma.
  if (good !== undefined && good !== crate.good) fail('Sandığın isteği değişti.');
  const items = {[crate.good]: crate.qty}, day = istanbulDay(now);
  // Sandığı işaretledikten sonra boş kalmadıysa ikramiye bu isteğindir.
  const full = `NOT EXISTS (SELECT 1 FROM farm_crates WHERE trip=${trip} AND by_player IS NULL)`;
  const done = await pay(env, player, {items, price: crate.gold, charm: crate.charm, reason: 'farm:balloon',
    ref: `farm:crate:${trip}:${idx}`, stats: {crate: 1},
    guard: [`${here} AND EXISTS (SELECT 1 FROM farm_crates WHERE trip=? AND idx=? AND good=? AND qty=?
      AND by_player IS NULL)`, trip, now, trip, idx, crate.good, crate.qty]}, now, [
    db.prepare(`UPDATE farm_crates SET by_player=? WHERE trip=? AND idx=? AND ${won}`).bind(player.id, trip, idx),
    db.prepare(`INSERT INTO wallet_ledger(player,delta,reason,day,at,ref)
      SELECT ?,?,'reward:balloon',?,?,? WHERE ${won} AND ${full} RETURNING id`)
      .bind(player.id, crate.bonus_gold, day, now, `farm:balloon-bonus:${trip}`),
    db.prepare(`UPDATE farm_meta SET xp=xp+? WHERE id=1 AND ${won} AND ${full}`).bind(crate.bonus_charm),
    ...count(db, now, {balloon: 1}, 'AND ' + full),
    db.prepare(`UPDATE farm_balloon SET until=? WHERE trip=? AND ${won} AND ${full}`).bind(now, trip),
  ]);
  if (!done) {
    const c = await db.prepare('SELECT by_player FROM farm_crates WHERE trip=? AND idx=?').bind(trip, idx).first();
    if (c && c.by_player !== null) fail('Bu sandık dolu.');
    fail(await stocked(db, items) ? 'Balon gitmiş.' : 'Malzeme yetmiyor.');
  }
  return {paid: done.paid, charm: crate.charm,
    ...(done.rows[1].length ? {bonus: {gold: crate.bonus_gold, charm: crate.bonus_charm}} : {})};
}

// ---- Tüccar ----

async function buyOffer(env, player, {trip, idx}, now) {
  integer(trip, 'Geçersiz göz.');
  if (!Number.isSafeInteger(idx) || idx < 0 || idx >= MERCHANT_OFFERS) fail('Geçersiz göz.', 400);
  const db = env.DB;
  const open = `EXISTS (SELECT 1 FROM farm_merchant m JOIN farm_offers o USING(trip)
    WHERE m.trip=? AND m.until>? AND o.idx=? AND o.by_player IS NULL)
    AND NOT EXISTS (SELECT 1 FROM farm_settings WHERE merchant=0)`;
  for (let i = 0; i < TRIES; i++) {
    const garden = await gardenContext(env, now);
    const s = await db.prepare(`SELECT o.*, ${goldSQL} AS gold,
      (SELECT COALESCE(SUM(qty),0) FROM farm_goods) AS stored FROM farm_offers o JOIN farm_merchant m USING(trip)
      WHERE o.trip=? AND o.idx=? AND m.until>? AND NOT EXISTS (SELECT 1 FROM farm_settings WHERE merchant=0)`)
      .bind(trip, idx, now).first();
    if (!s || garden.level < MERCHANT_LEVEL) fail('Tüccar gitmiş.');
    if (s.by_player !== null) fail('Bu göz satıldı.');
    if (s.gold < s.price) fail('Yeterli altın yok.');
    if (s.stored + s.qty > capacity(garden)) fail('Ambar dolu.');
    // Son göz de satıldıysa tüccar hemen yola çıkar.
    const sold = `NOT EXISTS (SELECT 1 FROM farm_offers WHERE trip=${trip} AND by_player IS NULL)`;
    const ok = await commit(env, [`${open} AND ${placementSQL}=? AND ${goldSQL}>=?
      AND (SELECT COALESCE(SUM(qty),0) FROM farm_goods)+?<=?`,
      trip, now, idx, garden.snapshot, s.price, s.qty, capacity(garden)], [
      db.prepare(`UPDATE farm_offers SET by_player=? WHERE trip=? AND idx=? AND ${won}`).bind(player.id, trip, idx),
      db.prepare(`INSERT INTO wallet_ledger(player,delta,reason,day,at,ref)
        SELECT ?,?,'farm:merchant',?,?,? WHERE ${won}`)
        .bind(player.id, -s.price, istanbulDay(now), now, `farm:offer:${trip}:${idx}`),
      db.prepare(`INSERT INTO farm_goods(good,qty) SELECT ?,? WHERE ${won}
        ON CONFLICT(good) DO UPDATE SET qty=qty+excluded.qty`).bind(s.good, s.qty),
      db.prepare(`UPDATE farm_merchant SET until=?,next_at=? WHERE trip=? AND ${won} AND ${sold}`)
        .bind(now, merchantReturn(now), trip),
      ...count(db, now, {merchant: 1}),
    ]);
    if (ok) return {spent: s.price, gained: {[s.good]: s.qty}};
  }
  fail(CHANGED);
}

// ---- Bahçe ayarları ----

async function saveSettings(env, player, data, now) {
  const db = env.DB, given = {};
  for (const [key, values] of Object.entries(FARM_SETTINGS)) if (data[key] !== undefined) {
    if (!values.includes(data[key])) fail('Geçersiz ayar.', 400);
    given[key] = data[key];
  }
  if (data.merchant !== undefined) {
    if (typeof data.merchant !== 'boolean') fail('Geçersiz ayar.', 400);
    given.merchant = +data.merchant;
  }
  const keys = Object.keys(given);
  if (!keys.length) fail('Geçersiz ayar.', 400);
  // Yalnız verilen sütunlar değişir: partnerin aynı anda seçtiği başka ayar silinmez.
  const {season, weather, fruit, orders, merchant} = {...settingsOf(), ...given};
  await commit(env, ['1=1'], [db.prepare(`INSERT INTO farm_settings
    (id,season,weather,fruit,orders,merchant,by_player,at) SELECT 1,?,?,?,?,?,?,? WHERE ${won}
    ON CONFLICT(id) DO UPDATE SET ${[...keys, 'by_player', 'at'].map(k => `${k}=excluded.${k}`).join(',')}`)
    .bind(season, weather, fruit, orders, +merchant, player.id, now)]);
  return {};
}

// ---- Görev defteri ----

async function claim(env, player, {kind, idx, id, day}, now, garden) {
  const db = env.DB, taken = 'Bu ödül zaten alındı.', notYet = 'Bu görev henüz bitmedi.';
  const has = async ref => !!await db.prepare('SELECT 1 AS n FROM farm_claims WHERE id=?').bind(ref).first();
  const stat = async key => (await db.prepare('SELECT n FROM farm_stats WHERE key=?').bind(key).first())?.n ?? 0;
  if (kind !== 'chest') integer(idx, 'Geçersiz görev.');
  let ref, gold, guard = ['1=1'];
  if (kind === 'story') {
    const step = STORY_STEPS[idx];
    if (!step) fail('Geçersiz görev.', 400);
    ref = `story:${idx}`;
    if (await has(ref)) fail(taken);
    if (idx && !await has(`story:${idx - 1}`)) fail('Önce sıradaki dosyayı bitirin.');
    if (step.own ? !garden.placed.some(r => r.kind === step.own) : await stat(step.stat) < step.target) fail(notYet);
    if (step.own) guard = [`${placementSQL}=?`, garden.snapshot];
    gold = step.gold;
  } else if (kind === 'badge') {
    const badge = BADGES.find(b => b.id === id);
    if (!badge || idx >= badge.tiers.length) fail('Geçersiz rozet.', 400);
    ref = `badge:${id}:${idx}`;
    if (await has(ref)) fail(taken);
    if (idx && !await has(`badge:${id}:${idx - 1}`)) fail('Önce bir önceki kademeyi alın.');
    if (await stat(badge.stat) < badge.tiers[idx]) fail(notYet);
    gold = BADGE_GOLD[idx];
  } else if (kind === 'daily' || kind === 'chest') {
    // Gece yarısını açık ekranda geçirenler dünkü ödülü de alabilsin.
    if (typeof day !== 'string' || ![istanbulDay(now), istanbulDay(now - 86400000)].includes(day))
      fail('Bu görevlerin günü geçti.');
    const row = await db.prepare('SELECT * FROM farm_daily WHERE day=?').bind(day).first();
    if (!row) fail('Bu görevlerin günü geçti.');
    const quests = JSON.parse(row.quests);
    if (kind === 'daily') {
      const quest = quests[idx];
      if (!quest) fail('Geçersiz görev.', 400);
      ref = `daily:${day}:${idx}`;
      if (await has(ref)) fail(taken);
      const n = (await db.prepare('SELECT n FROM farm_day_stats WHERE day=? AND key=?').bind(day, quest.stat).first())?.n;
      if ((n ?? 0) < quest.target) fail(notYet);
      gold = quest.gold;
    } else {
      ref = `chest:${day}`;
      if (await has(ref)) fail(taken);
      for (const q of quests) if (!await has(`daily:${day}:${q.idx}`)) fail('Önce günün görevlerini tamamlayın.');
      gold = row.chest_gold;
    }
  } else fail('Geçersiz görev.', 400);
  const [sql, ...args] = guard;
  const ok = await commit(env, [`NOT EXISTS (SELECT 1 FROM farm_claims WHERE id=?) AND ${sql}`, ref, ...args], [
    db.prepare(`INSERT INTO farm_claims(id,gold,by_player,at) SELECT ?,?,?,? WHERE ${won}`)
      .bind(ref, gold, player.id, now),
    db.prepare(`INSERT INTO wallet_ledger(player,delta,reason,day,at,ref) SELECT ?,?,'reward:quest',?,?,? WHERE ${won}`)
      .bind(player.id, gold, istanbulDay(now), now, 'quest:' + ref),
  ]);
  if (!ok) fail(await has(ref) ? taken : CHANGED); // partner az önce aldı ya da yapı kalktı
  return {paid: gold};
}

export async function farmRoute(env, player, path, method, body) {
  const now = Date.now();
  if (player.id === 0 && path === '/farm' && method === 'GET') return emptyState(now);
  if (![1, 2].includes(player.id)) fail('Bu bölüm yalnız kayıtlı oyunculara açıktır.', 403);
  if (!player.active) fail('Önce oyuncu adını kaydet.', 403);
  if (method === 'GET' && path === '/farm') return farmState(env, now);
  if (method !== 'POST') fail('Bulunamadı.', 404);
  const data = body && typeof body === 'object' ? body : {};
  const garden = () => gardenContext(env, now);
  // Eski istemciler tek yapı ({uid}), yeniler liste ({uids}) gönderir.
  const bulk = data.uids !== undefined;
  const uids = () => checkUids(bulk ? data.uids : [data.uid]);
  let extra;
  switch (path) {
    case '/farm/start':
      extra = await plant(env, player, {recipe: data.recipe, plots: [{uid: data.uid, near: data.near}]}, now, false);
      break;
    case '/farm/plant':
      if (!Array.isArray(data.plots)) fail('Geçersiz liste.', 400);
      extra = await plant(env, player, data, now, true);
      break;
    case '/farm/water': extra = await water(env, uids(), now, bulk); break;
    case '/farm/harvest': extra = await harvest(env, player, uids(), now); break;
    case '/farm/rush': extra = await rush(env, player, data, now); break;
    case '/farm/order':
    case '/farm/order/skip':
      extra = await order(env, player, data, now, await garden(), path === '/farm/order/skip');
      break;
    case '/farm/sell': extra = await sell(env, player, data, now); break;
    case '/farm/visitor':
    case '/farm/visitor/skip':
      extra = await visitor(env, player, data, now, await garden(), path === '/farm/visitor/skip');
      break;
    case '/farm/balloon/fill': extra = await fillCrate(env, player, data, now, await garden()); break;
    case '/farm/merchant/buy': extra = await buyOffer(env, player, data, now); break;
    case '/farm/settings': extra = await saveSettings(env, player, data, now); break;
    case '/farm/claim': extra = await claim(env, player, data, now, await garden()); break;
    default: fail('Bulunamadı.', 404);
  }
  return {...await farmState(env, now), ...extra};
}
