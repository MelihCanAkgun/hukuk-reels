import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'web_audio_bridge_stub.dart'
    if (dart.library.js_interop) 'web_audio_bridge_web.dart' as bridge;

/// Oyun ses efektleri (yerleştirme, satır silme, kombo, oyun bitti).
///
/// Web'de efektler WebAudio buffer'larıyla çalınır (audio.js içindeki
/// sfxLoad/sfxPlay): her çağrıda yeni BufferSource açıldığı için efekt
/// sınırsız kez ve üst üste çalabilir; gecikme çok düşüktür ve ses
/// seviyesi iOS'ta da gerçekten uygulanır (GainNode).
///
/// Web dışı platformlarda önceden yüklenmiş [AudioPlayer]'lara düşülür
/// (pause → seek(0) → play; "completed" durumunda takılı kalmaz).
///
/// Ses seviyesi kalıcıdır; müzik panelindeki "Oyun Efektleri"
/// kaydırıcısından ayarlanır, 0'a çekmek tamamen kapatır.
class SfxService {
  SfxService._();
  static final SfxService instance = SfxService._();

  static const _kVol = 'sfx_vol_v1';

  final Map<String, List<AudioPlayer>> _players = {}; // iki ses kanalı / efekt
  final Set<AudioPlayer> _busy = {};
  bool _initialized = false;
  Future<void>? _initializing;
  double _volume = 0.9;

  /// UI kaydırıcısının dinlediği canlı değer.
  final ValueNotifier<double> volumeListenable = ValueNotifier(0.9);

  double get volume => _volume;
  bool get enabled => _volume > 0.005;

  static const _files = {
    'place': 'assets/sfx/place.wav',
    'clear': 'assets/sfx/clear.wav',
    'combo': 'assets/sfx/combo.wav',
    'over': 'assets/sfx/over.wav',
    'chime': 'assets/sfx/chime.wav',
    // Kelebek sürprizi (tools/game_sfx.py üretir)
    'kelebek': 'assets/sfx/kelebek.wav',
    'kelebek_yakala': 'assets/sfx/kelebek_yakala.wav',
    'kagit': 'assets/sfx/kagit.wav',
    'miyav': 'assets/sfx/miyav.wav',
    'tok': 'assets/sfx/tok.wav',
    'bonk': 'assets/sfx/bonk.wav',
    'ko': 'assets/sfx/ko.wav',
    'nope': 'assets/sfx/nope.wav',
    // Flappy Silly Cat + Subway Silly (tools/game_sfx.py üretir)
    'flap': 'assets/sfx/flap.wav',
    'point': 'assets/sfx/point.wav',
    'hit': 'assets/sfx/hit.wav',
    'fall': 'assets/sfx/fall.wav',
    'coin': 'assets/sfx/coin.wav',
    'jump': 'assets/sfx/jump.wav',
    'slide': 'assets/sfx/slide.wav',
    'swoosh': 'assets/sfx/swoosh.wav',
    'land': 'assets/sfx/land.wav',
    'power': 'assets/sfx/power.wav',
    'powerdown': 'assets/sfx/powerdown.wav',
    'stumble': 'assets/sfx/stumble.wav',
    'crash': 'assets/sfx/crash.wav',
    'medal': 'assets/sfx/medal.wav',
    // Adliye Kulesi
    'stack': 'assets/sfx/stack.wav',
    'perfect': 'assets/sfx/perfect.wav',
    'slice': 'assets/sfx/slice.wav',
    'grow': 'assets/sfx/grow.wav',
    'era': 'assets/sfx/era.wav',
    'miss': 'assets/sfx/miss.wav',
    'girl': 'assets/sfx/girl.wav',
    // Silly Yumak (tools/game_sfx.py üretir)
    'yumak_bounce': 'assets/sfx/yumak_bounce.wav',
    'yumak_pass': 'assets/sfx/yumak_pass.wav',
    'yumak_fire': 'assets/sfx/yumak_fire.wav',
    'yumak_smash': 'assets/sfx/yumak_smash.wav',
    'yumak_die': 'assets/sfx/yumak_die.wav',
    'yumak_stage': 'assets/sfx/yumak_stage.wav',
    // Block Blast 1v1 jokerleri
    'freeze': 'assets/sfx/freeze.wav',
    'shatter': 'assets/sfx/shatter.wav',
    'expand': 'assets/sfx/expand.wav',
    'tick': 'assets/sfx/tick.wav',
    'salt': 'assets/sfx/salt.wav',
    'reflect': 'assets/sfx/reflect.wav',
    'shrink': 'assets/sfx/shrink.wav',
  };

  Future<void> init() =>
      _initializing ??= _initialize().whenComplete(() => _initializing = null);

  Future<void> _initialize() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(seconds: 3));
      _volume = prefs.getDouble(_kVol) ?? 0.9;
    } catch (_) {}
    volumeListenable.value = _volume;

    if (kIsWeb) {
      for (final e in _files.entries) {
        bridge.sfxLoad(e.key, Uri.base.resolve('assets/${e.value}').toString());
      }
      bridge.sfxSetVolume(_volume);
      _initialized = true;
      return;
    }

    for (final e in _files.entries) {
      final pool = _players.putIfAbsent(e.key, () => []);
      while (pool.length < 2) {
        final player = AudioPlayer();
        try {
          await player.setAsset(e.value, preload: true);
          await player.setVolume(_volume);
          pool.add(player);
        } catch (error) {
          await player.dispose();
          debugPrint('[Sfx] ${e.key} yüklenemedi: $error');
          break;
        }
      }
    }
    _initialized = _players.values.every((pool) => pool.length == 2);
  }

  Future<void> setVolume(double v) async {
    _volume = v.clamp(0.0, 1.0);
    volumeListenable.value = _volume;
    if (kIsWeb) {
      bridge.sfxSetVolume(_volume);
    } else {
      for (final p in _players.values.expand((pool) => pool)) {
        try {
          await p.setVolume(_volume);
        } catch (_) {}
      }
    }
    try {
      final prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(seconds: 3));
      await prefs.setDouble(_kVol, _volume);
    } catch (_) {}
  }

  void _play(String key, {double rate = 1}) {
    if (!enabled) return;
    if (kIsWeb) {
      bridge.sfxPlay(key, rate);
      return;
    }
    final available =
        (_players[key] ?? <AudioPlayer>[]).where((p) => !_busy.contains(p));
    if (available.isEmpty) return;
    final p = available.first;
    _busy.add(p);
    // Ateşle-unut. Önce pause: klip bittiğinde just_audio "completed +
    // playing" durumunda kalır; pause'suz seek(0)+play ikinci kez çalmaz.
    () async {
      try {
        if (p.playing) await p.pause();
        await p.setSpeed(rate);
        await p.seek(Duration.zero);
        await p.play();
      } catch (_) {
      } finally {
        _busy.remove(p);
      }
    }();
  }

  void place() => _play('place');
  void clear() => _play('clear');
  void combo([int chain = 1]) =>
      _play('combo', rate: 1 + (chain - 1).clamp(0, 8) * 0.04);
  // Reuse the short placement impact at a lower pitch; honors the SFX volume.
  void damage() => _play('place', rate: 0.65);
  void gameOver() => _play('over');

  final _rng = Random();

  /// Bukete dokunma: tatlı "bıling"; her seferinde perdesi biraz değişir.
  void chime() => _play('chime', rate: 0.92 + _rng.nextDouble() * 0.2);

  /// Kelebeğe dokunma: kanat hışırtısı + ışıltı; her dokunuşta biraz
  /// tizleşir ([taps] = o ana kadarki dokunuş sayısı, 1'den).
  void butterflyTap(int taps) => _play('kelebek',
      rate: 0.96 + (taps - 1).clamp(0, 4) * 0.12 + _rng.nextDouble() * 0.04);

  /// Kelebek yakalandı: yükselen parıltı arpeji.
  void butterflyCaught() => _play('kelebek_yakala');

  /// Bahçe kedisi miyavlar; her seferinde perdesi biraz değişir.
  void meow() => _play('miyav', rate: 0.9 + _rng.nextDouble() * 0.25);

  // ── Aşk Bahçesi (tools/garden_sounds.py üretir; bahçe açılınca yüklenir) ──
  bool _gardenLoaded = false;
  Map<String, double> _gardenMix = const {};
  final _gardenVoices = GardenVoices();
  final _gardenClock = Stopwatch()..start();

  /// Bahçe seslerini (efektler, çeşitleri ve ortam döngüleri) bir kez yükler.
  /// [mix]: seviyesi verilmeden çalınanların varsayılanı; [variants]: bir
  /// adın kaç ayrı kaydı olduğu (`ad`, `ad_2`, …).
  void loadGarden(Iterable<String> names,
      {Map<String, double> mix = const {},
      Map<String, int> variants = const {},
      Set<String> tuned = const {}}) {
    if (_gardenLoaded || !kIsWeb) return;
    _gardenLoaded = true;
    _gardenMix = mix;
    _gardenVoices
      ..variants = variants
      ..tuned = tuned;
    for (final n in names) {
      bridge.sfxLoad(
          n, Uri.base.resolve('assets/assets/sfx/garden/$n.wav').toString());
    }
  }

  /// Bahçe efekti: [gain] karışım seviyesi (boşsa adın kendi seviyesi),
  /// [pan] -1 (sol) … 1 (sağ).
  void garden(String name, {double? gain, double pan = 0, double rate = 1}) {
    if (!enabled || !kIsWeb) return;
    final v = _gardenVoices.next(name, _gardenClock.elapsedMilliseconds);
    if (v == null) return;
    bridge.sfxPlayEx(
        v.file, rate * v.rate, (gain ?? _gardenMix[name] ?? .4) * v.gain, pan);
  }

  /// Ortam sesi katmanını [gain]'e [seconds] içinde yumuşakça getirir.
  void ambient(String name, double gain, {double seconds = 1.5}) {
    if (!kIsWeb) return;
    bridge.ambSet(name, enabled ? gain : 0, seconds);
  }

  void ambientStop({double seconds = .8}) {
    if (kIsWeb) bridge.ambStopAll(seconds);
  }

  /// Efekt çalarken ortamı kısa süre [amount] seviyesine kısar.
  void duck(double amount, double seconds) {
    if (kIsWeb) bridge.ambDuck(amount, seconds);
  }

  /// Kedi kulübesine vurma.
  void knock() => _play('tok');

  /// Buruşuk kâğıt açılırken hışırtı.
  void paperUnfold() => _play('kagit');

  /// Soru dövme: her vuruşta biraz tizleşen 8-bit "bonk".
  void bonk(int hits) => _play('bonk',
      rate: 0.9 + hits.clamp(0, 10) * 0.035 + _rng.nextDouble() * 0.06);

  /// Soru pes etti: 8-bit zafer melodisi.
  void ko() => _play('ko');

  // ───────────────────────── Silly Yumak ─────────────────────────

  /// Yumak keçe dilimde sekti: yumuşak "puf"; her seferinde perdesi biraz
  /// değişir (sürekli tekrarlanırken mekanik duyulmasın).
  void yumakBounce() =>
      _play('yumak_bounce', rate: 0.94 + _rng.nextDouble() * 0.12);

  /// Halkadan düşüldü: kombo arttıkça yarım ses yükselir (tırmanan gam).
  void yumakPass(int combo) =>
      _play('yumak_pass', rate: 1 + (combo - 1).clamp(0, 7) * 0.0595);

  /// Yumak alev aldı (3 halka art arda).
  void yumakFire() => _play('yumak_fire');

  /// Alevli yumak bir halkayı kırdı.
  void yumakSmash() => _play('yumak_smash');

  /// Salatalığa değildi: oyun bitti.
  void yumakDie() => _play('yumak_die');

  /// Yeni aşama (renk teması) başladı.
  void yumakStage() => _play('yumak_stage');

  /// Pes etmeden şık seçilmeye çalışıldı.
  void nope() => _play('nope');

  // ── Arcade oyunları ──
  void flap() => _play('flap', rate: 0.95 + _rng.nextDouble() * 0.1);
  void point() => _play('point');
  void hit() => _play('hit');
  void fall() => _play('fall');

  /// Coin: ardışık toplamalarda perde hafifçe yükselir.
  void coin([int streak = 0]) => _play('coin', rate: 1 + (streak % 8) * 0.03);
  void jump() => _play('jump');
  void slide() => _play('slide');
  void swoosh() => _play('swoosh', rate: 0.9 + _rng.nextDouble() * 0.2);
  void land() => _play('land');
  void power() => _play('power');
  void powerDown() => _play('powerdown');
  void stumble() => _play('stumble');
  void crash() => _play('crash');
  void medal() => _play('medal');

  // ── Adliye Kulesi ──
  /// Kat yerleşti; yükseldikçe perde çok hafif düşer (taş ağırlaşır).
  void stack(int floor) => _play('stack',
      rate: 1.04 - (floor % 8) * 0.012 + _rng.nextDouble() * 0.03);

  /// Mükemmel yerleşim: seri boyunca majör gamda yükselen çan.
  void perfect(int streak) {
    const scale = [0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19];
    final step = scale[(streak - 1).clamp(0, scale.length - 1)];
    _play('perfect', rate: pow(2, step / 12).toDouble());
  }

  void slice() => _play('slice', rate: 0.92 + _rng.nextDouble() * 0.16);
  void grow() => _play('grow');
  void era() => _play('era');
  void miss() => _play('miss');
  void girl() => _play('girl');

  // ── Block Blast 1v1 jokerleri ──
  void freezeThrow() => _play('freeze');
  void freezeHit() => _play('freeze', rate: .8);
  void shatter() => _play('shatter');
  void expand() => _play('expand');
  void salt() => _play('salt');
  void reflect() => _play('reflect');
  void shrink() => _play('shrink');
  void tick({double rate = 1}) => _play('tick', rate: rate);
}

/// Bahçe efektlerinin çalınışı: aynı ad her seferinde başka kayıt, biraz
/// başka perde ve yükseklikte gelir; üst üste binenler birbirini boğmaz.
class GardenVoices {
  GardenVoices([Random? rng]) : _rng = rng ?? Random();

  final Random _rng;

  Map<String, int> variants = const {};

  /// Ezgili sesler: aralıkları bozulmasın diye perdeleri oynatılmaz.
  Set<String> tuned = const {};

  final _last = <String, int>{};
  final _at = <String, int>{};
  final _recent = <int>[];

  /// Aynı ad bu kadar ms içinde yeniden istenirse tek ses sayılır.
  static const minGap = 35;
  static const _crowd = 180;

  ({String file, double gain, double rate})? next(String name, int nowMs) {
    final before = _at[name];
    if (before != null && nowMs - before < minGap) return null;
    _at[name] = nowMs;
    _recent.removeWhere((t) => nowMs - t > _crowd);
    final gain = (.93 + _rng.nextDouble() * .1) / (1 + .55 * _recent.length);
    _recent.add(nowMs);
    final n = variants[name] ?? 1;
    var i = 0;
    if (n > 1) {
      final last = _last[name];
      i = last == null ? _rng.nextInt(n) : (last + 1 + _rng.nextInt(n - 1)) % n;
      _last[name] = i;
    }
    return (
      file: i == 0 ? name : '${name}_${i + 1}',
      gain: gain,
      rate: tuned.contains(name) ? 1 : .975 + _rng.nextDouble() * .05,
    );
  }
}
