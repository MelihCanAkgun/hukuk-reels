// garden_lands.dart ile aynı koordinatlar ve kurallar.
export const BASE_W = 464, COL_W = 160, ROW1 = 160, ROW2 = 320;
export const WORLD_W = BASE_W + 2 * COL_W;
export const FERTILE_MUL = 0.8, SUNNY_MUL = 0.85, COLLECTOR_BONUS_PCT = 25;
export const SUNNY_KINDS = new Set(['chickenCoop', 'cowShed', 'sheepPen', 'feedMill', 'windmill',
  'firePit', 'stoneOven', 'jamPot', 'dairy', 'loom', 'pastryTable']);
export const ORCHARD_KINDS = new Set(['fruitTree', 'cherry']);
export const BLOSSOM_KINDS = new Set(['apiary', 'hiveTree']);

export const LANDS = [
  ['meadow', 'Geniş Çayır', 0, 0, 400, 2],
  ['fertile', 'Verimli Ova', 0, 1, 700, 3],
  ['creek', 'Dere Kenarı', 0, 2, 1000, 4],
  ['sunny', 'Güneşli Tepe', 1, 0, 1400, 5],
  ['orchard', 'Meyve Bahçesi', 1, 1, 1800, 6],
  ['blossom', 'Çiçekli Yamaç', 1, 2, 2500, 8],
].map(([id, label, col, row, price, minLevel]) => ({id, label, perk: id, col, row, price, minLevel}));

export function landAt(x, y) {
  if (x < BASE_W || x >= WORLD_W || y < 0) return null;
  const col = Math.floor((x - BASE_W) / COL_W), row = y < ROW1 ? 0 : y < ROW2 ? 1 : 2;
  return LANDS.find(l => l.col === col && l.row === row) ?? null;
}

export function landBuyBlocker(land, {owned, gardenLevel, gold}) {
  if (owned.has(land.id)) return 'Bu arazi zaten sizin.';
  if (gardenLevel < land.minLevel) return `Bahçe seviyesi ${land.minLevel} olmalı.`;
  const need = land.col && LANDS.find(l => !l.col && l.row === land.row);
  if (need && !owned.has(need.id)) return `Önce ${need.label} alınmalı.`;
  return gold < land.price ? 'Altın yetmiyor.' : null;
}

export async function ownedLands(db) {
  return (await db.prepare('SELECT id FROM garden_lands ORDER BY bought_at,id').all()).results.map(r => r.id);
}

export async function checkLand(db, x, y) {
  const land = landAt(x, y);
  if (land && !await db.prepare('SELECT id FROM garden_lands WHERE id=?').bind(land.id).first())
    throw Object.assign(new Error('Önce bu araziyi alın.'), {status: 409});
}

// Köyün tüm varsayılan konumları eski sınır içinde. Taşınmamış eşya
// avantaj almaz. Yazma anında aynı konumu SQL ile tekrar doğrula.
export const positionSQL = '(SELECT json_array(x,y) FROM garden_moves WHERE uid=?)';
export async function itemLand(db, uid) {
  const {position} = await db.prepare(`SELECT ${positionSQL} AS position`).bind(uid).first();
  const land = position && landAt(...JSON.parse(position));
  const owned = land && await db.prepare('SELECT id FROM garden_lands WHERE id=?').bind(land.id).first();
  return {position, perk: owned ? land.perk : null};
}

export function collectorMul(kind, perk) {
  return (perk === 'orchard' && ORCHARD_KINDS.has(kind)) || (perk === 'blossom' && BLOSSOM_KINDS.has(kind))
    ? 1 + COLLECTOR_BONUS_PCT / 100 : 1;
}
