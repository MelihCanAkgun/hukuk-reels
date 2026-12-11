// Aşk Bahçesi hava durumu: ilkbahar ve sonbaharda sık, yazın seyrek sağanak;
// yağmur gündüz biterse kısa süre gökkuşağı. Takvim tarih ve saatten
// hesaplanır (rastgele değil), böylece iki oyuncu aynı anda aynı havayı görür.
// Kış yağmursuzdur (kar zaten yağar).

import 'dart:math';

import 'garden_time.dart';

/// Bir anın havası.
class GardenWeather {
  const GardenWeather(this.rain, this.rainbow);

  /// Yağmur şiddeti 0..1 (başta ve sonda yumuşakça artar/azalır).
  final double rain;

  /// Gökkuşağı görünürlüğü 0..1 (yağmurdan hemen sonra, yalnız gündüz).
  final double rainbow;

  static const clear = GardenWeather(0, 0);

  bool get raining => rain > .05;

  /// Hava bloğu (saat): gün bu uzunlukta dilimlere bölünür, her dilimde en
  /// çok bir sağanak olur.
  static const blockHours = 3;

  /// Mevsime göre bir dilimde yağmur olasılığı.
  static double chance(GardenSeason s) => switch (s) {
        GardenSeason.spring => .32,
        GardenSeason.autumn => .36,
        GardenSeason.summer => .12,
        GardenSeason.winter => 0,
      };

  /// [now] anının havası. [day]: gündüz mü (gökkuşağı yalnız gündüz).
  static GardenWeather at(DateTime now, GardenSeason season,
      {required bool day}) {
    final p = chance(season);
    if (p <= 0) return clear;
    final block = now.hour ~/ blockHours;
    final start = DateTime(now.year, now.month, now.day, block * blockHours);
    final h = _hash(now.year * 1000 + _dayOfYear(now), block);
    if (h.$1 >= p) return clear;
    // Sağanak dilimin içinde bir yerde başlar ve 40-110 dakika sürer.
    final into = now.difference(start).inSeconds / 60.0;
    final begin = 5 + h.$2 * 50;
    final len = 40 + h.$3 * 70;
    final end = begin + len;
    if (into < begin) return clear;
    if (into < end) {
      const ramp = 4.0;
      final a = min(1.0, (into - begin) / ramp);
      final b = min(1.0, (end - into) / ramp);
      return GardenWeather(.35 + .65 * min(a, b) * (.7 + .3 * h.$2), 0);
    }
    // Gökkuşağı: yağmurdan sonraki 25 dakika (dilimi taşabilir).
    const bow = 25.0;
    if (day && into < end + bow) {
      final k = (into - end) / bow;
      final a = k < .15 ? k / .15 : (1 - k) / .85;
      return GardenWeather(0, a.clamp(0.0, 1.0));
    }
    return clear;
  }

  static int _dayOfYear(DateTime d) =>
      d.difference(DateTime(d.year)).inDays + 1;

  /// Üç bağımsız 0..1 değer (küçük, kararlı tamsayı karması).
  static (double, double, double) _hash(int a, int b) {
    // Hepsi 32 bitte tutulur: telefonlardaki JavaScript ile aynı sonuç.
    var x = ((a * 73856093) ^ (b * 19349663) ^ 0x5bd1e995) & 0xFFFFFFFF;
    double next() {
      // xorshift32 (JS'te de 32 bit kalsın diye her adımda maskeleriz).
      x ^= (x << 13) & 0xFFFFFFFF;
      x ^= x >> 17;
      x ^= (x << 5) & 0xFFFFFFFF;
      x &= 0xFFFFFFFF;
      return (x % 100000) / 100000;
    }

    next();
    return (next(), next(), next());
  }
}
