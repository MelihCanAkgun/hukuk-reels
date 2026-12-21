import webpush from 'web-push';
import {validRoom, roomCode} from './battle-room.js';
import {avatarRoute, avatarFullRoute} from './avatar.js';
import {addPhotoNote, addPhotoCopy, readPhotoCopy, pruneNotePhotos} from './note-photos.js';
import {filmsRoute} from './films.js';
import {swipeRoute, swipeSummary} from './swipe.js';
import {weeklyRoute, weeklyTick} from './weekly.js';
import {gardenPushTick, setGardenPush, gardenDeliveryAllowed} from './garden_push.js';
import {gardenRoute} from './garden.js';
import {farmRoute} from './farm.js';
import {walletRoute} from './wallet.js';
import {progressRoute} from './progress.js';
export {BattleRoom} from './battle-room.js';

const json = (data, status = 200) => new Response(JSON.stringify(data), {
  status, headers: {'Content-Type': 'application/json', 'Cache-Control': 'no-store'},
});
const fail = (message, status = 400) => { throw Object.assign(new Error(message), {status}); };
export async function tokenHash(token) {
  return [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(token)))]
    .map(x => x.toString(16).padStart(2, '0')).join('');
}
export function validSubscription(s) {
  try {
    const url = new URL(s.endpoint);
    // Only known browser push gateways may receive encrypted notifications.
    const allowed = url.hostname === 'web.push.apple.com' || url.hostname.endsWith('.push.apple.com') ||
      url.hostname === 'fcm.googleapis.com' || url.hostname === 'updates.push.services.mozilla.com' ||
      url.hostname.endsWith('.notify.windows.com');
    return allowed && url.protocol === 'https:' && !url.port && !url.username && !url.password &&
      s.endpoint.length < 2048 && /^[A-Za-z0-9_-]{87}$/.test(s.keys.p256dh) &&
      /^[A-Za-z0-9_-]{22}$/.test(s.keys.auth);
  } catch { return false; }
}
// Comparison key for names: dotted/dotless i, accents, case, spaces,
// punctuation and emoji are ignored ("ARIFE" == "arife 🌷", "mqcän" == "mqcan").
export const nameKey = name => String(name || '').normalize('NFKD').replace(/\p{M}/gu, '')
  .replace(/[İIı]/g, 'i').toLowerCase().replace(/[^\p{L}\p{N}]/gu, '');
async function body(request) {
  if (Number(request.headers.get('Content-Length') || 0) > 4096) fail('İstek çok büyük.', 413);
  const value = await request.text();
  if (value.length > 4096) fail('İstek çok büyük.', 413);
  try { return JSON.parse(value); } catch { fail('Geçersiz istek.'); }
}
// Arcade games with their own leaderboard (game_scores). Block Blast keeps players.best.
export const GAMES = ['flappy', 'subway', 'tower', 'yumak'];
// Block Blast season. A new season comes with a migration that archives and
// zeroes players.best. Scores without the current season come from older
// clients whose stored best may be last season's record: they count only when
// they beat the player's archived record, i.e. a new record set on the old
// version before updating. Otherwise that game would be lost.
export const BLOCK_SEASON = 2;
async function board(env, playerId) {
  // `avatar` is only a version tag; the photo itself needs an authenticated /avatar request.
  const {results} = await env.DB.prepare(`SELECT p.id, p.name, p.best, p.active, a.version AS avatar,
    f.size AS avatarFull, f.width AS avatarWidth, f.height AS avatarHeight
    FROM players p LEFT JOIN avatars a ON a.player_id = p.id
    LEFT JOIN avatar_full f ON f.player_id = p.id AND f.version = a.version ORDER BY p.best DESC, p.id`).all();
  const {results: scores} = await env.DB.prepare('SELECT player_id AS id, game, best FROM game_scores ORDER BY game, best DESC').all();
  const other = await env.DB.prepare('SELECT COUNT(*) AS count FROM subscriptions WHERE player_id != ?').bind(playerId).first();
  const latest = playerId === 1 ? await env.DB.prepare(
    'SELECT sent, attempts, created, delivery_status FROM notifications WHERE player_id = 2 ORDER BY id DESC LIMIT 1').first() : null;
  return {lastNotification: latest, players: results, scores, me: playerId, otherCanReceive: other.count > 0,
    otherRegisteredDevices: other.count, publicKey: env.VAPID_PUBLIC_KEY};
}

// Home screen data in one request: flights and cork-board notes.
// A trip stays visible for a day after arrival ("vardı!"); a note for 24 h.
// Reads only filter; old rows are deleted on writes.
const NOTE_TTL = 86400;
async function home(env, me) {
  const now = Math.floor(Date.now() / 1000);
  const {results: trips} = await env.DB.prepare(`SELECT t.id, t.player_id AS player, p.name, t.destination, t.arrival, t.created
    FROM trips t JOIN players p ON p.id = t.player_id WHERE t.arrival >= ? ORDER BY t.arrival, t.id LIMIT 20`)
    .bind(now - 86400).all();
  // photo: fotoğraflı notun sürüm etiketi (yazılı notta null); files: hangi
  // kopyaların yüklendiği (display, edited, original).
  const {results: notes} = await env.DB.prepare(`SELECT n.id, n.player_id AS player, p.name, n.text, n.created,
    n.created + ${NOTE_TTL} AS expires, n.photo,
    (SELECT group_concat(f.kind) FROM note_photo_files f WHERE f.note_id = n.id) AS files
    FROM notes n JOIN players p ON p.id = n.player_id
    WHERE n.deleted = 0 AND n.created > ? ORDER BY n.player_id LIMIT 2`).bind(now - NOTE_TTL).all();
  return {trips, notes: notes.map(n => ({...n, files: n.files ? String(n.files).split(',').sort() : []})), now, me};
}
// Süresi dolan notlar ve silinen/süresi dolan notların fotoğraf kopyaları.
async function pruneNotes(env) {
  await env.DB.prepare('DELETE FROM notes WHERE created <= ?').bind(Math.floor(Date.now() / 1000) - NOTE_TTL).run();
  await pruneNotePhotos(env, NOTE_TTL);
}
// Yeni not bildirimi: oyuncu başına 10 dakikada en çok bir (sil/yeniden ekle döngüsü).
async function notifyNote(env, ctx, player, noteId, photo) {
  const now = Math.floor(Date.now() / 1000);
  const recent = await env.DB.prepare('SELECT id FROM notes WHERE player_id = ? AND created > ? AND id != ?')
    .bind(player.id, now - 600, noteId).first();
  const other = await env.DB.prepare('SELECT id FROM players WHERE id != ? AND active = 1').bind(player.id).first();
  if (!other || recent) return;
  await env.DB.prepare('INSERT INTO notifications(player_id, title, body) VALUES (?, ?, ?)')
    .bind(other.id, photo ? `${player.name} panoya fotoğraf bıraktı! 📸` : `${player.name} sana not bıraktı! 📌`,
      'Kaybolmadan görüntüle.').run();
  ctx.waitUntil(deliver(env));
}
// Activity ("son görülme"): POST /seen from every player, GET /activity only
// for Player 1. Opening the app (or returning to it) within SESSION_JOIN of the
// last report continues that session; otherwise a new one starts. Heartbeats
// (every two minutes while visible), area changes and the report sent when the
// app is hidden extend a session that was active within SESSION_GAP and add
// the elapsed time (at most MAX_STEP) to the area of the previous report.
// An open never adds time: the app was hidden before it.
export const DEVICES = ['ipad', 'iphone', 'android', 'mac', 'windows', 'other'];
export const AREAS = ['home', 'games', 'study', 'block', 'battle', 'flappy', 'subway', 'tower', 'yumak', 'summaries',
  'questions', 'beat', 'profile', 'countdown', 'leaderboard', 'films', 'other'];
const SESSION_JOIN = 120, SESSION_GAP = 600, MAX_STEP = 150, ACTIVITY_TTL = 90 * 86400;
// Turkey has used UTC+3 all year since 2016.
export const trDay = seconds => Math.floor((seconds + 10800) / 86400);
async function seen(env, player, data) {
  const now = Math.floor(Date.now() / 1000);
  const device = DEVICES.includes(data.device) ? data.device : 'other';
  const area = AREAS.includes(data.area) ? data.area : 'other';
  await env.DB.prepare('UPDATE players SET last_seen = ? WHERE id = ?').bind(now, player.id).run();
  const last = await env.DB.prepare('SELECT id, last, device, area FROM sessions WHERE player_id = ? ORDER BY id DESC LIMIT 1')
    .bind(player.id).first();
  const open = data.open === true;
  if (last && now - last.last <= (open ? SESSION_JOIN : SESSION_GAP) && last.device === device) {
    await env.DB.prepare('UPDATE sessions SET last = ?, area = ? WHERE id = ?').bind(now, area, last.id).run();
    const step = Math.min(Math.max(now - last.last, 0), MAX_STEP);
    if (!open && step > 0) {
      await env.DB.prepare(`INSERT INTO usage(player_id, day, area, seconds) VALUES (?, ?, ?, ?)
        ON CONFLICT(player_id, day, area) DO UPDATE SET seconds = seconds + excluded.seconds`)
        .bind(player.id, trDay(now), last.area, step).run();
    }
  } else {
    await env.DB.prepare('INSERT INTO sessions(player_id, started, last, device, area) VALUES (?, ?, ?, ?, ?)')
      .bind(player.id, now, now, device, area).run();
    await env.DB.prepare('DELETE FROM sessions WHERE last < ?').bind(now - ACTIVITY_TTL).run();
    await env.DB.prepare('DELETE FROM usage WHERE day < ?').bind(trDay(now - ACTIVITY_TTL)).run();
  }
  return {ok: true};
}
async function activity(env) {
  const now = Math.floor(Date.now() / 1000);
  const {results: players} = await env.DB.prepare(
    'SELECT id, name, last_seen AS lastSeen FROM players WHERE active = 1 ORDER BY id').all();
  const {results: sessions} = await env.DB.prepare(`SELECT id, player_id AS player, started, last, device, area
    FROM sessions WHERE last >= ? ORDER BY started DESC, id DESC LIMIT 600`).bind(now - 30 * 86400).all();
  const {results: usage} = await env.DB.prepare(`SELECT player_id AS player, day, area, seconds
    FROM usage WHERE day > ? ORDER BY day, player_id, area`).bind(trDay(now) - 30).all();
  return {now, today: trDay(now), players, sessions, usage};
}
const pruneTrips = env => env.DB.prepare('DELETE FROM trips WHERE arrival < ?')
  .bind(Math.floor(Date.now() / 1000) - 86400).run();

export async function route(request, env, ctx) {
  const path = new URL(request.url).pathname;
  if (path === '/health' && request.method === 'GET') return json({ok: true});
  // Per-IP limit before any token/database work: blocks code guessing and
  // keeps the Free plan quota from being burned. Normal play stays far below.
  if (env.REQUEST_LIMIT) {
    const ip = request.headers.get('CF-Connecting-IP') || 'unknown';
    const {success} = await env.REQUEST_LIMIT.limit({key: ip});
    if (!success) fail('Çok fazla istek. Biraz bekleyip tekrar dene.', 429);
  }
  if (path.startsWith('/battle/socket/')) {
    const room = path.split('/').at(-1);
    if (!validRoom(room) || request.headers.get('Upgrade')?.toLowerCase() !== 'websocket' ||
        request.headers.get('Origin') !== env.APP_ORIGIN) fail('Geçersiz bağlantı.',403);
    const url = new URL(request.url);
    const ticket = url.searchParams.get('ticket') || '';
    if (ticket.length > 100) fail('Geçersiz bağlantı.',401);
    return env.BATTLES.get(env.BATTLES.idFromName(room)).fetch(
      new Request('https://room/socket?ticket='+encodeURIComponent(ticket),request));
  }
  const token = request.headers.get('Authorization')?.replace(/^Bearer /, '') || '';
  if (!/^[A-Za-z0-9_-]{43}$/.test(token)) fail('Oyuncu kodunu kontrol et.', 401);
  const hash = await tokenHash(token);
  // Optional battle-only test identity (no DB record, no leaderboard, no
  // persistent state). It exists only when the TEST_PLAYER_HASH secret is set;
  // production leaves it unset because an earlier test code is public in git.
  const testHash = typeof env.TEST_PLAYER_HASH === 'string' && /^[0-9a-f]{64}$/.test(env.TEST_PLAYER_HASH)
    ? env.TEST_PLAYER_HASH : null;
  const player = testHash && hash === testHash
    ? {id: 0, name: 'Test Oyuncu', active: 1, token_hash: hash}
    : await env.DB.prepare('SELECT * FROM players WHERE token_hash = ?').bind(hash).first();
  if (!player) fail('Oyuncu kodunu kontrol et.', 401);
  const isTestPlayer = player.id === 0;
  if (path === '/message' && player.id !== 1) fail('Bildirim gönderme yetkisi yalnızca Oyuncu 1\u2019e aittir.', 403);
  if (path === '/board' && request.method === 'GET') return json(await board(env, player.id));
  if (path === '/activity' || path === '/seen') {
    // Not even the existence of the admin view is revealed to Player 2.
    if (path === '/activity' && player.id !== 1) fail('Bulunamadı.', 404);
    if (isTestPlayer) return json({ok: true});
    if (!player.active) fail('Önce oyuncu adını kaydet.', 403);
    if (path === '/activity' && request.method === 'GET') return json(await activity(env));
    if (path === '/seen' && request.method === 'POST') return json(await seen(env, player, await body(request)));
    fail('Bulunamadı.', 404);
  }
  if (['/home', '/trips', '/trips/delete', '/notes', '/notes/delete', '/notes/photo', '/notes/photo/full'].includes(path)) {
    if (isTestPlayer) fail('Bu bölüm yalnız kayıtlı oyunculara açıktır.', 403);
    if (!player.active) fail('Önce oyuncu adını kaydet.', 403);
    if ((path === '/home' || path === '/trips') && request.method === 'GET') return json(await home(env, player.id));
    // Fotoğraflı notlar: büyük metin gövdeleri (4 KB JSON sınırından önce).
    if (path === '/notes/photo' && request.method === 'GET') return readPhotoCopy(request, env, player, NOTE_TTL);
    if (path === '/notes/photo' && request.method === 'POST') {
      return addPhotoNote(request, env, player, NOTE_TTL, async id => {
        await pruneNotes(env);
        await notifyNote(env, ctx, player, id, true);
        return json(await home(env, player.id));
      });
    }
    if (path === '/notes/photo/full' && request.method === 'POST') return json(await addPhotoCopy(request, env, player, NOTE_TTL));
    if (path === '/notes/photo/full') fail('Bulunamadı.', 404);
  }
  if (path === '/films' || path.startsWith('/films/')) {
    if (isTestPlayer) fail('Bu bölüm yalnız kayıtlı oyunculara açıktır.', 403);
    if (!player.active) fail('Önce oyuncu adını kaydet.', 403);
    const data = request.method === 'POST' ? await body(request) : undefined;
    if (path === '/films/swipe' || path.startsWith('/films/swipe/'))
      return json(await swipeRoute(env, ctx, player, path, request.method, data, deliver));
    const result = await filmsRoute(env, ctx, player, path, request.method, data, deliver);
    // Every list reply carries the state of the shared swipe ("Ortak karar").
    if (result.films) result.swipe = await swipeSummary(env, player.id);
    return json(result);
  }
  if (path === '/weekly' || path.startsWith('/weekly/')) {
    if (isTestPlayer) return json({ok: true});
    if (!player.active) fail('Önce oyuncu adını kaydet.', 403);
    const data = request.method === 'POST' ? await body(request) : undefined;
    return json(await weeklyRoute(env, ctx, player, path, request.method, data, deliver));
  }
  // Bahçe Seviyesi (progress.js): misafir boş özet görür, POST 403.
  if (path === '/garden/land/buy' || path === '/garden/progress' || path.startsWith('/garden/progress/')) {
    const data = request.method === 'POST' ? await body(request) : undefined;
    return json(await progressRoute(env, player, path, request.method, data));
  }
  if (path === '/garden' || path.startsWith('/garden/')) {
    if (isTestPlayer) {
      if (path === '/garden' && request.method === 'GET') return json({rev: 0, reset_at: 0, moves: []});
      if (request.method === 'POST') fail('Bu bölüm yalnız kayıtlı oyunculara açıktır.', 403);
      fail('Bulunamadı.', 404);
    }
    if (!player.active) fail('Önce oyuncu adını kaydet.', 403);
    const data = request.method === 'POST' ? await body(request) : undefined;
    if (path === '/garden/push' && request.method === 'POST')
      return json(await setGardenPush(env, player.id, data));
    return json(await gardenRoute(env, player, new URL(request.url), request.method, data));
  }
  if (path === '/farm' || path.startsWith('/farm/')) {
    const data = request.method === 'POST' ? await body(request) : undefined;
    return json(await farmRoute(env, player, path, request.method, data));
  }
  if (path === '/wallet' || path.startsWith('/wallet/') || path.startsWith('/shop/')) {
    if (!isTestPlayer && !player.active) fail('Önce oyuncu adını kaydet.', 403);
    const data = request.method === 'POST' ? await body(request) : undefined;
    return json(await walletRoute(env, player, new URL(request.url), request.method, data));
  }
  if (isTestPlayer && ['/profile', '/score', '/subscribe', '/unsubscribe'].includes(path))
    return json({ok: true, players: [], me: 0});
  if (path === '/avatar' || path === '/avatar/delete' || path === '/avatar/full') {
    if (isTestPlayer) fail('Profil fotoğrafları yalnız kayıtlı oyunculara açıktır.', 403);
    if (!player.active) fail('Önce oyuncu adını kaydet.', 403);
    if (path === '/avatar/full') return avatarFullRoute(request, env, player, board, json);
    return avatarRoute(request, env, player, path, board, json);
  }
  if (request.method !== 'POST') fail('Bulunamadı.', 404);
  const data = await body(request);
  if (path === '/profile') {
    const name = typeof data.name === 'string' ? data.name.trim() : '';
    // Control, zero-width and bidirectional override characters could hide or spoof a name.
    if (name.length < 1 || name.length > 24 ||
        /[\x00-\x1f\x7f-\x9f\u200b-\u200f\u2028-\u202e\u2060-\u2069\ufeff]/.test(name)) fail('1–24 karakterlik bir isim yaz.');
    // No impersonation: a name may not match the other player's, ignoring
    // case, spaces, punctuation and emoji ("mqcan 😎" == "MQCAN").
    const other = await env.DB.prepare('SELECT name FROM players WHERE id != ?').bind(player.id).first();
    if (other && nameKey(other.name) && nameKey(other.name) === nameKey(name)) fail('Bu isim diğer oyuncuya ait.');
    await env.DB.prepare('UPDATE players SET name = ?, active = 1 WHERE id = ?').bind(name, player.id).run();
    return json(await board(env, player.id));
  }
  if (!player.active) fail('Önce oyuncu adını kaydet.');
  if (path === '/battle/create' || path === '/battle/join') {
    const room = path.endsWith('/create') ? roomCode() : String(data.room || '').toUpperCase();
    if (!validRoom(room)) fail('6 karakterlik oda kodunu kontrol et.');
    if (!env.BATTLES) fail('Battle servisi henüz etkin değil.',503);
    const response = await env.BATTLES.get(env.BATTLES.idFromName(room)).fetch(new Request(
      'https://room/'+(path.endsWith('/create')?'create':'join'),
      {method:'POST',body:JSON.stringify({room,id:player.id,name:player.name})}));
    // Oda kuruldu: diğer oyuncuya hemen bildirim (cron kuyruğu beklenmez).
    if (path.endsWith('/create') && response.ok) ctx?.waitUntil(inviteBattle(env, player, room).catch(() => {}));
    return response;
  }
  if (path === '/trips') {
    const destination = typeof data.destination === 'string' ? data.destination.trim() : '';
    if (destination.length < 1 || destination.length > 40 ||
        /[\x00-\x1f\x7f-\x9f\u200b-\u200f\u2028-\u202e\u2060-\u2069\ufeff]/.test(destination)) fail('1–40 karakterlik bir varış yeri yaz.');
    const now = Math.floor(Date.now() / 1000);
    if (!Number.isSafeInteger(data.arrival) || data.arrival < now - 300) fail('Varış zamanı gelecekte olmalı.');
    if (data.arrival > now + 2 * 365 * 86400) fail('Varış en fazla iki yıl sonrası olabilir.');
    const count = await env.DB.prepare('SELECT COUNT(*) AS count FROM trips WHERE player_id = ? AND arrival > ?').bind(player.id, now).first();
    if (count.count >= 10) fail('En fazla 10 yaklaşan uçuş eklenebilir.');
    await env.DB.prepare('INSERT INTO trips(player_id, destination, arrival, created) VALUES (?, ?, ?, ?)')
      .bind(player.id, destination, data.arrival, now).run();
    await pruneTrips(env);
    return json(await home(env, player.id));
  }
  if (path === '/trips/delete') {
    // Everyone removes their own flights; Player 1 (admin) can remove any.
    if (!Number.isSafeInteger(data.id)) fail('Geçersiz uçuş.');
    await env.DB.prepare('DELETE FROM trips WHERE id = ? AND (player_id = ? OR ? = 1)').bind(data.id, player.id, player.id).run();
    await pruneTrips(env);
    return json(await home(env, player.id));
  }
  if (path === '/notes') {
    const text = typeof data.text === 'string' ? data.text.trim().replace(/\r\n?/g, '\n') : '';
    if (text.length < 1 || text.length > 200 || text.split('\n').length > 8 ||
        /[\x00-\x09\x0b-\x1f\x7f-\x9f\u200b-\u200f\u2028-\u202e\u2060-\u2069\ufeff]/.test(text)) fail('1–200 karakterlik bir not yaz.');
    const now = Math.floor(Date.now() / 1000);
    const active = await env.DB.prepare('SELECT id FROM notes WHERE player_id = ? AND deleted IN (0, 2) AND created > ?')
      .bind(player.id, now - NOTE_TTL).first();
    if (active) fail('Panoda zaten bir notun var. Yeni not için önce onu sil.', 409);
    const row = await env.DB.prepare('INSERT INTO notes(player_id, text, created) VALUES (?, ?, ?) RETURNING id')
      .bind(player.id, text, now).first();
    await pruneNotes(env);
    await notifyNote(env, ctx, player, row.id, false);
    return json(await home(env, player.id));
  }
  if (path === '/notes/delete') {
    // Own note; Player 1 (admin) can remove any. Kept as deleted until expiry.
    if (!Number.isSafeInteger(data.id)) fail('Geçersiz not.');
    await env.DB.prepare('UPDATE notes SET deleted = 1 WHERE id = ? AND (player_id = ? OR ? = 1)').bind(data.id, player.id, player.id).run();
    // Fotoğraf kopyaları hemen silinir (not satırı bildirim sınırı için kalır).
    await pruneNotePhotos(env, NOTE_TTL);
    return json(await home(env, player.id));
  }
  if (path === '/score') {
    if (!Number.isSafeInteger(data.score) || data.score < 0 || data.score > 100000000) fail('Geçersiz skor.');
    const game = data.game ?? 'block';
    if (game !== 'block' && !GAMES.includes(game)) fail('Geçersiz oyun.');
    // MAX and the SQL triggers run atomically: retries cannot lower scores or duplicate overtakes.
    if (game === 'block') {
      const legacy = data.season === BLOCK_SEASON ? 0 : 1;
      await env.DB.prepare(`UPDATE players SET best = MAX(best, ?) WHERE id = ? AND (? = 0 OR ? >
        COALESCE((SELECT best FROM block_season_archive WHERE season = ? AND player_id = ?), 0))`)
        .bind(data.score, player.id, legacy, data.score, BLOCK_SEASON - 1, player.id).run();
    } else {
      await env.DB.prepare(`INSERT INTO game_scores(player_id, game, best) VALUES (?, ?, ?)
        ON CONFLICT(player_id, game) DO UPDATE SET best = MAX(best, excluded.best)`).bind(player.id, game, data.score).run();
    }
    ctx.waitUntil(deliver(env));
    return json(await board(env, player.id));
  }
  if (path === '/subscribe') {
    if (!validSubscription(data)) fail('Geçersiz bildirim aboneliği.');
    // Two phones, with a small allowance for reinstalling or a second device.
    const existing = await env.DB.prepare('SELECT player_id FROM subscriptions WHERE endpoint = ?').bind(data.endpoint).first();
    const count = await env.DB.prepare('SELECT COUNT(*) AS count FROM subscriptions WHERE player_id = ?').bind(player.id).first();
    if (!existing && count.count >= 5) fail('Cihaz sınırına ulaşıldı. Eski cihazda bildirimleri kapat.');
    await env.DB.prepare('INSERT INTO subscriptions(endpoint, player_id, subscription) VALUES (?, ?, ?) ON CONFLICT(endpoint) DO UPDATE SET player_id=excluded.player_id, subscription=excluded.subscription')
      .bind(data.endpoint, player.id, JSON.stringify(data)).run();
    return json({ok: true});
  }
  if (path === '/unsubscribe') {
    await env.DB.prepare('DELETE FROM subscriptions WHERE endpoint = ? AND player_id = ?').bind(String(data.endpoint), player.id).run();
    return json({ok: true});
  }
  if (path === '/message') {
    const message = typeof data.message === 'string' ? data.message.trim() : '';
    // İsteğe bağlı başlık: verilirse bildirimde "X sana mesaj gönderdi" yerine
    // doğrudan bu metin görünür (ör. sürpriz bildirimi); mesaj o zaman boş olabilir.
    const customTitle = typeof data.title === 'string' ? data.title.trim() : '';
    if (customTitle.length > 120) fail('Başlık en fazla 120 karakter olabilir.');
    if ((!customTitle && !message) || message.length > 180) fail('1–180 karakterlik bir mesaj yaz.');
    // self:true → yalnızca yöneticinin kendi cihazlarına önizleme (nasıl göründüğünü görmek için).
    const toSelf = data.self === true;
    const target = toSelf ? {id: player.id}
      : await env.DB.prepare('SELECT id FROM players WHERE id != ? AND active = 1').bind(player.id).first();
    if (!target) fail('Diğer oyuncu henüz katılmadı.');
    const count = await env.DB.prepare('SELECT COUNT(*) AS count FROM subscriptions WHERE player_id = ?').bind(target.id).first();
    if (!count.count) fail(toSelf
      ? 'Bu hesabın kayıtlı bildirim cihazı yok. Uygulamayı ana ekrandan açıp Bildirimleri aç düğmesine dokun.'
      : 'Diğer oyuncunun kayıtlı bildirim cihazı yok. Uygulamayı ana ekrandan açıp Bildirimleri aç düğmesine dokunması gerekiyor.');
    // Atomic cooldown prevents double taps/retries from sending multiple messages.
    const now = Math.floor(Date.now()/1000);
    const result = await env.DB.prepare('UPDATE players SET last_message = ? WHERE id = ? AND last_message <= ? RETURNING id')
      .bind(now, player.id, now-30).first();
    if (!result) fail('Yeni bildirim için 30 saniye bekle.', 429);
    // Boş gövde eski servis çalışanlarında "Yeni bir bildirimin var." yazdırırdı;
    // görünmez bir karakter gövdeyi boş bırakır.
    await env.DB.prepare('INSERT INTO notifications(player_id, title, body) VALUES (?, ?, ?)')
      .bind(target.id, customTitle || `${player.name} sana mesaj gönderdi`, message || '\u200B').run();
    ctx.waitUntil(deliver(env));
    return json({ok: true, message: 'Bildirim gönderim sırasına alındı.'});
  }
  fail('Bulunamadı.', 404);
}

export async function deliver(env, send = sendPush) {
  const now = Math.floor(Date.now()/1000);
  // Claim a bounded batch. An expired lease can be retried by the five-minute cron.
  const {results} = await env.DB.prepare(`UPDATE notifications SET attempted = ?, attempts = attempts + 1
    WHERE id IN (SELECT id FROM notifications WHERE sent = 0 AND attempts < 4
    AND attempted < ? AND created > ? ORDER BY id LIMIT 4) RETURNING *`)
    .bind(now, now-120, now-3600).all();
  for (const event of results) {
    if (event.tag === 'garden' && !await gardenDeliveryAllowed(env, event, now)) {
      await env.DB.prepare("UPDATE notifications SET sent=1, delivery_status='skipped' WHERE id=?").bind(event.id).run();
      continue;
    }
    const {results: subscriptions} = await env.DB.prepare('SELECT * FROM subscriptions WHERE player_id = ?').bind(event.player_id).all();
    let retry = false;
    let accepted = false;
    let deliveryStatus = 'no_device';
    for (const entry of subscriptions) {
      try {
        const status = await send(JSON.parse(entry.subscription), {
          title: event.title, body: event.body, tag: event.tag || `event-${event.id}`, url: event.url || env.APP_URL,
        }, env);
        if (status >= 200 && status < 300) {
          accepted = true;
          deliveryStatus = 'accepted';
        } else {
          deliveryStatus = `http_${status}`;
          console.warn('push_rejected', {eventId: event.id, status});
        }
        if (status === 404 || status === 410) {
          await env.DB.prepare('DELETE FROM subscriptions WHERE endpoint = ?').bind(entry.endpoint).run();
        } else if (status >= 300) retry = true;
      } catch (error) {
        retry = true;
        deliveryStatus = error.name === 'TimeoutError' ? 'timeout' : 'send_error';
        // Never log payloads, endpoint URLs or keys.
        console.warn('push_failed', {eventId: event.id, type: error.name});
      }
    }
    // Geciken teslimde süreyi uzat. Bir cihaz aldıysa aynı oyuncuya tekrar gönderme.
    if (accepted && event.tag === 'garden') {
      await env.DB.prepare('UPDATE players SET garden_push_at=max(garden_push_at, ?) WHERE id=?')
        .bind(now * 1000, event.player_id).run();
      retry = false;
    }
    await env.DB.prepare('UPDATE notifications SET sent = ?, delivery_status = ? WHERE id = ?')
      .bind(!retry ? 1 : 0, accepted ? (retry ? 'partial' : 'accepted') : deliveryStatus, event.id).run();
  }
  await env.DB.prepare('DELETE FROM notifications WHERE created < ?').bind(now-86400*7).run();
}
/** 1v1 daveti: bildirime dokunan oyuncu uygulamayı oda koduyla açar ve
 * odaya katılır (web/sw.js, web/pwa.js). */
export async function inviteBattle(env, player, room, send = sendPush) {
  if (!env.VAPID_PRIVATE_KEY) return;
  const {results} = await env.DB.prepare(`SELECT s.endpoint, s.subscription FROM subscriptions s
    JOIN players p ON p.id = s.player_id WHERE s.player_id != ? AND p.active = 1`).bind(player.id).all();
  const url = new URL(env.APP_URL);
  url.searchParams.set('oda', room);
  for (const entry of results) {
    try {
      const status = await send(JSON.parse(entry.subscription), {
        title: 'Block Blast 1v1', body: `${player.name} 1v1 odası kurdu: ${room}. Katılmak için dokun.`,
        tag: 'battle-invite', url: url.href,
      }, env);
      if (status === 404 || status === 410) {
        await env.DB.prepare('DELETE FROM subscriptions WHERE endpoint = ?').bind(entry.endpoint).run();
      } else if (status >= 300) console.warn('invite_rejected', {status});
    } catch (error) {
      console.warn('invite_failed', {type: error.name});
    }
  }
}
export async function sendPush(subscription, payload, env, transport = fetch) {
  const details = webpush.generateRequestDetails(subscription, JSON.stringify(payload), {
    TTL: 3600,
    vapidDetails: {subject: env.VAPID_SUBJECT, publicKey: env.VAPID_PUBLIC_KEY, privateKey: env.VAPID_PRIVATE_KEY},
  });
  const response = await transport(details.endpoint, {
    method: details.method, headers: details.headers, body: details.body,
    // Workers reject redirect:'error' before making any request. Manual mode
    // prevents forwarding VAPID credentials; 3xx remains a delivery failure.
    redirect: 'manual', signal: AbortSignal.timeout(10000),
  });
  await response.body?.cancel();
  return response.status;
}
export default {
  async fetch(request, env, ctx) {
    const origin = request.headers.get('Origin');
    if (origin && origin !== env.APP_ORIGIN) return json({error:'İzin verilmeyen kaynak.'}, 403);
    let response;
    if (request.method === 'OPTIONS') response = new Response(null, {status:204});
    else {
      try { response = await route(request, env, ctx); }
      catch (error) {
        if (!error.status) console.error('worker_failed', {type:error.name, stack:error.stack?.split('\n').slice(1,4)});
        const status = error.status || 500;
        const path = new URL(request.url).pathname;
        const payload = {error: error.status ? error.message : 'Servise ulaşılamadı. Biraz sonra tekrar dene.'};
        if (path === '/farm' || path.startsWith('/farm/')) payload.status = status;
        response = json(payload, status);
      }
    }
    if (response.status === 101) return response;
    response = new Response(response.body, response);
    response.headers.set('Access-Control-Allow-Origin', env.APP_ORIGIN);
    response.headers.set('Access-Control-Allow-Headers', 'Authorization, Content-Type');
    response.headers.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    response.headers.set('Vary', 'Origin');
    response.headers.set('X-Content-Type-Options', 'nosniff');
    response.headers.set('Referrer-Policy', 'no-referrer');
    response.headers.set('X-Frame-Options', 'DENY');
    response.headers.set('Content-Security-Policy', "default-src 'none'; frame-ancestors 'none'");
    return response;
  },
  scheduled(_event, env, ctx) {
    // Weekly reminders are queued first so the same tick delivers them.
    ctx.waitUntil(weeklyTick(env).catch(error => console.warn('weekly_tick_failed', {type: error.name}))
      .then(() => gardenPushTick(env, Date.now()).catch(error => console.warn('garden_tick_failed', {type: error.name})))
      .then(() => deliver(env)));
    // 24 saati dolan notlar ve fotoğrafları en geç 5 dakika içinde silinir.
    ctx.waitUntil(pruneNotes(env).catch(error => console.warn('note_prune_failed', {type: error.name})));
  },
};
