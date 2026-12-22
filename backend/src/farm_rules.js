// ORTAK SÖZLEŞME (sunucu): lib/features/farm/farm_rules.dart ile birebir aynı
// sayılar ve saf işlevler. Orkestra şefinin dosyası; ajanlar DEĞİŞTİRMEZ.
// Açıklamalar Dart dosyasında.

import {FERTILE_MUL, SUNNY_MUL, SUNNY_KINDS} from './lands.js';
import {WOOD} from './wood.js';

const MIN = 60 * 1000;

/** [id, ad, değer] */
export const FARM_GOODS = [
  ['wheat', 'Buğday', 1],
  ['carrot', 'Havuç', 2],
  ['corn', 'Mısır', 3],
  ['tomato', 'Domates', 5],
  ['strawberry', 'Çilek', 8],
  ['pumpkin', 'Balkabağı', 14],
  ['egg', 'Yumurta', 3],
  ['flour', 'Un', 3],
  ['bread', 'Ekmek', 6],
  ['roastedCorn', 'Közde mısır', 9],
  ['carrotCake', 'Havuçlu kek', 16],
  ['tomatoSoup', 'Domates çorbası', 16],
  ['pumpkinPie', 'Balkabağı turtası', 40],
  ['strawberryCake', 'Çilekli pasta', 45],
  ['feed', 'Yem', 2],
  ['apple', 'Elma', 6],
  ['raspberry', 'Ahududu', 9],
  ['milk', 'Süt', 8],
  ['wool', 'Yün', 14],
  ['menemen', 'Menemen', 26],
  ['appleJam', 'Elma reçeli', 24],
  ['berryJam', 'Ahududu reçeli', 34],
  ['butter', 'Tereyağı', 20],
  ['cheese', 'Peynir', 30],
  ['applePie', 'Elmalı turta', 36],
  ['cheesePide', 'Peynirli pide', 55],
  ['scarf', 'Atkı', 38],
  ['sweater', 'Kazak', 75],
  ['butterCookie', 'Tereyağlı kurabiye', 18],
  ['raspberryTart', 'Ahududulu tart', 75],
  ['breakfastPlate', 'Köy kahvaltısı', 108],
  ['cheesecake', 'Çilekli cheesecake', 120],
  ['weddingCake', 'Kat kat aşk pastası', 160],
  ['teddy', 'Örgü ayıcık', 100],
  [WOOD, 'Odun', 4],
];
export const GOOD_VALUE = Object.fromEntries(FARM_GOODS.map(([id, , v]) => [id, v]));

export const CROP_PLOT = 'cropPlot';
/** Kuyruk alan atölyeler; hayvanlar ve meyveler tek işlidir. */
export const MACHINES = new Set(['feedMill', 'windmill', 'firePit', 'stoneOven', 'jamPot', 'dairy', 'loom',
  'pastryTable']);
export const ANIMAL_BUILDINGS = new Set(['chickenCoop', 'cowShed', 'sheepPen']);
export const FRUIT_BUILDINGS = new Set(['appleTree', 'berryBush']);

/** Tarifler; kimlik = output. */
export const FARM_RECIPES = [
  {building: CROP_PLOT, output: 'wheat', out: 3, minutes: 5, unlock: 1, seedGold: 1},
  {building: CROP_PLOT, output: 'carrot', out: 3, minutes: 20, unlock: 1, seedGold: 2},
  {building: CROP_PLOT, output: 'corn', out: 3, minutes: 60, unlock: 2, seedGold: 3},
  {building: CROP_PLOT, output: 'tomato', out: 3, minutes: 120, unlock: 3, seedGold: 5, flowering: true},
  {building: CROP_PLOT, output: 'strawberry', out: 3, minutes: 240, unlock: 4, seedGold: 8, flowering: true},
  {building: CROP_PLOT, output: 'pumpkin', out: 2, minutes: 480, unlock: 6, seedGold: 12, flowering: true},
  {building: 'chickenCoop', output: 'egg', out: 2, minutes: 20, unlock: 2, inputs: {feed: 1}},
  {building: 'cowShed', output: 'milk', out: 2, minutes: 60, unlock: 4, inputs: {feed: 2}},
  {building: 'sheepPen', output: 'wool', out: 2, minutes: 180, unlock: 7, inputs: {feed: 3}},
  {building: 'appleTree', output: 'apple', out: 3, minutes: 180, unlock: 3},
  {building: 'berryBush', output: 'raspberry', out: 3, minutes: 240, unlock: 5},
  {building: 'feedMill', output: 'feed', out: 3, minutes: 5, unlock: 2, inputs: {wheat: 2, corn: 1}},
  {building: 'windmill', output: 'flour', out: 2, minutes: 15, unlock: 1, inputs: {wheat: 3}},
  {building: 'firePit', output: 'roastedCorn', out: 1, minutes: 10, unlock: 2, inputs: {corn: 2}},
  {building: 'firePit', output: 'tomatoSoup', out: 1, minutes: 30, unlock: 3, inputs: {tomato: 2, carrot: 2}},
  {building: 'firePit', output: 'menemen', out: 1, minutes: 25, unlock: 4, inputs: {tomato: 2, egg: 2}},
  {building: 'stoneOven', output: 'bread', out: 1, minutes: 20, unlock: 3, inputs: {wheat: 3}},
  {building: 'stoneOven', output: 'carrotCake', out: 1, minutes: 40, unlock: 3, inputs: {carrot: 3, egg: 1, wheat: 2}},
  {building: 'stoneOven', output: 'strawberryCake', out: 1, minutes: 120, unlock: 4, inputs: {flour: 2, egg: 2, strawberry: 3}},
  {building: 'stoneOven', output: 'pumpkinPie', out: 1, minutes: 90, unlock: 6, inputs: {pumpkin: 1, egg: 2, wheat: 3}},
  {building: 'stoneOven', output: 'applePie', out: 1, minutes: 60, unlock: 5, inputs: {apple: 3, flour: 2, egg: 1}},
  {building: 'stoneOven', output: 'cheesePide', out: 1, minutes: 45, unlock: 7, inputs: {flour: 2, cheese: 1, tomato: 2}},
  {building: 'jamPot', output: 'appleJam', out: 1, minutes: 45, unlock: 4, inputs: {apple: 3}},
  {building: 'jamPot', output: 'berryJam', out: 1, minutes: 60, unlock: 5, inputs: {raspberry: 3}},
  {building: 'dairy', output: 'butter', out: 1, minutes: 20, unlock: 5, inputs: {milk: 2}},
  {building: 'dairy', output: 'cheese', out: 1, minutes: 45, unlock: 6, inputs: {milk: 3}},
  {building: 'loom', output: 'scarf', out: 1, minutes: 90, unlock: 8, inputs: {wool: 2}},
  {building: 'loom', output: 'sweater', out: 1, minutes: 180, unlock: 10, inputs: {wool: 4}},
  {building: 'loom', output: 'teddy', out: 1, minutes: 150, unlock: 9, inputs: {scarf: 1, wool: 3}},
  {building: 'pastryTable', output: 'butterCookie', out: 2, minutes: 30, unlock: 6, inputs: {flour: 2, butter: 1, egg: 1}},
  {building: 'pastryTable', output: 'raspberryTart', out: 1, minutes: 75, unlock: 7, inputs: {flour: 2, butter: 1, berryJam: 1}},
  {building: 'pastryTable', output: 'breakfastPlate', out: 1, minutes: 20, unlock: 8, inputs: {menemen: 1, bread: 1, cheese: 1, appleJam: 1}},
  {building: 'pastryTable', output: 'cheesecake', out: 1, minutes: 100, unlock: 8, inputs: {cheese: 1, butterCookie: 2, strawberry: 3, egg: 2}},
  {building: 'pastryTable', output: 'weddingCake', out: 1, minutes: 180, unlock: 10, inputs: {strawberryCake: 1, butter: 2, berryJam: 1, flour: 2}},
].map(r => ({inputs: {}, seedGold: 0, flowering: false, ...r, id: r.output, isCrop: r.building === CROP_PLOT, isMachine: MACHINES.has(r.building)}));
export const RECIPE_BY_ID = Object.fromEntries(FARM_RECIPES.map(r => [r.id, r]));
/** Aşama derinliği: ham ürün 0, atölye ürünü en derin malzemesi + 1. */
export function goodDepth(good) {
  const r = RECIPE_BY_ID[good];
  return r?.isMachine ? 1 + Math.max(...Object.keys(r.inputs).map(goodDepth)) : 0;
}

export const FARM_BUILDINGS = new Set([CROP_PLOT, ...ANIMAL_BUILDINGS, ...FRUIT_BUILDINGS, ...MACHINES]);
export const recipesOf = building => FARM_RECIPES.filter(r => r.building === building);

export const FARM_KIND_UNLOCK = {[CROP_PLOT]: 1, barn: 1, chickenCoop: 2, stoneOven: 3, feedMill: 2, appleTree: 3,
  jamPot: 4, cowShed: 4, dairy: 5, berryBush: 5, sheepPen: 7, loom: 8, pastryTable: 6};
export function farmKindLimit(kind, gardenLevel) {
  switch (kind) {
    case CROP_PLOT: return Math.min(36, 5 + gardenLevel);
    case 'chickenCoop': case 'cowShed': case 'sheepPen':
    case 'stoneOven': case 'feedMill': case 'jamPot': return 2;
    case 'appleTree': case 'berryBush': return Math.min(8, 2 + Math.trunc(gardenLevel / 4));
    case 'dairy': case 'loom': case 'pastryTable': case 'barn': return 1;
    default: return 1 << 20;
  }
}

export const STORE_BASE = 50;
export const BARN_CAPACITY = [120, 170, 230, 300, 400];
export const storeCapacity = barnLevel => (barnLevel <= 0 ? STORE_BASE : BARN_CAPACITY[Math.min(5, barnLevel) - 1]);

export const WATER_MUL = 0.75;
export const SHED_PER_LEVEL = 0.04;
export const BLESS_PER_LEVEL = 0.01;
export const BUILDING_PER_LEVEL = 0.08;
export const MIN_JOB_MS = MIN;

const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
/** Atölyenin kuyruk boyu (süren ve toplanmayı bekleyen işler dahil). */
export const queueSlots = buildingLevel => 1 + clamp(buildingLevel, 1, 5);
// Dart'ın double.round() (sıfırdan uzağa) ile aynı; değerler hep pozitif.
const round = v => Math.floor(v + 0.5);

export function jobMs(r, {buildingLevel, gardenLevel, shedLevel, watered = false, perk}) {
  let mul = 1 - SHED_PER_LEVEL * clamp(shedLevel, 0, 5);
  mul *= 1 - BLESS_PER_LEVEL * clamp(gardenLevel - 1, 0, 29);
  if (!r.isCrop) mul *= 1 - BUILDING_PER_LEVEL * clamp(buildingLevel - 1, 0, 4);
  if (r.isCrop && (watered || perk === 'creek')) mul *= WATER_MUL;
  if (r.isCrop && perk === 'fertile') mul *= FERTILE_MUL;
  if (perk === 'sunny' && SUNNY_KINDS.has(r.building)) mul *= SUNNY_MUL;
  return Math.max(MIN_JOB_MS, round(r.minutes * MIN * mul));
}
export const wateredReadyAt = (readyAt, now) => (readyAt <= now ? readyAt : now + round((readyAt - now) * WATER_MUL));

export const scarecrowBonus = level => Math.ceil(clamp(level, 1, 5) / 2);
export function jobYield(r, {buildingLevel, nearScarecrow = false, scarecrowLevel = 1, nearApiary = false, perk}) {
  if (r.isMachine) return r.out;
  const base = r.out + Math.trunc(clamp(buildingLevel, 1, 5) / 2);
  if (!r.isCrop) return base + (perk === 'meadow' && ANIMAL_BUILDINGS.has(r.building) ? 1 : 0)
    + (perk === 'orchard' && FRUIT_BUILDINGS.has(r.building) ? 1 : 0);
  return base + (nearScarecrow ? scarecrowBonus(scarecrowLevel) : 0)
    + (nearApiary && r.flowering ? 1 : 0) + (perk === 'blossom' && r.flowering ? 1 : 0);
}
/** Hasatta / toplamada iş başına aşk puanı. */
export const jobXp = r => (r.minutes < 20 ? 0 : 1 + Math.trunc(GOOD_VALUE[r.id] * r.out / 40));
/** Süren işi bitirme bedeli: başlayan her 10 dakika 1 altın. */
export const farmRushCost = leftMs => Math.max(1, Math.ceil(leftMs / (10 * MIN)));

export const FARM_AURAS = {well: [48, 12], scarecrow: [40, 16], apiary: [40, 10]};
export const auraRadius = (kind, level) =>
  (FARM_AURAS[kind] ? FARM_AURAS[kind][0] + FARM_AURAS[kind][1] * (clamp(level, 1, 5) - 1) : 0);

export const orderSlots = gardenLevel => 3 + (gardenLevel >= 5 ? 1 : 0) + (gardenLevel >= 10 ? 1 : 0);
export const ORDER_NEXT_MS = 5 * MIN;
export const ORDER_SKIP_MS = 20 * MIN;
export const FARM_GOLD_DAILY_CAP = 1500;
export const ORDER_MAX_KINDS = 4;
export const ORDER_MAX_QTY = 12;
export const ORDER_STAR_GOLD = 150;
export const ORDER_PUSH_MIN = 6;
export const ORDER_PUSH_CHANCE = 1 / 3;
export const orderDifficulty = (level, plots, buildingLevels) => level + Math.floor(plots / 2) + buildingLevels;
export const orderKinds = d => Math.min(ORDER_MAX_KINDS, 1 + Math.floor(d / 5));
export const orderQty = d => Math.min(ORDER_MAX_QTY, 2 + Math.floor(d / 3));
/** Çeşidin atölye ürünü olma olasılığı (mode: bahçe ayarı). */
export const processedChance = (d, mode = 'balanced') => (mode === 'easy' ? Math.min(0.4, d / 40)
  : mode === 'master' ? Math.min(1, 0.5 + d / 25) : Math.min(0.85, 0.25 + d / 30));
export const orderDepthWeight = (depth, mode) => (mode === 'easy' ? 1 / (1 + depth)
  : mode === 'master' ? (1 + depth) * (1 + depth) : 1 + depth);
/** Özel siparişler: [id, ad, ürünler]. */
export const ORDER_THEMES = [
  ['breakfast', 'Köy kahvaltısı', ['breakfastPlate', 'bread', 'cheese', 'butter', 'appleJam', 'berryJam', 'menemen']],
  ['wedding', 'Nikâh masası', ['weddingCake', 'cheesecake', 'strawberryCake', 'raspberryTart', 'butterCookie']],
  ['canteen', 'Adliye kantini', ['cheesePide', 'tomatoSoup', 'roastedCorn', 'bread', 'butterCookie']],
  ['winter', 'Kış sandığı', ['teddy', 'sweater', 'scarf', 'berryJam', 'appleJam', 'tomatoSoup']],
  ['tea', 'Beş çayı', ['raspberryTart', 'applePie', 'pumpkinPie', 'carrotCake', 'butterCookie']],
];
export const ORDER_THEME_CHANCE = 0.3;
export const ORDER_THEME_MUL = 1.25;
export const orderVolume = (capacity, push) => Math.floor(capacity * (push ? 0.9 : 0.7));
export function orderBatch(d, r, push, roll) {
  const max = Math.ceil(orderQty(d) / (r.isCrop ? 1 : Math.sqrt(GOOD_VALUE[r.id] / 3)));
  return push ? max : max - Math.floor(roll * max / 3);
}
export const orderGold = worth => round(worth * 1.5) + 2 + Math.floor(worth / 100) * 10;
export const orderCharm = worth => 1 + Math.trunc(worth / 25);
export const sellPrice = good => Math.max(1, Math.trunc((GOOD_VALUE[good] || 0) / 2));

// ── Ziyaretçiler ──
/** [id, ad, selam] */
export const VISITORS = [
  ['hakim', 'Hâkim Selma', 'Duruşma arasında uğradım!'],
  ['katip', 'Kâtip Orhan', 'Tutanağa geçsin: çok acıktım.'],
  ['postaci', 'Postacı Rıfat', 'Mektup yok ama iştahım var!'],
  ['teyze', 'Nermin Teyze', 'Kolay gelsin yavrularım.'],
  ['cocuk', 'Minik Ece', 'Bundan biraz alabilir miyim?'],
  ['asci', 'Aşçı Kemal', 'En tazesi sizde diyorlar.'],
  ['ressam', 'Ressam Deniz', 'Bahçeniz tablo gibi!'],
  ['kaptan', 'Kaptan Barış', 'Yola çıkmadan alayım.'],
];
export const visitorSlots = gardenLevel => 1 + (gardenLevel >= 4 ? 1 : 0) + (gardenLevel >= 8 ? 1 : 0);
export const VISITOR_NEXT_MS = 8 * MIN;
export const VISITOR_SKIP_MS = 3 * MIN;
export const VISITOR_STAY_MS = 8 * 60 * MIN;
export const visitorGold = (good, qty) => Math.max(2, round(GOOD_VALUE[good] * qty * 13 / 10));
export const visitorMaxQty = good => clamp(Math.trunc(24 / (GOOD_VALUE[good] + 3)), 1, 6);

// ── Tüccar ──
export const MERCHANT_LEVEL = 3;
export const MERCHANT_OFFERS = 5;
export const MERCHANT_STAY_MS = 3 * 60 * MIN;
export const MERCHANT_AWAY_MIN_MS = 5 * 60 * MIN;
export const MERCHANT_AWAY_MAX_MS = 9 * 60 * MIN;
export const MERCHANT_MAX_DEPTH = 2;
export const merchantMaxQty = good => clamp(Math.trunc(90 / (GOOD_VALUE[good] + 4)), 1, 10);
export const merchantPrice = (good, qty, deal = false) =>
  Math.max(qty * sellPrice(good) + 1, round(GOOD_VALUE[good] * qty * (deal ? 8 : 11) / 10));

// ── Bahçe ayarları (lib/features/farm/farm_settings.dart) ──
/** Alan: izinli değerler; ilk değer varsayılandır. merchant: 1/0. */
export const FARM_SETTINGS = {
  season: ['auto', 'winter', 'spring', 'summer', 'autumn'],
  weather: ['auto', 'clear', 'wet'],
  fruit: ['always', 'season'],
  orders: ['balanced', 'easy', 'master'],
};
export const FRUIT_SEASONS = {apple: ['summer', 'autumn'], raspberry: ['spring', 'summer']};
export const calendarSeason = month => (month === 12 || month <= 2 ? 'winter' : month <= 5 ? 'spring'
  : month <= 8 ? 'summer' : 'autumn');
/** Meyve kuralı 'season' iken [good] bu mevsimde yetişir mi. */
export const fruitGrows = (good, fruit, season) =>
  fruit !== 'season' || !FRUIT_SEASONS[good] || FRUIT_SEASONS[good].includes(season);

// ── Balon ──
export const BALLOON_LEVEL = 5;
export const BALLOON_CRATES = 6;
export const BALLOON_STAY_MS = 14 * 60 * MIN;
export const BALLOON_AWAY_MS = 6 * 60 * MIN;
export const crateGold = worth => round(worth * 1.6) + 3;
export const crateCharm = worth => 2 + Math.trunc(worth / 25);
export const balloonBonusGold = gardenLevel => 40 + 10 * gardenLevel;
export const balloonBonusCharm = gardenLevel => 5 + Math.trunc(gardenLevel / 2);

// ── Görev defteri ──
/** Sırayla açılan dosyalar: sayaç (stat, target) ya da yerleşik yapı (own). */
export const STORY_STEPS = [
  {text: '4 tarlaya tohum ek', gold: 10, stat: 'plant', target: 4},
  {text: '3 tarlayı sula', gold: 10, stat: 'water', target: 3},
  {text: '12 ekin hasat et', gold: 15, stat: 'harvest', target: 12},
  {text: 'Bir sipariş teslim et', gold: 20, stat: 'order', target: 1},
  {text: 'Bir ziyaretçiyi uğurla', gold: 20, stat: 'visitor', target: 1},
  {text: 'Bahçeye yem değirmeni koy', gold: 30, own: 'feedMill'},
  {text: '6 yem üret', gold: 15, stat: 'good:feed', target: 6},
  {text: 'Bahçeye kümes koy', gold: 40, own: 'chickenCoop'},
  {text: '6 yumurta topla', gold: 20, stat: 'good:egg', target: 6},
  {text: 'Bahçeye taş fırın koy', gold: 50, own: 'stoneOven'},
  {text: '3 ekmek pişir', gold: 25, stat: 'good:bread', target: 3},
  {text: 'Elma ağacı dik', gold: 25, own: 'appleTree'},
  {text: 'Reçel ocağı kur', gold: 50, own: 'jamPot'},
  {text: '2 elma reçeli yap', gold: 30, stat: 'good:appleJam', target: 2},
  {text: 'Bahçeye ahır koy', gold: 60, own: 'cowShed'},
  {text: '8 süt topla', gold: 30, stat: 'good:milk', target: 8},
  {text: 'Mandırayı kur', gold: 70, own: 'dairy'},
  {text: '3 balon sandığı doldur', gold: 50, stat: 'crate', target: 3},
  {text: '2 peynir yap', gold: 40, stat: 'good:cheese', target: 2},
  {text: 'Bahçeye koyun ağılı koy', gold: 80, own: 'sheepPen'},
  {text: 'Dokuma tezgâhını kur', gold: 90, own: 'loom'},
  {text: 'Bir atkı doku', gold: 100, stat: 'good:scarf', target: 1},
  {text: 'Tüccardan bir şey al', gold: 40, stat: 'merchant', target: 1},
  {text: 'Pasta tezgâhını kur', gold: 100, own: 'pastryTable'},
  {text: '4 tereyağlı kurabiye yap', gold: 60, stat: 'good:butterCookie', target: 4},
  {text: 'Kat kat aşk pastası yap', gold: 200, stat: 'good:weddingCake', target: 1},
  {text: '15 odun topla', gold: 50, stat: 'good:wood', target: 15},
  {text: 'Marangozda bir şey yap', gold: 80, stat: 'build', target: 1},
];
/** Günlük havuz: hedef = target + floor(perLevel × seviye). */
export const DAILY_POOL = [
  {stat: 'harvest', text: '{n} ekin hasat edin', target: 12, perLevel: 2, gold: 15, minLevel: 1},
  {stat: 'plant', text: '{n} tarlaya tohum ekin', target: 5, perLevel: 1, gold: 12, minLevel: 1},
  {stat: 'water', text: '{n} tarla sulayın', target: 3, perLevel: 0.5, gold: 12, minLevel: 1},
  {stat: 'order', text: '{n} sipariş teslim edin', target: 2, perLevel: 0.25, gold: 25, minLevel: 1},
  {stat: 'visitor', text: '{n} ziyaretçi uğurlayın', target: 2, perLevel: 0.25, gold: 20, minLevel: 1},
  {stat: 'craft', text: '{n} ürün üretin', target: 3, perLevel: 0.5, gold: 20, minLevel: 2},
  {stat: 'animal', text: '{n} hayvan ürünü toplayın', target: 4, perLevel: 0.5, gold: 18, minLevel: 3},
  {stat: 'fruit', text: '{n} meyve toplayın', target: 3, perLevel: 0.5, gold: 18, minLevel: 4},
  {stat: 'crate', text: '{n} balon sandığı doldurun', target: 2, perLevel: 0, gold: 30, minLevel: 6},
];
export const dailyTarget = (quest, gardenLevel) => quest.target + Math.floor(quest.perLevel * gardenLevel);
export const DAILY_COUNT = 3;
export const dailyChestGold = gardenLevel => 30 + 3 * gardenLevel;
export const BADGE_GOLD = [25, 75, 200];
export const BADGES = [
  {id: 'harvest', stat: 'harvest', label: 'Bereketli eller', tiers: [100, 1000, 5000]},
  {id: 'water', stat: 'water', label: 'Yağmur dostu', tiers: [25, 200, 1000]},
  {id: 'animal', stat: 'animal', label: 'Hayvan sever', tiers: [30, 300, 1500]},
  {id: 'fruit', stat: 'fruit', label: 'Meyve bahçıvanı', tiers: [30, 300, 1500]},
  {id: 'craft', stat: 'craft', label: 'Usta eller', tiers: [30, 300, 1500]},
  {id: 'order', stat: 'order', label: 'Sözünün eri', tiers: [10, 100, 500]},
  {id: 'visitor', stat: 'visitor', label: 'Gönül kapısı', tiers: [10, 100, 500]},
  {id: 'balloon', stat: 'balloon', label: 'Bulutların üstünde', tiers: [1, 10, 50]},
  {id: 'bread', stat: 'good:bread', label: 'Mis gibi ekmek', tiers: [10, 75, 300]},
  {id: 'cheese', stat: 'good:cheese', label: 'Peynir ustası', tiers: [5, 50, 200]},
  {id: 'merchant', stat: 'merchant', label: 'Sıkı pazarlıkçı', tiers: [5, 40, 150]},
  {id: 'cake', stat: 'good:weddingCake', label: 'Pasta sanatçısı', tiers: [1, 10, 50]},
  {id: 'clear', stat: 'clear', label: 'Tertemiz bahçe', tiers: [5, 30, 120]},
  {id: 'wood', stat: 'good:wood', label: 'Usta oduncu', tiers: [25, 150, 600]},
];
