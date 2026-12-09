    // ── Ses altyapısı (WebAudio) ──
    // 1) SFX: WAV'lar belleğe alınır, her çağrıda yeni BufferSource ile
    //    çalınır → üst üste ve sınırsız tekrar çalabilir, gecikme çok düşük.
    // 2) Müzik sesi (iOS): Safari <audio>.volume'u yok sayar; müzik
    //    elemanları bir GainNode'a bağlanınca kaydırıcı iOS'ta da çalışır.
    var _ac = null, _musicGain = null, _sfxGain = null;
    var _sfxBuffers = {};
    var _wiredEls = new WeakSet();
    var _musicVolume = 0.35;
    var _isIOS = /iPad|iPhone|iPod/.test(navigator.userAgent)
        || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);

    function _audioCtx() {
      if (_ac) return _ac;
      var AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return null;
      _ac = new AC();
      _musicGain = _ac.createGain();
      _musicGain.connect(_ac.destination);
      _sfxGain = _ac.createGain();
      _sfxGain.connect(_ac.destination);
      return _ac;
    }
    function _resumeCtx() {
      var ctx = _audioCtx();
      if (ctx && (ctx.state === 'suspended' || ctx.state === 'interrupted')) {
        ctx.resume().catch(function () {});
      }
    }
    // iOS Safari AudioContext'i yalnız "kullanıcı etkinleştirmesi" sayılan
    // olaylarda açar: dokunmatik pointerdown bunlardan değil, sürükle-bırak
    // da sayılmaz. Bu yüzden efektler müzik düğmesine dokunulana kadar
    // susuyordu. Etkinleştiren olayların hepsinde dene; ilk başarılı açılışta
    // sessiz tek örneklik bir kaynak çalarak bağlamı gerçekten başlat.
    var _unlocked = false;
    function _unlock() {
      _resumeCtx();
      var ctx = _ac;
      if (_unlocked || !ctx) return;
      try {
        var s = ctx.createBufferSource();
        s.buffer = ctx.createBuffer(1, 1, ctx.sampleRate);
        s.connect(ctx.destination);
        s.start(0);
        _unlocked = true;
      } catch (e) {}
    }
    ['pointerdown', 'pointerup', 'touchend', 'click', 'keydown'].forEach(function (type) {
      document.addEventListener(type, _unlock, { passive: true, capture: true });
    });
    // iOS ses oturumu: "playback" arka plandaki sesi (Spotify vb.) keser ve
    // kilit ekranında oynatıcı açar; "ambient" onlarla karışır ama sessiz
    // mod anahtarı efektleri susturur. Varsayılan ambient: uygulamaya girmek
    // Spotify'ı durdurmaz. Yalnızca uygulamanın şarkısı çalarken playback.
    var _playingMusic = new Set();
    function _setSession(type) {
      try {
        if (navigator.audioSession && navigator.audioSession.type !== type) {
          navigator.audioSession.type = type;
        }
      } catch (e) {}
    }
    function _syncSession() {
      _setSession(_playingMusic.size ? 'playback' : 'ambient');
    }
    _syncSession();
    document.addEventListener('visibilitychange', function () {
      if (!document.hidden) _resumeCtx();
    });

    function sfxLoad(name, url) {
      var ctx = _audioCtx();
      if (!ctx) return;
      fetch(url)
        .then(function (r) { if (!r.ok) throw new Error('HTTP ' + r.status); return r.arrayBuffer(); })
        .then(function (b) { return ctx.decodeAudioData(b); })
        .then(function (buf) {
          _sfxBuffers[name] = buf;
          if (_ambPending[name] > 0) {
            var g = _ambPending[name];
            delete _ambPending[name];
            ambSet(name, g, 2);
          }
        })
        .catch(function (e) { console.warn('[SFX] yüklenemedi:', name, e); });
    }
    function sfxPlay(name, rate) {
      if (document.hidden) return;
      var ctx = _audioCtx(), buf = _sfxBuffers[name];
      if (!ctx || !buf) return;
      _resumeCtx();
      try {
        var s = ctx.createBufferSource();
        s.buffer = buf;
        s.playbackRate.value = Math.max(0.8, Math.min(1.5, rate || 1));
        s.onended = function () { s.disconnect(); };
        s.connect(_sfxGain);
        s.start(0);
      } catch (e) {}
    }
    function sfxSetVolume(v) {
      if (_audioCtx()) _sfxGain.gain.value = Math.max(0, Math.min(1, v));
    }

    // ── Aşk Bahçesi: konumlu efektler ve ortam sesi katmanları ──
    // Efektler kendi seviyesi ve sağ-sol konumuyla çalar; ortam sesleri
    // (rüzgâr, kuşlar, su…) döngüdür, seviyeleri yumuşak rampayla değişir.
    // Hepsi efekt seviyesine (_sfxGain) bağlıdır: ses kaydırıcısı ortamı da
    // kısar. Bir efekt çalarken ortam kısa süre hafifçe kısılır (ducking).
    // Safari AudioParam.value'yu rampada güncellemez: anlık değeri biz
    // hesaplarız (_rampAt).
    var _ambDuck = null, _ambVis = null, _ambLayers = {}, _ambPending = {};
    var _duckRamp = null;
    function _ambBus() {
      var ctx = _audioCtx();
      if (!ctx) return null;
      if (!_ambDuck) {
        _ambVis = ctx.createGain();
        _ambVis.gain.value = document.hidden ? 0 : 1;
        _ambVis.connect(_sfxGain);
        _ambDuck = ctx.createGain();
        _ambDuck.connect(_ambVis);
      }
      return _ambDuck;
    }
    function _rampAt(r, t) {
      if (!r) return 1;
      for (var i = r.length - 1; i > 0; i--) {
        if (t >= r[i - 1][0]) {
          var a = r[i - 1], b = r[i];
          if (t >= b[0]) return b[1];
          return a[1] + (b[1] - a[1]) * (t - a[0]) / (b[0] - a[0]);
        }
      }
      return r[0][1];
    }
    function _ramp(param, pts) {
      param.cancelScheduledValues(pts[0][0]);
      param.setValueAtTime(pts[0][1], pts[0][0]);
      for (var i = 1; i < pts.length; i++) {
        param.linearRampToValueAtTime(pts[i][1], pts[i][0]);
      }
      return pts;
    }
    function sfxPlayEx(name, rate, gain, pan) {
      if (document.hidden) return;
      var ctx = _audioCtx(), buf = _sfxBuffers[name];
      if (!ctx || !buf) return;
      _resumeCtx();
      try {
        var s = ctx.createBufferSource();
        s.buffer = buf;
        s.playbackRate.value = Math.max(0.5, Math.min(2, rate || 1));
        var g = ctx.createGain();
        g.gain.value = Math.max(0, Math.min(2, gain));
        s.connect(g);
        var out = g;
        if (ctx.createStereoPanner) {
          out = ctx.createStereoPanner();
          out.pan.value = Math.max(-1, Math.min(1, pan || 0));
          g.connect(out);
        }
        out.connect(_sfxGain);
        s.onended = function () {
          s.disconnect(); g.disconnect();
          if (out !== g) out.disconnect();
        };
        s.start(0);
      } catch (e) {}
    }
    function ambSet(name, gain, seconds) {
      var ctx = _audioCtx();
      if (!ctx) return;
      gain = Math.max(0, Math.min(1.5, gain));
      var L = _ambLayers[name];
      if (!L) {
        var buf = _sfxBuffers[name];
        if (!buf) { _ambPending[name] = gain; return; }
        if (gain <= 0.001) return;
        try {
          var src = ctx.createBufferSource();
          src.buffer = buf;
          src.loop = true;
          var g = ctx.createGain();
          g.gain.value = 0;
          src.connect(g);
          g.connect(_ambBus());
          src.start(0, Math.random() * buf.duration);
          L = _ambLayers[name] = { src: src, g: g, r: [[ctx.currentTime, 0]] };
        } catch (e) { return; }
      }
      var t = ctx.currentTime;
      L.r = _ramp(L.g.gain, [[t, _rampAt(L.r, t)], [t + Math.max(0.05, seconds || 0.5), gain]]);
    }
    function ambStopAll(seconds) {
      _ambPending = {};
      var ctx = _ac;
      if (!ctx) return;
      var t = ctx.currentTime, d = Math.max(0.05, seconds || 0.6);
      Object.keys(_ambLayers).forEach(function (k) {
        var L = _ambLayers[k];
        try {
          _ramp(L.g.gain, [[t, _rampAt(L.r, t)], [t + d, 0]]);
          L.src.stop(t + d + 0.05);
        } catch (e) {}
      });
      _ambLayers = {};
    }
    function ambDuck(amount, seconds) {
      var bus = _ambBus();
      if (!bus || document.hidden) return;
      var t = _ac.currentTime, a = Math.max(0, Math.min(1, amount));
      var now = _rampAt(_duckRamp, t);
      _duckRamp = _ramp(bus.gain, [[t, now], [t + 0.08, Math.min(now, a)],
        [t + 0.08 + Math.max(0.1, seconds || 0.6), 1]]);
    }
    document.addEventListener('visibilitychange', function () {
      if (!_ambVis || !_ac) return;
      var t = _ac.currentTime, p = _ambVis.gain;
      p.cancelScheduledValues(t);
      p.setValueAtTime(document.hidden ? 1 : 0, t);
      p.linearRampToValueAtTime(document.hidden ? 0 : 1, t + 0.3);
    });

    function musicSetVolume(v) {
      _musicVolume = Math.max(0, Math.min(1, v));
      // iOS dışında element.volume zaten çalışıyor; dokunma.
      if (!_isIOS) return;
      var ctx = _audioCtx();
      if (!ctx) return;
      _resumeCtx();
      _musicGain.gain.value = _musicVolume;
    }


// just_audio creates detached audio elements: document queries and bubbling
// play events cannot see them. Intercept only audio playback on iOS and keep
// the native play promise/receiver intact; video and desktop are unaffected.
function _wireMusicElement(el) {
  if (!_isIOS || el.tagName !== 'AUDIO' || _wiredEls.has(el)) return;
  var ctx = _audioCtx();
  if (!ctx) return;
  try {
    var source = ctx.createMediaElementSource(el);
    source.connect(_musicGain);
    _wiredEls.add(el);
    _musicGain.gain.value = _musicVolume;
  } catch (error) {
    console.warn('[Audio] Ses kontrolü bağlanamadı:', error.name);
  }
}
// Şarkı çalarken oturumu "playback"e al (sessiz modda da duyulsun, diğer
// uygulamaların sesi dursun); durunca/bitince "ambient"e geri dön.
var _trackedEls = new WeakSet();
function _trackMusicElement(el) {
  if (el.tagName !== 'AUDIO' || _trackedEls.has(el) || !el.addEventListener) return;
  _trackedEls.add(el);
  var stop = function () { _playingMusic.delete(el); _syncSession(); };
  ['pause', 'ended', 'emptied', 'error'].forEach(function (type) {
    el.addEventListener(type, stop);
  });
}
if (window.HTMLMediaElement && (_isIOS || navigator.audioSession)) {
  var _nativeMediaPlay = window.HTMLMediaElement.prototype.play;
  window.HTMLMediaElement.prototype.play = function () {
    var el = this;
    if (el.tagName === 'AUDIO') {
      _trackMusicElement(el);
      _playingMusic.add(el);
      _syncSession(); // play()'den ÖNCE: oturum türü bu çalışta geçerli olsun
    }
    _wireMusicElement(el);
    if (_isIOS) _resumeCtx();
    var result = _nativeMediaPlay.apply(el, arguments);
    if (el.tagName === 'AUDIO' && result && result.catch) {
      result.catch(function () { _playingMusic.delete(el); _syncSession(); });
    }
    return result;
  };
}
