'use strict';
// tools/build_web.py injects a content hash and an atomic offline game shell.
const VERSION = '__BUILD_VERSION__';
const CACHE = 'hukuk-games-' + VERSION;
const CORE = __CORE_FILES__;
// WebAssembly engine (main.dart.wasm + skwasm): the default engine, so it is
// precached unless the device switched to JavaScript in Settings
// (flutter_bootstrap.js writes the 'hukuk-engine' marker).
const WASM = __WASM_FILES__;
// Zorunlu güncelleme (yalnız `HUKUK_FORCE_UPDATE=1` ile derlenen yayında
// true): yeni sürüm kullanıcıya sorulmadan devreye girer ve açık uygulama
// kendiliğinden yeniden açılır. Telefondaki eski sayfanın koduna gerek yok;
// bunu yeni service worker yapar. Normal yayınlarda false: "Şimdi güncelle".
const FORCE = __FORCE_UPDATE__;
const scoped = (path) => new URL(path, self.registration.scope).href;
async function wantsWasm() {
  try {
    const marker = await (await caches.open('hukuk-engine')).match('mode');
    return marker ? (await marker.text()) !== 'js' : true;
  } catch (_) { return true; }
}
self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const files = (await wantsWasm()) ? CORE.concat(WASM) : CORE;
    const cache = await caches.open(CACHE);
    await cache.addAll(files.map((path) => new Request(scoped(path), {cache: 'reload'})));
    // Dosyaların hepsi indikten sonra (yarım sürüm devreye girmez).
    if (FORCE) await self.skipWaiting();
  })());
  // A new version waits until the user chooses to reload or closes all tabs.
});
self.addEventListener('message', (event) => {
  if (event.data === 'getVersion') event.ports[0]?.postMessage(VERSION);
  if (event.data === 'getForce') event.ports[0]?.postMessage(FORCE);
  if (event.data === 'skipWaiting') self.skipWaiting();
});
self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter((key) => key.startsWith('hukuk-games-') && key !== CACHE)
      .map((key) => caches.delete(key)));
    await self.clients.claim();
    if (FORCE) {
      // Açık pencereler yeni sürümle yeniden açılır; update.js
      // "Güncelleme tamamlandı" kartını gösterip işareti adresten siler.
      const windows = await self.clients.matchAll({type: 'window'});
      await Promise.all(windows.map(async (client) => {
        try {
          const url = new URL(client.url);
          url.searchParams.set('guncellendi', VERSION);
          await client.navigate(url.href);
        } catch (_) { /* Gezinemezse bir sonraki açılışta yeni sürüm gelir. */ }
      }));
    }
  })());
});
// Kalıcı medya önbelleği (sürümden bağımsız): Flutter'ın yedek yazı tipleri
// (emoji vb., fonts.gstatic.com) ve film afişleri (image.tmdb.org). İkisi de
// değişmeyen adreslerdir: bir kez iner, sonra ağ gerekmeden ve beklemeden
// gelir. Afişler sınırlıdır; en eskiler silinir.
const MEDIA = 'hukuk-media-v1';
const MEDIA_LIMITS = {'fonts.gstatic.com': 0, 'image.tmdb.org': 600};
let mediaPuts = 0;
async function trimMedia(cache, host, limit) {
  const keys = (await cache.keys()).filter((r) => new URL(r.url).hostname === host);
  // keys() ekleme sırasındadır: baştakiler en eski.
  await Promise.all(keys.slice(0, Math.max(0, keys.length - limit)).map((r) => cache.delete(r)));
}
async function media(request, url) {
  const cache = await caches.open(MEDIA);
  const cached = await cache.match(url.href);
  if (cached) return cached;
  const response = await fetch(request);
  // Yalnız okunabilir (CORS) ve başarılı yanıtlar saklanır.
  if (response.ok && response.type !== 'opaque') {
    try {
      await cache.put(url.href, response.clone());
      const limit = MEDIA_LIMITS[url.hostname];
      if (limit && ++mediaPuts % 25 === 0) await trimMedia(cache, url.hostname, limit);
    } catch (_) { /* Kota doluysa önbelleksiz devam. */ }
  }
  return response;
}
// GitHub Pages cannot send headers, so the app page gets COOP/COEP here.
// The page is then cross-origin isolated: SharedArrayBuffer works and skwasm
// renders on a worker thread instead of the main thread. Every cross-origin
// resource is fetched with CORS (TMDB images, gstatic fonts, the backend),
// which require-corp allows.
function isolated(response) {
  if (!response.ok || response.type === 'opaqueredirect') return response;
  const headers = new Headers(response.headers);
  headers.set('Cross-Origin-Opener-Policy', 'same-origin');
  headers.set('Cross-Origin-Embedder-Policy', 'require-corp');
  return new Response(response.body, {status: response.status, statusText: response.statusText, headers});
}
self.addEventListener('fetch', (event) => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method === 'GET' && url.protocol === 'https:' && url.hostname in MEDIA_LIMITS &&
      !request.headers.has('range')) {
    event.respondWith(media(request, url));
    return;
  }
  if (request.method !== 'GET' || url.origin !== self.location.origin ||
      !url.href.startsWith(self.registration.scope) || request.headers.has('range')) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    const key = request.mode === 'navigate' ? new URL('index.html', self.registration.scope).href : request;
    const cached = await cache.match(key);
    if (request.mode === 'navigate') return isolated(cached || await fetch(request));
    if (cached) return cached;
    if (WASM.some((path) => scoped(path) === url.href)) {
      const response = await fetch(request);
      if (response.ok) await cache.put(request, response.clone());
      return response;
    }
    // Music is loaded on demand. Do not fill the offline game cache with it.
    return fetch(request);
  })());
});

// Web Push is handled by the existing offline worker, including when the app is closed.
self.addEventListener('push', (event) => {
  let data = {};
  try { data = event.data?.json() || {}; } catch (_) {}
  event.waitUntil(self.registration.showNotification(data.title || 'Block Blast', {
    body: data.body || 'Yeni bir bildirimin var.',
    icon: new URL('icons/icon-192x192.png', self.registration.scope).href,
    tag: data.tag || 'block-blast',
    renotify: data.tag === 'battle-invite',
    data: {url: new URL(data.url || './', self.registration.scope).href},
  }));
});
self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const url = event.notification.data?.url || self.registration.scope;
  event.waitUntil((async () => {
    const windows = await self.clients.matchAll({type: 'window', includeUncontrolled: true});
    // Açık uygulama öne gelir (davetse oda koduyla); yoksa yeni pencere açılır.
    const open = windows.find(client => client.url.startsWith(self.registration.scope) && 'focus' in client);
    if (open) {
      const room = new URL(url).searchParams.get('oda');
      if (room) open.postMessage({hukukInvite: room});
      if (new URL(url).searchParams.get('bahce') === '1') open.postMessage({hukukGarden: true});
      return open.focus();
    }
    return self.clients.openWindow(url);
  })());
});
