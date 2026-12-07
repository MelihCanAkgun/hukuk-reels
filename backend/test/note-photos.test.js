import {test} from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import worker, {tokenHash} from '../src/worker.js';
import {ORIENTATION_APP1} from '../src/avatar.js';
import {validCaption, checkPng} from '../src/note-photos.js';

const tokens = ['a'.repeat(43), 'b'.repeat(43)];
async function setup() {
  const db = new DatabaseSync(':memory:');
  db.exec(readFileSync(new URL('../schema.sql', import.meta.url), 'utf8'));
  for (let i = 0; i < 2; i++) db.prepare('INSERT INTO players(id, token_hash, name, active) VALUES (?, ?, ?, 1)')
    .run(i + 1, await tokenHash(tokens[i]), ['mqcan', 'ari'][i]);
  const env = {APP_ORIGIN: 'https://app.example', APP_URL: 'https://app.example/', DB: {prepare(sql) {
    let args = [];
    const stmt = db.prepare(sql);
    return {bind(...v) { args = v; return this; }, async first() { return stmt.get(...args) || null; },
      async all() { return {results: stmt.all(...args)}; }, async run() { return stmt.run(...args); }};
  }}};
  const waits = [];
  async function call(path, body, id = 0, {json = true} = {}) {
    const response = await worker.fetch(new Request('https://worker.example' + path, {
      method: body === undefined ? 'GET' : 'POST',
      headers: {Origin: env.APP_ORIGIN, Authorization: 'Bearer ' + tokens[id]},
      ...(body === undefined ? {} : {body: typeof body === 'string' ? body : JSON.stringify(body)}),
    }), env, {waitUntil(p) { waits.push(p); }});
    const text = await response.text();
    let data = text;
    if (json) try { data = JSON.parse(text); } catch { /* düz metin */ }
    return {status: response.status, headers: response.headers, data};
  }
  async function tick() {
    worker.scheduled({}, env, {waitUntil(p) { waits.push(p); }});
    await Promise.allSettled(waits.splice(0));
  }
  const count = table => db.prepare(`SELECT COUNT(*) AS n FROM ${table}`).get().n;
  return {db, call, tick, count};
}
const now = () => Math.floor(Date.now() / 1000);

function jpeg({width = 640, height = 640, exif = true, orientation = 0, pad = 300} = {}) {
  const seg = (m, payload) => [0xFF, m, (payload.length + 2) >> 8, (payload.length + 2) & 255, ...payload];
  const ascii = s => [...s].map(c => c.charCodeAt(0));
  return new Uint8Array([
    0xFF, 0xD8,
    ...seg(0xE0, ascii('JFIF\0').concat([1, 1, 0, 0, 1, 0, 1, 0, 0])),
    ...(orientation ? ORIENTATION_APP1(orientation) : []),
    ...(exif ? seg(0xE1, ascii('Exif\0\0GPS 41.0082N 28.9784E iPhone')) : []),
    ...(exif ? seg(0xFE, ascii('secret comment')) : []),
    ...seg(0xC0, [8, height >> 8, height & 255, width >> 8, width & 255, 1, 1, 0x11, 0]),
    ...seg(0xDA, [1, 1, 0, 0, 63, 0]),
    ...new Array(pad).fill(0x2A),
    0xFF, 0xD9,
  ]);
}
function png(width = 800, height = 600) {
  const u32 = v => [(v >>> 24) & 255, (v >>> 16) & 255, (v >>> 8) & 255, v & 255];
  return new Uint8Array([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 13, 0x49, 0x48, 0x44, 0x52,
    ...u32(width), ...u32(height), 8, 6, 0, 0, 0, 1, 2, 3, 4, ...new Array(120).fill(7),
    0, 0, 0, 0, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82]);
}
const b64 = bytes => Buffer.from(bytes).toString('base64');
const latin = text => Buffer.from(text, 'base64').toString('latin1');
const photoBody = (caption, bytes = jpeg()) => JSON.stringify({caption}) + '\n' + b64(bytes);

test('photo note: display copy for both players, caption, notification, no EXIF', async () => {
  const {db, call} = await setup();
  const r = await call('/notes/photo', photoBody('  güneş 🌞  '), 1);
  assert.equal(r.status, 200, JSON.stringify(r.data));
  const [note] = r.data.notes;
  assert.equal(note.player, 2); assert.equal(note.text, 'güneş 🌞');
  assert.match(note.photo, /^[0-9a-f]{20}$/); assert.deepEqual(note.files, ['display']);
  assert.equal(note.expires - note.created, 86400);
  const n = db.prepare('SELECT player_id, title FROM notifications').all().map(x => ({...x}));
  assert.deepEqual(n, [{player_id: 1, title: 'ari panoya fotoğraf bıraktı! 📸'}]);
  for (const id of [0, 1]) {
    const d = await call(`/notes/photo?id=${note.id}`, undefined, id, {json: false});
    assert.equal(d.status, 200);
    assert.equal(d.headers.get('X-Photo-Version'), note.photo);
    assert.equal(d.headers.get('Cache-Control'), 'no-store');
    const text = latin(d.data);
    assert.ok(text.includes('JFIF') && !text.includes('GPS') && !text.includes('secret'));
  }
  // Yazılı not gibi oyuncu başına bir not.
  assert.equal((await call('/notes/photo', photoBody(''), 1)).status, 409);
  assert.equal((await call('/notes', {text: 'merhaba'}, 1)).status, 409);
  assert.equal((await call('/notes', {text: 'merhaba'}, 0)).status, 200);
  assert.equal((await call('/notes/photo', photoBody(''), 0)).status, 409);
});

test('caption: at most 20 characters (emoji count as one), single line, no hidden characters', async () => {
  assert.equal(validCaption(''), '');
  assert.equal(validCaption('🌷'.repeat(20)), '🌷'.repeat(20));
  assert.equal(validCaption('a'.repeat(20)), 'a'.repeat(20));
  for (const bad of ['a'.repeat(21), '🌷'.repeat(21), 'iki\nsatır', 'gizli‮metin', 42]) {
    if (typeof bad === 'string') assert.throws(() => validCaption(bad), /20 karakter/);
  }
  const {call} = await setup();
  assert.equal((await call('/notes/photo', photoBody('a'.repeat(21)), 1)).status, 400);
  assert.equal((await call('/notes/photo', 'not-json\n' + b64(jpeg()), 1)).status, 400);
  assert.equal((await call('/notes/photo', JSON.stringify({caption: ''}) + '\n' + b64(png()), 1)).status, 400);
  assert.equal((await call('/notes/photo', JSON.stringify({caption: ''}) + '\n' + b64(jpeg({width: 5000})), 1)).status, 400);
});

test('full copies: owner only, once per kind; original keeps orientation but not GPS; admin-only download', async () => {
  const {call} = await setup();
  const id = (await call('/notes/photo', photoBody('tatil'), 1)).data.notes[0].id;
  const edited = b64(jpeg({width: 3024, height: 3024}));
  assert.equal((await call(`/notes/photo/full?id=${id}&kind=edited`, edited, 0)).status, 404); // başkasının notu
  const e = await call(`/notes/photo/full?id=${id}&kind=edited`, edited, 1);
  assert.equal(e.status, 200); assert.deepEqual(e.data.files, ['display', 'edited']);
  assert.equal((await call(`/notes/photo/full?id=${id}&kind=edited`, edited, 1)).status, 409);
  assert.equal((await call(`/notes/photo/full?id=${id}&kind=edited&type=png`, b64(png()), 1)).status, 400);
  assert.equal((await call(`/notes/photo/full?id=${id}&kind=bogus`, edited, 1)).status, 400);
  const original = b64(jpeg({width: 4032, height: 3024, orientation: 6}));
  const o = await call(`/notes/photo/full?id=${id}&kind=original`, original, 1);
  assert.equal(o.status, 200); assert.deepEqual(o.data.files, ['display', 'edited', 'original']);
  assert.deepEqual((await call('/home')).data.notes[0].files, ['display', 'edited', 'original']);
  // İndirme: yalnız Oyuncu 1.
  assert.equal((await call(`/notes/photo?id=${id}&kind=original`, undefined, 1)).status, 403);
  assert.equal((await call(`/notes/photo?id=${id}&kind=edited`, undefined, 1)).status, 403);
  const d = await call(`/notes/photo?id=${id}&kind=original`, undefined, 0, {json: false});
  assert.equal(d.status, 200);
  assert.equal(d.headers.get('X-Photo-Type'), 'jpeg');
  assert.equal(d.headers.get('X-Photo-Width'), '4032');
  const bytes = Buffer.from(d.data, 'base64');
  const text = bytes.toString('latin1');
  assert.ok(!text.includes('GPS') && !text.includes('secret'));
  // Yalnız yön bilgisini taşıyan APP1 kalır (değer 6 = 90° döndürülmüş).
  const at = bytes.indexOf(Buffer.from(ORIENTATION_APP1(6)));
  assert.ok(at > 0);
  // Görüntü verisi baytı baytına aynı.
  assert.ok(bytes.subarray(-302).equals(Buffer.from(jpeg({pad: 300}).subarray(-302))));
  const ed = await call(`/notes/photo?id=${id}&kind=edited`, undefined, 0, {json: false});
  assert.equal(ed.headers.get('X-Photo-Width'), '3024');
});

test('non-JPEG originals are accepted as lossless PNG', async () => {
  assert.deepEqual(Object.keys(checkPng(b64(png(800, 600)))).sort(), ['height', 'size', 'text', 'width']);
  assert.throws(() => checkPng(b64(jpeg())), /geçersiz/);
  const {call} = await setup();
  const id = (await call('/notes/photo', photoBody(''), 0)).data.notes[0].id;
  const r = await call(`/notes/photo/full?id=${id}&kind=original&type=png`, b64(png(800, 600)), 0);
  assert.equal(r.status, 200);
  const d = await call(`/notes/photo?id=${id}&kind=original`, undefined, 0, {json: false});
  assert.equal(d.headers.get('X-Photo-Type'), 'png');
  assert.equal(d.data, b64(png(800, 600)));
});

test('photos are deleted with the note, after 24 hours, and when an upload never finishes', async () => {
  const {db, call, tick, count} = await setup();
  const id = (await call('/notes/photo', photoBody('a'), 1)).data.notes[0].id;
  await call(`/notes/photo/full?id=${id}&kind=edited`, b64(jpeg()), 1);
  assert.equal(count('note_photo_files'), 2);
  // Oyuncu 1 (yönetici) diğerinin notunu kaldırır: kopyalar hemen gider.
  await call('/notes/delete', {id}, 0);
  assert.equal(count('note_photo_files'), 0); assert.equal(count('note_photo_parts'), 0);
  assert.equal((await call(`/notes/photo?id=${id}`, undefined, 0)).status, 404);
  // Süresi dolan not: zamanlanmış görev siler.
  const id2 = (await call('/notes/photo', photoBody('b'), 0)).data.notes[0].id;
  assert.equal(count('note_photo_parts'), 1);
  db.prepare('UPDATE notes SET created = ? WHERE id = ?').run(now() - 86401, id2);
  assert.deepEqual((await call('/home')).data.notes, []);
  assert.equal((await call(`/notes/photo?id=${id2}`, undefined, 0)).status, 404);
  await tick();
  assert.equal(count('note_photo_parts'), 0);
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM notes WHERE id = ?').get(id2).n, 0);
  // Yarım kalan yükleme (2) panoda görünmez, 10 dakika sonra temizlenir.
  db.prepare('INSERT INTO notes(id, player_id, text, created, deleted, photo) VALUES (99, 2, ?, ?, 2, ?)').run('', now() - 700, 'x');
  db.prepare("INSERT INTO note_photo_parts(note_id, kind, part, data) VALUES (99, 'display', 0, 'AAAA')").run();
  await tick();
  assert.equal(count('note_photo_parts'), 0);
  assert.equal(db.prepare('SELECT deleted FROM notes WHERE id = 99').get().deleted, 1);
  // Yeni başlamış yükleme korunur ve oyuncunun ikinci notunu engeller.
  db.prepare('INSERT INTO notes(id, player_id, text, created, deleted, photo) VALUES (100, 2, ?, ?, 2, ?)').run('', now() - 5, 'y');
  db.prepare("INSERT INTO note_photo_parts(note_id, kind, part, data) VALUES (100, 'display', 0, 'AAAA')").run();
  await tick();
  assert.equal(count('note_photo_parts'), 1);
  assert.equal((await call('/notes', {text: 'x'}, 1)).status, 409);
});

test('large photos: multi-part storage round-trips byte for byte; limits enforced', async () => {
  const {call, count} = await setup();
  const display = jpeg({width: 1440, height: 1440, pad: 2_000_000});
  const r = await call('/notes/photo', photoBody('büyük', display), 1);
  assert.equal(r.status, 200, JSON.stringify(r.data));
  const id = r.data.notes[0].id;
  const original = jpeg({width: 8000, height: 6000, pad: 9_000_000});
  assert.equal((await call(`/notes/photo/full?id=${id}&kind=original`, b64(original), 1)).status, 200);
  const parts = bytes => Math.ceil(b64(bytes).length / 1_000_000);
  assert.equal(count('note_photo_parts'), parts(display) + parts(original)); // 1M karakterlik parçalar
  const d = await call(`/notes/photo?id=${id}&kind=original`, undefined, 0, {json: false});
  const back = Buffer.from(d.data, 'base64');
  const text = back.toString('latin1', 0, 200);
  assert.ok(!text.includes('GPS'));
  assert.ok(back.subarray(-9_000_002).equals(Buffer.from(original.subarray(-9_000_002))));
  assert.equal(Number(d.headers.get('X-Photo-Size')), back.length);
  // Panodaki kopya en çok 3 MB, tam kalite en çok 12 MB.
  assert.equal((await call('/notes/photo', photoBody('', jpeg({pad: 3_200_000})), 0)).status, 413);
  const id0 = (await call('/notes/photo', photoBody(''), 0)).data.notes.find(n => n.player === 1).id;
  assert.equal((await call(`/notes/photo/full?id=${id0}&kind=edited`, b64(jpeg({pad: 12_600_000})), 0)).status, 413);
});
