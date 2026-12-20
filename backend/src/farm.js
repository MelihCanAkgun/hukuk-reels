// Ortak çiftlik. Sipariş için açık ekinlerden ve bahçedeki yapıların açık
// tariflerinden en çok üç çeşit seçilir. Değeri 16+ olan işlenmiş ürünlerden
// yalnız biri seçilebilir. Her çeşitten birer adetle başlayıp rastgele hedefe
// (6..12+6×seviye) kadar bütçeye sığan ürünlerden birer tane ekleriz.
import {batch, istanbulDay} from './wallet.js';
import {gardenContext, contextSQL, readGarden, placementSQL} from './progress.js';
import {FARM_RECIPES, FARM_BUILDINGS, RECIPE_BY_ID, GOOD_VALUE, jobMs, jobYield,
  wateredReadyAt, storeCapacity, orderSlots, ORDER_MAX_KINDS, ORDER_MAX_QTY,
  ORDER_NEXT_MS, ORDER_SKIP_MS, orderGold, orderCharm, sellPrice, FARM_GOLD_DAILY_CAP} from './farm_rules.js';

const fail = (message, status = 409) => { throw Object.assign(new Error(message), {status}); };
const random = () => crypto.getRandomValues(new Uint32Array(1))[0] / 2 ** 32;

export function makeOrder(rng, level, placedKinds) {
  const pick = list => list[Math.floor(rng() * list.length)];
  const max = 12 + 6 * level;
  const target = 6 + Math.floor(rng() * (max - 5));
  const count = 1 + Math.floor(rng() * Math.min(3, ORDER_MAX_KINDS));
  const pool = FARM_RECIPES.filter(r => r.unlock <= level && (r.isCrop || placedKinds.has(r.building)));
  const expensive = r => !r.isCrop && GOOD_VALUE[r.id] >= 16;
  const items = {};
  let worth = 0, hasExpensive = false;
  for (let i = 0; i < count; i++) {
    const r = pick(pool.filter(r => !items[r.id] && worth + GOOD_VALUE[r.id] <= max
      && !(hasExpensive && expensive(r))));
    if (!r) break;
    items[r.id] = 1;
    worth += GOOD_VALUE[r.id];
    hasExpensive ||= expensive(r);
  }
  while (worth < target) {
    const g = pick(Object.keys(items).filter(g => items[g] < ORDER_MAX_QTY && worth + GOOD_VALUE[g] <= max));
    if (!g) break;
    items[g]++;
    worth += GOOD_VALUE[g];
  }
  return {items, gold: orderGold(worth), charm: orderCharm(worth)};
}

const highest = (garden, kind, base) =>
  garden.placed.reduce((n, r) => r.kind === kind ? Math.max(n, r.completed) : n, base);
const capacity = garden => storeCapacity(highest(garden, 'barn', 0));
const earned = `(SELECT COALESCE(SUM(delta),0) FROM wallet_ledger
  WHERE day = ?1 AND reason IN ('farm:order','farm:sell'))`;

// Sadece başarılı yazı revizyonu artırır, aynı D1 işlemi içinde.
const revision = db => db.prepare('UPDATE garden_meta SET rev=rev+1 WHERE id=1 AND changes()>0');

async function state(env, now, garden, retries = 2) {
  const requestTime = now, db = env.DB, slots = orderSlots(garden.level);
  const kinds = new Set(garden.placed.map(r => r.kind));
  const orders = db.prepare('SELECT * FROM farm_orders WHERE slot < ? ORDER BY slot').bind(slots);
  const current = (await orders.all()).results;
  const writes = [];
  for (let slot = 0; slot < slots; slot++) {
    const old = current.find(o => o.slot === slot);
    if (old && (old.items !== '{}' || old.ready_at > now)) continue;
    const o = makeOrder(random, garden.level, kinds);
    writes.push(db.prepare(`INSERT INTO farm_orders(slot,items,gold,charm,ready_at) SELECT ?,?,?,?,? WHERE ${placementSQL}=?
      ON CONFLICT(slot) DO UPDATE SET items=excluded.items, gold=excluded.gold,
      charm=excluded.charm, ready_at=excluded.ready_at
      WHERE farm_orders.items='{}' AND farm_orders.ready_at<=excluded.ready_at RETURNING slot`)
      .bind(slot, JSON.stringify(o.items), o.gold, o.charm, now, garden.snapshot), revision(db));
  }
  if (writes.length) await batch(env, writes);
  const [rows, goods, jobs, [wallet], [context]] = await batch(env, [
    orders, db.prepare('SELECT * FROM farm_goods WHERE qty>0'),
    db.prepare('SELECT * FROM farm_jobs ORDER BY uid'),
    db.prepare(`SELECT ${earned} AS farm_gold_today, COALESCE(SUM(delta),0) AS gold FROM wallet_ledger`)
      .bind(istanbulDay(now)), db.prepare(contextSQL),
  ]);
  now = Math.max(now, Date.now());
  if (retries && istanbulDay(now) !== istanbulDay(requestTime))
    return state(env, now, readGarden(context, now), retries - 1);
  garden = readGarden(context, now);
  const visible = orderSlots(garden.level);
  if (retries && (rows.length < visible || rows.some(o => o.items === '{}' && o.ready_at <= now)))
    return state(env, now, garden, retries - 1);
  return {now, capacity: capacity(garden), xp: garden.xp, ...wallet, gold_cap: FARM_GOLD_DAILY_CAP,
    goods: Object.fromEntries(goods.map(r => [r.good, r.qty])),
    jobs: jobs.map(({by_player, watered, ...job}) => ({...job, watered: !!watered, by: by_player})),
    orders: rows.slice(0, visible).map(o => ({...o, items: JSON.parse(o.items)}))};
}

// json_each ile tüm girdiler tek koşulda denetlenir ve tek UPDATE ile düşülür.
const covered = `NOT EXISTS (SELECT 1 FROM json_each(?) i LEFT JOIN farm_goods g ON g.good=i.key
  WHERE COALESCE(g.qty,0)<i.value)`;
const consume = `UPDATE farm_goods SET qty=qty-(SELECT value FROM json_each(?1) WHERE key=good)
  WHERE good IN (SELECT key FROM json_each(?1))`;

// D1'in atomik batch'inde ikinci yazma yalnız ilk satırı kazanana ait.
async function paired(env, first, second) {
  return (await batch(env, [first, second('changes()=1'), revision(env.DB)]))[0][0];
}

function building(garden, uid) {
  if (typeof uid !== 'string' || !/^shop-[1-9]\d{0,14}$/.test(uid)) fail('Geçersiz yapı.', 400);
  const row = garden.placed.find(r => r.placed_uid === uid && uid === 'shop-' + r.id);
  if (!row || !FARM_BUILDINGS.has(row.kind)) fail('Yapı bahçede değil.');
  return row;
}

async function start(env, player, {uid, recipe, near}, now, garden) {
  const row = building(garden, uid);
  if (row.upgrade_until > now) fail('Yükseltme sürüyor.');
  if (!Array.isArray(near) || near.length > 3 || near.some(k => typeof k !== 'string'))
    fail('Geçersiz komşuluk.', 400);
  const r = FARM_RECIPES.find(r => r.id === recipe && r.building === row.kind);
  if (!r) fail('Geçersiz tarif.', 400);
  if (garden.level < r.unlock) fail(`Bahçe seviyesi ${r.unlock} gerekli.`);
  const watered = r.isCrop && near.includes('well');
  const ready = now + jobMs(r, {buildingLevel: row.level, gardenLevel: garden.level,
    shedLevel: highest(garden, 'toolShed', 1), watered});
  const amount = jobYield(r, {buildingLevel: row.level, nearScarecrow: near.includes('scarecrow'),
    nearApiary: near.includes('apiary')});
  const db = env.DB, inputs = JSON.stringify(r.inputs);
  const insert = db.prepare(`INSERT OR IGNORE INTO farm_jobs(uid,recipe,started_at,ready_at,watered,yield,by_player,notified)
    SELECT ?,?,?,?,?,?,?,0 FROM inventory WHERE id=? AND placed_uid=? AND kind=? AND level=?
    AND COALESCE(upgrade_until,0)<=? AND ${r.isCrop
      ? '(SELECT COALESCE(SUM(delta),0) FROM wallet_ledger)>=?' : covered} AND ${placementSQL}=? RETURNING uid`)
    .bind(uid, recipe, now, ready, +watered, amount, player.id, row.id, uid, row.kind, row.level,
      now, r.isCrop ? r.seedGold : inputs, garden.snapshot);
  const job = await paired(env, insert, ok => r.isCrop
    ? db.prepare(`INSERT INTO wallet_ledger(player,delta,reason,day,at,ref)
      SELECT ?,?,'farm:seed',?,?,? WHERE ${ok}`)
      .bind(player.id, -r.seedGold, istanbulDay(now), now, crypto.randomUUID())
    : db.prepare(`${consume} AND ${ok}`).bind(inputs));
  if (!job) {
    if (await db.prepare('SELECT uid FROM farm_jobs WHERE uid=?').bind(uid).first()) fail('Yapı meşgul.');
    if ((await gardenContext(env, now)).snapshot !== garden.snapshot) fail('Bahçe değişti. Tekrar dene.');
    fail(r.isCrop ? 'Yeterli altın yok.' : 'Malzeme yetmiyor.');
  }
  return r.isCrop ? {spent: r.seedGold} : {};
}

async function finish(env, uid, water, now, garden) {
  const row = building(garden, uid), db = env.DB;
  const job = await db.prepare('SELECT * FROM farm_jobs WHERE uid=?').bind(uid).first();
  if (!job) fail('İş bulunamadı.');
  const r = RECIPE_BY_ID[job.recipe];
  if (water) {
    if (!r.isCrop) fail('Yalnız ekinler sulanabilir.');
    if (job.watered) return null;
    if (job.ready_at <= now) fail('Ekin zaten hazır.');
    const [[updated]] = await batch(env, [
      db.prepare(`UPDATE farm_jobs SET watered=1, ready_at=?
        WHERE uid=? AND watered=0 AND started_at=? AND ready_at=? AND EXISTS
        (SELECT 1 FROM inventory WHERE id=? AND placed_uid=?) RETURNING uid`)
        .bind(wateredReadyAt(job.ready_at, now), uid, job.started_at, job.ready_at, row.id, uid),
      revision(db),
    ]);
    if (!updated && !await db.prepare(`SELECT 1 FROM farm_jobs j JOIN inventory i ON i.placed_uid=j.uid
      WHERE j.uid=? AND j.started_at=? AND j.watered=1`).bind(uid, job.started_at).first())
      fail('İş bulunamadı.');
    return {};
  }
  if (job.ready_at > now) fail('Henüz hazır değil.');
  // Diğer oyuncu arada ambarı kaldırdıysa eski kapasiteyle hasat yapma.
  const barn = highest(garden, 'barn', 0);
  const removed = await paired(env, db.prepare(`DELETE FROM farm_jobs WHERE uid=? AND recipe=?
    AND started_at=? AND ready_at<=? AND yield=? AND EXISTS
    (SELECT 1 FROM inventory WHERE id=? AND placed_uid=?)
    AND (SELECT COALESCE(MAX(level - CASE WHEN upgrade_until>? THEN 1 ELSE 0 END),0) FROM inventory WHERE kind='barn' AND placed_uid IS NOT NULL)=?
    AND (SELECT COALESCE(SUM(qty),0) FROM farm_goods)+yield<=? RETURNING yield`)
    .bind(uid, job.recipe, job.started_at, now, job.yield, row.id, uid, now, barn, storeCapacity(barn)),
  ok => db.prepare(`INSERT INTO farm_goods(good,qty) SELECT ?,? WHERE ${ok}
    ON CONFLICT(good) DO UPDATE SET qty=qty+excluded.qty`).bind(r.output, job.yield));
  if (!removed) {
    if (!await db.prepare('SELECT uid FROM farm_jobs WHERE uid=?').bind(uid).first()) fail('İş bulunamadı.');
    fail('Ambar dolu.');
  }
  return {gained: {[r.output]: removed.yield}};
}

const openOrder = "slot=? AND items<>'{}' AND ready_at<=?";
const clearOrder = "UPDATE farm_orders SET items='{}',gold=0,charm=0,ready_at=? WHERE slot=?";

async function trade(env, player, path, {slot, good, qty, request_id, ready_at}, now, garden) {
  const db = env.DB, sale = path === '/farm/sell';
  let items, price, order;
  if (sale) {
    if (typeof good !== 'string' || !Object.hasOwn(GOOD_VALUE, good)
      || !Number.isSafeInteger(qty) || qty < 1 || qty > 999) fail('Geçersiz ürün veya adet.', 400);
    items = JSON.stringify({[good]: qty});
    price = sellPrice(good) * qty;
  } else {
    if (!Number.isSafeInteger(slot) || slot < 0 || slot >= orderSlots(garden.level))
      fail('Geçersiz sipariş.', 400);
    // Eski istemciler yalnız yuvayı gönderir. ready_at verilirse aynı
    // yuvaya sonradan gelen başka bir siparişe dokunma.
    if (ready_at !== undefined && (!Number.isSafeInteger(ready_at) || ready_at < 0))
      fail('Geçersiz sipariş.', 400);
    if (path === '/farm/order/skip') {
      const [[skipped]] = await batch(env, [
        db.prepare(`${clearOrder} AND items<>'{}' AND ready_at<=?
          AND ready_at=COALESCE(?,ready_at) AND ${placementSQL}=? RETURNING slot`)
          .bind(now + ORDER_SKIP_MS, slot, now, ready_at ?? null, garden.snapshot), revision(db),
      ]);
      if (!skipped) fail('Sipariş açık değil.');
      return {};
    }
    order = await db.prepare(`SELECT * FROM farm_orders WHERE ${openOrder}`).bind(slot, now).first();
    if (!order || (ready_at !== undefined && ready_at !== order.ready_at)) fail('Sipariş açık değil.');
    items = order.items;
    price = order.gold;
  }

  // Kalan günlük pay ve malzeme aynı yazmada sınanır. Sıfır altınlı
  // sipariş de deftere girer; her adım öncekinin değiştirdiği satıra bağlıdır.
  // Aynı satışın ağ hatasından sonra tekrarı için isteğe bağlı istemci kimliği.
  if (sale && request_id !== undefined &&
      (typeof request_id !== 'string' || !/^[A-Za-z0-9_-]{8,64}$/.test(request_id)))
    fail('Geçersiz kimlik.', 400);
  const ref = sale && request_id ? `farm:sell:${player.id}:${request_id}` : 'farm-' + crypto.randomUUID();
  const day = istanbulDay(now);
  const writes = [
    db.prepare(`INSERT INTO wallet_ledger(player,delta,reason,day,at,ref)
      SELECT ?2,MIN(?,MAX(0,?-${earned})),?,?1,?,?
      WHERE ${covered} AND ${sale ? earned + '<?' :
        'EXISTS (SELECT 1 FROM farm_orders WHERE ' + openOrder + ' AND items=? AND ready_at=?) AND ' + placementSQL + '=?'}
      ${sale && request_id ? 'ON CONFLICT(ref) WHERE ref IS NOT NULL DO NOTHING' : ''}
      RETURNING delta`)
      .bind(day, player.id, price, FARM_GOLD_DAILY_CAP, sale ? 'farm:sell' : 'farm:order',
        now, ref, items, ...(sale ? [FARM_GOLD_DAILY_CAP] : [slot, now, items, order.ready_at, garden.snapshot])),
    db.prepare(`${consume} AND changes()=1`).bind(items),
  ];
  if (order) writes.push(
    db.prepare(`UPDATE farm_meta SET xp=xp+? WHERE id=1 AND changes()>0`).bind(order.charm),
    db.prepare(`${clearOrder} AND changes()=1`).bind(now + ORDER_NEXT_MS, slot));
  const [[payment]] = await batch(env, [...writes, revision(db)]);
  if (!payment && sale && request_id) {
    const previous = await db.prepare('SELECT delta FROM wallet_ledger WHERE ref=?').bind(ref).first();
    if (previous) return {paid: previous.delta};
  }
  if (!payment) {
    if (sale && (await db.prepare(`SELECT ${earned} AS n`).bind(day).first()).n >= FARM_GOLD_DAILY_CAP)
      fail('Bugünlük çiftlik kazancı doldu.');
    if (order && (await gardenContext(env, now)).snapshot !== garden.snapshot)
      fail('Bahçe değişti. Tekrar dene.');
    fail('Malzeme yetmiyor.');
  }
  return order ? {paid: payment.delta, charm: order.charm} : {paid: payment.delta};
}

export async function farmRoute(env, player, path, method, data) {
  const now = Date.now();
  if (player.id === 0 && path === '/farm' && method === 'GET')
    return {now, goods: {}, capacity: storeCapacity(0), jobs: [], orders: [], farm_gold_today: 0,
      gold_cap: FARM_GOLD_DAILY_CAP, xp: 0, gold: 0};
  if (![1, 2].includes(player.id)) fail('Bu bölüm yalnız kayıtlı oyunculara açıktır.', 403);
  if (!player.active) fail('Önce oyuncu adını kaydet.', 403);
  const garden = await gardenContext(env, now);
  if (method === 'GET' && path === '/farm') return state(env, now, garden);
  if (method !== 'POST') fail('Bulunamadı.', 404);
  let extra;
  switch (path) {
    case '/farm/start':
      extra = await start(env, player, data || {}, now, garden);
      break;
    case '/farm/water':
    case '/farm/harvest':
      extra = await finish(env, data?.uid, path === '/farm/water', now, garden);
      break;
    case '/farm/order':
    case '/farm/order/skip':
    case '/farm/sell':
      extra = await trade(env, player, path, data || {}, now, garden);
      break;
    default: fail('Bulunamadı.', 404);
  }
  return {...await state(env, now, await gardenContext(env, now)), ...extra};
}
