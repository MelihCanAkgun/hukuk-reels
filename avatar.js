'use strict';
// Profil fotoğrafı: seçici, kare kırpılmış + çıkartmalı 320 px görüntü
// kopyası, yönetici için orijinal boyutlu tam kalite kopya ve kaydetme.
(() => {
  const SIZE = 320;
  function load(file) {
    return new Promise((resolve, reject) => {
      const url = URL.createObjectURL(file);
      const img = new Image();
      img.onload = () => { URL.revokeObjectURL(url); resolve(img); };
      img.onerror = () => { URL.revokeObjectURL(url); reject(new Error('Bu fotoğraf açılamadı.')); };
      img.src = url;
    });
  }
  // Yönetici için: sunucudaki profil fotoğrafını cihaza kaydeder. Dokunmatik
  // cihazlarda paylaşım sayfası açılır ("Resmi Kaydet" → Fotoğraflar);
  // diğerlerinde dosya olarak iner. Dosya dokunuşun içinde hazırlanır ki
  // tarayıcı paylaşım iznini düşürmesin.
  // type: 'image/jpeg' (varsayılan) ya da 'image/png' (fotoğraflı notların orijinali).
  window.hukukSaveAvatar = async (b64, filename, type) => {
    try {
      const raw = atob(b64);
      const bytes = new Uint8Array(raw.length);
      for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
      const file = new File([bytes], filename, {type: type === 'image/png' ? 'image/png' : 'image/jpeg'});
      if (navigator.canShare && matchMedia('(pointer: coarse)').matches && navigator.canShare({files: [file]})) {
        try { await navigator.share({files: [file]}); return 'shared'; }
        catch (e) {
          if (e && e.name === 'AbortError') return '';
          // İndirme sürünce dokunuş izni düşer: kullanıcı tekrar dokunsun.
          if (e && e.name === 'NotAllowedError') return 'retry';
        }
      }
      const url = URL.createObjectURL(file);
      const a = document.createElement('a');
      a.href = url;
      a.download = filename;
      a.style.display = 'none';
      document.body.appendChild(a);
      a.click();
      a.remove();
      setTimeout(() => URL.revokeObjectURL(url), 30000);
      return 'downloaded';
    } catch (e) {
      return 'error:' + ((e && e.message) || 'Fotoğraf indirilemedi.');
    }
  };
  // ── Tam kalite + düzenleyici ──
  // Seçilen fotoğraf (çözülmüş, tam çözünürlük) yalnız bu kapanışta tutulur;
  // Flutter düzenleyiciye küçük bir önizleme gider, son çizim burada tam
  // çözünürlükte yapılır. EXIF/konum canvas'tan geçince zaten düşer.
  const FULL_MAX_BYTES = 12 * 1024 * 1024;
  const PREVIEW_SIDE = 1280;
  let source = null;                    // {img, w, h, file}
  let pendingFull = '';                 // son çizilen tam JPEG (base64)

  function canvasOf(w, h) {
    const c = document.createElement('canvas');
    c.width = w; c.height = h;
    return c;
  }
  const free = c => { c.width = c.height = 0; };
  const blobOf = (canvas, q) => new Promise((res, rej) =>
    canvas.toBlob(b => b ? res(b) : rej(new Error('Fotoğraf kaydedilemedi (bellek yetersiz olabilir).')), 'image/jpeg', q));
  const base64Of = blob => new Promise((res, rej) => {
    const r = new FileReader();
    r.onload = () => res(String(r.result).replace(/^data:[^,]*,/, ''));
    r.onerror = () => rej(new Error('Fotoğraf okunamadı.'));
    r.readAsDataURL(blob);
  });
  // Büyük küçültmelerde yarıya yarıya inerek kenar tırtıklarını önler.
  function downscale(src, side) {
    let cur = src, w = src.width;
    while (w / 2 > side) {
      w = Math.round(w / 2);
      const next = canvasOf(w, w);
      const ctx = next.getContext('2d');
      ctx.imageSmoothingQuality = 'high';
      ctx.drawImage(cur, 0, 0, w, w);
      if (cur !== src) free(cur);
      cur = next;
    }
    const out = canvasOf(side, side);
    const ctx = out.getContext('2d');
    ctx.imageSmoothingQuality = 'high';
    ctx.drawImage(cur, 0, 0, side, side);
    if (cur !== src) free(cur);
    return out;
  }

  window.hukukPickAvatarSource = () => new Promise((resolve) => {
    const input = document.createElement('input');
    input.type = 'file';
    input.accept = 'image/*';
    input.style.display = 'none';
    let done = false;
    const finish = (value) => { if (done) return; done = true; input.remove(); resolve(value); };
    input.addEventListener('change', async () => {
      const file = input.files && input.files[0];
      if (!file) return finish('');
      try {
        if (!file.type.startsWith('image/')) throw new Error('Lütfen bir fotoğraf seç.');
        const img = await load(file);
        const w = img.naturalWidth, h = img.naturalHeight;
        if (!w || !h) throw new Error('Bu fotoğraf açılamadı.');
        source = {img, w, h, file};
        const k = Math.min(1, PREVIEW_SIDE / Math.max(w, h));
        const pc = canvasOf(Math.round(w * k), Math.round(h * k));
        const ctx = pc.getContext('2d');
        ctx.imageSmoothingQuality = 'high';
        ctx.drawImage(img, 0, 0, pc.width, pc.height);
        const preview = pc.toDataURL('image/jpeg', 0.85);
        free(pc);
        finish(JSON.stringify({w, h, preview}));
      } catch (e) { finish('error:' + (e.message || 'Fotoğraf okunamadı.')); }
    });
    input.addEventListener('cancel', () => finish(''));
    document.body.appendChild(input);
    input.click();
  });

  function drawPixels(ctx, rows, palette, ox, oy, px) {
    for (let y = 0; y < rows.length; y++) {
      const y0 = Math.round(oy + y * px), y1 = Math.round(oy + (y + 1) * px);
      for (let x = 0; x < rows[y].length; x++) {
        const ch = rows[y][x];
        if (ch === '.') continue;
        const x0 = Math.round(ox + x * px), x1 = Math.round(ox + (x + 1) * px);
        ctx.fillStyle = palette[ch];
        ctx.fillRect(x0, y0, Math.max(1, x1 - x0), Math.max(1, y1 - y0));
      }
    }
  }

  function drawSticker(ctx, st, S) {
    const rows = st.rows, cols = rows[0].length, n = rows.length;
    const box = st.size * S, px = box / Math.max(cols, n);
    const w = cols * px, h = n * px;
    const cx = st.x * S + box / 2, cy = st.y * S + box / 2;
    const rot = Number(st.rot) || 0;
    if (!rot) {
      drawPixels(ctx, rows, st.palette, cx - w / 2, cy - h / 2, px);
      return;
    }
    // Döndürülmüş: önce düz hâlini ayrı tuvale tam piksellerle çiz, sonra bütün
    // olarak döndür (kareler arasında ince dikiş çizgisi kalmaz).
    const ip = Math.max(1, Math.ceil(px));
    const off = canvasOf(cols * ip, n * ip);
    drawPixels(off.getContext('2d'), rows, st.palette, 0, 0, ip);
    ctx.save();
    ctx.translate(cx, cy);
    ctx.rotate(rot);
    ctx.imageSmoothingEnabled = true;
    ctx.imageSmoothingQuality = 'high';
    ctx.drawImage(off, -w / 2, -h / 2, w, h);
    ctx.restore();
    free(off);
  }

  // Orijinalin sığabileceği en büyük boyut: iOS Safari tuvali ~16.7 MP ile
  // sınırlı, sunucu kenar başına 8192 px kabul ediyor. Normal telefon
  // fotoğrafları (12 MP) olduğu gibi, küçültülmeden geçer.
  const FULL_MAX_AREA = 16_777_216;
  const SERVER_MAX_SIDE = 8192;
  function fullSize(w, h) {
    const k = Math.min(1, Math.sqrt(FULL_MAX_AREA / (w * h)), SERVER_MAX_SIDE / Math.max(w, h));
    return [Math.max(1, Math.floor(w * k)), Math.max(1, Math.floor(h * k))];
  }

  /**
   * spec: {out, bg, img:{x,y,w,h}, stickers:[{rows, palette, x, y, size}]}
   * — konumlar kare çerçevenin kenarına (1.0) göre. Kare kırpma + çıkartmalar
   * yalnız uygulamada görünen 320 px kopya içindir. Yönetici için saklanan tam
   * kalite kopya, galerideki ORİJİNAL fotoğraftır: kırpılmamış, çıkartmasız,
   * kendi en-boy oranı ve çözünürlüğünde (yalnız EXIF/konum düşer).
   */
  window.hukukRenderAvatar = async (raw) => {
    let full, square;
    try {
      if (!source) throw new Error('Önce bir fotoğraf seç.');
      const spec = JSON.parse(raw);
      // 1) Uygulama görüntüsü: kare kırpma + çıkartmalar.
      const S = Math.max(SIZE, Math.min(1280, Math.round(spec.out) || SIZE));
      square = canvasOf(S, S);
      const sctx = square.getContext('2d');
      sctx.fillStyle = spec.bg || '#170B12';
      sctx.fillRect(0, 0, S, S);
      sctx.imageSmoothingQuality = 'high';
      const r = spec.img;
      sctx.drawImage(source.img, r.x * S, r.y * S, r.w * S, r.h * S);
      sctx.imageSmoothingEnabled = false;
      for (const st of spec.stickers || []) drawSticker(sctx, st, S);
      const small = downscale(square, SIZE);
      const thumb = small.toDataURL('image/jpeg', 0.86);
      free(small);
      free(square); square = null;
      // 2) Tam kalite: orijinal fotoğraf, olduğu gibi.
      const [W, H] = fullSize(source.w, source.h);
      full = canvasOf(W, H);
      const ctx = full.getContext('2d');
      ctx.fillStyle = '#FFFFFF'; // şeffaf PNG'ler siyaha dönmesin
      ctx.fillRect(0, 0, W, H);
      ctx.imageSmoothingQuality = 'high';
      ctx.drawImage(source.img, 0, 0, W, H);
      let blob;
      for (const q of [0.95, 0.92, 0.88, 0.82]) {
        blob = await blobOf(full, q);
        if (blob.size <= FULL_MAX_BYTES) break;
      }
      if (blob.size > FULL_MAX_BYTES) throw new Error('Fotoğraf çok büyük.');
      pendingFull = await base64Of(blob);
      return JSON.stringify({thumb, width: W, height: H, bytes: blob.size});
    } catch (e) {
      pendingFull = '';
      return 'error:' + ((e && e.message) || 'Fotoğraf hazırlanamadı.');
    } finally {
      if (full) free(full);
      if (square) free(square);
    }
  };
  // social.js yüklerken bir kez alır (bellekte megabaytlarca metin kalmasın).
  window.hukukTakeAvatarFull = () => { const v = pendingFull; pendingFull = ''; return v; };
  window.hukukForgetAvatarSource = () => { source = null; pendingFull = ''; pendingNote = null; };

  // ── Fotoğraflı not (şipşak) ──
  // Üç kopya: panodaki kare kopya, düzenlenmiş hâlin tam çözünürlüklü kopyası
  // ve galerideki orijinal. Orijinal JPEG ise pikselleri yeniden
  // sıkıştırılmaz: yalnız üst veri (EXIF/konum, XMP, yorum) atılır, renk
  // profili ve yön bilgisi kalır. Diğer biçimler kayıpsız PNG'ye çevrilir.
  const DISPLAY_SIDE = 1440, DISPLAY_MAX_BYTES = 3 * 1024 * 1024;
  let pendingNote = null;               // {display, edited, original, originalType}
  const blobAs = (canvas, type, q) => new Promise((res, rej) =>
    canvas.toBlob(b => b ? res(b) : rej(new Error('Fotoğraf hazırlanamadı (bellek yetersiz olabilir).')), type, q));
  async function jpegUnder(canvas, limit, qualities) {
    let blob;
    for (const q of qualities) {
      blob = await blobAs(canvas, 'image/jpeg', q);
      if (blob.size <= limit) return blob;
    }
    throw new Error('Fotoğraf çok büyük.');
  }
  // EXIF'teki yön (1–8); yoksa 0. TIFF başlığı her iki bayt sırasıyla okunur.
  function exifOrientation(b, at, len) {
    const s = at + 4, end = at + 2 + len;
    if (len < 16 || String.fromCharCode(...b.subarray(s, s + 6)) !== 'Exif\0\0') return 0;
    const t = s + 6, le = b[t] === 0x49;
    if (!(le ? b[t + 1] === 0x49 : b[t] === 0x4D && b[t + 1] === 0x4D)) return 0;
    const u16 = k => le ? b[k] | (b[k + 1] << 8) : (b[k] << 8) | b[k + 1];
    const u32 = k => le ? (b[k] | (b[k + 1] << 8) | (b[k + 2] << 16) | (b[k + 3] << 24)) >>> 0
      : ((b[k] << 24) | (b[k + 1] << 16) | (b[k + 2] << 8) | b[k + 3]) >>> 0;
    const ifd = t + u32(t + 4);
    if (ifd + 2 > end) return 0;
    const n = u16(ifd);
    for (let k = 0; k < n; k++) {
      const e = ifd + 2 + k * 12;
      if (e + 12 > end) return 0;
      if (u16(e) === 0x0112) { const v = u16(e + 8); return v >= 1 && v <= 8 ? v : 0; }
    }
    return 0;
  }
  // Sunucunun kabul ettiği tek EXIF: yalnız yönü taşıyan 34 baytlık APP1.
  const orientationApp1 = v => [0xFF, 0xE1, 0, 34, 0x45, 0x78, 0x69, 0x66, 0, 0, 0x49, 0x49, 0x2A, 0, 8, 0, 0, 0,
    1, 0, 0x12, 0x01, 3, 0, 1, 0, 0, 0, v, 0, 0, 0, 0, 0, 0, 0];
  /**
   * Orijinal JPEG'in üst verisini atar; görüntü verisi baytı baytına aynı
   * kalır. Ana görüntünün EOI'sinden sonrası (iPhone'un ek görüntüleri)
   * alınmaz. Uygun değilse null döner (tuvale düşülür).
   */
  function stripJpeg(b) {
    if (b.length < 64 || b[0] !== 0xFF || b[1] !== 0xD8) return null;
    const kept = [];
    let i = 2, orientation = 0, sos = -1;
    while (i + 4 <= b.length) {
      if (b[i] !== 0xFF) return null;
      const m = b[i + 1];
      if (m === 0xFF) { i++; continue; }
      if (m === 0xD8 || m === 0xD9 || m === 0x01 || (m >= 0xD0 && m <= 0xD7)) return null;
      const len = (b[i + 2] << 8) | b[i + 3];
      if (len < 2 || i + 2 + len > b.length) return null;
      if (m === 0xDA) { sos = i; break; }
      if (m === 0xE1 && !orientation) orientation = exifOrientation(b, i, len);
      const icc = m === 0xE2 && len > 14 && String.fromCharCode(...b.subarray(i + 4, i + 16)) === 'ICC_PROFILE\0';
      const meta = (m >= 0xE1 && m <= 0xEF && !icc && m !== 0xEE) || m === 0xFE;
      if (!meta) kept.push(b.subarray(i, i + 2 + len));
      i += 2 + len;
    }
    if (sos < 0) return null;
    // Ana görüntünün sonu: taramadaki 0xFF'ler 0x00 ya da RSTn ile devam eder.
    let end = -1;
    for (let k = sos + 2; k + 1 < b.length; k++) {
      if (b[k] === 0xFF && b[k + 1] === 0xD9) { end = k + 2; break; }
    }
    if (end < 0) return null;
    const app1 = orientation > 1 ? new Uint8Array(orientationApp1(orientation)) : null;
    // JFIF (APP0) başta kalsın; yön bloğu hemen ardından.
    const first = kept.length && kept[0][1] === 0xE0 ? [kept.shift()] : [];
    const parts = [new Uint8Array([0xFF, 0xD8]), ...first, ...(app1 ? [app1] : []), ...kept, b.subarray(sos, end)];
    const out = new Uint8Array(parts.reduce((n, p) => n + p.length, 0));
    let o = 0;
    for (const p of parts) { out.set(p, o); o += p.length; }
    return out;
  }
  const bytesBase64 = bytes => base64Of(new Blob([bytes]));
  // Testler için (test/note_photo_strip_test.cjs).
  window.hukukNotePhotoInternals = {stripJpeg, exifOrientation};

  /**
   * spec: hukukRenderAvatar ile aynı (kare çerçeve). JSON döner:
   * {display (data URL), edited: {width, height, bytes}, original: {width,
   * height, bytes, type, exact}} — exact: orijinal pikseller olduğu gibi mi.
   * Kopyalar social.js yüklerken hukukTakeNotePhoto ile alınır.
   */
  window.hukukRenderNotePhoto = async (raw) => {
    let square, full, small;
    pendingNote = null;
    try {
      if (!source) throw new Error('Önce bir fotoğraf seç.');
      const spec = JSON.parse(raw);
      // 1) Düzenlenmiş hâl: kırpılan alanın kendi çözünürlüğünde (büyütülmez).
      const [S] = fullSize(Math.max(64, Math.round(spec.out) || 1024), Math.max(64, Math.round(spec.out) || 1024));
      square = canvasOf(S, S);
      const sctx = square.getContext('2d');
      sctx.fillStyle = spec.bg || '#170B12';
      sctx.fillRect(0, 0, S, S);
      sctx.imageSmoothingQuality = 'high';
      const r = spec.img;
      sctx.drawImage(source.img, r.x * S, r.y * S, r.w * S, r.h * S);
      sctx.imageSmoothingEnabled = false;
      for (const st of spec.stickers || []) drawSticker(sctx, st, S);
      const editedBlob = await jpegUnder(square, FULL_MAX_BYTES, [1, 0.97, 0.95, 0.92, 0.88]);
      // 2) Panodaki kopya.
      small = S > DISPLAY_SIDE ? downscale(square, DISPLAY_SIDE) : square;
      const displayBlob = await jpegUnder(small, DISPLAY_MAX_BYTES, [0.92, 0.88, 0.82]);
      if (small !== square) free(small);
      small = null;
      free(square); square = null;
      // 3) Orijinal.
      let originalBlob = null, type = 'jpeg', exact = false, W = source.w, H = source.h;
      const file = source.file;
      if (file && file.type === 'image/jpeg' && file.size <= FULL_MAX_BYTES * 1.2) {
        const stripped = stripJpeg(new Uint8Array(await file.arrayBuffer()));
        if (stripped && stripped.length <= FULL_MAX_BYTES) { originalBlob = stripped; exact = true; }
      }
      if (!originalBlob) {
        [W, H] = fullSize(source.w, source.h);
        full = canvasOf(W, H);
        const ctx = full.getContext('2d');
        ctx.imageSmoothingQuality = 'high';
        ctx.drawImage(source.img, 0, 0, W, H);
        const png = await blobAs(full, 'image/png');
        if (png.size <= FULL_MAX_BYTES) { originalBlob = png; type = 'png'; exact = W === source.w && H === source.h; }
        else {
          // Kayıpsız sığmıyor: en yüksek kalitede JPEG (beyaz zemin, saydamlık yok).
          ctx.globalCompositeOperation = 'destination-over';
          ctx.fillStyle = '#FFFFFF';
          ctx.fillRect(0, 0, W, H);
          originalBlob = await jpegUnder(full, FULL_MAX_BYTES, [1, 0.97, 0.95, 0.92]);
        }
        free(full); full = null;
      }
      const display = 'data:image/jpeg;base64,' + await base64Of(displayBlob);
      pendingNote = {
        display: display.slice(display.indexOf(',') + 1),
        edited: await base64Of(editedBlob),
        original: originalBlob instanceof Uint8Array ? await bytesBase64(originalBlob) : await base64Of(originalBlob),
        originalType: type,
      };
      const size = b => b.size ?? b.length;
      return JSON.stringify({display, edited: {width: S, height: S, bytes: size(editedBlob)},
        original: {width: W, height: H, bytes: size(originalBlob), type, exact}});
    } catch (e) {
      pendingNote = null;
      return 'error:' + ((e && e.message) || 'Fotoğraf hazırlanamadı.');
    } finally {
      if (small && small !== square) free(small);
      if (square) free(square);
      if (full) free(full);
    }
  };
  // social.js her kopyayı bir kez alır: 'display' | 'edited' | 'original'
  // ('originalType' tür bilgisini verir). 'all' hepsini bırakır.
  window.hukukTakeNotePhoto = (kind) => {
    if (!pendingNote) return '';
    if (kind === 'all') { pendingNote = null; return ''; }
    if (kind === 'originalType') return pendingNote.originalType || 'jpeg';
    const v = pendingNote[kind] || '';
    pendingNote[kind] = '';
    if (!pendingNote.display && !pendingNote.edited && !pendingNote.original) pendingNote = null;
    return v;
  };
})();
