// Marangoz: `POST /shop/craft {kind}`. Odun ve altınla, pazarda satılmayan bir
// yapı yapar; eşya çantaya girer. Kurallar lib/features/garden/garden_wood.dart.
import {WOOD, WOOD_BUILDS, woodPrice} from './wood.js';
import {INV_COLS, itemJson} from './wallet.js';
import {gardenContext, placementSQL} from './progress.js';
import {commit, won, goldSQL, covered, consume, spend, count} from './farm_state.js';

const fail = (message, status = 409) => { throw Object.assign(new Error(message), {status}); };
const TRIES = 3;

export async function craft(env, player, data) {
  const build = WOOD_BUILDS.find(b => b[0] === data?.kind);
  if (!build) fail('Geçersiz yapı.', 400);
  const [kind, wood, cost, unlock, limit] = build, db = env.DB, now = Date.now();
  const items = JSON.stringify({[WOOD]: wood}), owned = '(SELECT COUNT(*) FROM inventory WHERE kind=?)';
  for (let i = 0; i < TRIES; i++) {
    const garden = await gardenContext(env, now);
    if (garden.level < unlock) fail(`Bahçe seviyesi ${unlock} gerekli.`);
    const s = await db.prepare(`SELECT ${owned} AS n, ${covered} AS stocked, ${goldSQL} AS gold`).bind(kind, items).first();
    if (s.n >= limit) fail(`En çok ${limit} tane yapabilirsin.`);
    if (!s.stocked) fail('Odun yetmiyor.');
    if (s.gold < cost) fail('Yeterli altın yok.');
    const rows = await commit(env, [`${placementSQL}=? AND ${owned}<? AND ${covered} AND ${goldSQL}>=?`,
      garden.snapshot, kind, limit, items, cost], [
      db.prepare(`INSERT INTO inventory(kind,variant,price,bought_by,at) SELECT ?,0,?,?,? WHERE ${won}
        RETURNING ${INV_COLS}`).bind(kind, woodPrice(build), player.id, now),
      consume(db, items),
      spend(db, player, cost, 'craft:' + kind, now),
      ...count(db, now, {build: 1}),
    ]);
    if (rows) {
      const {gold} = await db.prepare(`SELECT ${goldSQL} AS gold`).first();
      return {gold, spent: cost, wood, item: itemJson(rows[0][0])};
    }
  }
  fail('Bahçe değişti. Tekrar dene.');
}
