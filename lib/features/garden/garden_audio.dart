import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../core/services/sfx_service.dart';
import 'garden_world.dart';

/// Aşk Bahçesi'nin sesleri: efektlerin karışım seviyeleri, ekrandaki konuma
/// göre sağ-sol ve uzaklık; mevsime, saate ve kameranın baktığı yere göre
/// yumuşakça açılıp kısılan ortam katmanları.
class GardenAudio {
  GardenAudio(this.rng);

  final Random rng;

  static const _fxLevel = 1.4, _ambLevel = .6;

  /// Efekt seviyeleri (0..1). Dosyaların hepsi kulağa aynı yükseklikte
  /// üretilir (tools/garden_sounds.py); dengeyi yalnız bu tablo kurar.
  static const mix = <String, double>{
    // Arayüz: en kısık
    'place_snap': .12,
    'settings_tap': .12,
    'ui_tick': .12,
    'ui_pop': .1,
    // Adımlar
    'step_snow1': .14,
    'step_snow2': .14,
    'step_snow3': .14,
    'step_snow4': .14,
    'step_grass1': .12,
    'step_grass2': .12,
    'step_grass3': .12,
    'step_grass4': .12,
    // Ödül ve olay: biraz önde, hepsi aynı kalimba
    'heart_pop': .46,
    'gift_sparkle': .5,
    'bulbs_twinkle': .46,
    'build_done': .5,
    'cake_ding': .46,
    'season_chime': .5,
    'door_bell': .38,
    'merchant_bell': .38,
    'coins_pay': .46,
    // Dünya
    'fence_tap': .42,
    'knock_house': .42,
    'knock_door': .42,
    'tree_rustle': .36,
    'bush_rustle': .36,
    'pine_rustle': .36,
    'snow_poof': .36,
    'soil_dig': .42,
    'lamp_tink': .36,
    'ice_tap': .42,
    'water_plop': .42,
    'fish_splash': .36,
    'well_bucket': .42,
    'rain_patter': .36,
    'sign_creak': .42,
    'string_pluck': .36,
    'hammer_tap': .24,
    'chimney_puff': .36,
    'bunny_hop': .32,
    // Gerçek kayıt (CC0), sentezden daha dolgun.
    'meow1': .38,
    'meow2': .4,
    'meow3': .46,
    'purr': .24,
    'cow_moo': .32,
    'sheep_baa': .32,
    'duck_quack': .32,
    'duckling_peep': .32,
    'frog_croak': .32,
    'owl_hoot': .32,
    'squirrel_chitter': .32,
    'hedgehog_sniff': .32,
    'bird_chirp': .32,
    'bee_buzz': .24,
    'hive_buzz': .32,
    'axe_hit': .52,
    'tree_fall': .52,
    'wood_drop': .42,
    'pick_hit': .52,
    'rock_break': .52,
    'pluck': .42,
    'feed_pour': .42,
    'eat_munch': .42,
    'craft_saw': .42,
  };

  /// Birden çok kaydı olanlar: `ad`, `ad_2`, `ad_3`… Sık duyulan ses art
  /// arda aynı kayıtla gelmez (SfxService seçer).
  static const variants = <String, int>{
    'fence_tap': 4,
    'knock_house': 2,
    'knock_door': 2,
    'tree_rustle': 3,
    'bush_rustle': 4,
    'pine_rustle': 2,
    'snow_poof': 2,
    'soil_dig': 4,
    'lamp_tink': 2,
    'ice_tap': 3,
    'water_plop': 4,
    'fish_splash': 2,
    'rain_patter': 2,
    'sign_creak': 3,
    'string_pluck': 3,
    'hammer_tap': 3,
    'chimney_puff': 2,
    'bunny_hop': 2,
    'cow_moo': 2,
    'sheep_baa': 2,
    'duck_quack': 2,
    'duckling_peep': 2,
    'frog_croak': 2,
    'owl_hoot': 2,
    'squirrel_chitter': 2,
    'hedgehog_sniff': 2,
    'bird_chirp': 4,
    'bee_buzz': 2,
    'heart_pop': 3,
    'gift_sparkle': 2,
    'bulbs_twinkle': 3,
    'build_done': 2,
    'door_bell': 2,
    'coins_pay': 3,
    'place_snap': 3,
    'settings_tap': 2,
    'ui_tick': 3,
    'ui_pop': 3,
    'axe_hit': 3,
    'wood_drop': 3,
    'pick_hit': 3,
    'rock_break': 2,
    'pluck': 3,
    'feed_pour': 2,
    'eat_munch': 3,
    'craft_saw': 2,
  };

  /// Ezgili sesler (sol pentatonik): perdeleri rastgele oynatılmaz.
  static const tuned = {
    'heart_pop',
    'gift_sparkle',
    'bulbs_twinkle',
    'build_done',
    'cake_ding',
    'season_chime',
    'door_bell',
    'merchant_bell',
  };

  /// Ortamı kısmayan küçük arayüz sesleri.
  static const _quiet = {'ui_tick', 'ui_pop', 'settings_tap', 'place_snap'};

  /// Menü açıkken dünyanın (ortam, adımlar, hayvanlar…) seviyesi ve geçişin
  /// süresi (sn). Arayüz ve ödül sesleri kısılmaz.
  static const _menuLevel = .7, _menuFade = .6;

  static bool _isWorld(String name) =>
      !_quiet.contains(name) && !tuned.contains(name) && name != 'coins_pay';

  /// `assets/sfx/garden/` içindeki bütün dosyaların adları.
  static List<String> get files => [
        for (final n in mix.keys) ...[
          n,
          for (var i = 2; i <= (variants[n] ?? 1); i++) '${n}_$i',
        ],
        ...ambients,
      ];

  static const ambients = [
    'amb_air',
    'amb_wind',
    'amb_snow',
    'amb_birds',
    'amb_crickets',
    'amb_water',
    'amb_fire',
    'amb_bees',
    'amb_rain',
    'amb_storm_wind',
  ];

  /// Kameranın gördüğü dünya dikdörtgeni (birim).
  Rect view = Rect.zero;

  /// Yağmur şiddeti 0..1 (garden_weather.dart); yağmur sesi ve sessizleşen
  /// kuşlar için.
  double rain = 0;

  /// Tipi şiddeti 0..1: rüzgâr uğultusu yükselir.
  double storm = 0;

  void load() => SfxService.instance.loadGarden(files,
      mix: {for (final e in mix.entries) e.key: e.value * _fxLevel},
      variants: variants,
      tuned: tuned);

  /// [x], [y]: sesin dünyadaki yeri (sağ-sol ve uzaklık için).
  void play(String name,
      {double? x,
      double? y,
      double gain = 1,
      double rate = 1,
      bool duck = true}) {
    if (!kIsWeb) {
      if (name.startsWith('meow')) SfxService.instance.meow();
      if (name.startsWith('knock')) SfxService.instance.knock();
      return;
    }
    var pan = 0.0, dist = 1.0;
    final v = view;
    if (x != null && v.width > 0) {
      pan = ((x - v.center.dx) / (v.width / 2)).clamp(-1.0, 1.0) * .55;
      final ox = max(0.0, (x - v.center.dx).abs() - v.width / 2);
      final oy =
          y == null ? 0.0 : max(0.0, (y - v.center.dy).abs() - v.height / 2);
      dist = 1 / (1 + (ox + oy) / 40);
    }
    SfxService.instance.garden(name,
        gain: effectGain(name) * gain * dist, pan: pan, rate: rate);
    if (duck && !_quiet.contains(name)) SfxService.instance.duck(.7, .6);
  }

  /// Efektin o anki seviyesi; dünya sesleri menü açıkken kısılır.
  @visibleForTesting
  double effectGain(String name) =>
      (mix[name] ?? .4) * _fxLevel * (_isWorld(name) ? _world : 1);

  /// Ortam katmanına en son gönderilen seviye.
  @visibleForTesting
  double ambientLevel(String name) => (_sent[name] ?? 0) * _worldTo * _ambLevel;

  /// Hafif rastgele perde: aynı ses her seferinde birebir aynı duyulmasın.
  double vary([double k = .06]) => 1 - k + rng.nextDouble() * 2 * k;

  int _lastStep = 0;

  /// Kedinin tek bir adımı (karda ya da çimende), çok kısık.
  void step(double x, double y, {required bool snow}) {
    var n = rng.nextInt(4) + 1;
    if (n == _lastStep) n = n % 4 + 1;
    _lastStep = n;
    play('${snow ? 'step_snow' : 'step_grass'}$n',
        x: x, y: y, rate: vary(.05), gain: vary(.15), duck: false);
  }

  final _sent = <String, double>{};
  double _timer = 0, _owl = 25;

  /// Dünyanın seviyesi: şu an, geçişin başı ve hedefi. Ortam aynı geçişi
  /// ses motorunda yapar, efektler [_world] ile çarpılır.
  double _world = 1, _worldFrom = 1, _worldTo = 1;

  /// [p]'nin kameraya yakınlığı (0..1); yakınlaşınca uzaktakiler kısılır.
  double _near(Point<int> p, double r) {
    final v = view;
    if (v.width <= 0) return 0;
    final d = sqrt(pow(p.x - v.center.dx, 2) + pow(p.y - v.center.dy, 2));
    return (1 - d / (r + v.width * .35)).clamp(0.0, 1.0);
  }

  /// Birden çok kaynaktan kameraya en yakın olanın yakınlığı (0..1).
  double _nearAny(List<Point<int>> pts, double r) {
    var best = 0.0;
    for (final p in pts) {
      final v = _near(p, r);
      if (v > best) best = v;
    }
    return best;
  }

  /// Ortam katmanlarını günceller; [active] değilse (bahçenin üstünde bir
  /// menü açık) bütün dünya sesleri aynı oranda geriye çekilir, [leaving]
  /// ise (bahçeden çıkılıyor) susar.
  void update(double dt, GardenTime t, GardenLayout l,
      {required bool active, bool leaving = false}) {
    final to = leaving
        ? 0.0
        : active
            ? 1.0
            : _menuLevel;
    final turned = to != _worldTo;
    if (turned) {
      _worldFrom = _world;
      _worldTo = to;
      _timer = 0;
    }
    if (_world != to) {
      final step = (to - _worldFrom) * dt / _menuFade;
      _world = (to - _world).abs() <= step.abs() ? to : _world + step;
    }
    _timer -= dt;
    _owl -= dt;
    if (_owl <= 0) {
      _owl = 35 + rng.nextDouble() * 40;
      if (!leaving && t.night) {
        play('owl_hoot',
            x: rng.nextBool() ? view.left : view.right,
            gain: vary(.2),
            rate: vary(.04),
            duck: false);
      }
    }
    if (_timer > 0) return;
    _timer = .5;
    final g = <String, double>{for (final a in ambients) a: 0};
    final dark = t.dark;
    g['amb_air'] = .28;
    g['amb_wind'] = switch (t.season) {
      GardenSeason.winter => .3 + .25 * storm,
      GardenSeason.autumn => .26,
      _ => .14,
    };
    if (t.winter) g['amb_snow'] = .24;
    if (!t.winter && !dark) {
      g['amb_birds'] =
          (t.season == GardenSeason.autumn ? .2 : .32) * (1 - .8 * rain);
    }
    if (rain > 0) g['amb_rain'] = .34 * rain;
    if (storm > 0) g['amb_storm_wind'] = .3 * storm;
    if (!t.winter && dark) {
      g['amb_crickets'] = t.season == GardenSeason.autumn ? .14 : .26;
    }
    if (!t.winter) g['amb_water'] = .3 * _nearAny(l.waterEmitters, 65);
    if (t.winter || dark) {
      g['amb_fire'] = .26 * _near(l.fireEmitter, 65);
    }
    if (!t.winter && !dark) {
      g['amb_bees'] = .26 * _nearAny(l.beeEmitters, 55);
    }
    for (final e in g.entries) {
      final last = _sent[e.key];
      if (turned || last == null || (last - e.value).abs() > .012) {
        _sent[e.key] = e.value;
        SfxService.instance.ambient(e.key, ambientLevel(e.key),
            seconds: turned ? _menuFade : 1.4);
      }
    }
  }

  void dispose() => SfxService.instance.ambientStop();
}
