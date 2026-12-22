// Ortak Aşk Bahçesi yerleşimi: iki oyuncunun eşya taşımaları.
// Eşya başına son yazan kazanır (at: ms, epoch); sıfırlama (reset_at)
// öncesindeki eski taşımalar yok sayılır. Ucuz yoklama için tek satırlık
// sürüm numarası (rev) tutulur.

import {checkLand, landAt, collectorMul} from './lands.js';
import {VILLAGE_ITEMS} from './village.js';
import {batch, listPlants, waterPlant, SHOP_ITEMS} from './wallet.js';
import {cut} from './cut.js';
import {listObstacles, spawnObstacle, clearObstacle} from './obstacles.js';

const UID_RE = /^[a-z0-9-]{1,48}$/;
const COORD_MIN = -64;
const COORD_MAX = 4096;
const FUTURE_SKEW_MS = 5 * 60 * 1000;

const fail = (message, status = 400) => { throw Object.assign(new Error(message), {status}); };
const validCoord = v => Number.isSafeInteger(v) && v >= COORD_MIN && v <= COORD_MAX;

async function readMeta(env) {
  return (await env.DB.prepare('SELECT rev, reset_at FROM garden_meta WHERE id = 1').first()) || {rev: 0, reset_at: 0};
}

async function ensureMeta(env) {
  const row = await env.DB.prepare('SELECT rev, reset_at FROM garden_meta WHERE id = 1').first();
  if (row) return row;
  await env.DB.prepare('INSERT OR IGNORE INTO garden_meta(id, rev, reset_at) VALUES (1, 0, 0)').run();
  return readMeta(env);
}

/** `/garden` (GET), `/garden/move` ve `/garden/reset` (POST). */
export async function gardenRoute(env, player, url, method, data) {
  const path = url.pathname;
  if (player.id === 0) {
    if (path === '/garden' && method === 'GET') return {rev: 0, reset_at: 0, moves: []};
    if (method === 'POST') fail('Bu bölüm yalnız kayıtlı oyunculara açıktır.', 403);
    fail('Bulunamadı.', 404);
  }
  if (player.id !== 1 && player.id !== 2) fail('Bu bölüm yalnız kayıtlı oyunculara açıktır.', 403);
  if (!player.active) fail('Önce oyuncu adını kaydet.', 403);

  if (path === '/garden' && method === 'GET') {
    const meta = await readMeta(env);
    const rawRev = url.searchParams.get('rev');
    if (rawRev !== null && /^\d+$/.test(rawRev)) {
      const clientRev = Number(rawRev);
      if (Number.isSafeInteger(clientRev) && clientRev === meta.rev) {
        return {rev: meta.rev, same: true};
      }
    }
    const {results: moves} = await env.DB.prepare(
      'SELECT uid, x, y, at, by_player AS by, kind, variant, dir FROM garden_moves WHERE at > ? ORDER BY uid')
      .bind(meta.reset_at).all();
    // Yalnız market eşyaları kind/variant taşır; köy eşyalarının biçimi değişmez.
    for (const m of moves) if (m.dir == null) delete m.dir;
    for (const m of moves) if (m.kind === null) { delete m.kind; delete m.variant; }
    const plants = await listPlants(env);
    const obstacles = await listObstacles(env);
    const {results: ad} = await env.DB.prepare('SELECT uid FROM garden_adopted ORDER BY uid').all();
    return {rev: meta.rev, reset_at: meta.reset_at, moves, ...(plants.length ? {plants} : {}),
      ...(obstacles.length ? {obstacles} : {}), ...(ad.length ? {adopted: ad.map(r => r.uid)} : {})};
  }

  if (path === '/garden/move' && method === 'POST') {
    if (!data || typeof data !== 'object' || Array.isArray(data)) fail('Geçersiz istek.');
    const {uid, x, y, at, dir} = data;
    if (dir !== undefined && (!Number.isInteger(dir) || dir < 0 || dir > 3)) fail('Geçersiz yön.');
    if (typeof uid !== 'string' || !UID_RE.test(uid)) fail('Geçersiz eşya kimliği.');
    if (!validCoord(x) || !validCoord(y)) fail('Geçersiz konum.');
    const now = Date.now();
    if (!Number.isSafeInteger(at) || at <= 0 || at > now + FUTURE_SKEW_MS) fail('Geçersiz zaman damgası.');

    const meta = await ensureMeta(env);
    // Çantaya alınmış (satırı silinmiş) market eşyasının gecikmiş taşıması onu geri getirmesin.
    if (at <= meta.reset_at) return {rev: meta.rev, applied: false};

    await checkLand(env.DB, x, y);
    // Atomik LWW: yalnızca at > reset_at ve (yoksa ya da at > eski at) yazar.
    const move = env.DB.prepare(`INSERT INTO garden_moves(uid, x, y, at, by_player, dir)
      SELECT ?, ?, ?, ?, ?, ?
      WHERE ? > (SELECT reset_at FROM garden_meta WHERE id = 1)
      AND (? = 0 OR EXISTS (SELECT 1 FROM garden_moves WHERE uid = ?))
      ON CONFLICT(uid) DO UPDATE SET
        x = excluded.x, y = excluded.y, at = excluded.at, by_player = excluded.by_player,
        dir = COALESCE(excluded.dir, garden_moves.dir)
      WHERE excluded.at > garden_moves.at
      RETURNING uid`)
      .bind(uid, x, y, at, player.id, dir ?? null, at, uid.startsWith('shop-') ? 1 : 0, uid);
    const revision = () => env.DB.prepare('UPDATE garden_meta SET rev=rev+1 WHERE id=1 AND changes()=1 RETURNING rev');
    const writes = [move, revision()];
    // Köydeki toplayıcı ilk kez uygun araziye taşındığında birikime
    // başlar. Kimliği sahiplenilene kadar aynı kalır.
    const village = Object.hasOwn(VILLAGE_ITEMS, uid) && VILLAGE_ITEMS[uid];
    if (village && collectorMul(village[0], landAt(x,y)?.perk) > 1) {
      const [kind, variant] = village;
      const price = SHOP_ITEMS.find(item => item[0] === kind)?.[1] ?? 0;
      writes.push(env.DB.prepare(`INSERT OR IGNORE INTO inventory(kind,variant,price,bought_by,at,placed_uid,collected_at,free)
        SELECT ?,?,?,?,?,uid,?,1 FROM garden_moves WHERE uid=? AND changes()=1
        AND NOT EXISTS (SELECT 1 FROM garden_adopted WHERE uid=?)`)
        .bind(kind, variant, price, player.id, now, now, uid, uid));
      // Yeni envanter satırı ayrı bir değişiklik. Taşıyan oyuncunun
      // GardenSync'i de kendi hareketi dışında kalan bu kaydı çeksin.
      writes.push(revision());
    }
    const [, [next], , [inventoryRev] = []] = await batch(env, writes);
    if (!next) return {rev: (await readMeta(env)).rev, applied: false};
    return {rev: inventoryRev?.rev ?? next.rev, applied: true};
  }

  if (path === '/garden/reset' && method === 'POST') {
    await ensureMeta(env);
    const now = Date.now();
    // Hepsi tek işlemde; sürüm en son artar ki araya giren bir okuma yarım
    // sıfırlanmış bahçeyi yeni sürümle önbelleğe almasın.
    const out = await batch(env, [
      env.DB.prepare('DELETE FROM garden_moves'),
      env.DB.prepare('UPDATE garden_obstacles SET cleared_at = ? WHERE cleared_at IS NULL').bind(now),
      // Köy kopyası başlangıç noktasına döner, ikinci bir çanta eşyası üretme.
      env.DB.prepare(`DELETE FROM inventory WHERE free=1 AND level=1 AND placed_uid NOT LIKE 'shop-%'
        AND kind IN ('apiary','hiveTree','cherry','fruitTree')`),
      // Bahçedeki market eşyaları çantaya döner (satın alınanlar kaybolmaz).
      env.DB.prepare('UPDATE inventory SET placed_uid = NULL WHERE placed_uid IS NOT NULL'),
      env.DB.prepare('UPDATE garden_meta SET reset_at = ?, rev = rev + 1 WHERE id = 1 RETURNING rev, reset_at')
        .bind(now),
    ]);
    const next = out[4][0];
    return {rev: next.rev, reset_at: next.reset_at};
  }

  if (path === '/garden/water' && method === 'POST') return waterPlant(env, player, data);
  if (path === '/garden/cut' && method === 'POST') return cut(env, player, data);
  if (path === '/garden/obstacle/spawn' && method === 'POST') return spawnObstacle(env, player, data);
  if (path === '/garden/obstacle/clear' && method === 'POST') return clearObstacle(env, player, data);

  fail('Bulunamadı.', 404);
}
