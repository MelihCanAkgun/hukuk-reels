// Çiftliğin istekleri: sipariş, ziyaretçi, balon sandığı ve günlük görevler.
// Saf işlevler; rastgelelik dışarıdan gelir. Yalnız üretilebilen ya da
// ambarda duran ürün istenir.
import {FARM_RECIPES, FARM_BUILDINGS, RECIPE_BY_ID, GOOD_VALUE, MACHINES, ANIMAL_BUILDINGS, FRUIT_BUILDINGS,
  storeCapacity, orderDifficulty, orderKinds, orderBatch, processedChance, orderVolume, orderGold, orderCharm,
  ORDER_PUSH_MIN, ORDER_PUSH_CHANCE, VISITORS, visitorGold, visitorMaxQty, VISITOR_STAY_MS,
  BALLOON_CRATES, crateGold, crateCharm, DAILY_POOL, DAILY_COUNT, dailyTarget} from './farm_rules.js';

const pick = (rng, list) => list[Math.floor(rng() * list.length)];

/** Seviyesi ve (ara malzemeleri dahil) bütün yapıları tamam mı. */
export function producible(id, level, kinds) {
  const r = RECIPE_BY_ID[id];
  return r.unlock <= level && (r.isCrop || kinds.has(r.building)) &&
    Object.keys(r.inputs).every(input => producible(input, level, kinds));
}

/** İstenebilecek tarifler ve en çok adetleri. Yem ara üründür, istenmez. */
function askable(level, kinds, stock = {}) {
  return FARM_RECIPES.filter(r => r.id !== 'feed').flatMap(r => {
    const max = producible(r.id, level, kinds) ? Infinity : stock[r.id] || 0;
    return max > 0 ? [{r, max}] : [];
  });
}
/** Mümkünse avoid dışından; başka seçenek yoksa hepsi. */
function fresh(pool, avoid) {
  const rest = pool.filter(({r}) => !avoid.includes(r.id));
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

export function makeOrder(rng, level, placed, {stock, avoid = []} = {}) {
  const rows = normalize(placed);
  const d = difficulty(level, rows);
  const push = d >= ORDER_PUSH_MIN && rng() < ORDER_PUSH_CHANCE;
  let pool = askable(level, kindsOf(rows), stock);
  const barn = rows.reduce((n, r) => r.kind === 'barn' ? Math.max(n, r.completed) : n, 0);
  const count = Math.min(orderKinds(d), pool.length);
  const items = {};
  let worth = 0, room = orderVolume(storeCapacity(barn), push);
  for (let i = 0; i < count; i++) {
    const processed = rng() < processedChance(d);
    const options = fresh(pool, avoid);
    const preferred = options.filter(({r}) => r.isCrop !== processed);
    const {r, max} = pick(rng, preferred.length ? preferred : options);
    pool = pool.filter(o => o.r !== r);
    // Uzun tarifleri küçük partilerle iste, kalan çeşitlere de yer bırak.
    const qty = Math.min(max, Math.floor(room / (count - i)), orderBatch(d, r, push, rng()));
    items[r.id] = qty;
    room -= qty;
    worth += qty * GOOD_VALUE[r.id];
  }
  return {items, gold: orderGold(worth), charm: orderCharm(worth)};
}

/** [present]: bahçedeki öteki ziyaretçiler ve yuvanın bir önceki ziyaretçisi. */
export function makeVisitor(rng, level, placed, {stock, present = [], now}) {
  const pool = level <= 1 ? askable(1, new Set()) : askable(level, kindsOf(normalize(placed)), stock);
  const {r, max} = pick(rng, fresh(pool, present.map(v => v.good)));
  const people = VISITORS.map(([id]) => id).filter(id => !present.some(v => v.who === id));
  const qty = Math.min(max, 1 + Math.floor(rng() * visitorMaxQty(r.id)));
  return {who: pick(rng, people), good: r.id, qty, gold: visitorGold(r.id, qty),
    charm: orderCharm(qty * GOOD_VALUE[r.id]), at: now, until: now + VISITOR_STAY_MS};
}

/** Önce hepsi farklı ve önceki seferden değişik; ürün azsa sırayla tekrar eder. */
export function makeCrates(rng, level, placed, {stock, avoid = []} = {}) {
  const rows = normalize(placed), d = difficulty(level, rows);
  const pool = askable(level, kindsOf(rows), stock)
    .map(o => ({...o, order: rng() + (avoid.includes(o.r.id) ? 1 : 0)})).sort((a, b) => a.order - b.order);
  return Array.from({length: BALLOON_CRATES}, (_, idx) => {
    const {r, max} = pool[idx % pool.length];
    const qty = Math.min(max, orderBatch(d, r, false, rng())), worth = qty * GOOD_VALUE[r.id];
    return {idx, good: r.id, qty, gold: crateGold(worth), charm: crateCharm(worth)};
  });
}

/** Güne bağlı, belirlenimci seçim: aynı gün ve bahçe hep aynı görevleri verir. */
export function makeDaily(day, level, placed) {
  const kinds = kindsOf(normalize(placed));
  const any = set => [...set].some(kind => kinds.has(kind));
  const possible = {craft: any(MACHINES), animal: any(ANIMAL_BUILDINGS), fruit: any(FRUIT_BUILDINGS)};
  const pool = DAILY_POOL.filter(q => q.minLevel <= level && possible[q.stat] !== false);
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
