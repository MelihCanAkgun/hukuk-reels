{{flutter_js}}
{{flutter_build_config}}

// Görüntü motoru: Chrome/Android'de varsayılan WebAssembly (skwasm).
// WebKit'te (iPhone/iPad, Safari) varsayılan JavaScript (CanvasKit): Flutter da
// WebKit'te WebAssembly'yi kapalı tutar; skwasm_heavy iPhone'da yazıları
// bozuyordu (harf kaybı, yanlış satır kırılması, "1.513" → "1‿513";
// 2026-12-07). Ayarlar → "Hızlı görüntü motoru" ile her cihazda değiştirilebilir. WebAssembly açılışı yarıda kalır ya
// da hata verirse bir sonraki açılış JS'e döner. Servis çalışanı sayfayı
// cross-origin isolated sunduğunda skwasm çizimi ayrı bir iş parçacığında
// yapar (web/sw.js).
(function () {
  // v2: varsayılanlar değişti; eski anahtardan yalnız açık 'js' seçimi taşınır.
  const KEY = 'hukuk_engine_v2', OLD_KEY = 'hukuk_engine', BOOT = 'hukuk_engine_boot', FAIL = 'hukuk_engine_fail';
  const get = (k) => { try { return localStorage.getItem(k); } catch (_) { return null; } };
  const put = (k, v) => { try { v == null ? localStorage.removeItem(k) : localStorage.setItem(k, v); } catch (_) {} };

  // Tek bir yarım kalan ya da hatalı WebAssembly açılışı (uygulama yüklenirken
  // kapatıldı, bağlantı koptu) yalnız bir sonraki açılışı JavaScript'e
  // düşürür; WebAssembly sonra yeniden denenir. Üst üste MAX_FAILS kez
  // başarısız olursa cihaz kalıcı olarak JavaScript'e geçer (Ayarlar'dan
  // yeniden açılabilir).
  const MAX_FAILS = 3;
  const ua = navigator.userAgent;
  const webkit = /iPhone|iPad|iPod/.test(ua) ||
    (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1) ||
    (/AppleWebKit/.test(ua) && !/Chrome\/|Chromium|Edg\//.test(ua));
  const stored = get(KEY);
  const preferred = stored === 'js' || stored === 'wasm' ? stored
    : get(OLD_KEY) === 'js' ? 'js'
    : webkit ? 'js' : 'wasm';
  const boot = get(BOOT);
  let fails = Number(get(FAIL)) || 0;
  let mode = preferred;
  if (mode === 'wasm' && boot === 'pending') put(FAIL, String(++fails));
  if (mode === 'wasm' && fails >= MAX_FAILS) {
    console.warn('[Flutter] WebAssembly üst üste açılamadı; JavaScript motoruna geçiliyor.');
    mode = 'js';
    put(KEY, 'js');
    put(FAIL, null);
  } else if (mode === 'wasm' && (boot === 'pending' || boot === 'fallback')) {
    console.warn('[Flutter] Önceki WebAssembly açılışı tamamlanmadı; bu açılış JavaScript ile.');
    mode = 'js';
  }
  put(BOOT, null);
  // Servis çalışanı bir sonraki sürümde WebAssembly dosyalarını önceden
  // indirsin mi (web/sw.js 'hukuk-engine' işaretini okur).
  const mark = (value) => {
    try {
      return caches.open('hukuk-engine').then((c) => c.put('mode', new Response(value))).catch(() => {});
    } catch (_) { return Promise.resolve(); }
  };
  window.hukukSetEngine = (next) => {
    if (next !== 'wasm' && next !== 'js') return false;
    put(KEY, next);
    put(BOOT, null);
    put(FAIL, null);
    mark(next).then(() => location.reload());
    return true;
  };

  // CanvasKit bellek sızıntısı: PathBuilder.setFillType, yolun gizli bir
  // kopyasını döndürür; Flutter bu kopyayı bilmez ve silmez. Çizilen her yol
  // motorun belleğinde ~110 bayt bırakır: bahçede saatte ~700 MB, iPhone'da
  // sayfa sonunda kararır ya da kapanır (2026-12-22, Flutter 3.41.6). Kopya
  // burada anında silinir. Motor nesneyi window'a koyduğu anda yakalanır;
  // Flutter hatayı düzeltirse bu kod kendiliğinden etkisiz kalır.
  Object.defineProperty(window, 'flutterCanvasKit', {
    configurable: true,
    enumerable: true,
    get: () => undefined,
    set(kit) {
      Object.defineProperty(window, 'flutterCanvasKit', { value: kit, writable: true, configurable: true, enumerable: true });
      const proto = kit && kit.PathBuilder && kit.PathBuilder.prototype;
      const original = proto && proto.setFillType;
      if (typeof original !== 'function') return;
      proto.setFillType = function (type) {
        const copy = original.call(this, type);
        if (copy && copy !== this && typeof copy.delete === 'function') copy.delete();
      };
    },
  });

  const config = { canvasKitBaseUrl: 'canvaskit/', canvasKitVariant: 'full' };
  void mark(preferred);
  if (mode === 'wasm') {
    config.wasmAllowList = { blink: true, webkit: true, gecko: true, unknown: false };
    put(BOOT, 'pending');
  } else {
    config.renderer = 'canvaskit';
  }

  _flutter.loader.load({ config: config }).then(function () {
    put(BOOT, null);
    if (mode === 'wasm') put(FAIL, null);
  }).catch(function (error) {
    console.error('[Flutter]', error);
    if (mode === 'wasm') {
      put(FAIL, String(fails + 1));
      put(BOOT, 'fallback');
      location.reload();
      return;
    }
    const loading = document.getElementById('loading');
    if (loading) {
      loading.textContent = 'Uygulama yüklenemedi. Bağlantını kontrol edip yeniden aç.';
      loading.style.color = '#ffffff';
    }
  });
})();
