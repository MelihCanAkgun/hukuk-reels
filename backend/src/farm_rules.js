// ORTAK SÖZLEŞME (sunucu): lib/features/farm/farm_rules.dart ile birebir aynı
// sayılar ve saf işlevler. Orkestra şefinin dosyası; ajanlar DEĞİŞTİRMEZ.
// Açıklamalar Dart dosyasında.

import {FERTILE_MUL, SUNNY_MUL, SUNNY_KINDS} from './lands.js';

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
];
export const GOOD_VALUE = Object.fromEntries(FARM_GOODS.map(([id, , v]) => [id, v]));

export const CROP_PLOT = 'cropPlot';

/** Tarifler; kimlik = output. */
export const FARM_RECIPES = [
  {building: CROP_PLOT, output: 'wheat', out: 3, minutes: 5, unlock: 1, seedGold: 1},
  {building: CROP_PLOT, output: 'carrot', out: 3, minutes: 20, unlock: 1, seedGold: 2},
  {building: CROP_PLOT, output: 'corn', out: 3, minutes: 60, unlock: 2, seedGold: 3},
  {building: CROP_PLOT, output: 'tomato', out: 3, minutes: 120, unlock: 3, seedGold: 5, flowering: true},
  {building: CROP_PLOT, output: 'strawberry', out: 3, minutes: 240, unlock: 4, seedGold: 8, flowering: true},
  {building: CROP_PLOT, output: 'pumpkin', out: 2, minutes: 480, unlock: 6, seedGold: 12, flowering: true},
  {building: 'chickenCoop', output: 'egg', out: 2, minutes: 30, unlock: 2, inputs: {wheat: 2}},
  {building: 'windmill', output: 'flour', out: 2, minutes: 15, unlock: 1, inputs: {wheat: 3}},
  {building: 'firePit', output: 'roastedCorn', out: 1, minutes: 10, unlock: 2, inputs: {corn: 2}},
  {building: 'firePit', output: 'tomatoSoup', out: 1, minutes: 30, unlock: 3, inputs: {tomato: 2, carrot: 2}},
  {building: 'stoneOven', output: 'bread', out: 1, minutes: 20, unlock: 3, inputs: {wheat: 3}},
  {building: 'stoneOven', output: 'carrotCake', out: 1, minutes: 40, unlock: 3, inputs: {carrot: 3, egg: 1, wheat: 2}},
  {building: 'stoneOven', output: 'strawberryCake', out: 1, minutes: 120, unlock: 4, inputs: {flour: 2, egg: 2, strawberry: 3}},
  {building: 'stoneOven', output: 'pumpkinPie', out: 1, minutes: 90, unlock: 6, inputs: {pumpkin: 1, egg: 2, wheat: 3}},
].map(r => ({inputs: {}, seedGold: 0, flowering: false, ...r, id: r.output, isCrop: r.building === CROP_PLOT}));
export const RECIPE_BY_ID = Object.fromEntries(FARM_RECIPES.map(r => [r.id, r]));

export const FARM_BUILDINGS = new Set([CROP_PLOT, 'chickenCoop', 'windmill', 'firePit', 'stoneOven']);
export const recipesOf = building => FARM_RECIPES.filter(r => r.building === building);

export const FARM_KIND_UNLOCK = {[CROP_PLOT]: 1, barn: 1, chickenCoop: 2, stoneOven: 3};
export function farmKindLimit(kind, gardenLevel) {
  if (kind === CROP_PLOT) return Math.min(16, 4 + Math.trunc((gardenLevel - 1) / 2));
  if (kind === 'chickenCoop' || kind === 'stoneOven') return 2;
  if (kind === 'barn') return 1;
  return 1 << 20;
}

export const STORE_BASE = 40;
export const BARN_CAPACITY = [90, 130, 180, 240, 320];
export const storeCapacity = barnLevel => (barnLevel <= 0 ? STORE_BASE : BARN_CAPACITY[Math.min(5, barnLevel) - 1]);

export const WATER_MUL = 0.75;
export const SHED_PER_LEVEL = 0.04;
export const BLESS_PER_LEVEL = 0.01;
export const BUILDING_PER_LEVEL = 0.08;
export const MIN_JOB_MS = MIN;

const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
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
  if (!r.isCrop) return r.out + (perk === 'meadow' && r.building === 'chickenCoop' ? 1 : 0);
  return r.out + Math.trunc(clamp(buildingLevel, 1, 5) / 2) + (nearScarecrow ? scarecrowBonus(scarecrowLevel) : 0)
    + (nearApiary && r.flowering ? 1 : 0) + (perk === 'blossom' && r.flowering ? 1 : 0);
}

export const FARM_AURAS = {well: [48, 12], scarecrow: [40, 16], apiary: [40, 10]};
export const auraRadius = (kind, level) =>
  (FARM_AURAS[kind] ? FARM_AURAS[kind][0] + FARM_AURAS[kind][1] * (clamp(level, 1, 5) - 1) : 0);

export const orderSlots = gardenLevel => 3 + (gardenLevel >= 5 ? 1 : 0) + (gardenLevel >= 10 ? 1 : 0);
export const ORDER_NEXT_MS = 5 * MIN;
export const ORDER_SKIP_MS = 20 * MIN;
export const FARM_GOLD_DAILY_CAP = 1000;
export const ORDER_MAX_KINDS = 4;
export const ORDER_MAX_QTY = 12;
export const ORDER_STAR_GOLD = 150;
export const ORDER_PUSH_MIN = 6;
export const ORDER_PUSH_CHANCE = 1 / 3;
export const orderDifficulty = (level, plots, buildingLevels) => level + Math.floor(plots / 2) + buildingLevels;
export const orderKinds = d => Math.min(ORDER_MAX_KINDS, 1 + Math.floor(d / 5));
export const orderQty = d => Math.min(ORDER_MAX_QTY, 2 + Math.floor(d / 3));
export const processedChance = d => Math.min(0.8, d / 30);
export const orderVolume = (capacity, push) => Math.floor(capacity * (push ? 0.9 : 0.7));
export function orderBatch(d, r, push, roll) {
  const max = Math.ceil(orderQty(d) / (r.isCrop ? 1 : Math.sqrt(GOOD_VALUE[r.id] / 3)));
  return push ? max : max - Math.floor(roll * max / 3);
}
export const orderGold = worth => round(worth * 1.5) + 2 + Math.floor(worth / 100) * 10;
export const orderCharm = worth => 1 + Math.trunc(worth / 25);
export const sellPrice = good => Math.max(1, Math.trunc((GOOD_VALUE[good] || 0) / 2));
