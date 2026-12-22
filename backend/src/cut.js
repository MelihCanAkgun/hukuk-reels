// Ağaç kesme ve temizlik: `POST /garden/cut {uid}`. Kurallar ve yanıtın biçimi
// lib/features/garden/garden_wood.dart içinde, sayılar wood.js'te.
import {CUT_SPECS, CUT_TREES, WOOD} from './wood.js';
import {VILLAGE_ITEMS} from './village.js';
import {SHOP_ITEMS, INV_COLS, isGrown, itemJson} from './wallet.js';
import {commit, won, goldSQL, addXp, addGoods, spend, count} from './farm_state.js';

const fail = (message, status = 409) => { throw Object.assign(new Error(message), {status}); };
const UID = /^[a-z0-9-]{1,48}$/, NUMBERED = /^(shop|obs)-([1-9]\d{0,14})$/;
const TRIES = 3;

/** Bahçedeki eşya: türü, çeşidi, hâlâ yerinde olduğunun koşulu ve kaldıran yazmalar. */
async function target(db, player, uid, now) {
  const [, source, digits] = NUMBERED.exec(uid) ?? [], id = Number(digits);
  if (source === 'obs') {
    const row = await db.prepare('SELECT kind, variant FROM garden_obstacles WHERE id=? AND cleared_at IS NULL')
      .bind(id).first();
    return row && {...row, guard: ['EXISTS (SELECT 1 FROM garden_obstacles WHERE id=? AND cleared_at IS NULL)', id],
      writes: [db.prepare(`UPDATE garden_obstacles SET cleared_at=?, cleared_by=? WHERE id=? AND ${won}`)
        .bind(now, player.id, id)]};
  }
  if (source === 'shop') {
    const row = await db.prepare(`SELECT i.*, p.waterings FROM inventory i LEFT JOIN garden_plants p ON p.uid=i.placed_uid
      WHERE i.id=? AND i.placed_uid=?`).bind(id, uid).first();
    return row && {...row, guard: [`EXISTS (SELECT 1 FROM inventory WHERE id=? AND placed_uid=? AND kind=? AND at=?
      AND free=? AND COALESCE(upgrade_until,0)<=?)`, id, uid, row.kind, row.at, row.free, now],
      writes: [db.prepare(`DELETE FROM inventory WHERE id=? AND ${won}`).bind(id),
        db.prepare(`DELETE FROM garden_plants WHERE uid=? AND ${won}`).bind(uid)]};
  }
  if (!Object.hasOwn(VILLAGE_ITEMS, uid)) return null;
  const gone = 'EXISTS (SELECT 1 FROM garden_adopted WHERE uid=?)';
  if ((await db.prepare(`SELECT ${gone} AS gone`).bind(uid).first()).gone) return null;
  const [kind, variant] = VILLAGE_ITEMS[uid];
  // inv_id 0: çantada karşılığı yok. Kayıt bahçe sıfırlansa da kalır.
  return {kind, variant, guard: ['NOT ' + gone, uid],
    writes: [db.prepare(`INSERT INTO garden_adopted(uid,inv_id,at) SELECT ?,0,? WHERE ${won}`).bind(uid, now)]};
}

export async function cut(env, player, data) {
  const uid = data?.uid;
  if (typeof uid !== 'string' || !UID.test(uid)) fail('Geçersiz eşya kimliği.', 400);
  const db = env.DB, now = Date.now();
  for (let i = 0; i < TRIES; i++) {
    const item = await target(db, player, uid, now);
    if (!item) fail('Bu eşya bahçede değil.');
    const {kind, variant} = item, tree = CUT_TREES.has(kind);
    // Pazardan parayla alınan taş, mantar vb. temizlenmez; çantaya alınır ya da satılır.
    if (!Object.hasOwn(CUT_SPECS, kind) || (item.free === 0 && !tree)) fail('Bu eşya temizlenemez.');
    if (item.upgrade_until > now) fail('Yükseltme sürüyor.');
    if (tree && item.waterings && !isGrown(kind, JSON.parse(item.waterings), now)) fail('Ağaç daha büyüyor.');
    const [cost, xp, wood] = CUT_SPECS[kind], [guard, ...args] = item.guard;
    const price = tree && SHOP_ITEMS.find(s => s[0] === kind)[1];
    // Parayla alınmış ağacın fidanı da alınmış sayılır: büyüyünce puanı geri gelir.
    const free = item.free === 0 ? 0 : 2;
    const rows = await commit(env, [`${guard} AND ${goldSQL}>=?`, ...args, cost], [
      // Fidan silmeden önce eklenir: SQLite boşalan kimliği hemen ona vermesin.
      ...(tree ? [db.prepare(`INSERT INTO inventory(kind,variant,price,bought_by,at,free)
        SELECT ?,?,?,?,?,? WHERE ${won} RETURNING ${INV_COLS}`).bind(kind, variant, price, player.id, now, free)] : []),
      ...item.writes,
      db.prepare(`DELETE FROM garden_moves WHERE uid=? AND ${won}`).bind(uid),
      ...(cost ? [spend(db, player, cost, 'cut:' + kind, now)] : []),
      ...(wood ? [addGoods(db, {[WOOD]: wood})] : []),
      addXp(db, xp),
      ...count(db, now, {clear: 1, ...(wood ? {['good:' + WOOD]: wood} : {})}),
    ]);
    if (rows) {
      const state = await db.prepare(`SELECT ${goldSQL} AS gold, (SELECT rev FROM garden_meta WHERE id=1) AS rev`).first();
      return {gold: state.gold, spent: cost, xp, wood, kind, sapling: tree ? itemJson(rows[0][0]) : null, rev: state.rev};
    }
    if ((await db.prepare(`SELECT ${goldSQL} AS gold`).first()).gold < cost) fail('Yeterli altın yok.');
  }
  fail('Bahçe değişti. Tekrar dene.');
}
