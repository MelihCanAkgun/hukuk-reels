// Fotoğraflı notların orijinal kopyası: üst veri atılır, görüntü verisi
// baytı baytına aynı kalır, yön bilgisi tek başına korunur (web/avatar.js).
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const window = {};
vm.runInNewContext(fs.readFileSync('web/avatar.js', 'utf8'), {window, document: {}, URL, Image: class {}, Blob, FileReader: class {}, matchMedia: () => ({matches: false}), navigator: {}});
const {stripJpeg, exifOrientation} = window.hukukNotePhotoInternals;

const seg = (m, payload) => [0xFF, m, (payload.length + 2) >> 8, (payload.length + 2) & 255, ...payload];
const ascii = s => [...s].map(c => c.charCodeAt(0));
// Gerçek EXIF: TIFF başlığı + IFD0 içinde Make ve Orientation, GPS göstergesi.
function exif(orientation, bigEndian = false) {
  const u16 = v => bigEndian ? [v >> 8, v & 255] : [v & 255, v >> 8];
  const u32 = v => bigEndian ? [v >>> 24, (v >> 16) & 255, (v >> 8) & 255, v & 255] : [v & 255, (v >> 8) & 255, (v >> 16) & 255, v >>> 24];
  const tiff = [...(bigEndian ? [0x4D, 0x4D] : [0x49, 0x49]), ...u16(42), ...u32(8), ...u16(3),
    ...u16(0x010F), ...u16(2), ...u32(4), ...ascii('App\0'),
    ...u16(0x0112), ...u16(3), ...u32(1), ...u16(orientation), 0, 0,
    ...u16(0x8825), ...u16(4), ...u32(1), ...u32(0), ...u32(0), ...ascii('GPS 41.0N 28.9E')];
  return seg(0xE1, [...ascii('Exif\0\0'), ...tiff]);
}
const scan = [...seg(0xDA, [1, 1, 0, 0, 63, 0]), 0x12, 0xFF, 0x00, 0x34, 0xFF, 0xD3, 0x56, ...new Array(500).fill(0x2A), 0xFF, 0xD9];
function photo({orientation = 6, bigEndian = false, trailer = true} = {}) {
  return new Uint8Array([0xFF, 0xD8, ...exif(orientation, bigEndian),
    ...seg(0xE0, ascii('JFIF\0').concat([1, 1, 0, 0, 1, 0, 1, 0, 0])),
    ...seg(0xE1, ascii('http://ns.adobe.com/xap/1.0/\0<x:xmpmeta>location</x:xmpmeta>')),
    ...seg(0xE2, ascii('ICC_PROFILE\0\x01\x01Display P3')),
    ...seg(0xE2, ascii('MPF\0secondary image index')),
    ...seg(0xFE, ascii('secret comment')),
    ...seg(0xDB, new Array(65).fill(1)),
    ...seg(0xC0, [8, 0x0B, 0xD0, 0x0F, 0xC0, 1, 1, 0x11, 0]),
    ...seg(0xC4, new Array(30).fill(2)),
    ...scan,
    // iPhone: ana görüntüden sonra ek (derinlik/HDR) görüntü.
    ...(trailer ? [0xFF, 0xD8, ...seg(0xE0, ascii('aux')), 0xFF, 0xD9] : [])]);
}
const latin = b => Buffer.from(b).toString('latin1');
const has = (b, part) => Buffer.from(b).indexOf(Buffer.from(part)) >= 0;

for (const bigEndian of [false, true]) {
  const src = photo({bigEndian});
  const app1 = [...src.subarray(2)].slice(0, 4);
  assert.equal(exifOrientation(src, 2, (app1[2] << 8) | app1[3]), 6);
  const out = stripJpeg(src);
  const text = latin(out);
  for (const gone of ['GPS', 'xmpmeta', 'secret', 'MPF', 'aux', 'App\0']) assert.ok(!text.includes(gone), gone);
  assert.ok(text.includes('JFIF') && text.includes('ICC_PROFILE') && text.includes('Display P3'));
  // JFIF hemen başta, ardından yalnız yön taşıyan APP1 (değer 6).
  assert.deepEqual([...out.subarray(0, 4)], [0xFF, 0xD8, 0xFF, 0xE0]);
  assert.ok(has(out, [0xFF, 0xE1, 0, 34, 0x45, 0x78, 0x69, 0x66, 0, 0, 0x49, 0x49, 0x2A, 0, 8, 0, 0, 0, 1, 0, 0x12, 0x01, 3, 0, 1, 0, 0, 0, 6, 0]));
  // Tablolar ve tarama verisi baytı baytına aynı; ana EOI ile biter.
  assert.ok(has(out, scan));
  assert.deepEqual([...out.subarray(-2)], [0xFF, 0xD9]);
  assert.ok(has(out, seg(0xDB, new Array(65).fill(1))) && has(out, seg(0xC4, new Array(30).fill(2))));
}
// Yön 1 (düz) ya da yoksa APP1 hiç eklenmez.
assert.ok(!latin(stripJpeg(photo({orientation: 1}))).includes('Exif'));
// Bozuk dosyalar tuvale düşer.
assert.equal(stripJpeg(new Uint8Array([1, 2, 3])), null);
assert.equal(stripJpeg(photo().subarray(0, 120)), null);
console.log('Note photo original: metadata stripped, image data byte-identical, orientation kept.');
