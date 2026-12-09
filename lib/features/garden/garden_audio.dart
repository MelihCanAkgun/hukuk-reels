import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../core/services/sfx_service.dart';
import 'garden_world.dart';

/// Aşk Bahçesi'nin sesleri: efektlerin karışım seviyeleri, ekrandaki konuma
/// göre sağ-sol ve uzaklık; mevsime, saate ve kameranın baktığı yere göre
/// yumuşakça açılıp kısılan ortam katmanları.
///
/// Bütün dosyalar aynı ses yüksekliğine eşitlenmiştir (tools/garden_sfx.py:
/// efektler −20, ortam −22 dBFS RMS); denge yalnız buradaki katsayılarla
/// kurulur. Ortam toplamı efektlerin altında kalır, ayak sesleri en
/// fısıltılı katmandır; efekt çalarken ortam kısa süre hafifçe kısılır.
class GardenAudio {
  GardenAudio(this.rng);

  final Random rng;

  /// Ana çarpanlar: efektler ortamın 5–8 dB üstünde, ortam katmanlarının
  /// toplamı (≈ −32 dBFS) efektlerin altında bir yatak; ayak sesleri o
  /// yatağın hemen altında, yalnız dikkat edince duyulur.
  static const _fxLevel = 1.4, _ambLevel = .6;

  /// Efekt seviyeleri (0..1, dosya seviyesine çarpan).
  static const mix = <String, double>{
    'meow1': .6,
    'meow2': .6,
    'meow3': .6,
    'purr': .55,
    'step_snow1': .16,
    'step_snow2': .16,
    'step_snow3': .16,
    'step_snow4': .16,
    'step_grass1': .12,
    'step_grass2': .12,
    'step_grass3': .12,
    'step_grass4': .12,
    'knock_house': .55,
    'knock_door': .5,
    'pine_rustle': .5,
    'tree_rustle': .45,
    'bush_rustle': .42,
    'lamp_tink': .38,
    'snow_poof': .42,
    'ice_tap': .45,
    'water_plop': .45,
    'sign_creak': .42,
    'fence_tap': .42,
    'bulbs_twinkle': .34,
    'soil_dig': .42,
    'string_pluck': .4,
    'bee_buzz': .26,
    'hive_buzz': .38,
    'bird_chirp': .32,
    'owl_hoot': .28,
    'gift_sparkle': .36,
    'heart_pop': .36,
    'well_bucket': .45,
    'chimney_puff': .36,
    'door_bell': .38,
  };

  static const ambients = [
    'amb_air',
    'amb_wind',
    'amb_snow',
    'amb_birds',
    'amb_crickets',
    'amb_water',
    'amb_fire',
    'amb_bees',
  ];

  /// Kameranın gördüğü dünya dikdörtgeni (birim).
  Rect view = Rect.zero;

  void load() => SfxService.instance.loadGarden([...mix.keys, ...ambients]);

  /// [x], [y]: sesin dünyadaki yeri (sağ-sol ve uzaklık için).
  void play(String name,
      {double? x,
      double? y,
      double gain = 1,
      double rate = 1,
      bool duck = true}) {
    if (!kIsWeb) {
      // Uygulama derlemesinde (web dışı) yalnız eski temel sesler var.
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
        gain: (mix[name] ?? .4) * _fxLevel * gain * dist, pan: pan, rate: rate);
    if (duck) SfxService.instance.duck(.7, .6);
  }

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

  /// [p]'nin kameraya yakınlığı (0..1); yakınlaşınca uzaktakiler kısılır.
  double _near(Point<int> p, double r) {
    final v = view;
    if (v.width <= 0) return 0;
    final d = sqrt(pow(p.x - v.center.dx, 2) + pow(p.y - v.center.dy, 2));
    return (1 - d / (r + v.width * .35)).clamp(0.0, 1.0);
  }

  /// Ortam katmanlarını günceller; [active] değilse (bahçenin üstünde başka
  /// bir sayfa açık) hepsi kısılır.
  void update(double dt, GardenTime t, GardenLayout l, {required bool active}) {
    _timer -= dt;
    _owl -= dt;
    if (_owl <= 0) {
      _owl = 35 + rng.nextDouble() * 40;
      if (active && t.night) {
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
    if (active) {
      final dark = t.dark;
      g['amb_air'] = .28;
      g['amb_wind'] = switch (t.season) {
        GardenSeason.winter => .3,
        GardenSeason.autumn => .26,
        _ => .14,
      };
      if (t.winter) g['amb_snow'] = .24;
      if (!t.winter && !dark) {
        g['amb_birds'] = t.season == GardenSeason.autumn ? .2 : .32;
      }
      if (!t.winter && dark) {
        g['amb_crickets'] = t.season == GardenSeason.autumn ? .14 : .26;
      }
      if (!t.winter) g['amb_water'] = .3 * _near(l.pond, 60);
      if (t.winter || dark) {
        g['amb_fire'] = .26 * _near(Point(l.ox + 18, l.ground - 10), 60);
      }
      if (!t.winter && !dark) g['amb_bees'] = .26 * _near(l.hive, 50);
    }
    for (final e in g.entries) {
      final last = _sent[e.key];
      if (last == null || (last - e.value).abs() > .012) {
        _sent[e.key] = e.value;
        SfxService.instance.ambient(e.key, e.value * _ambLevel, seconds: 1.4);
      }
    }
  }

  void dispose() => SfxService.instance.ambientStop();
}
