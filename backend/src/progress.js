// Bahçe Seviyesi ve Aşk puanı (Clash of Clans'taki Belediye Binası / XP gibi
// uzun vadeli hedef). Kurallar lib/features/garden/garden_progress.dart ile
// aynıdır; test/progress.test.js eşitliği denetler.
//
// Aşk puanı siparişlerden ve BAHÇEYE KONMUŞ eşyalardan gelir (inventory.placed_uid dolu):
//   taban  = max(1, round(sqrt(fiyat)))
//   puan   = round(taban × çarpan[düzey])       çarpan: 1, 1.6, 2.4, 3.4, 4.6
// Köyden sahiplenilen bedava eşya (free) yalnız yükseltmeyle eklenen kısmı
// verir: puan − taban (1. düzeyde 0). Bedava gelen eşya kendi başına seviye
// atlatmaz, ama ona emek verilince sayılır. Süren yükseltme bitmeden sayılmaz
// (bitmiş düzey kullanılır). Çantadaki eşya puan vermez.
//
// Seviye eşikleri: eşik[L] = round(10 × (L−1)^1.6), L = 1..30.
// Ödül: her seviyeye bir kez 15 + 5×L altın (ikinize ortak, wallet_ledger'da
// ref 'glevel-<L>' tekil olduğu için iki kez verilmez). Seviye 2..30 toplamı
// 2755 altın. Puan düşse bile (eşya çantaya alınırsa) alınan ödül geri alınmaz.
import {LANDS, landBuyBlocker, ownedLands} from './lands.js';
import {batch, istanbulDay} from './wallet.js';

const fail = (message, status = 400) => { throw Object.assign(new Error(message), {status}); };

export const CHARM_LEVEL_MUL = [1, 1.6, 2.4, 3.4, 4.6];
export const GARDEN_MAX_LEVEL = 30;
export const GARDEN_LEVEL_THRESHOLDS = [
  0, 10, 30, 58, 92, 131, 176, 225, 279, 336,
  398, 464, 533, 606, 682, 762, 844, 931, 1020, 1112,
  1207, 1305, 1406, 1509, 1616, 1725, 1836, 1951, 2068, 2187,
];
export const GARDEN_LEVEL_TITLES = [
  'Tohum', 'Filiz', 'Fide', 'Tomurcuk', 'Gonca',
  'Çiçek', 'Papatya Bahçesi', 'Lale Bahçesi', 'Menekşe Köşesi', 'Gül Bahçesi',
  'Leylak Yolu', 'Yasemin Çardağı', 'Sümbül Tarhı', 'Nergis Bahçesi', 'Manolya Avlusu',
  'Kiraz Bahçesi', 'Erguvan Tepesi', 'Lavanta Tarlası', 'Ihlamur Gölgesi', 'Çınar Altı',
  'Bülbül Yuvası', 'Kelebek Bahçesi', 'Ay Işığı Bahçesi', 'Yıldız Bahçesi', 'Sevda Bahçesi',
  'Gönül Bahçesi', 'Cennet Köşesi', 'Masal Bahçesi', 'Sonsuz Bahar', 'Aşk Bahçesi',
];

/** Tek eşyanın aşk puanı (fiyat, tamamlanmış düzey, bedava mı). */
export function charmOf(price, level, free = false) {
  const base = Math.max(1, Math.round(Math.sqrt(Math.max(0, price))));
  const l = Math.min(CHARM_LEVEL_MUL.length, Math.max(1, Math.trunc(level) || 1));
  const full = Math.round(base * CHARM_LEVEL_MUL[l - 1]);
  return free ? full - base : full;
}

/** Puana karşılık gelen bahçe seviyesi (1..30). */
export function gardenLevelFor(charm) {
  let level = 1;
  while (level < GARDEN_MAX_LEVEL && charm >= GARDEN_LEVEL_THRESHOLDS[level]) level++;
  return level;
}

/** [level] seviyesine ulaşmak için gereken toplam puan. */
export const thresholdOf = level => GARDEN_LEVEL_THRESHOLDS[Math.min(GARDEN_MAX_LEVEL, Math.max(1, level)) - 1];

/** [level] seviyesinin tek seferlik altın ödülü (1. seviyede yok). */
export const rewardOf = level => (level >= 2 && level <= GARDEN_MAX_LEVEL ? 15 + 5 * level : 0);

export const titleOf = level => GARDEN_LEVEL_TITLES[Math.min(GARDEN_MAX_LEVEL, Math.max(1, level)) - 1];

const REF_PREFIX = 'glevel-';

// Tek SQLite anlık görüntüsü. Puan hesaplandıktan sonra yerleşim
// değişirse aynı sorgu yazma koşulunda eski kararı geçersiz kılar.
export const placementSQL = `(SELECT json_group_array(json_object(
  'id',id,'kind',kind,'placed_uid',placed_uid,'price',price,'level',level,
  'upgrade_until',upgrade_until,'free',free,'at',at))
  FROM (SELECT * FROM inventory WHERE placed_uid IS NOT NULL ORDER BY id))`;
export const contextSQL = `SELECT xp, ${placementSQL} AS snapshot FROM farm_meta WHERE id=1`;

export function readGarden({xp, snapshot}, now) {
  const placed = JSON.parse(snapshot);
  let charm = xp;
  for (const r of placed) {
    r.completed = r.level - (r.upgrade_until > now ? 1 : 0);
    charm += charmOf(r.price, r.completed, !!r.free);
  }
  return {charm, level: gardenLevelFor(charm), xp, placed, snapshot};
}

export async function gardenContext(env, now = Date.now()) {
  return readGarden(await env.DB.prepare(contextSQL).first(), now);
}

export async function serverCharm(env, now = Date.now()) {
  return (await gardenContext(env, now)).charm;
}

async function claimedLevels(env) {
  const {results} = await env.DB.prepare(
    "SELECT ref FROM wallet_ledger WHERE ref LIKE 'glevel-%'").all();
  return results.map(r => Number(r.ref.slice(REF_PREFIX.length)))
    .filter(n => Number.isSafeInteger(n) && n >= 2 && n <= GARDEN_MAX_LEVEL).sort((a, b) => a - b);
}

const gold = async env =>
  (await env.DB.prepare('SELECT COALESCE(SUM(delta), 0) AS g FROM wallet_ledger').first()).g;

function summary({charm, xp}, claimed) {
  const level = gardenLevelFor(charm);
  const next = level < GARDEN_MAX_LEVEL
    ? {level: level + 1, need: thresholdOf(level + 1), left: thresholdOf(level + 1) - charm,
      reward: rewardOf(level + 1), title: titleOf(level + 1)}
    : null;
  const claimable = [];
  for (let l = 2; l <= level; l++) if (!claimed.includes(l)) claimable.push(l);
  return {charm, farm_xp: xp, level, title: titleOf(level), claimed, claimable, next};
}

/** `/garden/progress` (GET), `/garden/progress/claim` (POST {level}). */
export async function progressRoute(env, player, path, method, data) {
  if (player.id === 0) {
    if (path === '/garden/progress' && method === 'GET') return {...summary({charm: 0, xp: 0}, []), lands: [], garden_push: false};
    if (method === 'POST') fail('Bu bölüm yalnız kayıtlı oyunculara açıktır.', 403);
    fail('Bulunamadı.', 404);
  }
  if (player.id !== 1 && player.id !== 2) fail('Bu bölüm yalnız kayıtlı oyunculara açıktır.', 403);
  if (!player.active) fail('Önce oyuncu adını kaydet.', 403);

  if (path === '/garden/progress' && method === 'GET')
    return {...summary(await gardenContext(env), await claimedLevels(env)), lands: await ownedLands(env.DB), garden_push: !!player.garden_push};

  if (path === '/garden/land/buy' && method === 'POST') {
    const land = LANDS.find(l => l.id === data?.id);
    if (!land) fail('Geçersiz arazi.');
    const db = env.DB, now = Date.now(), garden = await gardenContext(env, now);
    const error = landBuyBlocker(land, {owned: new Set(await ownedLands(db)),
      gardenLevel: garden.level, gold: await gold(env)});
    if (error) fail(error, 409);
    // Komşuluk kalıcı. Değişebilen puan ve bakiye yazma anında da denetlenir.
    const [paid, , , [balance], rows] = await batch(env, [
      db.prepare(`INSERT OR IGNORE INTO wallet_ledger(player,delta,reason,day,at,ref)
        SELECT ?,?,?,?,?,? WHERE NOT EXISTS (SELECT 1 FROM garden_lands WHERE id=?)
        AND (SELECT COALESCE(SUM(delta),0) FROM wallet_ledger)>=?
        AND (SELECT xp FROM farm_meta WHERE id=1)>=? AND ${placementSQL}=? RETURNING id`)
        .bind(player.id, -land.price, 'land:'+land.id, istanbulDay(now), now, 'land-'+land.id,
          land.id, land.price, garden.xp, garden.snapshot),
      db.prepare('INSERT INTO garden_lands(id,bought_at,bought_by) SELECT ?,?,? WHERE changes()=1')
        .bind(land.id, now, String(player.id)),
      db.prepare('UPDATE garden_meta SET rev=rev+1 WHERE id=1 AND changes()=1'),
      db.prepare('SELECT COALESCE(SUM(delta),0) AS gold FROM wallet_ledger'),
      db.prepare('SELECT id FROM garden_lands ORDER BY bought_at,id'),
    ]);
    const lands = rows.map(r => r.id);
    if (!paid.length) fail(landBuyBlocker(land, {owned: new Set(lands), gardenLevel: garden.level,
      gold: balance.gold}) ?? 'Bahçe değişti. Tekrar dene.', 409);
    return {gold: balance.gold, lands};
  }

  if (path === '/garden/progress/claim' && method === 'POST') {
    const level = data && data.level;
    if (!Number.isSafeInteger(level) || level < 2 || level > GARDEN_MAX_LEVEL) fail('Geçersiz seviye.');
    const now = Date.now();
    const garden = await gardenContext(env, now);
    if (garden.level < level) fail('Bu seviyeye henüz ulaşmadınız.', 409);
    const ref = REF_PREFIX + level, reward = rewardOf(level);
    let row = null;
    try {
      row = await env.DB.prepare(`INSERT INTO wallet_ledger(player, delta, reason, day, at, ref)
        SELECT ?, ?, 'reward:glevel', ?, ?, ? WHERE NOT EXISTS (SELECT 1 FROM wallet_ledger WHERE ref = ?)
        AND ${placementSQL} = ? RETURNING delta`)
        .bind(player.id, reward, istanbulDay(now), now, ref, ref, garden.snapshot).first();
    } catch (e) {
      if (!/UNIQUE|constraint/i.test(String(e && e.message))) throw e;
    }
    if (!row && (await gardenContext(env, now)).snapshot !== garden.snapshot)
      fail('Bahçe değişti. Tekrar dene.', 409);
    if (!row) fail('Bu ödül zaten alındı.', 409); // partner az önce aldı
    const claimed = await claimedLevels(env);
    return {...summary(garden, claimed), granted: row.delta, gold: await gold(env)};
  }
  fail('Bulunamadı.', 404);
}
