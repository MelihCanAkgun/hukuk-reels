import {FARM_GOODS, RECIPE_BY_ID} from './farm_rules.js';

const goods = new Map(FARM_GOODS.map(([id, label]) => [id, label]));
// garden_items.dart ve garden_shop_kinds.dart
const labels = {
  bed: 'Ekim yatağı',
  lamp: 'Sokak lambası',
  bigPine: 'Büyük çam',
  catHouse: 'Kedi kulübesi',
  snowman: 'Kardan adam',
  fruitTree: 'Meyve ağacı',
  hiveTree: 'Kovanlı ağaç',
  bench: 'Bank',
  well: 'Kuyu',
  barrow: 'El arabası',
  flowers: 'Çiçekler',
  rock: 'Taş',
  mushrooms: 'Mantarlar',
  picketFence: 'Çit',
  gardenArch: 'Güllü kemer',
  gazebo: 'Çardak',
  swing: 'Salıncak',
  birdhouse: 'Kuş evi',
  fountain: 'Çeşme',
  mailbox: 'Posta kutusu',
  signpost: 'Yön tabelası',
  barrel: 'Fıçı',
  crates: 'Kasalar',
  haystack: 'Saman balyası',
  scarecrow: 'Korkuluk',
  picnic: 'Piknik örtüsü',
  builderHut: 'Usta kulübesi',
  toolShed: 'Alet kulübesi',
  planter: 'Saksı kasası',
  apiary: 'Arı kutusu',
  woodpile: 'Odun yığını',
  oak: 'Meşe',
  birch: 'Huş',
  cherry: 'Kiraz ağacı',
  smallPine: 'Çam',
  bush: 'Çalı',
  hedge: 'Çit çalısı',
  flowerBed: 'Çiçek tarhı',
  roseBush: 'Gül',
  sunflowers: 'Ayçiçekleri',
  lavender: 'Lavanta',
  tallGrass: 'Uzun otlar',
  reeds: 'Sazlar',
  stump: 'Kütük',
  log: 'Devrik ağaç',
  pumpkins: 'Balkabakları',
  catTree: 'Tırmalama ağacı',
  catBed: 'Kedi yatağı',
  foodBowl: 'Mama kabı',
  gnome: 'Bahçe cücesi',
  flamingo: 'Flamingo',
  birdBath: 'Kuş banyosu',
  sundial: 'Güneş saati',
  stoneLantern: 'Taş fener',
  catStatue: 'Kedi heykeli',
  pinwheel: 'Fırıldak',
  birdFeeder: 'Kuş yemliği',
  firePit: 'Ateş çukuru',
  hammock: 'Hamak',
  windmill: 'Yel değirmeni',
  cropPlot: 'Tarla',
  chickenCoop: 'Kümes',
  barn: 'Ambar',
  stoneOven: 'Taş fırın',
  feedMill: 'Yem değirmeni',
  cowShed: 'Ahır',
  sheepPen: 'Koyun ağılı',
  dairy: 'Mandıra',
  jamPot: 'Reçel ocağı',
  loom: 'Dokuma tezgâhı',
  pastryTable: 'Pasta tezgâhı',
  appleTree: 'Elma ağacı',
  berryBush: 'Ahududu çalısı',
  heartBench: 'Kalpli bank',
  heartFlowerBed: 'Kalp tarhı',
  bunting: 'Bayrak süsü',
  snowCat: 'Kardan kedi',
  sled: 'Kızak',
  jackLantern: 'Balkabağı feneri',
  leafPile: 'Yaprak yığını',
  tulipBed: 'Lale tarhı',
  parasol: 'Şemsiye',
  kiddiePool: 'Şişme havuz',
};

const quiet = seconds => (seconds + 10800) % 86400 < 8 * 3600;
const cooldown = 20 * 60000;
const list = items => items.length === 1 ? items[0] :
  items.slice(0, -1).join(', ') + ' ve ' + items.at(-1);

function message(rows) {
  const amounts = new Map(), upgrades = [], merchant = rows.some(row => row.kind === 'merchant');
  if (merchant) {
    rows = rows.filter(row => row.kind !== 'merchant');
    if (!rows.length) return ['Tüccar geldi! 🧺', 'Tezgâhını açtı, seni bekliyor.'];
    const [title, body] = message(rows);
    return [title, body + ' Tüccar da geldi.'];
  }
  for (const row of rows) {
    if (row.product) amounts.set(row.product, (amounts.get(row.product) || 0) + row.qty);
    else upgrades.push(`${labels[row.kind] || 'Bahçe eşyası'} ${row.level}. seviyeye yükseldi!`);
  }
  if (!amounts.size && upgrades.length === 1)
    return [upgrades[0] + ' 🔨', 'Bahçene bir göz at!'];
  const products = [...amounts].map(([id, qty]) =>
    `${qty} ${(goods.get(id) || 'Ürün').toLocaleLowerCase('tr')}`);
  if (!upgrades.length) {
    const [id] = amounts.keys();
    const crops = [...amounts.keys()].every(key => RECIPE_BY_ID[key]?.isCrop);
    const title = amounts.size === 1 ? goods.get(id) || 'Ürünün' : crops ? 'Ekinler' : 'Ürünler';
    return [`${title} hazır! 🌾`, crops ? `Tarlada ${list(products)} hasat bekliyor.` :
      `${list(products)} seni bekliyor.`];
  }
  const body = upgrades.length <= 2 ? upgrades.join(' ') : `${upgrades.length} yükseltme tamamlandı!`;
  return products.length ? ['Bahçende yenilikler var! 🌱', `${list(products)} hazır. ${body}`] :
    ['Yükseltmeler tamamlandı! 🔨', body];
}

export async function setGardenPush(env, id, data) {
  if (typeof data?.on !== 'boolean')
    throw Object.assign(new Error('Bildirim tercihini seç.'), {status: 400});
  const db = env.DB;
  const update = db.prepare('UPDATE players SET garden_push=? WHERE id=?').bind(+data.on, id);
  if (data.on) await update.run();
  else await db.batch([update,
    db.prepare('DELETE FROM garden_pending WHERE player_id=?').bind(id),
    db.prepare("UPDATE notifications SET sent=1, delivery_status='skipped' WHERE player_id=? AND tag='garden' AND sent=0").bind(id),
  ]);
  return {garden_push: data.on};
}

// Kuyrukta geciken veya yeniden denenen bildirimlerde de tercihi ve oturumu denetle.
export async function gardenDeliveryAllowed(env, event, seconds) {
  if (quiet(seconds)) return false;
  return !!await env.DB.prepare(`SELECT 1 FROM players WHERE id=? AND active=1 AND garden_push=1
    AND last_seen < ? AND garden_push_at < ?`)
    .bind(event.player_id, seconds - 180, (event.created + 1) * 1000).first();
}

// Aynı D1 batch içinde önce iki oyuncuya kopyala, sonra aynı sınırlı kümeyi işaretle.
// level yükseltme başlarken artar. Süre dolunca ayrıca bir yazma yapılmaz.
const jobs = `SELECT rowid FROM farm_jobs WHERE notified=0 AND ready_at<=?
  ORDER BY ready_at, rowid LIMIT 64`;
// Atölye kuyruğu: son işi de bitince, iş başına değil bir kez.
const queues = `SELECT uid FROM farm_queue GROUP BY uid
  HAVING MAX(ready_at)<=? AND MIN(notified)=0 ORDER BY uid LIMIT 64`;
const upgrades = `SELECT id FROM inventory WHERE upgrade_until IS NOT NULL
  AND upgrade_notified IS NOT upgrade_until AND upgrade_until<=?
  ORDER BY upgrade_until, id LIMIT 64`;

// Tüccar ilk görüldüğü anda sayılmaya başlar; dönüş vakti gelince haber verilir.
const arrived = `SELECT next_at FROM farm_merchant WHERE notified=0 AND next_at<=?
  AND NOT EXISTS (SELECT 1 FROM farm_settings WHERE merchant=0)`;

export async function gardenPushTick(env, now = Date.now()) {
  const db = env.DB, seconds = Math.floor(now / 1000);
  const onlineSince = seconds - 180;
  const batches = await db.batch([
    db.prepare(`INSERT INTO garden_pending(player_id,ready,product,qty,kind,level)
      SELECT p.id,e.* FROM (
        SELECT ready_at,recipe,yield,NULL,NULL FROM farm_jobs WHERE rowid IN (${jobs})
        UNION ALL
        SELECT MAX(ready_at),recipe,SUM(yield),NULL,NULL FROM farm_queue
          WHERE notified=0 AND uid IN (${queues}) GROUP BY uid,recipe
        UNION ALL
        SELECT upgrade_until,NULL,NULL,kind,level FROM inventory WHERE id IN (${upgrades})
        UNION ALL
        SELECT next_at,NULL,NULL,'merchant',NULL FROM (${arrived})
      ) e CROSS JOIN players p WHERE p.active=1 AND p.garden_push=1 AND p.last_seen<?`)
      .bind(now, now, now, now, onlineSince),
    db.prepare(`UPDATE farm_jobs SET notified=1 WHERE rowid IN (${jobs})`).bind(now),
    db.prepare(`UPDATE farm_queue SET notified=1 WHERE notified=0 AND uid IN (${queues})`).bind(now),
    db.prepare(`UPDATE inventory SET upgrade_notified=upgrade_until WHERE id IN (${upgrades})`).bind(now),
    db.prepare(`UPDATE farm_merchant SET notified=1 WHERE next_at IN (${arrived})`).bind(now),
    // Beklerken partner tüccarı görüp uğurladıysa haber eskimiştir.
    db.prepare(`DELETE FROM garden_pending WHERE kind='merchant' AND NOT EXISTS (SELECT 1 FROM farm_merchant
      WHERE (next_at<=? OR until>?) AND NOT EXISTS (SELECT 1 FROM farm_settings WHERE merchant=0))`).bind(now, now),
    db.prepare(`DELETE FROM garden_pending WHERE ready<? OR player_id IN
      (SELECT id FROM players WHERE active=0 OR garden_push=0 OR last_seen>=?)`)
      .bind(now - 12 * 3600000, onlineSince),
    db.prepare(`SELECT e.* FROM garden_pending e JOIN players p ON p.id=e.player_id
      WHERE p.garden_push_at<=? ORDER BY e.id LIMIT 256`).bind(now - cooldown),
  ]);
  if (quiet(seconds)) return;
  const pending = batches.at(-1).results;
  for (const id of [1, 2]) {
    const rows = pending.filter(row => row.player_id === id);
    if (!rows.length) continue;
    const [title, body] = message(rows);
    const url = new URL(env.APP_URL);
    url.searchParams.set('bahce', '1');
    // Örtüşen cron çalışmaları aynı grubu ikinci kez kuyruğa koyamaz.
    const guard = `id=? AND garden_push=1 AND active=1 AND last_seen<? AND garden_push_at<=?
      AND EXISTS (SELECT 1 FROM garden_pending WHERE id=?)`;
    const args = [id, onlineSince, now - cooldown, rows[0].id];
    await db.batch([
      db.prepare(`INSERT INTO notifications(player_id,title,body,url,tag,created)
        SELECT id,?,?,?,'garden',? FROM players WHERE ${guard}`)
        .bind(title, body, url.href, seconds, ...args),
      db.prepare(`UPDATE players SET garden_push_at=? WHERE ${guard}`).bind(now, ...args),
      db.prepare(`DELETE FROM garden_pending WHERE player_id=? AND id<=?
        AND EXISTS (SELECT 1 FROM players WHERE id=? AND garden_push_at=?)`)
        .bind(id, rows.at(-1).id, id, now),
    ]);
  }
}
