// ORTAK SÖZLEŞME (sunucu): lib/features/garden/garden_wood.dart ile birebir
// aynı sayılar. Orkestra şefinin dosyası; ajanlar DEĞİŞTİRMEZ. Kurallar ve uç
// noktaların biçimi Dart dosyasında anlatılır.

/** Kesilebilen ağaçlar (tam boy olmalı). */
export const CUT_TREES = new Set(['smallPine', 'birch', 'oak']);

/** tür -> [altın bedeli, aşk puanı, odun] */
export const CUT_SPECS = {
  weeds: [2, 1, 0],
  stones: [4, 2, 0],
  branch: [2, 1, 2],
  molehill: [3, 1, 0],
  mushroomRing: [3, 2, 0],
  rock: [5, 2, 0],
  mushrooms: [3, 1, 0],
  tallGrass: [2, 1, 0],
  reeds: [3, 1, 0],
  bush: [5, 2, 1],
  stump: [4, 2, 3],
  log: [4, 2, 4],
  smallPine: [0, 2, 5],
  birch: [0, 2, 6],
  oak: [0, 3, 9],
};

export const WOOD = 'wood';
/** Ambarda yer kaplamayan ürünler. */
export const NO_ROOM = new Set([WOOD]);

/** Marangoz: [tür, odun, altın, açılış seviyesi, en çok] */
export const WOOD_BUILDS = [
  ['logBench', 8, 10, 1, 6],
  ['squirrelHouse', 10, 20, 2, 3],
  ['campTable', 14, 25, 2, 3],
  ['flowerCart', 16, 40, 3, 3],
  ['pergola', 24, 60, 4, 3],
  ['swingBench', 30, 90, 5, 2],
  ['dovecote', 40, 140, 6, 2],
  ['treeHouse', 60, 250, 7, 1],
];
/** Bir odunun eşya değerindeki payı. Satışta geri dönmez: odun altına çevrilmesin. */
export const WOOD_WORTH = 10;
/** Eşyanın değeri (aşk puanı bundan hesaplanır). */
export const woodPrice = ([, wood, gold]) => gold + WOOD_WORTH * wood;
/** Eşyanın değerindeki odun payı; marangoz işi değilse 0. */
export const woodPart = kind => WOOD_WORTH * (WOOD_BUILDS.find(b => b[0] === kind)?.[1] ?? 0);
