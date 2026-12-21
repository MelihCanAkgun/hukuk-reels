// Çiftliğin istekleri: sipariş, ziyaretçi, balon sandığı ve günlük görevler.
// Saf işlevler; rastgelelik dışarıdan gelir. Yalnız o an üretilebilen ürün
// istenir. grows(ürün): meyve kuralı ve mevsim (fruitGrows).
import {FARM_RECIPES, FARM_BUILDINGS, RECIPE_BY_ID, GOOD_VALUE, MACHINES, ANIMAL_BUILDINGS, FRUIT_BUILDINGS,
  storeCapacity, orderDifficulty, orderKinds, orderBatch, processedChance, orderVolume, orderGold, orderCharm,
  ORDER_PUSH_MIN, ORDER_PUSH_CHANCE, VISITORS, visitorGold, visitorMaxQty, VISITOR_STAY_MS,
  BALLOON_LEVEL, BALLOON_CRATES, crateGold, crateCharm, DAILY_POOL, DAILY_COUNT, dailyTarget,
  goodDepth, orderDepthWeight, ORDER_THEMES, ORDER_THEME_CHANCE, ORDER_THEME_MUL,
  MERCHANT_OFFERS, MERCHANT_MAX_DEPTH, merchantMaxQty, merchantPrice} from './farm_rules.js';

const pick = (rng, list) => list[Math.floor(rng() * list.length)];

const always = () => true;

/** Seviyesi, (ara malzemeleri dahil) bütün yapıları ve mevsimi tamam mı. */
export function producible(id, level, kinds, grows = always) {
  const r = RECIPE_BY_ID[id];
  return !!r && r.unlock <= level && (r.isCrop || kinds.has(r.building)) && grows(id) &&
    Object.keys(r.inputs).every(input => producible(input, level, kinds, grows));
}

/**
 * İstenebilecek tarifler. Buğday ve havuç birinci seviyede, yapısız ve her
 * mevsim yetiştiği için liste hiç boş kalmaz. Yem ara üründür, istenmez.
 */
const askable = (level, kinds, grows) =>
  FARM_RECIPES.filter(r => r.id !== 'feed' && producible(r.id, level, kinds, grows));
/** Mümkünse avoid dışından; başka seçenek yoksa hepsi. */
function fresh(pool, avoid) {
  const rest = pool.filter(r => !avoid.includes(r.id));
  return rest.length ? rest : pool;
}

const normalize = placed => Array.from(placed, v => typeof v === 'string'
  ? {kind: v, completed: 1} : {kind: v.kind, completed: v.completed ?? v.level ?? 1});
const kindsOf = rows => new Set(rows.map(r => r.kind));
function difficulty(level, rows) {
  const plots = rows.filter(r => r.kind === 'cropPlot').length;
  return orderDifficulty(level, plots, rows.reduce((sum, r) => sum + (r.kind === 'barn' ||
    (r.kind !== 'cropPlot' && FARM_BUILDINGS.has(r.kind)) ? r.completed : 0), 0));
}

/** Atölye ürünleri aşama derinliğine göre ağırlıklı, ötekiler eşit olasılıkla. */
function pickDeep(rng, recipes, mode) {
  const weights = recipes.map(r => (r.isMachine ? orderDepthWeight(goodDepth(r.id), mode) : 1));
  let roll = rng() * weights.reduce((a, b) => a + b, 0);
  return recipes.find((_, i) => (roll -= weights[i]) < 0) ?? recipes.at(-1);
}

/** [themed]: özel sipariş gelebilir mi (panoda aynı anda en çok bir tane). */
export function makeOrder(rng, level, placed, {avoid = [], mode = 'balanced', grows, themed = false} = {}) {
  const rows = normalize(placed);
  const d = difficulty(level, rows);
  const push = d >= ORDER_PUSH_MIN && rng() < ORDER_PUSH_CHANCE;
  let pool = askable(level, kindsOf(rows), grows), count = orderKinds(d), theme = null;
  if (themed && rng() < ORDER_THEME_CHANCE) {
    // Sofranın en az iki ürünü yapılabilmeli; yuvanın son siparişi tekrar etmesin.
    const tables = ORDER_THEMES.map(([id, , goods]) =>
      [id, pool.filter(r => goods.includes(r.id) && !avoid.includes(r.id))]).filter(([, goods]) => goods.length > 1);
    if (tables.length) {
      [theme, pool] = pick(rng, tables);
      count = Math.max(2, count);
    }
  }
  count = Math.min(count, pool.length);
  const barn = rows.reduce((n, r) => r.kind === 'barn' ? Math.max(n, r.completed) : n, 0);
  const items = {};
  let worth = 0, room = orderVolume(storeCapacity(barn), push);
  for (let i = 0; i < count; i++) {
    const processed = theme !== null || rng() < processedChance(d, mode);
    const options = fresh(pool, avoid);
    const preferred = options.filter(r => r.isMachine === processed);
    const r = pickDeep(rng, preferred.length ? preferred : options, mode);
    pool = pool.filter(o => o !== r);
    // Uzun tarifleri küçük partilerle iste, kalan çeşitlere de yer bırak.
    const qty = Math.min(Math.floor(room / (count - i)), orderBatch(d, r, push, rng()));
    items[r.id] = qty;
    room -= qty;
    worth += qty * GOOD_VALUE[r.id];
  }
  const gold = orderGold(worth);
  return {items, gold: theme ? Math.round(gold * ORDER_THEME_MUL) : gold, charm: orderCharm(worth), theme};
}

/** [present]: bahçedeki öteki ziyaretçiler ve yuvanın bir önceki ziyaretçisi. */
export function makeVisitor(rng, level, placed, {present = [], grows, now}) {
  const pool = askable(level, level <= 1 ? new Set() : kindsOf(normalize(placed)), grows);
  const r = pick(rng, fresh(pool, present.map(v => v.good)));
  const people = VISITORS.map(([id]) => id).filter(id => !present.some(v => v.who === id));
  const qty = 1 + Math.floor(rng() * visitorMaxQty(r.id));
  return {who: pick(rng, people), good: r.id, qty, gold: visitorGold(r.id, qty),
    charm: orderCharm(qty * GOOD_VALUE[r.id]), at: now, until: now + VISITOR_STAY_MS};
}

/** Önce hepsi farklı ve [avoid] dışından; ürün azsa sırayla tekrar eder. */
export function makeCrates(rng, level, placed, {avoid = [], grows} = {}) {
  const rows = normalize(placed), d = difficulty(level, rows);
  const pool = askable(level, kindsOf(rows), grows)
    .map(r => ({r, order: rng() + (avoid.includes(r.id) ? 1 : 0)})).sort((a, b) => a.order - b.order);
  return Array.from({length: BALLOON_CRATES}, (_, idx) => {
    const {r} = pool[idx % pool.length];
    const qty = orderBatch(d, r, false, rng()), worth = qty * GOOD_VALUE[r.id];
    return {idx, good: r.id, qty, gold: crateGold(worth), charm: crateCharm(worth)};
  });
}

/**
 * Tüccarın tezgâhı. [demands]: açık isteklerin {ürün: adet} listeleri. Önce
 * bunlarda eksik kalanlar gelir; tüccarın satmadığı kadar derin ürünün yerine
 * eksik malzemeleri. Kalan gözlere seviyesi açılmış başka ürünler.
 */
export function makeOffers(rng, level, {goods = {}, demands = []} = {}) {
  const left = {...goods}, missing = {};
  const lack = (good, qty) => {
    const used = Math.min(left[good] || 0, qty);
    left[good] = (left[good] || 0) - used;
    if (!(qty -= used)) return;
    if (goodDepth(good) <= MERCHANT_MAX_DEPTH) { missing[good] = (missing[good] || 0) + qty; return; }
    const r = RECIPE_BY_ID[good], runs = Math.ceil(qty / r.out);
    for (const [input, n] of Object.entries(r.inputs)) lack(input, n * runs);
  };
  for (const items of demands) for (const [good, qty] of Object.entries(items)) lack(good, qty);
  const shuffled = ids => ids.map(id => [rng(), id]).sort((a, b) => a[0] - b[0]).map(([, id]) => id);
  const wanted = shuffled(Object.keys(missing));
  const others = shuffled(FARM_RECIPES.filter(r => r.unlock <= level && goodDepth(r.id) <= MERCHANT_MAX_DEPTH &&
    !missing[r.id]).map(r => r.id));
  const picked = [...wanted, ...others].slice(0, MERCHANT_OFFERS), deal = Math.floor(rng() * picked.length);
  return picked.map((good, idx) => {
    const max = merchantMaxQty(good), needed = !!missing[good];
    const qty = needed ? Math.min(max, missing[good]) : Math.ceil(max * (1 + rng()) / 2);
    return {idx, good, qty, price: merchantPrice(good, qty, idx === deal), deal: idx === deal, needed};
  });
}

/** Görevin işi bahçede yapılabiliyor mu (sayaç türüne göre). */
function questPossible(stat, level, placed, grows) {
  const kinds = kindsOf(normalize(placed));
  const makes = set => FARM_RECIPES.some(r => set.has(r.building) && producible(r.id, level, kinds, grows));
  return stat === 'craft' ? makes(MACHINES) : stat === 'animal' ? makes(ANIMAL_BUILDINGS)
    : stat === 'fruit' ? makes(FRUIT_BUILDINGS) : stat !== 'crate' || level >= BALLOON_LEVEL;
}

/** Güne bağlı, belirlenimci seçim: aynı gün ve bahçe hep aynı görevleri verir. */
export function makeDaily(day, level, placed, grows) {
  const pool = DAILY_POOL.filter(q => q.minLevel <= level && questPossible(q.stat, level, placed, grows));
  let seed = 2166136261;
  for (const c of day) seed = Math.imul(seed ^ c.charCodeAt(0), 16777619);
  const rng = () => {
    seed = (seed + 0x6D2B79F5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 2 ** 32;
  };
  return Array.from({length: DAILY_COUNT}, (_, idx) => {
    const [q] = pool.splice(Math.floor(rng() * pool.length), 1);
    return {idx, stat: q.stat, target: dailyTarget(q, level), gold: q.gold};
  });
}

/**
 * Artık yapılamayan görevlerin yerine yenisi; değişen yoksa null. [done]:
 * bugünkü sayaçlar, [coming]: süren işlerden gelecek adet. [locked]: ödülü
 * alınmış görev sıraları.
 */
export function repairDaily(rng, quests, level, placed, {grows, done = {}, coming = {}, locked = new Set()} = {}) {
  let changed = false;
  const out = quests.map(q => ({...q}));
  out.forEach((q, i) => {
    if (locked.has(q.idx) || (done[q.stat] || 0) + (coming[q.stat] || 0) >= q.target ||
      questPossible(q.stat, level, placed, grows)) return;
    const pool = DAILY_POOL.filter(p => p.minLevel <= level && !out.some(o => o.stat === p.stat) &&
      questPossible(p.stat, level, placed, grows));
    // Bugün zaten bitmiş bir iş yerine yapılacak bir iş ver.
    const open = pool.filter(p => (done[p.stat] || 0) < dailyTarget(p, level));
    const next = pick(rng, open.length ? open : pool);
    out[i] = {idx: q.idx, stat: next.stat, target: dailyTarget(next, level), gold: next.gold};
    changed = true;
  });
  return changed ? out : null;
}
