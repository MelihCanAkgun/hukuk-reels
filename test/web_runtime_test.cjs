const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

async function main() {
  const handlers = {}, documentHandlers = {}, sources = [], mediaSources = [];
  class MediaElement {
    constructor(tagName = 'AUDIO') { this.tagName = tagName; this.promise = Promise.resolve(); this.playbackRate = 1; this.preservesPitch = true; this.listeners = {}; }
    addEventListener(type, fn) { (this.listeners[type] ??= []).push(fn); }
    emit(type) { for (const fn of this.listeners[type] ?? []) fn(); }
    play() { this.played = true; return this.promise; }
  }
  let context;
  class AudioContext {
    constructor() { this.state = 'suspended'; this.sampleRate = 48000; this.destination = {}; context = this; }
    createBuffer(channels, length, rate) { return {channels, length, rate}; }
    createGain() { return {gain: {value: 1}, connect() {}}; }
    createMediaElementSource(element) {
      const source = {element, connect(gain) {this.gain = gain;}};
      mediaSources.push(source); return source;
    }
    createBufferSource() {
      const source = {playbackRate: {}, connect() {}, start() {this.started = true;}, disconnect() {this.disconnected = true;}};
      sources.push(source); return source;
    }
    resume() { this.state = 'running'; return Promise.resolve(); }
    decodeAudioData() { return Promise.resolve({decoded: true}); }
  }
  const doc = {hidden: false, addEventListener(name, fn) {documentHandlers[name] = fn;}, querySelectorAll() {return [];}};
  const audio = vm.createContext({window: {AudioContext, HTMLMediaElement: MediaElement}, document: doc, navigator: {userAgent: 'iPhone', platform: 'iPhone', maxTouchPoints: 1, audioSession: {type: 'auto'}}, console,
    fetch: async () => ({ok: true, arrayBuffer: async () => new ArrayBuffer(4)})});
  vm.runInContext(fs.readFileSync('web/audio.js', 'utf8'), audio);
  audio.sfxLoad('combo', '/assets/combo.wav');
  await new Promise(resolve => setImmediate(resolve));
  audio.sfxSetVolume(0.3);
  audio.sfxPlay('combo', 1.2); audio.sfxPlay('combo', 1.3);
  assert.equal(sources.length, 2);
  assert.equal(sources[1].playbackRate.value, 1.3);
  assert.equal(audio._sfxGain.gain.value, 0.3);
  sources[0].onended(); assert.equal(sources[0].disconnected, true);
  doc.hidden = true; audio.sfxPlay('combo'); assert.equal(sources.length, 2);
  doc.hidden = false; context.state = 'interrupted'; documentHandlers.pointerdown();
  assert.equal(context.state, 'running');
  // A touch pointerdown or a drag is not a user activation on iOS; touchend
  // and click are, so they also unlock. The first unlock starts one silent
  // sample; later gestures only resume.
  const silent = sources.filter(s => s.buffer?.length === 1);
  assert.equal(silent.length, 1);
  assert.equal(silent[0].started, true);
  for (const type of ['pointerup', 'touchend', 'click', 'keydown']) {
    context.state = 'suspended'; documentHandlers[type]();
    assert.equal(context.state, 'running', type);
  }
  assert.equal(sources.filter(s => s.buffer?.length === 1).length, 1);
  // Opening the app or playing effects must not stop other apps' audio
  // (Spotify): the session stays "ambient" until the app's own music plays.
  assert.equal(audio.navigator.audioSession.type, 'ambient');

  // Detached just_audio elements never appear in querySelectorAll or bubble
  // events to document. The actual native play call must register them.
  const track = new MediaElement();
  audio.musicSetVolume(0.18);
  assert.equal(track.play(), track.promise);
  assert.equal(track.played, true);
  assert.equal(audio.navigator.audioSession.type, 'playback', 'music takes over');
  track.emit('pause');
  assert.equal(audio.navigator.audioSession.type, 'ambient', 'paused music releases');
  assert.equal(mediaSources.length, 1);
  assert.equal(mediaSources[0].gain.gain.value, 0.18);
  audio.musicSetVolume(0);
  assert.equal(mediaSources[0].gain.gain.value, 0);
  track.play();
  assert.equal(mediaSources.length, 1, 'one media source per element');
  const nextTrack = new MediaElement(); nextTrack.play();
  track.emit('ended');
  assert.equal(audio.navigator.audioSession.type, 'playback', 'next track still playing');
  nextTrack.emit('pause'); track.play(); track.emit('pause');
  assert.equal(audio.navigator.audioSession.type, 'ambient');
  nextTrack.play();
  audio.musicSetVolume(0.8);
  assert.equal(mediaSources.length, 2);
  assert.equal(mediaSources[1].gain.gain.value, 0.8);
  new MediaElement('VIDEO').play();
  assert.equal(mediaSources.length, 2, 'video must keep native routing');
  assert.equal(audio._sfxGain.gain.value, 0.3, 'music must not change effects');

  // SFX rate changes must remain local to their own BufferSource nodes.
  for (let i = 0; i < 100; i++) audio.sfxPlay('combo', 1 + (i % 9) * 0.04);
  assert.equal(track.playbackRate, 1);
  assert.equal(nextTrack.playbackRate, 1);
  assert.equal(track.preservesPitch, true);
  assert.equal(mediaSources.length, 2);

  let skipped = 0, claimed = 0; const navigated = [];
  const deleted = [], added = [];
  const cache = {addAll: async items => added.push(...items), match: async key => String(key).endsWith('index.html') ? new Response('offline-shell', {headers: {'Content-Type': 'text/html'}}) : undefined};
  const self = {location: {origin: 'https://example.test'}, registration: {scope: 'https://example.test/game/'},
    clients: {claim: async () => claimed++}, skipWaiting() {skipped++;}, addEventListener(name, fn) {handlers[name] = fn;}};
  const worker = vm.createContext({self, URL, Request, Response, Headers, caches: {open: async () => cache, keys: async () => ['unrelated-app', 'hukuk-games-old', 'hukuk-games-test'], delete: async key => deleted.push(key)}, fetch: async () => 'network'});
  const source = fs.readFileSync('web/sw.js','utf8').replace('__BUILD_VERSION__','test').replace('__CORE_FILES__','["index.html"]').replace('__WASM_FILES__','[]').replace('__FORCE_UPDATE__','false');
  vm.runInContext(source, worker);
  let pending;
  handlers.install({waitUntil(p) {pending = p;}}); await pending;
  assert.equal(skipped, 0); assert.equal(added[0].url, 'https://example.test/game/index.html');
  assert.equal(added[0].cache, 'reload');
  handlers.activate({waitUntil(p) {pending = p;}}); await pending;
  assert.deepEqual(deleted, ['hukuk-games-old']); assert.equal(claimed, 1);
  handlers.message({data: 'skipWaiting'}); assert.equal(skipped, 1);
  assert.equal(navigated.length, 0); // normal yayın açık pencereyi yeniden açmaz

  // Zorunlu güncelleme: dosyalar indikten sonra beklemeden devreye girer ve
  // açık pencereleri işaretli adresle yeniden açar (biri gezinemese de).
  {
    const forced = {}; let order = [];
    const fself = {...self, clients: {claim: async () => order.push('claim'), matchAll: async () => [
      {url: 'https://example.test/game/?oda=AB12', navigate: async (u) => navigated.push(u)},
      {url: 'https://example.test/game/', navigate: async () => { throw new Error('nope'); }}]},
      skipWaiting: async () => order.push('skip'), addEventListener(name, fn) {forced[name] = fn;}};
    const fcache = {addAll: async () => { await null; order.push('cached'); }};
    vm.runInContext(source.replace('const FORCE = false', 'const FORCE = true'), vm.createContext({self: fself, URL, Request, Response, Headers,
      caches: {open: async () => fcache, keys: async () => [], delete: async () => {}}, fetch: async () => 'network'}));
    let p; forced.install({waitUntil(x) {p = x;}}); await p;
    assert.deepEqual(order, ['cached', 'skip']);
    forced.activate({waitUntil(x) {p = x;}}); await p;
    assert.deepEqual(navigated, ['https://example.test/game/?oda=AB12&guncellendi=test']);
  }
  let response;
  handlers.fetch({request: {method: 'GET', url: 'https://example.test/game/', mode: 'navigate', headers: {has: () => false}}, respondWith(p) {response = p;}});
  const page = await response;
  assert.equal(await page.text(), 'offline-shell');
  // The app page is cross-origin isolated (threaded skwasm needs SharedArrayBuffer).
  assert.equal(page.headers.get('Cross-Origin-Opener-Policy'), 'same-origin');
  assert.equal(page.headers.get('Cross-Origin-Embedder-Policy'), 'require-corp');
  assert.equal(page.headers.get('Content-Type'), 'text/html');
  response = null;
  handlers.fetch({request: {method: 'GET', url: 'https://example.test/game/song.m4a', headers: {has: () => true}}, respondWith(p) {response = p;}});
  assert.equal(response, null); // Safari range requests must reach the server.

  // Persistent media cache: fallback fonts and posters are fetched once.
  const media = new Map(); let fetched = 0, online = true;
  const mediaCache = {match: async key => media.get(String(key)), put: async (key, value) => { media.set(String(key), value); },
    keys: async () => [...media.keys()].map(url => ({url})), delete: async r => media.delete(r.url)};
  const mediaWorker = vm.createContext({self, URL, Request, caches: {open: async () => mediaCache},
    fetch: async request => { fetched++; if (!online) throw new Error('offline');
      return {ok: !request.url.includes('missing'), type: request.url.includes('opaque') ? 'opaque' : 'cors', clone() { return 'copy of ' + request.url; }}; }});
  vm.runInContext(source, mediaWorker);
  const get = async (url, headers = false) => { let r = null;
    handlers.fetch({request: {method: 'GET', url, headers: {has: () => headers}}, respondWith(p) {r = p;}}); return r; };
  const font = 'https://fonts.gstatic.com/s/notocoloremoji/v32/a.3.woff2';
  await get(font); assert.equal(fetched, 1);
  assert.equal(await get(font), 'copy of ' + font); assert.equal(fetched, 1);
  online = false;
  assert.equal(await get(font), 'copy of ' + font);                    // works offline
  await assert.rejects(get('https://image.tmdb.org/t/p/w342/new.jpg'));
  online = true;
  await get('https://image.tmdb.org/t/p/w342/missing.jpg'); await get('https://image.tmdb.org/t/p/w342/opaque.jpg');
  assert.equal(media.size, 1);                                         // errors and opaque replies are not kept
  for (let i = 0; i < 650; i++) await get(`https://image.tmdb.org/t/p/w342/p${i}.jpg`);
  const posters = [...media.keys()].filter(k => k.includes('tmdb'));
  assert.ok(posters.length <= 624 && posters.length >= 600);           // trimmed to the limit in batches
  assert.ok(!media.has('https://image.tmdb.org/t/p/w342/p0.jpg') && media.has(font));
  assert.equal(await get('https://evil.example/x.jpg'), null);         // other hosts are untouched
  assert.equal(await get('https://image.tmdb.org/t/p/w342/p649.jpg', true), null);

  // Engine choice: WebAssembly by default; one failed boot falls back to
  // JavaScript once, three in a row switch the device to JavaScript.
  const bootSource = fs.readFileSync('web/flutter_bootstrap.js', 'utf8').replace(/^\{\{.*\}\}$/gm, '');
  const store = new Map();
  const chrome = {userAgent: 'Mozilla/5.0 (Macintosh) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140 Safari/537.36', platform: 'MacIntel', maxTouchPoints: 0};
  const iphone = {userAgent: 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1', platform: 'iPhone', maxTouchPoints: 5};
  let lastBoot;
  const boot = async (outcome, navigator = chrome) => {
    let config, reloaded = false;
    const ctx = vm.createContext({navigator, console: {warn() {}, error() {}}, Response: class {}, document: {getElementById: () => null},
      localStorage: {getItem: k => store.has(k) ? store.get(k) : null, setItem: (k, v) => store.set(k, String(v)), removeItem: k => store.delete(k)},
      caches: {open: async () => ({put: async () => {}})}, location: {reload() { reloaded = true; }},
      _flutter: {loader: {load: ({config: c}) => { config = c;
        return outcome === 'hang' ? new Promise(() => {}) : outcome === 'fail' ? Promise.reject(new Error('Load failed')) : Promise.resolve(); }}}});
    ctx.window = ctx;
    vm.runInContext(bootSource, ctx);
    await new Promise(resolve => setImmediate(resolve));
    lastBoot = ctx;
    return {engine: config.renderer === 'canvaskit' ? 'js' : 'wasm', reloaded};
  };
  assert.deepEqual(await boot('ok'), {engine: 'wasm', reloaded: false});   // default
  assert.deepEqual(await boot('fail'), {engine: 'wasm', reloaded: true});  // failed: reload once with JS
  assert.equal((await boot('ok')).engine, 'js');
  assert.equal((await boot('ok')).engine, 'wasm');                         // WebAssembly is tried again
  assert.equal(store.get('hukuk_engine_fail'), undefined);                 // a good boot clears failures
  await boot('hang');                                                      // closed while loading
  assert.equal((await boot('ok')).engine, 'js');
  await boot('fail'); await boot('ok');                                    // second failure, JS once
  await boot('fail');                                                      // third failure in a row
  assert.equal((await boot('ok')).engine, 'js');
  assert.equal(store.get('hukuk_engine_v2'), 'js');                        // now permanent
  assert.equal((await boot('ok')).engine, 'js');
  store.clear(); store.set('hukuk_engine', 'js');
  assert.equal((await boot('ok')).engine, 'js');                           // old explicit JS choice is kept
  // WebKit (iPhone/iPad/Safari): JavaScript by default (skwasm_heavy garbled
  // text on iPhone); the Settings switch can still turn WebAssembly on.
  store.clear();
  assert.equal((await boot('ok', iphone)).engine, 'js');
  assert.equal((await boot('ok', {userAgent: 'Mozilla/5.0 (Macintosh) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15', platform: 'MacIntel', maxTouchPoints: 5})).engine, 'js'); // iPad
  assert.equal((await boot('ok', {userAgent: 'Mozilla/5.0 (Macintosh) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15', platform: 'MacIntel', maxTouchPoints: 0})).engine, 'js'); // Safari
  store.set('hukuk_engine', 'wasm');                                       // old default-era value: ignored on WebKit
  assert.equal((await boot('ok', iphone)).engine, 'js');
  store.set('hukuk_engine_v2', 'wasm');                                    // switched on in Settings
  assert.equal((await boot('ok', iphone)).engine, 'wasm');
  // CanvasKit's PathBuilder.setFillType returns a hidden copy of the builder
  // and Flutter ignores it: ~110 bytes of engine memory leaked per path, about
  // 0.7 GB per hour in the garden (2026-12-22). The boot script frees the copy.
  let alive = 0;
  class PathBuilder {
    setFillType(type) { this.type = type; alive++; return {delete() { alive--; }}; }
  }
  class SelfReturning { setFillType() { return this; } delete() { throw new Error('live builder deleted'); } }
  await boot('ok', iphone);
  lastBoot.flutterCanvasKit = {PathBuilder, Paint: class {}};               // set by the Flutter engine
  const builder = new lastBoot.flutterCanvasKit.PathBuilder();
  for (let i = 0; i < 50; i++) builder.setFillType('evenOdd');
  assert.equal(builder.type, 'evenOdd');
  assert.equal(alive, 0);
  assert.ok(lastBoot.flutterCanvasKit.Paint);
  await boot('ok', iphone);                                                // a fixed engine keeps working
  lastBoot.flutterCanvasKit = {PathBuilder: SelfReturning};
  new lastBoot.flutterCanvasKit.PathBuilder().setFillType('winding');
  await boot('ok', iphone);
  lastBoot.flutterCanvasKit = {};                                          // no PathBuilder at all
  assert.ok(lastBoot.flutterCanvasKit);
  console.log('Web audio, engine choice and offline/update lifecycle checks passed.');
}
main().catch(error => {console.error(error); process.exitCode = 1;});
