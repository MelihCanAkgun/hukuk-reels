import {checkLand, collectorMul, itemLand, ownedLands, positionSQL} from './lands.js';
import {FARM_KIND_UNLOCK, FARM_BUILDINGS, farmKindLimit} from './farm_rules.js';
import {gardenContext, placementSQL} from './progress.js';
import {craft} from './craft.js';
import {woodPart} from './wood.js';
// Ortak kumbara, market, çanta ve bitki sulama. Bakiye wallet_ledger'daki
// delta toplamıdır; satın alma bakiyeyi tek deyimde denetler (eksiye düşmez).
// Tablolar Dart'takiyle aynı olmalı (test/wallet.test.js eşitliği denetler).
import {VILLAGE_ITEMS} from './village.js';

const fail = (message, status = 400) => { throw Object.assign(new Error(message), {status}); };

// shop_contract.dart kEarnMaxPerEvent / kEarnDailyCap / kSellBack.
export const EARN_MAX = {subway: 400, flappy: 200, tower: 150, yumak: 100, block: 150, battle: 30, daily: 15};
export const EARN_DAILY_CAP = 2000;
export const SELL_BACK = 0.5;

// shop_catalog.dart kShopItems: [tür, fiyat, varyant|null, mevsimler|null].
// Mevsim numaraları: 0 ilkbahar, 1 yaz, 2 sonbahar, 3 kış.
export const SHOP_ITEMS = [
  ['picketFence', 12, 0, null],
  ['picketFence', 12, 1, null],
  ['hedge', 18, 0, null],
  ['hedge', 22, 1, null],
  ['gardenArch', 280, null, null],
  ['tallGrass', 8, null, null],
  ['flowers', 15, null, null],
  ['reeds', 12, null, null],
  ['bush', 20, null, null],
  ['roseBush', 25, null, null],
  ['lavender', 30, null, null],
  ['sunflowers', 35, null, null],
  ['flowerBed', 45, null, null],
  ['planter', 40, null, null],
  ['mushrooms', 10, null, null],
  ['smallPine', 90, null, null],
  ['birch', 120, null, null],
  ['fruitTree', 140, null, null],
  ['cherry', 180, null, null],
  ['oak', 200, null, null],
  ['rock', 10, null, null],
  ['stump', 15, null, null],
  ['log', 20, null, null],
  ['barrel', 30, null, null],
  ['crates', 35, null, null],
  ['haystack', 40, null, null],
  ['mailbox', 50, null, null],
  ['signpost', 45, null, null],
  ['birdhouse', 60, null, null],
  ['woodpile', 60, null, null],
  ['barrow', 70, null, null],
  ['bench', 80, null, null],
  ['scarecrow', 100, null, null],
  ['picnic', 110, null, null],
  ['apiary', 120, null, null],
  ['swing', 250, null, null],
  ['lamp', 90, null, null],
  ['well', 300, null, null],
  ['fountain', 450, null, null],
  ['toolShed', 500, null, null],
  ['gazebo', 750, null, null],
  ['catHouse', 320, null, null],
  ['catTree', 220, null, null],
  ['catBed', 90, null, null],
  ['foodBowl', 25, null, null],
  ['gnome', 40, null, null],
  ['flamingo', 55, null, null],
  ['pinwheel', 30, null, null],
  ['birdFeeder', 70, null, null],
  ['birdBath', 110, null, null],
  ['sundial', 130, null, null],
  ['catStatue', 350, null, null],
  ['heartBench', 160, null, null],
  ['hammock', 280, null, null],
  ['heartFlowerBed', 120, null, null],
  ['stoneLantern', 140, null, null],
  ['firePit', 200, null, null],
  ['bunting', 90, null, null],
  ['cropPlot', 25, null, null],
  ['barn', 180, null, null],
  ['chickenCoop', 150, null, null],
  ['stoneOven', 260, null, null],
  ['windmill', 1200, null, null],
  ['feedMill', 80, null, null],
  ['berryBush', 45, null, null],
  ['appleTree', 60, null, null],
  ['jamPot', 240, null, null],
  ['cowShed', 320, null, null],
  ['dairy', 380, null, null],
  ['sheepPen', 480, null, null],
  ['loom', 600, null, null],
  ['pastryTable', 700, null, null],
  ['tulipBed', 45, null, [0]],
  ['parasol', 90, null, [1]],
  ['kiddiePool', 150, null, [1]],
  ['jackLantern', 35, null, [2]],
  ['leafPile', 15, null, [2]],
  ['snowCat', 70, null, [3]],
  ['sled', 80, null, [3]],
  ['snowman', 60, null, [3]],
  ['bigPine', 900, null, [3]],
];

// garden_growth.dart kGrowthSpecs: tür -> [aşama sayısı, gün].
export const GROWTH = {
  smallPine: [4, 3], birch: [4, 4], fruitTree: [4, 5], cherry: [4, 5], oak: [4, 7],
  flowers: [3, 1], tallGrass: [3, 1], roseBush: [3, 2], lavender: [3, 2],
  sunflowers: [3, 2], bush: [3, 2], pumpkins: [3, 3],
};
const HOUR = 3600 * 1000;
export const WATER_SPAN_MS = 24 * HOUR;
export const WATER_COOLDOWN_MS = 10 * HOUR;
// Büyüyen bitki en çok ~17 sulama alır (tam boy olunca sulama durur); bu yalnız emniyet sınırı.
const MAX_WATERINGS = 64;

/** PlantState.grownMs: sulamaların [w, w+24sa] aralıklarının birleşimi, now'a kadar. */
export function grownMs(waterings, now) {
  let total = 0, end = 0;
  for (const w of waterings) {
    if (w > now) break;
    const s = w > end ? w : end;
    const e = Math.min(Math.max(w + WATER_SPAN_MS, 0), now);
    if (e > s) total += e - s;
    if (e > end) end = e;
  }
  return total;
}
export function isGrown(kind, waterings, now) {
  const sp = GROWTH[kind];
  if (!sp) return true;
  return grownMs(waterings, now) / (sp[1] * 24 * HOUR) >= 1;
}
/** PlantState.canWater. */
export function canWater(kind, plantedAt, waterings, now) {
  const last = waterings.length ? waterings[waterings.length - 1] : plantedAt;
  return !isGrown(kind, waterings, now) && now - last >= WATER_COOLDOWN_MS;
}

/** garden_time.dart ile aynı sınırlar: 12-2 kış, 3-5 ilkbahar, 6-8 yaz, 9-11 sonbahar. */
export function seasonOfMonth(m) {
  return m >= 3 && m <= 5 ? 0 : m >= 6 && m <= 8 ? 1 : m >= 9 && m <= 11 ? 2 : 3;
}
/** Europe/Istanbul takvim günü (YYYY-MM-DD). */
export function istanbulDay(ms) {
  return new Intl.DateTimeFormat('en-CA', {timeZone: 'Europe/Istanbul', year: 'numeric', month: '2-digit', day: '2-digit'})
    .format(new Date(ms));
}
export const seasonAt = ms => seasonOfMonth(Number(istanbulDay(ms).slice(5, 7)));

const REF_RE = /^[A-Za-z0-9_-]{8,64}$/;
const COORD_MIN = -64, COORD_MAX = 4096;
const validCoord = v => Number.isSafeInteger(v) && v >= COORD_MIN && v <= COORD_MAX;

// D1'de batch atomiktir; test sürücüsünde sırayla çalışır.
export async function batch(env, stmts) {
  if (env.DB.batch) return (await env.DB.batch(stmts)).map(r => r.results || []);
  const out = [];
  for (const s of stmts) out.push((await s.all()).results);
  return out;
}

export const bumpRev = env => env.DB.prepare('UPDATE garden_meta SET rev = rev + 1 WHERE id = 1').run();

async function gold(env) {
  return (await env.DB.prepare('SELECT COALESCE(SUM(delta), 0) AS g FROM wallet_ledger').first()).g;
}
async function earnedToday(env, player, day) {
  return (await env.DB.prepare(
    `SELECT COALESCE(SUM(delta), 0) AS g FROM wallet_ledger
     WHERE player = ? AND day = ? AND reason LIKE 'earn:%' AND reason <> 'earn:daily'`).bind(player, day).first()).g;
}
// free: 0 satın alınmış ya da marangozda yapılmış, 1 köyden gelen (tam boy), 2 kesilen
// ağacın fidanı (bedava ama dikilince sulanıp büyür). İstemci fidanı `sapling` ile ayırır.
const FULL_GROWN = 1;
export const itemJson = r => ({id: r.id, kind: r.kind, variant: r.variant, price: r.price, bought_by: r.bought_by, at: r.at,
  placed_uid: r.placed_uid, level: r.level || 1, upgrade_until: r.upgrade_until || null,
  upgrade_by: r.upgrade_until ? (r.upgrade_by || null) : null, collected_at: r.collected_at ?? null,
  ...(r.stash_dir ? {stash_dir: r.stash_dir} : {}),
  ...(r.free ? {free: true} : {}), ...(r.free > FULL_GROWN ? {sapling: true} : {})});
export const INV_COLS = 'id, kind, variant, price, bought_by, at, placed_uid, level, upgrade_until, upgrade_by, collected_at, free, stash_dir';

// ---- Yükseltmeler (Clash of Clans usulü) ----
/** Yükseltilebilen türler (istemcideki kUpgradableKinds ile aynı). */
export const UPGRADABLE = new Set(['picketFence', 'hedge', 'lamp', 'bench', 'well', 'scarecrow', 'fountain', 'gazebo',
  'catHouse', 'apiary', 'birdhouse', 'mailbox', 'toolShed', 'heartBench', 'catTree',
  'swing', 'hammock', 'firePit', 'stoneLantern', 'birdBath',
  'cropPlot', 'chickenCoop', 'barn', 'stoneOven',
  'cowShed', 'sheepPen', 'appleTree', 'berryBush', 'feedMill', 'windmill', 'dairy', 'jamPot', 'loom', 'pastryTable']);
export const MAX_LEVEL = 5;
/** Aynı anda en çok iki inşaat (ikinizin birer ustası). */
export const BUILDERS = 2;
/** Çit ve çalı CoC duvarları gibi anında yükselir, usta gerektirmez. */
export const INSTANT_UPGRADE = new Set(['picketFence', 'hedge']);
const MIN = 60000;
/** Seviyeye göre bedel çarpanı (upgrades.dart _costMul): 2→1, 3→2, 4→4, 5→7. */
const costMul = toLevel => (toLevel <= 2 ? 1 : toLevel === 3 ? 2 : toLevel === 4 ? 4 : 7);
/** [toLevel] düzeyine yükseltme bedeli (en az 5 altın). */
export const upgradeCost = (price, toLevel) => Math.max(5, Math.round(price * costMul(toLevel)));
/** Yükseltme süresi (ms): 2. seviye 10 dk..6 sa, 3. 30 dk..12 sa, 4. 1..18 sa, 5. 2..24 sa. */
export function upgradeMs(kind, price, toLevel) {
  if (INSTANT_UPGRADE.has(kind)) return 0;
  const [mul, lo, hi] = toLevel <= 2 ? [1, 10, 6 * 60] : toLevel === 3 ? [2, 30, 12 * 60]
    : toLevel === 4 ? [3, 60, 18 * 60] : [4, 120, 24 * 60];
  return Math.min(hi, Math.max(lo, price * mul)) * MIN;
}
/** Kalan süreyi hemen bitirme bedeli: her başlayan 6 dakika için 1 altın. */
export const rushCost = leftMs => Math.max(1, Math.ceil(leftMs / (6 * MIN)));
/** Eşyaya harcanan toplam (alış + yükseltmeler); satışta yarısı geri döner. */
export function investedIn(price, level) {
  let t = price;
  for (let l = 2; l <= level; l++) t += upgradeCost(price, l);
  return t;
}

// ---- Üreticiler (CoC toplayıcıları gibi) ----
/** tür -> [kaynak, 1. düzeyde saatte altın] (istemcideki kProducers ile aynı). */
export const PRODUCERS = {hiveTree: ['honey', 2], apiary: ['honey', 2], fruitTree: ['fruit', 2], cherry: ['fruit', 3]};
/** Depo en çok bu kadar saatlik üretimi tutar; sonra dolu bekler. */
export const STORE_HOURS = 8;
/** Üreticilerden günlük toplam (ikiniz ortak; oyun kazancından ayrı). */
export const COLLECT_DAILY_CAP = 60;
/** Saatte altın: her düzey yarım kat ekler (1x, 1.5x, 2x). */
export const produceRate = (kind, level, perk) =>
  PRODUCERS[kind] ? PRODUCERS[kind][1] * (1 + (Math.max(1, level) - 1) * 0.5) * collectorMul(kind, perk) : 0;
export const storeCap = (kind, level, perk) => Math.round(produceRate(kind, level, perk) * STORE_HOURS);
/** since..now arasında biriken (tam altın, depo sınırında). */
export function storedAmount(kind, level, since, now, perk) {
  const r = produceRate(kind, level, perk);
  if (!r || since == null || now <= since) return 0;
  return Math.min(storeCap(kind, level, perk), Math.floor((now - since) * r / HOUR));
}
const shownLevel = (row, now) =>
  (row.upgrade_until && row.upgrade_until > now ? (row.level || 1) - 1 : (row.level || 1));
const collectedToday = async (env, day) => (await env.DB.prepare(
  "SELECT COALESCE(SUM(delta), 0) AS g FROM wallet_ledger WHERE day = ? AND reason LIKE 'collect:%'")
  .bind(day).first()).g;

/** Bitki satırı -> istemci biçimi. */
export const plantJson = r => ({uid: r.uid, kind: r.kind, planted_at: r.planted_at, waterings: JSON.parse(r.waterings)});

/** GET /garden için: bütün bitkiler. */
export async function listPlants(env) {
  const {results} = await env.DB.prepare('SELECT uid, kind, planted_at, waterings FROM garden_plants ORDER BY uid').all();
  return results.map(plantJson);
}

/** POST /garden/water {uid}: iki oyuncu da sulayabilir; bekleme/tam boy kuralı sunucuda. */
export async function waterPlant(env, player, data) {
  if (!data || typeof data.uid !== 'string') fail('Geçersiz istek.');
  const row = await env.DB.prepare('SELECT uid, kind, planted_at, waterings FROM garden_plants WHERE uid = ?').bind(data.uid).first();
  if (!row) fail('Bitki bulunamadı.', 404);
  const now = Date.now();
  const list = JSON.parse(row.waterings);
  const rev = async () => (await env.DB.prepare('SELECT rev FROM garden_meta WHERE id = 1').first()).rev;
  if (list.length >= MAX_WATERINGS || !canWater(row.kind, row.planted_at, list, now))
    return {rev: await rev(), watered: false, plant: plantJson(row)};
  const next = JSON.stringify([...list, now]);
  const ok = await env.DB.prepare('UPDATE garden_plants SET waterings = ? WHERE uid = ? AND waterings = ? RETURNING uid')
    .bind(next, row.uid, row.waterings).first();
  if (!ok) return {rev: await rev(), watered: false, plant: plantJson(row)}; // başkası az önce suladı
  await bumpRev(env);
  return {rev: await rev(), watered: true, plant: plantJson({...row, waterings: next})};
}

async function earn(env, player, data) {
  const {source, id} = data || {};
  if (typeof source !== 'string' || !Object.hasOwn(EARN_MAX, source)) fail('Geçersiz kaynak.');
  if (typeof id !== 'string' || !REF_RE.test(id)) fail('Geçersiz kimlik.');
  if (!Number.isSafeInteger(data.amount) || data.amount < 1) fail('Geçersiz miktar.');
  const now = Date.now(), day = istanbulDay(now);
  const done = async granted => ({granted, gold: await gold(env), earned_today: await earnedToday(env, player.id, day)});
  // İstemci kimliği seviye ödülüyle ya da diğer oyuncunun isteğiyle çakışmasın.
  // Eski sürümde ödenen çıplak kimlikleri de tanı.
  const ref = `earn:${player.id}:${id}`;
  const prior = () => env.DB.prepare(`SELECT delta FROM wallet_ledger
    WHERE player=? AND reason LIKE 'earn:%' AND ref IN (?,?)`).bind(player.id, ref, id).first();
  const previous = await prior();
  if (previous) return done(previous.delta);
  const amount = Math.min(data.amount, EARN_MAX[source]);
  const reason = 'earn:' + source;
  // Tekil günlük hediye ve eşzamanlı tekrarlar dışında yazma hatasını gizleme.
  const row = await env.DB.prepare(`INSERT INTO wallet_ledger(player, delta, reason, day, at, ref)
    SELECT ?1, CASE WHEN ?5='earn:daily' THEN ?2 ELSE MIN(?2, MAX(0, ?3 - COALESCE((SELECT SUM(delta)
      FROM wallet_ledger WHERE player=?1 AND day=?4 AND reason LIKE 'earn:%' AND reason<>'earn:daily'), 0)))
      END, ?5, ?4, ?6, ?7 WHERE true
    ON CONFLICT DO NOTHING RETURNING delta`)
    .bind(player.id, amount, EARN_DAILY_CAP, day, reason, now, ref).first();
  return done(row?.delta ?? (await prior())?.delta ?? 0);
}

/** Tek satın almada en çok bu kadar adet (çit gibi çoklu alımlar için). */
export const MAX_BUY_COUNT = 50;

async function buy(env, player, data) {
  const {kind, variant} = data || {};
  if (typeof kind !== 'string' || !Number.isSafeInteger(variant) || variant < 0 || variant > 9) fail('Geçersiz ürün.');
  const count = data.count === undefined ? 1 : data.count;
  if (!Number.isSafeInteger(count) || count < 1 || count > MAX_BUY_COUNT) fail('Geçersiz adet.');
  const item = SHOP_ITEMS.find(i => i[0] === kind && (i[2] === null ? true : i[2] === variant));
  if (!item) fail('Ürün bulunamadı.', 404);
  const [, price, , seasons] = item;
  const now = Date.now();
  if (seasons && !seasons.includes(seasonAt(now))) fail('Bu ürün şu an satılmıyor.', 409);
  let limit = null, snapshot;
  if (Object.hasOwn(FARM_KIND_UNLOCK, kind)) {
    const garden = await gardenContext(env, now);
    snapshot = garden.snapshot;
    const {level} = garden;
    const required = FARM_KIND_UNLOCK[kind];
    if (level < required) fail(`Bahçe seviyesi ${required} gerekli.`, 409);
    limit = farmKindLimit(kind, level);
  }
  const ref = 'buy-' + crypto.randomUUID(), total = price * count;
  // Tek defter satırı (toplam tutar), her adet çantada ayrı eşya (tek tek
  // konur/satılır; satış fiyatı adet fiyatının yarısı).
  const [led, inv] = await batch(env, [
    env.DB.prepare(`INSERT INTO wallet_ledger(player, delta, reason, day, at, ref)
      SELECT ?1, ?2, ?3, ?4, ?5, ?6
      WHERE (SELECT COALESCE(SUM(delta), 0) FROM wallet_ledger) >= ?7
      AND (?8 IS NULL OR (SELECT COUNT(*) FROM inventory WHERE kind = ?9) + ?10 <= ?8)
      ${snapshot ? `AND ${placementSQL} = ?11` : ''} RETURNING id`)
      .bind(player.id, -total, 'buy:' + kind, istanbulDay(now), now, ref, total, limit, kind, count, ...(snapshot ? [snapshot] : [])),
    env.DB.prepare(`WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < ?)
      INSERT INTO inventory(kind, variant, price, bought_by, at)
      SELECT ?, ?, ?, ?, ? FROM n WHERE EXISTS (SELECT 1 FROM wallet_ledger WHERE ref = ?)
      RETURNING ${INV_COLS}`)
      .bind(count, kind, variant, price, player.id, now, ref),
  ]);
  if (!led.length && limit !== null) {
    if ((await gardenContext(env, now)).snapshot !== snapshot) fail('Bahçe değişti. Tekrar dene.', 409);
    const {n} = await env.DB.prepare('SELECT COUNT(*) AS n FROM inventory WHERE kind = ?').bind(kind).first();
    if (n + count > limit) fail(`En çok ${limit} tane alabilirsin.`, 409);
  }
  if (!led.length || inv.length !== count) fail('Yeterli altın yok.', 409);
  const items = inv.map(itemJson).sort((a, b) => a.id - b.id);
  return {gold: await gold(env), item: items[0], items};
}

async function sell(env, player, data) {
  const id = data && data.id;
  if (!Number.isSafeInteger(id)) fail('Geçersiz eşya.');
  const row = await env.DB.prepare('SELECT * FROM inventory WHERE id = ?').bind(id).first();
  if (!row) fail('Eşya bulunamadı.', 404);
  if (row.placed_uid) fail('Önce eşyayı çantaya al.', 409);
  const now = Date.now(), ref = 'sell-' + crypto.randomUUID();
  const [led, del] = await batch(env, [
    env.DB.prepare(`INSERT INTO wallet_ledger(player, delta, reason, day, at, ref)
      SELECT ?, ?, ?, ?, ?, ? WHERE EXISTS (SELECT 1 FROM inventory WHERE id = ? AND placed_uid IS NULL
        AND kind = ? AND at = ? AND level = ? AND price = ? AND free = ?) RETURNING id`)
      .bind(player.id, refundOf(row), 'sell:' + row.kind, istanbulDay(now), now, ref, id,
        row.kind, row.at, row.level, row.price, row.free),
    env.DB.prepare(`DELETE FROM inventory WHERE id = ? AND placed_uid IS NULL
      AND EXISTS (SELECT 1 FROM wallet_ledger WHERE ref = ?) RETURNING id`).bind(id, ref),
    env.DB.prepare('DELETE FROM garden_plants WHERE uid = ? AND NOT EXISTS (SELECT 1 FROM inventory WHERE id = ?)')
      .bind('shop-' + id, id),
    ...(FARM_BUILDINGS.has(row.kind) ? [env.DB.prepare(
      'DELETE FROM farm_jobs WHERE uid = ? AND EXISTS (SELECT 1 FROM wallet_ledger WHERE ref = ?)')
      .bind('shop-' + id, ref),
      env.DB.prepare(
        'DELETE FROM farm_queue WHERE uid = ? AND EXISTS (SELECT 1 FROM wallet_ledger WHERE ref = ?)')
        .bind('shop-' + id, ref),
      env.DB.prepare('UPDATE garden_meta SET rev=rev+1 WHERE id=1 AND EXISTS (SELECT 1 FROM wallet_ledger WHERE ref=?)')
        .bind(ref)] : []),
  ]);
  if (!led.length || !del.length) fail('Eşya satılamadı.', 409);
  return {gold: await gold(env), refund: refundOf(row)};
}

// Sahiplenilen köy eşyası ve fidan bedavaydı: yalnız yükseltmelere harcananın yarısı döner.
// Marangoz işinde odunun payı dönmez; dönseydi yap-sat döngüsü sınırsız altın basardı.
const refundOf = row => Math.round(
  (investedIn(row.price, row.level || 1) - (row.free ? row.price : woodPart(row.kind))) * SELL_BACK);

/** Köyle gelip sahiplenilemeyen türler (hediye yatakları, usta kulübesi…). */
const NOT_ADOPTABLE = new Set(['bed', 'builderHut', 'hiveTree']);
const VILLAGE_UID_RE = /^[a-z][a-z0-9-]{0,47}$/;

/**
 * Köyle gelen eşyayı envantere alır: köydeki kopyası gizlenir, aynı yerde
 * bedava bir market eşyası belirir (sonra yükseltilir ya da çantaya alınır).
 * Fiyat pazardaki fiyattır (yükseltme bedeli ondan hesaplanır).
 */
async function adopt(env, player, data) {
  const dir = requestDir(data);
  const {uid, x, y} = data || {};
  if (typeof uid !== 'string' || !VILLAGE_UID_RE.test(uid) || uid.startsWith('shop-') || uid.startsWith('obs-'))
    fail('Geçersiz eşya kimliği.');
  // Tür ve çeşit istemciden değil köy tablosundan: uydurma kimlik ya da
  // başka türle bedava eşya üretilemez.
  const village = Object.prototype.hasOwnProperty.call(VILLAGE_ITEMS, uid) ? VILLAGE_ITEMS[uid] : null;
  if (!village) fail('Bu eşya çantaya alınamaz.', 409);
  const [kind, variant] = village;
  if (NOT_ADOPTABLE.has(kind)) fail('Bu eşya çantaya alınamaz.', 409);
  if (!validCoord(x) || !validCoord(y)) fail('Geçersiz konum.');
  await checkLand(env.DB, x, y);
  const item = SHOP_ITEMS.find(i => i[0] === kind && (i[2] === null || i[2] === variant)) ||
    SHOP_ITEMS.find(i => i[0] === kind);
  if (!item) fail('Bu eşya çantaya alınamaz.', 409);
  const meta = await env.DB.prepare('SELECT reset_at FROM garden_meta WHERE id = 1').first();
  const at = Math.max(Date.now(), (meta ? meta.reset_at : 0) + 1);
  // Kimlik elle seçilir ki aynı toplu işlemdeki taşıma kaydı onu bilsin. Aynı
  // anda başka bir alış aynı kimliği alırsa yeniden denenir; aynı köy eşyasını
  // iki kez sahiplenmek garden_adopted anahtarında düşer.
  for (let attempt = 0; ; attempt++) {
    const next = (await env.DB.prepare('SELECT COALESCE(MAX(id), 0) + 1 AS n FROM inventory').first()).n;
    const shopUid = 'shop-' + next;
    try {
      await batch(env, [
        env.DB.prepare('INSERT INTO garden_adopted(uid, inv_id, at) VALUES (?, ?, ?)').bind(uid, next, at),
        env.DB.prepare(`INSERT INTO inventory(id, kind, variant, price, bought_by, at, placed_uid, level, collected_at, free)
          VALUES (?, ?, ?, ?, ?, ?, ?, 1, COALESCE((SELECT collected_at FROM inventory WHERE placed_uid=?),?), 1)`)
          .bind(next, kind, variant, item[1], player.id, at, shopUid, uid, PRODUCERS[kind] ? at : null),
        env.DB.prepare('DELETE FROM inventory WHERE placed_uid=? AND free=1 AND level=1').bind(uid),
        env.DB.prepare(`INSERT OR REPLACE INTO garden_moves(uid, x, y, at, by_player, kind, variant, dir)
          VALUES (?, ?, ?, ?, ?, ?, ?, COALESCE(?, (SELECT dir FROM garden_moves WHERE uid = ?)))`)
          .bind(shopUid, x, y, at, player.id, kind, variant, dir, uid),
        env.DB.prepare('UPDATE garden_meta SET rev = rev + 1 WHERE id = 1'),
      ]);
    } catch (e) {
      if (!/UNIQUE|PRIMARY KEY|constraint/i.test(String(e && e.message))) throw e;
      const taken = await env.DB.prepare('SELECT 1 AS t FROM garden_adopted WHERE uid = ?').bind(uid).first();
      if (taken || attempt >= 4) fail('Bu eşya zaten alınmış.', 409);
      continue;
    }
    const row = await env.DB.prepare(`SELECT ${INV_COLS} FROM inventory WHERE id = ?`).bind(next).first();
    return {gold: await gold(env), item: itemJson(row), uid: shopUid, at};
  }
}

function checkSelection(row, data) {
  if ((data.level !== undefined && data.level !== row.level) ||
      (data.at !== undefined && data.at !== row.at) ||
      (data.placed_uid !== undefined && data.placed_uid !== row.placed_uid))
    fail('Eşyanın durumu değişti.', 409);
}

async function upgrade(env, player, data) {
  const id = data && data.id;
  if (!Number.isSafeInteger(id)) fail('Geçersiz eşya.');
  const row = await env.DB.prepare('SELECT * FROM inventory WHERE id = ?').bind(id).first();
  if (!row) fail('Eşya bulunamadı.', 404);
  checkSelection(row, data);
  if ((row.placed_uid && !row.placed_uid.startsWith('shop-')) || !UPGRADABLE.has(row.kind)) fail('Bu eşya yükseltilemez.', 409);
  const now = Date.now(), level = row.level || 1;
  if (row.upgrade_until && row.upgrade_until > now) fail('Bu eşya zaten yükseltiliyor.', 409);
  if (level >= MAX_LEVEL) fail('Bu eşya en yüksek seviyede.', 409);
  const to = level + 1, cost = upgradeCost(row.price, to), ms = upgradeMs(row.kind, row.price, to);
  const until = ms ? now + ms : null;
  // Aynı düzey iki kez ödenmez (ref tekil); usta sayısı ve altın tek koşulda.
  // ref'te alış anı da var: satılan eşyanın kimliği (SQLite rowid) yeni bir
  // alışta yeniden verilirse eski kayıt yeni eşyayı kilitlemesin.
  const ref = `up-${id}-${row.at}-${to}`;
  const [led, upd] = await batch(env, [
    env.DB.prepare(`INSERT OR IGNORE INTO wallet_ledger(player, delta, reason, day, at, ref)
      SELECT ?1, ?2, ?3, ?4, ?5, ?6
      WHERE (SELECT COALESCE(SUM(delta), 0) FROM wallet_ledger) >= ?7
      AND (?8 = 0 OR (SELECT COUNT(*) FROM inventory WHERE upgrade_until > ?5) < ?9)
      AND EXISTS (SELECT 1 FROM inventory WHERE id = ?10 AND level = ?11 AND at = ?12 AND placed_uid IS ?13) RETURNING id`)
      .bind(player.id, -cost, 'upgrade:' + row.kind, istanbulDay(now), now, ref, cost, ms, BUILDERS, id, level, row.at, row.placed_uid),
    env.DB.prepare(`UPDATE inventory SET level = ?, upgrade_until = ?, upgrade_by = ?
      WHERE id = ? AND level = ? AND at = ? AND EXISTS (SELECT 1 FROM wallet_ledger WHERE ref = ? AND at = ?)
      RETURNING ${INV_COLS}`).bind(to, until, player.id, id, level, row.at, ref, now),
  ]);
  if (!led.length || !upd.length) {
    if (ms) {
      const busy = await env.DB.prepare('SELECT COUNT(*) AS n FROM inventory WHERE upgrade_until > ?').bind(now).first();
      if (busy.n >= BUILDERS) fail('İki usta da meşgul. Bir inşaatın bitmesini bekle.', 409);
    }
    fail('Yeterli altın yok.', 409);
  }
  if (row.placed_uid) await bumpRev(env);
  return {gold: await gold(env), item: itemJson(upd[0]), cost};
}

async function rush(env, player, data) {
  const id = data && data.id;
  if (!Number.isSafeInteger(id)) fail('Geçersiz eşya.');
  const row = await env.DB.prepare('SELECT * FROM inventory WHERE id = ?').bind(id).first();
  if (!row) fail('Eşya bulunamadı.', 404);
  const now = Date.now();
  checkSelection(row, data);
  if (!row.upgrade_until || row.upgrade_until <= now) fail('Süren bir yükseltme yok.', 409);
  const cost = rushCost(row.upgrade_until - now), ref = `rush-${id}-${row.at}-${row.level}`;
  const [led, upd] = await batch(env, [
    env.DB.prepare(`INSERT OR IGNORE INTO wallet_ledger(player, delta, reason, day, at, ref)
      SELECT ?1, ?2, ?3, ?4, ?5, ?6 WHERE (SELECT COALESCE(SUM(delta), 0) FROM wallet_ledger) >= ?7
      AND EXISTS (SELECT 1 FROM inventory WHERE id = ?8 AND upgrade_until > ?5 AND level = ?9 AND at = ?10 AND placed_uid IS ?11) RETURNING id`)
      .bind(player.id, -cost, 'rush:' + row.kind, istanbulDay(now), now, ref, cost, id, row.level, row.at, row.placed_uid),
    env.DB.prepare(`UPDATE inventory SET upgrade_until = NULL
      WHERE id = ? AND level = ? AND at = ? AND EXISTS (SELECT 1 FROM wallet_ledger WHERE ref = ? AND at = ?) RETURNING ${INV_COLS}`)
      .bind(id, row.level, row.at, ref, now),
  ]);
  if (!led.length || !upd.length) fail('Yeterli altın yok.', 409);
  if (row.placed_uid) await bumpRev(env);
  return {gold: await gold(env), item: itemJson(upd[0]), cost};
}

async function collect(env, player, data) {
  const id = data && data.id;
  if (!Number.isSafeInteger(id)) fail('Geçersiz eşya.');
  const row = await env.DB.prepare('SELECT * FROM inventory WHERE id = ?').bind(id).first();
  if (!row) fail('Eşya bulunamadı.', 404);
  if (!PRODUCERS[row.kind]) fail('Bu eşya bir şey üretmez.', 409);
  if (!row.placed_uid) fail('Önce bahçeye koy.', 409);
  const now = Date.now();
  if (row.collected_at == null) {
    // Üreticiler gelmeden önce dikilmiş eşya: birikim şimdi başlar.
    await env.DB.prepare('UPDATE inventory SET collected_at = ? WHERE id = ? AND collected_at IS NULL')
      .bind(now, id).run();
    fail('Henüz birikmedi.', 409);
  }
  // Köyden sahiplenilen ağaç zaten büyümüştür (bitki kaydı yok).
  if (GROWTH[row.kind] && row.free !== FULL_GROWN) {
    const p = await env.DB.prepare('SELECT waterings FROM garden_plants WHERE uid = ?').bind(row.placed_uid).first();
    if (!p || !isGrown(row.kind, JSON.parse(p.waterings), now)) fail('Ağaç büyüyünce meyve verir.', 409);
  }
  const level = shownLevel(row, now);
  const {position, perk} = await itemLand(env.DB, row.placed_uid);
  const stored = storedAmount(row.kind, level, row.collected_at, now, perk);
  if (stored < 1) fail('Henüz birikmedi.', 409);
  const day = istanbulDay(now), today = await collectedToday(env, day);
  const amount = Math.min(stored, Math.max(0, COLLECT_DAILY_CAP - today));
  if (amount < 1) fail('Bugünkü hasat sınırı doldu. Yarın yine gel.', 409);
  // Sınır yüzünden alınamayan kısım depoda kalır: collected_at yalnız alınan kadar ilerler.
  const next = amount === stored ? now
    : Math.round(now - (stored - amount) / produceRate(row.kind, level, perk) * HOUR);
  const ref = `col-${id}-${row.at}-${row.collected_at}`;
  // Günlük sınır SQL'de de denetlenir: iki partner aynı anda iki ayrı
  // üreticiden toplasa bile gün toplamı sınırı aşmaz.
  const [led, upd] = await batch(env, [
    env.DB.prepare(`INSERT OR IGNORE INTO wallet_ledger(player, delta, reason, day, at, ref)
      SELECT ?1, ?2, ?3, ?4, ?5, ?6
      WHERE EXISTS (SELECT 1 FROM inventory WHERE id = ?7 AND collected_at = ?8 AND placed_uid = ?10)
      AND ${positionSQL} IS ?12
      AND (SELECT COALESCE(SUM(delta), 0) FROM wallet_ledger WHERE day = ?4 AND reason LIKE 'collect:%') + ?2 <= ?9
      RETURNING id`).bind(player.id, amount, 'collect:' + row.kind, day, now, ref, id, row.collected_at,
      COLLECT_DAILY_CAP, row.placed_uid, row.placed_uid, position),
    env.DB.prepare(`UPDATE inventory SET collected_at = ?
      WHERE id = ? AND collected_at = ? AND EXISTS (SELECT 1 FROM wallet_ledger WHERE ref = ? AND at = ?)
      RETURNING ${INV_COLS}`).bind(next, id, row.collected_at, ref, now),
  ]);
  if (!led.length || !upd.length) {
    if (await collectedToday(env, day) + amount > COLLECT_DAILY_CAP) {
      fail('Bugünkü hasat sınırı doldu. Yarın yine gel.', 409);
    }
    fail('Bu hasat zaten toplandı.', 409);
  }
  // Partnerin ekranı da baloncuğu kaldırsın (bahçe sürümü artar).
  await bumpRev(env);
  return {gold: await gold(env), item: itemJson(upd[0]), amount, collected_today: today + amount};
}

function requestDir(data) {
  if (data?.dir === undefined) return null;
  if (!Number.isInteger(data.dir) || data.dir < 0 || data.dir > 3) fail('Geçersiz yön.');
  return data.dir;
}

async function place(env, player, data) {
  const dir = requestDir(data);
  const {id, x, y} = data || {};
  if (!Number.isSafeInteger(id)) fail('Geçersiz eşya.');
  if (!validCoord(x) || !validCoord(y)) fail('Geçersiz konum.');
  await checkLand(env.DB, x, y);
  const uid = 'shop-' + id;
  const meta = await env.DB.prepare('SELECT reset_at FROM garden_meta WHERE id = 1').first();
  const at = Math.max(Date.now(), (meta ? meta.reset_at : 0) + 1);
  const row = await env.DB.prepare('SELECT kind, variant, free, stash_dir FROM inventory WHERE id = ?').bind(id).first();
  if (!row) fail('Eşya bulunamadı.', 404);
  const stmts = [
    env.DB.prepare('UPDATE inventory SET placed_uid = ?, stash_dir = NULL, collected_at = ? WHERE id = ? AND placed_uid IS NULL RETURNING id')
      .bind(uid, at, id),
    // Yalnız bu çağrı yerleştirdiyse yazar (zaten bahçedeki eşyanın konumunu ezmez).
    env.DB.prepare(`INSERT OR REPLACE INTO garden_moves(uid, x, y, at, by_player, kind, variant, dir)
      SELECT ?, ?, ?, ?, ?, kind, variant, ? FROM inventory WHERE id = ? AND placed_uid = ?
      AND NOT EXISTS (SELECT 1 FROM garden_moves WHERE uid = ?) RETURNING uid`)
      .bind(uid, x, y, at, player.id, dir ?? row.stash_dir, id, uid, uid),
  ];
  // İlk kez dikilen büyüyen tür: tohum/fidan şimdi dikili sayılır (ilk sulama dahil).
  // Köyden sahiplenilen tam boy bitki yeniden konunca fidana dönmez.
  if (GROWTH[row.kind] && row.free !== FULL_GROWN) stmts.push(env.DB.prepare(
    'INSERT OR IGNORE INTO garden_plants(uid, kind, planted_at, waterings) VALUES (?, ?, ?, ?)')
    .bind(uid, row.kind, at, JSON.stringify([at])));
  const [upd] = await batch(env, stmts);
  if (!upd.length) fail('Eşya zaten bahçede.', 409);
  await bumpRev(env);
  return {uid, x, y, at, kind: row.kind, variant: row.variant};
}

async function stash(env, player, data) {
  const uid = data && data.uid;
  if (typeof uid !== 'string' || !/^shop-\d{1,15}$/.test(uid)) fail('Geçersiz eşya kimliği.');
  const [upd] = await batch(env, [
    env.DB.prepare(`UPDATE inventory SET placed_uid = NULL,
      stash_dir = (SELECT dir FROM garden_moves WHERE uid = ?)
      WHERE placed_uid = ? RETURNING stash_dir`).bind(uid, uid),
    env.DB.prepare('DELETE FROM garden_moves WHERE uid = ?').bind(uid),
  ]);
  if (!upd.length) fail('Eşya bahçede değil.', 409);
  await bumpRev(env);
  return {ok: true, stash_dir: upd[0].stash_dir};
}

/** `/wallet` (GET), `/wallet/earn`, `/shop/buy|sell|place|stash` (POST). */
export async function walletRoute(env, player, url, method, data) {
  const path = url.pathname;
  if (player.id === 0) {
    if (path === '/wallet' && method === 'GET') return {gold: 0, earned_today: 0, inventory: [], history: []};
    if (method === 'POST') fail('Bu bölüm yalnız kayıtlı oyunculara açıktır.', 403);
    fail('Bulunamadı.', 404);
  }
  if (player.id !== 1 && player.id !== 2) fail('Bu bölüm yalnız kayıtlı oyunculara açıktır.', 403);
  if (!player.active) fail('Önce oyuncu adını kaydet.', 403);

  if (path === '/wallet' && method === 'GET') {
    const {results: inventory} = await env.DB.prepare(
      `SELECT ${INV_COLS} FROM inventory ORDER BY id`).all();
    const {results: history} = await env.DB.prepare(
      'SELECT delta, reason, player, at FROM wallet_ledger WHERE delta <> 0 ORDER BY id DESC LIMIT 30').all();
    return {
      gold: await gold(env),
      earned_today: await earnedToday(env, player.id, istanbulDay(Date.now())),
      collected_today: await collectedToday(env, istanbulDay(Date.now())),
      lands: await ownedLands(env.DB),
      inventory: inventory.map(itemJson),
      history,
    };
  }
  if (method === 'POST') {
    if (path === '/wallet/earn') return earn(env, player, data);
    if (path === '/shop/buy') return buy(env, player, data);
    if (path === '/shop/sell') return sell(env, player, data);
    if (path === '/shop/place') return place(env, player, data);
    if (path === '/shop/stash') return stash(env, player, data);
    if (path === '/shop/upgrade') return upgrade(env, player, data);
    if (path === '/shop/rush') return rush(env, player, data);
    if (path === '/shop/collect') return collect(env, player, data);
    if (path === '/shop/craft') return craft(env, player, data);
    if (path === '/shop/adopt') return adopt(env, player, data);
  }
  fail('Bulunamadı.', 404);
}
