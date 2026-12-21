// Aşk Bahçesi engelleri (Clash of Clans'taki ağaç ve taşlar gibi): boş
// yerlerde ara sıra ot, taş, dal, köstebek yuvası, mantar halkası çıkar;
// temizleyen ortak kumbaraya biraz altın kazandırır. Yeri istemci seçer
// (bahçe yerleşimini o bilir); sunucu sıklığı ve sayıyı sınırlar.

import {checkLand, WORLD_W} from './lands.js';
import {batch, bumpRev, istanbulDay} from './wallet.js';

/** tür -> temizleme ödülü (istemcideki kObstacleRewards ile aynı). */
export const OBSTACLE_REWARD = {weeds: 2, stones: 4, branch: 3, molehill: 3, mushroomRing: 5};
export const OBSTACLE_VARIANTS = 3;
/** Bahçede aynı anda en çok bu kadar engel. */
export const OBSTACLE_MAX = 5;
/** İki engel arasında en az bu kadar süre (ikiniz ortak). */
export const OBSTACLE_EVERY_MS = 6 * 3600 * 1000;

const fail = (message, status = 400) => { throw Object.assign(new Error(message), {status}); };
// Köyün yüksekliği hediye sırasıyla uzar.
const validCoord = (v, max) => Number.isSafeInteger(v) && v >= 0 && v <= max;

export async function listObstacles(env) {
  const {results} = await env.DB.prepare(
    'SELECT id, kind, variant, x, y FROM garden_obstacles WHERE cleared_at IS NULL ORDER BY id').all();
  return results;
}

export async function spawnObstacle(env, player, data) {
  const {kind, variant, x, y} = data || {};
  if (!Object.hasOwn(OBSTACLE_REWARD, kind)) fail('Geçersiz engel.');
  if (!Number.isSafeInteger(variant) || variant < 0 || variant >= OBSTACLE_VARIANTS) fail('Geçersiz engel.');
  if (!validCoord(x, WORLD_W - 1) || !validCoord(y, 4096)) fail('Geçersiz konum.');
  await checkLand(env.DB, x, y);
  const now = Date.now();
  const row = await env.DB.prepare(`INSERT INTO garden_obstacles(kind, variant, x, y, spawned_at)
    SELECT ?1, ?2, ?3, ?4, ?5
    WHERE (SELECT COUNT(*) FROM garden_obstacles WHERE cleared_at IS NULL) < ?6
    AND COALESCE((SELECT MAX(spawned_at) FROM garden_obstacles), 0) <= ?5 - ?7
    RETURNING id, kind, variant, x, y`)
    .bind(kind, variant, x, y, now, OBSTACLE_MAX, OBSTACLE_EVERY_MS).first();
  if (!row) fail('Şimdilik yeni engel yok.', 409);
  await bumpRev(env);
  return row;
}

export async function clearObstacle(env, player, data) {
  const id = data && data.id;
  if (!Number.isSafeInteger(id)) fail('Geçersiz engel.');
  const row = await env.DB.prepare('SELECT kind, cleared_at FROM garden_obstacles WHERE id = ?').bind(id).first();
  if (!row) fail('Engel bulunamadı.', 404);
  if (row.cleared_at) fail('Bu engel zaten temizlendi.', 409);
  const now = Date.now(), reward = OBSTACLE_REWARD[row.kind] || 1;
  const [upd, led] = await batch(env, [
    env.DB.prepare(`UPDATE garden_obstacles SET cleared_at = ?, cleared_by = ?
      WHERE id = ? AND cleared_at IS NULL RETURNING id`).bind(now, player.id, id),
    env.DB.prepare(`INSERT OR IGNORE INTO wallet_ledger(player, delta, reason, day, at, ref)
      SELECT ?, ?, ?, ?, ?, ? WHERE EXISTS
        (SELECT 1 FROM garden_obstacles WHERE id = ? AND cleared_at = ? AND cleared_by = ?)
      RETURNING id`).bind(player.id, reward, 'clear:' + row.kind, istanbulDay(now), now, `obs-${id}`, id, now,
      player.id),
  ]);
  if (!upd.length || !led.length) fail('Bu engel zaten temizlendi.', 409);
  await bumpRev(env);
  const gold = (await env.DB.prepare('SELECT COALESCE(SUM(delta), 0) AS g FROM wallet_ledger').first()).g;
  return {gold, amount: reward};
}
