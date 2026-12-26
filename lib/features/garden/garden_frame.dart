// Haritanın dışı: iki yanda ve altta bahçeyi çevreleyen sık orman.
//
// Yatay ekranda kamera kenardaki eşyayı düğmelerin altından çıkarmak için
// haritanın dışına taşar. O pay haritanın kopyası değil, gerçek bir ormandır:
// dışa doğru sıklaşır ve koyulaşır, böylece bahçenin sınırı kendiliğinden
// anlaşılır.

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_items.dart';
import 'garden_look.dart';
import 'garden_time.dart';

/// Haritanın iki yanına eklenen orman şeridi.
const int kFrameSide = 128;

int _hash(int x, int y) {
  var h = (x * 374761 + y * 668263 + 51407) & 0xFFFFFF;
  h = ((h ^ (h >> 11)) * 7385609) & 0xFFFFFF;
  h = ((h ^ (h >> 10)) * 19349663) & 0xFFFFFF;
  return (h ^ (h >> 12)) & 0xFFFF;
}

double _unit(int x, int y) => _hash(x, y) / 0xFFFF;

/// Ormanın iç kenarı düz çizgi olmasın: −1..1 yumuşak dalga.
double _wave(double v) =>
    .6 * sin(v / 23) + .4 * sin(v / 9.5 + 1.7); // iki farklı boy

/// Orman patikasının iki yanında ağaçsız kalan pay: ağızda geniştir,
/// [below] (haritanın altına uzaklık) arttıkça dallar üstüne kapanır.
double trailRoom(num below) => 24 - below.clamp(0, 70) / 70 * 9;

/// ([x], [y]) ayaklı ağaç patikayı ya da onun görünen kısmını örtüyor mu.
/// [away]: patikaya uzaklık, [below]: haritanın altına uzaklık.
bool onTrail(double Function(num x, num y) away, num x, num y, num below) {
  final room = trailRoom(below);
  // Taç ayağın 12-34 satır yukarısındadır; derindeki ağaç yolu kapatır.
  return away(x, y) < room ||
      below < 74 && (away(x, y - 14) < room - 2 || away(x, y - 30) < room - 4);
}

/// [bg]'nin iki yanına orman ekler, alt payını da ormanla örter. Dönen
/// tuvalin sol üstü dünyada (−[kFrameSide], 0) noktasıdır.
///
/// [ground]: köyün y sıfırı, [bottom]: haritanın bittiği satır, [gap]:
/// güneyde ağaçsız kalan aralık (derenin çıkışı, dünya x'i), [trail]: orman
/// patikasına uzaklık (dünya noktası).
PixelCanvas frameGarden(PixelCanvas bg, GardenTime t,
    {required int ground,
    required int bottom,
    (int, int)? gap,
    double Function(num x, num y)? trail}) {
  // Gökyüzü yalnız iki sütunluk noktalama desenidir: güneş ve bulut
  // çoğalmaz. Tepeler ve çit aynalanır, orada tekrar fark edilmez.
  final hills = ground - 34;
  final out = bg.widened(kFrameSide,
      (y, d) => y < hills ? (y.isEven ? d & 1 : 1 - (d & 1)) : d % 30);
  final deep = t.shade(t.winter
      ? const Color(0xFF7F92A8)
      : switch (t.season) {
          GardenSeason.autumn => const Color(0xFF4A3B22),
          _ => const Color(0xFF1E4A30),
        });
  final floor = PixelCanvas(1, 1)
    ..fillRect(const Rect.fromLTWH(0, 0, 1, 1), deep);
  final w = bg.width;
  // Orman zemini: içeriden dışarıya noktalanarak koyulaşır.
  const bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
  for (var y = ground; y < bg.height; y++) {
    for (var x = 0; x < out.width; x++) {
      final wx = x - kFrameSide;
      var d = max(max(-wx, wx - w + 1), y - bottom - 4).toDouble();
      if (d <= 0) continue;
      if (trail != null) d -= 26 * (1 - trail(wx, y) / 26).clamp(0.0, 1.0);
      if (d <= 0) continue;
      final k = d / 26 + _wave(y + wx * .7) * .12;
      if (k * 16 > bayer[((y & 3) << 2) | (x & 3)]) out.blit(floor, x, y);
    }
  }

  final sprites = <(String, int, int), PixelCanvas>{};
  void tree(String kind, int variant, int x, int y, double far) {
    final shade = far < 10 ? 0 : (far < 26 ? 1 : (far < 50 ? 2 : 3));
    final img =
        sprites[(kind, variant, shade)] ??= paintLook(kind, variant, 0, 1, t)
          ..toward(deep, const [.1, .42, .66, .8][shade]);
    final spec = kGardenKinds[kind]!;
    out.blit(img, x - spec.ax + kFrameSide, y - spec.ay);
  }

  // Arkadan öne, satır satır.
  for (var y = ground + 2, row = 0; y < bg.height + 44; y += 9, row++) {
    final south = y > bottom + 16;
    for (var i = 0; i * 15 < out.width; i++) {
      final x =
          i * 15 - kFrameSide + (_hash(i, row) % 11) + (row.isEven ? 0 : 7);
      final side = max(-x, x - w).toDouble();
      final below = (y - bottom).toDouble();
      final edge = 5 + 5 * _wave(y * 1.3);
      if (side < edge && !(south && below > 18 + 7 * _wave(x * 1.1))) continue;
      // Derenin ağzı açık kalır, derinde orman kapanır.
      if (gap case (final a, final b)
          when side < 0 && below < 46 && x > a && x < b) {
        continue;
      }
      if (trail != null && onTrail(trail, x, y, below)) continue;
      final far = max(side - edge, below - 18);
      final r = _unit(i + 700, row);
      if (far < 9 && r < .45) {
        tree('bush', _hash(i, row + 90) % 4, x, y, far);
      } else if (r < .64) {
        tree('smallPine', _hash(i, row + 7) % 2, x, y, far);
      } else if (r < .86) {
        tree('oak', _hash(i, row + 8) % 2, x, y, far);
      } else {
        // Ormanda pembe ağaç yoktur: kiraz bahçenin tek ağacıdır.
        tree('birch', _hash(i, row + 9) % 2, x, y, far);
      }
    }
  }
  return out;
}
