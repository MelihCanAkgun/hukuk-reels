// Fotoğraflı notlar (şipşak): mantar panoda 24 saat kalan fotoğraf + alt yazı.
//
// Üç kopya, D1'de base64 metin parçaları olarak (note_photo_parts):
//  - display:  panoda görünen kopya (kare, düzenlenmiş). İki oyuncu da alır.
//  - edited:   düzenlenmiş hâl (kırpma + çıkartmalar), fotoğrafın kendi tam
//              çözünürlüğünde, en yüksek JPEG kalitesinde. Yalnız Oyuncu 1.
//  - original: galerideki orijinal. JPEG ise pikselleri yeniden sıkıştırılmaz
//              (kayıpsız); yalnız EXIF/konum/yorum atılır, yön bilgisi kalır.
//              Diğer biçimler cihazda kayıpsız PNG'ye çevrilir. Yalnız Oyuncu 1.
// Yalnız başlık çözülür ve temizlenir (Free plan CPU sınırı); görüntü verisi
// olduğu gibi saklanır. Kopyalar not süresi dolunca ya da not silinince
// silinir (pruneNotePhotos; her yazmada ve 5 dakikalık zamanlanmış görevde).

import {cleanFullJpeg, FULL_MAX_BYTES, FULL_MAX_SIDE, PART_CHARS} from './avatar.js';

export const CAPTION_MAX = 20;
export const KINDS = ['display', 'edited', 'original'];
export const DISPLAY_MAX_BYTES = 3 * 1024 * 1024;
const DISPLAY_MAX_SIDE = 4096;
// notes.deleted: 0 panoda, 1 silindi, 2 fotoğraf yükleniyor.
export const UPLOADING = 2;
const UPLOAD_GRACE = 600; // yarım kalan yükleme 10 dakika sonra temizlenir

const err = (message, status = 400) => Object.assign(new Error(message), {status});
const BAD = 'Fotoğraf geçersiz. Lütfen başka bir fotoğraf seç.';
const HIDDEN = /[\x00-\x1f\x7f-\x9f\u200b-\u200f\u2028-\u202e\u2060-\u2069\ufeff]/;

/** Alt yazı: en çok 20 karakter (emoji tek karakter sayılır), tek satır; boş olabilir. */
export function validCaption(raw) {
  const caption = typeof raw === 'string' ? raw.trim() : '';
  const count = [...new Intl.Segmenter('tr', {granularity: 'grapheme'}).segment(caption)].length;
  if (count > CAPTION_MAX || caption.length > CAPTION_MAX * 4 || HIDDEN.test(caption)) {
    throw err(`Fotoğrafın notu en fazla ${CAPTION_MAX} karakter olabilir.`);
  }
  return caption;
}

const decode = t => {
  const raw = atob(t), out = new Uint8Array(raw.length);
  for (let k = 0; k < raw.length; k++) out[k] = raw.charCodeAt(k);
  return out;
};

/**
 * Kayıpsız PNG (orijinali JPEG olmayan fotoğraflar için cihazda tuvalden
 * üretilir; tuval PNG'si üst veri taşımaz). İmza, IHDR ve IEND denetlenir.
 * Returns {text, width, height, size}.
 */
export function checkPng(text) {
  if (typeof text !== 'string' || text.length < 80 || text.length % 4) throw err(BAD);
  if (text.length > Math.ceil(FULL_MAX_BYTES / 3) * 4) throw err('Fotoğraf çok büyük.', 413);
  if (!/^[A-Za-z0-9+/]+={0,2}$/.test(text.slice(0, 64)) || !/^[A-Za-z0-9+/]+={0,2}$/.test(text.slice(-24))) throw err(BAD);
  const head = decode(text.slice(0, 44)); // 33 bayt: imza + IHDR
  const sig = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (sig.some((b, k) => head[k] !== b)) throw err(BAD);
  if (String.fromCharCode(...head.subarray(12, 16)) !== 'IHDR') throw err(BAD);
  const u32 = k => ((head[k] << 24) | (head[k + 1] << 16) | (head[k + 2] << 8) | head[k + 3]) >>> 0;
  const width = u32(16), height = u32(20);
  if (!width || !height || width > FULL_MAX_SIDE || height > FULL_MAX_SIDE) throw err(BAD);
  const tail = decode(text.slice(-24));
  const iend = [0, 0, 0, 0, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82];
  if (iend.some((b, k) => tail[tail.length - 12 + k] !== b)) throw err(BAD);
  const pad = text.endsWith('==') ? 2 : text.endsWith('=') ? 1 : 0;
  return {text, width, height, size: text.length / 4 * 3 - pad};
}

// Sürüm etiketi: başı, sonu ve uzunluğu (Free planın 10 ms CPU sınırı için
// megabaytlarca metnin tamamı özetlenmez; zaman damgası da eklenir).
async function versionOf(text) {
  const sample = `${text.length}:${Date.now()}:${text.slice(0, 65536)}:${text.slice(-4096)}`;
  const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(sample)));
  return [...digest.slice(0, 10)].map(x => x.toString(16).padStart(2, '0')).join('');
}

/** Parçalar önce, sonra kopya bilgisi (yarım kalan yazım görünmez). */
async function store(env, noteId, kind, type, info) {
  const parts = Math.ceil(info.text.length / PART_CHARS);
  for (let p = 0; p < parts; p++) {
    await env.DB.prepare('INSERT OR REPLACE INTO note_photo_parts(note_id, kind, part, data) VALUES (?, ?, ?, ?)')
      .bind(noteId, kind, p, info.text.slice(p * PART_CHARS, (p + 1) * PART_CHARS)).run();
  }
  await env.DB.prepare(`INSERT OR REPLACE INTO note_photo_files(note_id, kind, type, size, width, height, parts)
    VALUES (?, ?, ?, ?, ?, ?, ?)`).bind(noteId, kind, type, info.size, info.width, info.height, parts).run();
  await env.DB.prepare('DELETE FROM note_photo_parts WHERE note_id = ? AND kind = ? AND part >= ?')
    .bind(noteId, kind, parts).run();
}

async function readText(request, limit) {
  if (Number(request.headers.get('Content-Length') || 0) > limit) throw err('Fotoğraf çok büyük.', 413);
  const text = await request.text();
  if (text.length > limit) throw err('Fotoğraf çok büyük.', 413);
  return text;
}

/**
 * Süresi dolan, silinen ya da yarım kalan notların fotoğraf kopyalarını siler.
 * `ttl`: not ömrü (saniye).
 */
export async function pruneNotePhotos(env, ttl) {
  const now = Math.floor(Date.now() / 1000);
  // Panoda (0) ya da yeni başlamış yüklemede (2) olmayan notların kopyaları gider.
  const keep = `SELECT id FROM notes WHERE created > ? AND (deleted = 0 OR (deleted = ${UPLOADING} AND created > ?))`;
  await env.DB.prepare(`DELETE FROM note_photo_parts WHERE note_id NOT IN (${keep})`).bind(now - ttl, now - UPLOAD_GRACE).run();
  await env.DB.prepare(`DELETE FROM note_photo_files WHERE note_id NOT IN (${keep})`).bind(now - ttl, now - UPLOAD_GRACE).run();
  await env.DB.prepare(`UPDATE notes SET deleted = 1 WHERE deleted = ${UPLOADING} AND created <= ?`)
    .bind(now - UPLOAD_GRACE).run();
}

/**
 * POST /notes/photo  gövde: "<{"caption": "..."}>\n<display JPEG base64>"
 * Not yükleniyor (2) olarak eklenir, panodaki kopya yazılır, sonra panoya
 * çıkar. `publish(noteId)` bildirimi ve yanıtı hazırlar.
 */
export async function addPhotoNote(request, env, player, ttl, publish) {
  const text = await readText(request, Math.ceil(DISPLAY_MAX_BYTES / 3) * 4 + 1024);
  const nl = text.indexOf('\n');
  if (nl < 0 || nl > 1000) throw err('Geçersiz istek.');
  let meta;
  try { meta = JSON.parse(text.slice(0, nl)); } catch { throw err('Geçersiz istek.'); }
  const caption = validCaption(meta?.caption);
  const info = cleanFullJpeg(text.slice(nl + 1), {maxBytes: DISPLAY_MAX_BYTES});
  if (info.width > DISPLAY_MAX_SIDE || info.height > DISPLAY_MAX_SIDE) throw err(BAD);
  const now = Math.floor(Date.now() / 1000);
  const active = await env.DB.prepare('SELECT id FROM notes WHERE player_id = ? AND deleted IN (0, 2) AND created > ?')
    .bind(player.id, now - ttl).first();
  if (active) throw err('Panoda zaten bir notun var. Yeni not için önce onu sil.', 409);
  const version = await versionOf(info.text);
  const row = await env.DB.prepare(`INSERT INTO notes(player_id, text, created, deleted, photo)
    VALUES (?, ?, ?, ${UPLOADING}, ?) RETURNING id`).bind(player.id, caption, now, version).first();
  try {
    await store(env, row.id, 'display', 'jpeg', info);
  } catch (e) {
    await env.DB.prepare('UPDATE notes SET deleted = 1 WHERE id = ?').bind(row.id).run();
    throw e;
  }
  await env.DB.prepare('UPDATE notes SET deleted = 0 WHERE id = ?').bind(row.id).run();
  return publish(row.id);
}

/**
 * POST /notes/photo/full?id=N&kind=edited|original&type=jpeg|png  gövde: base64
 * Yalnız notun sahibi, not panodayken, kopya başına bir kez.
 */
export async function addPhotoCopy(request, env, player, ttl) {
  const url = new URL(request.url);
  const id = Number(url.searchParams.get('id'));
  const kind = url.searchParams.get('kind');
  const type = url.searchParams.get('type') || 'jpeg';
  if (!Number.isSafeInteger(id) || (kind !== 'edited' && kind !== 'original') ||
      (type !== 'jpeg' && type !== 'png') || (kind === 'edited' && type !== 'jpeg')) throw err('Geçersiz istek.');
  const now = Math.floor(Date.now() / 1000);
  const note = await env.DB.prepare('SELECT id FROM notes WHERE id = ? AND player_id = ? AND deleted = 0 AND created > ? AND photo IS NOT NULL')
    .bind(id, player.id, now - ttl).first();
  if (!note) throw err('Not bulunamadı.', 404);
  const exists = await env.DB.prepare('SELECT 1 AS x FROM note_photo_files WHERE note_id = ? AND kind = ?').bind(id, kind).first();
  if (exists) throw err('Bu kopya zaten yüklendi.', 409);
  const text = await readText(request, Math.ceil(FULL_MAX_BYTES / 3) * 4 + 16);
  const info = type === 'png' ? checkPng(text) : cleanFullJpeg(text, {keepOrientation: kind === 'original'});
  await store(env, id, kind, type, info);
  const {results} = await env.DB.prepare('SELECT kind FROM note_photo_files WHERE note_id = ? ORDER BY kind').bind(id).all();
  return {ok: true, id, files: results.map(r => r.kind)};
}

/**
 * GET /notes/photo?id=N&kind=display|edited|original → base64 metin (akış).
 * display iki oyuncuya; edited/original yalnız Oyuncu 1'e (yönetici).
 */
export async function readPhotoCopy(request, env, player, ttl) {
  const url = new URL(request.url);
  const id = Number(url.searchParams.get('id'));
  const kind = url.searchParams.get('kind') || 'display';
  if (!Number.isSafeInteger(id) || !KINDS.includes(kind)) throw err('Geçersiz istek.');
  if (kind !== 'display' && player.id !== 1) throw err('Tam kalite fotoğrafları yalnız yönetici indirebilir.', 403);
  const now = Math.floor(Date.now() / 1000);
  const meta = await env.DB.prepare(`SELECT n.photo AS version, f.type, f.size, f.parts, f.width, f.height
    FROM notes n JOIN note_photo_files f ON f.note_id = n.id AND f.kind = ?
    WHERE n.id = ? AND n.deleted = 0 AND n.created > ?`).bind(kind, id, now - ttl).first();
  if (!meta) throw err('Fotoğraf bulunamadı (süresi dolmuş olabilir).', 404);
  let part = 0;
  const encoder = new TextEncoder();
  const body = new ReadableStream({
    async pull(controller) {
      if (part >= meta.parts) { controller.close(); return; }
      const row = await env.DB.prepare('SELECT data FROM note_photo_parts WHERE note_id = ? AND kind = ? AND part = ?')
        .bind(id, kind, part++).first();
      if (!row) { controller.error(new Error('missing part')); return; }
      controller.enqueue(encoder.encode(row.data));
    },
  });
  return new Response(body, {headers: {
    'Content-Type': 'text/plain; charset=utf-8',
    'Content-Disposition': 'attachment',
    'Cache-Control': 'no-store',
    'X-Photo-Version': meta.version,
    'X-Photo-Type': meta.type,
    'X-Photo-Size': String(meta.size),
    'X-Photo-Width': String(meta.width),
    'X-Photo-Height': String(meta.height),
    'Access-Control-Expose-Headers': 'X-Photo-Version, X-Photo-Type, X-Photo-Size, X-Photo-Width, X-Photo-Height',
  }});
}

