import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../core/utils/pixel_canvas.dart';

/// Aşk Bahçesi'nin saati, mevsimi, yerleşimi ve piksel çizimleri.
///
/// Her şey "birim" cinsindendir: 1 birim = ekranda tam sayı fiziksel piksel
/// kadar bir kare. Durağan sahne (gökyüzü, toprak, çit, kulübe) tek bir
/// görüntüye; bitki ve kedi kareleri küçük görüntülere işlemcide çizilir
/// ([PixelCanvas]): iPhone'da GPU beklemesi ve her karede yüzlerce kare
/// çizme maliyeti olmaz.

enum GardenSeason { winter, spring, summer, autumn }

enum GardenPhase { night, dawn, day, dusk }

enum GardenPlant { tulipBush, poemFlower }

enum CatPose {
  walk0,
  walk1,
  walk2,
  walk3,
  sit,
  sitBlink,
  sitTail,
  meow,
  sleep0,
  sleep1,
  stretch0,
  stretch1,
}

/// Cihaz saatine göre mevsim ve gün evresi (Türkiye: cihaz saati yereldir).
class GardenTime {
  const GardenTime(this.season, this.phase, this.christmas, this.sky);

  factory GardenTime.at(DateTime t) {
    final m = t.month;
    final season = m == 12 || m <= 2
        ? GardenSeason.winter
        : m <= 5
            ? GardenSeason.spring
            : m <= 8
                ? GardenSeason.summer
                : GardenSeason.autumn;
    final h = t.hour + t.minute / 60;
    final phase = h < 5.5 || h >= 20.5
        ? GardenPhase.night
        : h < 7.5
            ? GardenPhase.dawn
            : h < 17.5
                ? GardenPhase.day
                : GardenPhase.dusk;
    // Güneş 6→20.5, ay 20.5→5.5 arasında yay çizer (yarım saatlik adım:
    // sahne en fazla yarım saatte bir yeniden çizilir).
    final step = (h * 2).floor() / 2;
    final sky = phase == GardenPhase.night
        ? (((step - 20.5) % 24 + 24) % 24 / 9).clamp(0.0, 1.0)
        : ((step - 6) / 14.5).clamp(0.0, 1.0);
    return GardenTime(
        season, phase, m == 12 || (m == 1 && t.day <= 6), sky.toDouble());
  }

  final GardenSeason season;
  final GardenPhase phase;

  /// Aralık ve 6 Ocak'a kadar: süslü çam, çelenk, ışıklar.
  final bool christmas;

  /// Güneşin (gece ayın) yay üzerindeki yeri, 0..1.
  final double sky;

  bool get night => phase == GardenPhase.night;
  bool get dark => night || phase == GardenPhase.dusk;
  bool get winter => season == GardenSeason.winter;

  /// Gün evresine göre renk (gece lacivert, akşam mor-turuncu).
  Color shade(Color c) => switch (phase) {
        GardenPhase.day => c,
        GardenPhase.dawn => Color.lerp(c, const Color(0xFF6E5A8E), .18)!,
        GardenPhase.dusk => Color.lerp(c, const Color(0xFF5A3A6E), .32)!,
        GardenPhase.night => Color.lerp(c, const Color(0xFF16143C), .56)!,
      };

  @override
  bool operator ==(Object other) =>
      other is GardenTime &&
      other.season == season &&
      other.phase == phase &&
      other.christmas == christmas &&
      other.sky == sky;

  @override
  int get hashCode => Object.hash(season, phase, christmas, sky);
}

/// Sahnenin yerleşimi (birim). Sahne 120 birim genişliğe göre tasarlanır;
/// geniş ekranda iki yana ortalanır, kenarlar zeminle dolar.
class GardenLayout {
  GardenLayout(this.w, this.viewH, this.top, this.gifts) {
    ox = (w - 120) ~/ 2;
    horizon = top + 46;
    y0 = horizon + 26;
    // Her zaman en az bir boş, çapalanmış yatak bekler; en az iki sıra.
    tilled = max(2, (gifts + 3) ~/ 3);
    fieldEnd = y0 + (tilled + 1) * rowGap;
    houseX = ox + 86;
    houseBase = fieldEnd + 10;
    h = max(viewH, houseBase + 28);
  }

  static const bedW = 28, bedH = 12, rowGap = 36;
  final int w, viewH, top, gifts;
  late final int ox, horizon, y0, tilled, fieldEnd, houseX, houseBase, h;

  int get ground => horizon + 12;

  /// [i]. yatağın sol üst köşesi.
  Point<int> bed(int i) =>
      Point(ox + 13 + (i % 3) * 33, y0 + (i ~/ 3) * rowGap);

  /// Bitkinin toprağa girdiği nokta (yatağın ortası).
  Point<int> plantBase(int i) {
    final b = bed(i);
    return Point(b.x + bedW ~/ 2, b.y + 8);
  }

  Rect plaque(int i) {
    final b = bed(i);
    return Rect.fromLTWH(b.x - 1.0, b.y + 16.0, bedW + 2.0, 9);
  }

  Rect get title => Rect.fromLTWH(ox + 30.0, top + 3.0, 60, 12);
  Rect get house => Rect.fromLTWH(houseX + 0.0, houseBase - 20.0, 22, 20);
  Point<int> get door => Point(houseX + 11, houseBase + 1);
  Point<int> get chimney => Point(ox + 23, ground - 26);

  /// Kedinin dolaşabildiği noktalar: yatak sıralarının arası (etiketsiz
  /// sıralar) ve çimenlik.
  List<Point<int>> get wander => [
        for (var r = 1; r <= tilled; r++)
          for (final x in [ox + 20, ox + 60, ox + 100])
            Point(x, y0 + r * rowGap + 20),
        Point(ox + 30, houseBase + 6),
        Point(ox + 60, houseBase + 4),
        Point(ox + 72, houseBase + 12),
      ];

  /// Kedinin hediye bitkisinin dibinde kıvrılıp uyuduğu yer (yatağın
  /// solunda, toprağın üstünde).
  Point<int> napSpot(int i) {
    final b = bed(i);
    return Point(b.x + 7, b.y + 11);
  }
}

typedef _Fill = void Function(int x, int y, int w, int h, Color c);

int _seedOf(GardenLayout l) => l.w * 31 + l.h;

/// Yıldızlar (arka plan ve göz kırpan yıldızlar aynı tohumla).
List<Point<int>> gardenStars(GardenLayout l) {
  final rng = Random(_seedOf(l));
  return [
    for (var i = 0; i < 46; i++)
      Point(
          rng.nextInt(l.w), l.top + rng.nextInt(max(1, l.horizon - l.top - 8)))
  ];
}

/// Çatı saçağındaki ve çamdaki Noel ışıkları.
List<Point<int>> gardenLights(GardenLayout l) => [
      for (var x = l.ox + 4; x <= l.ox + 32; x += 3) Point(x, l.ground - 16),
      for (var i = 0; i < 9; i++)
        Point(l.ox + 101 + (i * 7) % 13, l.ground - 24 + i * 2 + (i % 2)),
    ];

// ── Renkler ──

const _k = Color(0xFF3B2416);
const _wood = Color(0xFFB07A4C), _woodDark = Color(0xFF7A4A2E);
const _woodLight = Color(0xFFD19A68);
const _snow = Color(0xFFEFF5FC), _snowShadow = Color(0xFFC3D3EA);

List<Color> _skyBands(GardenPhase p) => switch (p) {
      GardenPhase.night => const [
          Color(0xFF0F0B2E),
          Color(0xFF17123A),
          Color(0xFF211A4F),
          Color(0xFF2E2463),
          Color(0xFF45337A),
          Color(0xFF5C4285),
        ],
      GardenPhase.dawn => const [
          Color(0xFF3A3A7A),
          Color(0xFF6A5A9E),
          Color(0xFFB07AA8),
          Color(0xFFE89AA0),
          Color(0xFFFFBF9A),
          Color(0xFFFFD9A8),
        ],
      GardenPhase.day => const [
          Color(0xFF5FB7F0),
          Color(0xFF74C3F3),
          Color(0xFF8FD0F6),
          Color(0xFFA9DCF8),
          Color(0xFFC6E9FA),
          Color(0xFFE2F4FB),
        ],
      GardenPhase.dusk => const [
          Color(0xFF2D2A6A),
          Color(0xFF5A3A82),
          Color(0xFF9A4A86),
          Color(0xFFD9687A),
          Color(0xFFF59A6A),
          Color(0xFFFFC27A),
        ],
    };

/// Zemin: ana, açık, koyu.
(Color, Color, Color) _groundColors(GardenSeason s) => switch (s) {
      GardenSeason.winter => (_snow, const Color(0xFFFFFFFF), _snowShadow),
      GardenSeason.spring => (
          const Color(0xFF6CBF4A),
          const Color(0xFF86D465),
          const Color(0xFF4F9A36)
        ),
      GardenSeason.summer => (
          const Color(0xFF5AAE3B),
          const Color(0xFF73C450),
          const Color(0xFF438A2C)
        ),
      GardenSeason.autumn => (
          const Color(0xFF9AA64A),
          const Color(0xFFB8B85A),
          const Color(0xFF7C8A38)
        ),
    };

/// Ekran kenarlarını boyamak için zeminin (gölgelenmiş) rengi.
Color gardenGroundColor(GardenTime t) => t.shade(_groundColors(t.season).$1);
Color gardenSkyColor(GardenTime t) => _skyBands(t.phase).first;

// ── Durağan sahne ──

PixelCanvas paintGardenBackground(GardenLayout l, GardenTime t) {
  final c = PixelCanvas(l.w, l.h);
  void r(int x, int y, int w, int h, Color col) => c.fillRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      t.shade(col));
  void lit(int x, int y, int w, int h, Color col) => c.fillRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      col);
  final rng = Random(_seedOf(l) + 1);
  final ox = l.ox, g = l.ground;
  final (base, light, dark) = _groundColors(t.season);

  // Gökyüzü bantları.
  final bands = _skyBands(t.phase);
  final bandH = (l.horizon / bands.length).ceil();
  for (var i = 0; i < bands.length; i++) {
    lit(0, i * bandH, l.w, bandH, bands[i]);
  }
  if (t.night) {
    for (final s in gardenStars(l)) {
      lit(
          s.x,
          s.y,
          1,
          1,
          rng.nextInt(3) == 0
              ? const Color(0xFFB9B2FF)
              : const Color(0xFFFFF4D6));
    }
  }
  // Güneş / ay: yay üzerinde.
  final arcTop = l.top + 18, arcLow = l.horizon - 6;
  final cx = ox + 8 + (t.sky * 104).round();
  final cy = arcLow - (sin(pi * t.sky) * (arcLow - arcTop)).round();
  void disc(Color col, [Color? spot]) {
    const rows = [3, 5, 7, 7, 7, 5, 3];
    for (var i = 0; i < rows.length; i++) {
      lit(cx - rows[i] ~/ 2, cy - 3 + i, rows[i], 1, col);
    }
    if (spot != null) {
      lit(cx - 2, cy - 1, 2, 2, spot);
      lit(cx + 1, cy + 1, 1, 1, spot);
    }
  }

  if (t.night) {
    disc(const Color(0xFFFFF2CC), const Color(0xFFE6D8AE));
  } else {
    disc(t.phase == GardenPhase.day
        ? const Color(0xFFFFE27A)
        : const Color(0xFFFF9A5A));
    for (var i = 0; i < 3; i++) {
      final x = rng.nextInt(l.w - 16), y = l.top + 16 + rng.nextInt(18);
      final cloud =
          t.winter ? const Color(0xFFE4E8F2) : const Color(0xFFFFFFFF);
      r(x, y, 14, 3, cloud);
      r(x + 3, y - 2, 7, 2, cloud);
      r(x + 2, y + 3, 10, 1, Color.lerp(cloud, bands[4], .5)!);
    }
  }

  // Tepeler.
  final (far, near) = switch (t.season) {
    GardenSeason.winter => (const Color(0xFFD5E1F2), const Color(0xFFE6EEF8)),
    GardenSeason.spring => (const Color(0xFF8CC9A0), const Color(0xFF6FB37A)),
    GardenSeason.summer => (const Color(0xFF7FB98A), const Color(0xFF5FA86C)),
    GardenSeason.autumn => (const Color(0xFFC99A5A), const Color(0xFFB07A3E)),
  };
  for (var x = 0; x < l.w; x++) {
    final h1 = 7 + (4 * sin(x / 9) + 2 * sin(x / 4 + 1)).round();
    r(x, l.horizon - h1, 1, h1, far);
    final h2 = 4 + (3 * sin(x / 7 + 2)).round();
    r(x, l.horizon - h2 + 2, 1, h2, near);
  }

  // Zemin ve doku.
  r(0, l.horizon + 2, l.w, l.h - l.horizon - 2, base);
  for (var i = 0; i < l.w * l.h ~/ 90; i++) {
    final x = rng.nextInt(l.w),
        y = l.horizon + 3 + rng.nextInt(l.h - l.horizon);
    if (t.winter) {
      r(x, y, 2, 1, rng.nextBool() ? light : dark);
    } else {
      r(x, y, 1, 2, rng.nextInt(4) == 0 ? dark : light);
    }
  }

  // Arka çit.
  final fenceTop = l.horizon + 3;
  for (var x = ox + 34; x < l.w; x += 6) {
    r(x, fenceTop, 2, 9, _wood);
    r(x, fenceTop, 2, 1, _woodLight);
    if (t.winter) r(x, fenceTop - 1, 2, 1, _snow);
  }
  r(ox + 34, fenceTop + 2, l.w - ox - 34, 1, _woodLight);
  r(ox + 34, fenceTop + 5, l.w - ox - 34, 1, _wood);
  if (t.winter) r(ox + 34, fenceTop + 1, l.w - ox - 34, 1, _snow);

  _cottage(l, t, r, lit);
  _tree(l, t, r, lit);

  // Taş yol: kulübe kapısından tarlanın soluna kıvrılıp kedi kulübesine.
  final stone = t.winter ? const Color(0xFFB9C4D6) : const Color(0xFFA59C8C);
  for (var y = g + 1, k = 0; y < l.houseBase + 8; y += 4, k++) {
    final bend = ((y - g) / max(1, l.y0 - g) * 9).clamp(0, 9).round();
    final x = ox + 13 - bend + (k % 3 == 1 ? 1 : 0);
    r(x, y, 4, 2, stone);
    r(x + 1, y + 2, 2, 1, Color.lerp(stone, const Color(0xFF000000), .22)!);
  }

  // Tarla: çapalanmış yataklar ve genişleme sırası.
  for (var i = 0; i < l.tilled * 3; i++) {
    _bed(l.bed(i), t, r, dark);
  }
  for (var k = 0; k < 3; k++) {
    final b = l.bed(l.tilled * 3 + k);
    for (var x = 0; x < GardenLayout.bedW; x += 2) {
      r(b.x + x, b.y, 1, 1, light);
      r(b.x + x, b.y + 14, 1, 1, light);
    }
    for (var y = 0; y < 15; y += 2) {
      r(b.x, b.y + y, 1, 1, light);
      r(b.x + GardenLayout.bedW - 1, b.y + y, 1, 1, light);
    }
  }
  for (var i = 0; i < l.gifts; i++) {
    final p = l.plaque(i);
    final x = p.left.toInt(), y = p.top.toInt(), w = p.width.toInt();
    r(x + 4, y + 9, 1, 2, _woodDark);
    r(x + w - 5, y + 9, 1, 2, _woodDark);
    r(x, y, w, 9, _woodDark);
    r(x + 1, y + 1, w - 2, 7, _wood);
    r(x + 1, y + 1, w - 2, 1, _woodLight);
    if (t.winter) r(x + 1, y - 1, w - 2, 1, _snow);
  }

  // Başlık tabelası (yazısı ekranda Flutter ile).
  final tt = l.title;
  final tx = tt.left.toInt(), ty = tt.top.toInt();
  lit(tx + 8, ty - 3, 1, 3, _woodDark);
  lit(tx + 51, ty - 3, 1, 3, _woodDark);
  r(tx, ty, 60, 12, _woodDark);
  r(tx + 1, ty + 1, 58, 10, _wood);
  r(tx + 1, ty + 1, 58, 1, _woodLight);
  if (t.winter) {
    r(tx + 1, ty - 1, 58, 1, _snow);
    r(tx + 3, ty - 2, 9, 1, _snow);
    r(tx + 40, ty - 2, 12, 1, _snow);
  }

  _catHouse(l, t, r);
  _decor(l, t, r, lit, rng);
  return c;
}

void _bed(Point<int> b, GardenTime t, _Fill r, Color groundDark) {
  const w = GardenLayout.bedW;
  r(b.x + 1, b.y + 15, w, 2, groundDark);
  r(b.x, b.y, w, 12, const Color(0xFF8B5A3C));
  for (var k = 2; k < 12; k += 3) {
    r(b.x + 1, b.y + k, w - 2, 1, const Color(0xFF6E4630));
  }
  r(b.x, b.y, w, 1, const Color(0xFFB07E56));
  r(b.x, b.y + 12, w, 3, const Color(0xFF5A3826));
  if (t.winter) {
    r(b.x, b.y - 1, w, 2, _snow);
    r(b.x, b.y + 1, 3, 2, _snow);
    r(b.x + w - 4, b.y + 1, 4, 3, _snow);
    for (var x = 4; x < w - 4; x += 5) {
      r(b.x + x, b.y + 5 + (x % 2) * 3, 2, 1, _snowShadow);
    }
  }
}

void _cottage(GardenLayout l, GardenTime t, _Fill r, _Fill lit) {
  final x0 = l.ox + 2, g = l.ground;
  // Duvar.
  r(x0 + 2, g - 14, 26, 14, const Color(0xFFF2E3C4));
  r(x0 + 2, g - 1, 26, 1, const Color(0xFFC9B48E));
  for (var y = g - 12; y < g - 1; y += 3) {
    r(x0 + 3, y, 24, 1, const Color(0xFFE6D3AE));
  }
  // Baca.
  r(x0 + 20, g - 26, 4, 8, const Color(0xFF9A4A3A));
  r(x0 + 20, g - 26, 4, 1, const Color(0xFFB8604C));
  if (t.winter) r(x0 + 19, g - 27, 6, 2, _snow);
  // Çatı.
  for (var i = 0; i < 9; i++) {
    final col = t.winter
        ? (i == 0
            ? const Color(0xFFB5434F)
            : i.isEven
                ? _snow
                : _snowShadow)
        : (i.isEven ? const Color(0xFFC9505C) : const Color(0xFFB5434F));
    r(x0 + i, g - 15 - i, 30 - i * 2, 1, col);
  }
  // Kapı.
  r(x0 + 12, g - 9, 6, 9, _woodDark);
  r(x0 + 13, g - 8, 4, 8, const Color(0xFF8E5A36));
  r(x0 + 16, g - 4, 1, 1, const Color(0xFFFFD76A));
  if (t.christmas) {
    r(x0 + 13, g - 8, 4, 1, const Color(0xFF2F7D4A));
    r(x0 + 13, g - 5, 4, 1, const Color(0xFF2F7D4A));
    r(x0 + 13, g - 7, 1, 2, const Color(0xFF2F7D4A));
    r(x0 + 16, g - 7, 1, 2, const Color(0xFF2F7D4A));
    r(x0 + 14, g - 5, 2, 1, const Color(0xFFE23A4A));
  }
  // Pencereler: akşam ve gece içerisi yanar.
  for (final wx in [x0 + 5, x0 + 21]) {
    r(wx - 1, g - 12, 6, 6, _woodDark);
    final glass = t.dark ? const Color(0xFFFFD76A) : const Color(0xFF9FD3E6);
    (t.dark ? lit : r)(wx, g - 11, 4, 4, glass);
    r(wx + 2, g - 11, 1, 4, _woodDark);
    r(wx, g - 9, 4, 1, _woodDark);
    if (t.winter) r(wx - 1, g - 13, 6, 1, _snow);
  }
}

void _canopy(
    _Fill r, int cx, int top, List<int> rows, List<Color> cols, Random rng) {
  for (var i = 0; i < rows.length; i++) {
    r(cx - rows[i] ~/ 2, top + i, rows[i], 1, cols[0]);
  }
  for (var i = 0; i < 26; i++) {
    final y = rng.nextInt(rows.length), w = rows[y];
    r(cx - w ~/ 2 + rng.nextInt(max(1, w - 1)), top + y, 2, 1,
        cols[1 + rng.nextInt(cols.length - 1)]);
  }
}

void _tree(GardenLayout l, GardenTime t, _Fill r, _Fill lit) {
  final cx = l.ox + 108, g = l.ground + 1;
  final rng = Random(5);
  r(cx - 1, g - (t.winter ? 7 : 18), 3, t.winter ? 7 : 18,
      const Color(0xFF6B4226));
  if (t.winter) {
    // Çam: üç kat, karlı; Noel'de yıldız ve süsler.
    const tiers = [
      [5, 9, 13, 17, 19],
      [5, 9, 13, 15],
      [3, 7, 11],
    ];
    var y = g - 7;
    for (final tier in tiers) {
      for (var i = tier.length - 1; i >= 0; i--) {
        r(
            cx - tier[i] ~/ 2,
            y,
            tier[i],
            1,
            i == tier.length - 1
                ? const Color(0xFF23603A)
                : const Color(0xFF2F7D4A));
        y--;
      }
      r(cx - tier.last ~/ 2, y + tier.length, tier.last, 1, _snow);
      y += 1;
    }
    if (t.christmas) {
      lit(cx - 1, y - 2, 3, 1, const Color(0xFFFFE27A));
      lit(cx, y - 3, 1, 3, const Color(0xFFFFE27A));
      for (var i = 0; i < 6; i++) {
        r(
            cx - 6 + rng.nextInt(12),
            g - 18 + rng.nextInt(10),
            1,
            1,
            [
              const Color(0xFFE23A4A),
              const Color(0xFF4AA8FF),
              const Color(0xFFFFD24A)
            ][i % 3]);
      }
    }
    return;
  }
  final cols = switch (t.season) {
    GardenSeason.spring => const [
        Color(0xFFF59AC0),
        Color(0xFFFFC2DA),
        Color(0xFFFFFFFF),
        Color(0xFFE47AA6),
      ],
    GardenSeason.summer => const [
        Color(0xFF4F9A3A),
        Color(0xFF6CBF4A),
        Color(0xFF3D7F2E),
      ],
    _ => const [
        Color(0xFFE08A2E),
        Color(0xFFF2B33A),
        Color(0xFFC9652A),
      ],
  };
  _canopy(r, cx, g - 31, const [9, 15, 19, 21, 23, 23, 23, 21, 19, 15, 9], cols,
      rng);
}

void _catHouse(GardenLayout l, GardenTime t, _Fill r) {
  final x = l.houseX, b = l.houseBase;
  r(x + 1, b, 21, 2, _groundColors(t.season).$3);
  r(x + 2, b - 12, 18, 12, const Color(0xFFC98A52));
  for (var y = b - 10; y < b; y += 3) {
    r(x + 2, y, 18, 1, const Color(0xFFA8744C));
  }
  // Çatı.
  for (var i = 0; i < 8; i++) {
    final col = t.winter
        ? (i == 0 ? const Color(0xFFB5434F) : _snow)
        : (i.isEven ? const Color(0xFFC9505C) : const Color(0xFFB5434F));
    r(x + i, b - 13 - i, 22 - i * 2, 1, col);
  }
  // Yuvarlak kapı ve üstünde kalp.
  const door = [4, 6, 8, 8, 8, 8, 8, 8];
  for (var i = 0; i < door.length; i++) {
    r(x + 11 - door[i] ~/ 2, b - 8 + i, door[i], 1, const Color(0xFF2A1A10));
  }
  r(x + 9, b - 11, 1, 1, const Color(0xFFFF6B8F));
  r(x + 12, b - 11, 1, 1, const Color(0xFFFF6B8F));
  r(x + 9, b - 10, 4, 1, const Color(0xFFFF6B8F));
  r(x + 10, b - 9, 2, 1, const Color(0xFFFF6B8F));
}

void _decor(GardenLayout l, GardenTime t, _Fill r, _Fill lit, Random rng) {
  final ox = l.ox, b = l.houseBase;
  // Fener: kedi kulübesinin yanında, karanlıkta yanar.
  r(ox + 112, b - 16, 1, 16, const Color(0xFF3B2F2A));
  r(ox + 110, b - 20, 5, 4, const Color(0xFF3B2F2A));
  (t.dark ? lit : r)(ox + 111, b - 19, 3, 2,
      t.dark ? const Color(0xFFFFD76A) : const Color(0xFFCFC3A8));
  if (t.winter) {
    // Kardan adam.
    final sx = ox + 30, sb = b + 6;
    r(sx - 6, sb - 9, 13, 9, _snowShadow);
    r(sx - 5, sb - 10, 11, 1, _snowShadow);
    r(sx - 4, sb - 16, 9, 7, _snowShadow);
    r(sx - 5, sb - 8, 11, 8, _snow);
    r(sx - 4, sb - 9, 9, 1, _snow);
    r(sx - 3, sb - 15, 7, 6, _snow);
    r(sx - 4, sb - 1, 11, 1, _snowShadow);
    r(sx - 2, sb - 13, 1, 1, _k);
    r(sx + 1, sb - 13, 1, 1, _k);
    r(sx, sb - 12, 3, 1, const Color(0xFFFF8A2A));
    r(sx - 3, sb - 10, 7, 1, const Color(0xFFE23A4A));
    r(sx + 2, sb - 9, 2, 3, const Color(0xFFE23A4A));
    r(sx - 9, sb - 8, 4, 1, const Color(0xFF6B4226));
    r(sx + 6, sb - 8, 4, 1, const Color(0xFF6B4226));
    r(sx, sb - 6, 1, 1, _k);
    r(sx, sb - 3, 1, 1, _k);
  }
  _pond(l, t, r);
  // Çalılar ve mevsim çiçekleri: alt çimenlik.
  final flower = switch (t.season) {
    GardenSeason.spring => const Color(0xFFFFB3D1),
    GardenSeason.summer => const Color(0xFFFFE27A),
    GardenSeason.autumn => const Color(0xFFE08A2E),
    GardenSeason.winter => const Color(0xFFE23A4A),
  };
  for (var i = 0; i < 4; i++) {
    final x =
        rng.nextBool() ? ox + 4 + rng.nextInt(24) : ox + 72 + rng.nextInt(38);
    final y = b + 14 + rng.nextInt(max(1, l.h - b - 18));
    final leaf = t.winter ? const Color(0xFF2F7D4A) : const Color(0xFF3F8F3A);
    r(x, y - 3, 7, 3, leaf);
    r(x + 1, y - 4, 5, 1, leaf);
    r(x + 2, y - 3, 1, 1, flower);
    r(x + 5, y - 2, 1, 1, flower);
    if (t.winter) r(x + 1, y - 5, 5, 1, _snow);
  }
}

/// Alt çimenlikte küçük gölet; kışın donar.
void _pond(GardenLayout l, GardenTime t, _Fill r) {
  final cx = l.ox + 50, cy = l.houseBase + 24;
  if (l.h < cy + 14) return;
  const rows = [14, 22, 26, 28, 28, 26, 22, 14];
  final (water, glint, rim) = t.winter
      ? (
          const Color(0xFFCFE6F5),
          const Color(0xFFFFFFFF),
          const Color(0xFF9DB4CC)
        )
      : (
          const Color(0xFF4FA3D9),
          const Color(0xFF8FD0F6),
          const Color(0xFF8A8070)
        );
  r(cx - rows[0] ~/ 2, cy - 1, rows[0], 1, rim);
  r(cx - rows[0] ~/ 2, cy + rows.length, rows[0], 1, rim);
  for (var i = 0; i < rows.length; i++) {
    r(cx - rows[i] ~/ 2 - 1, cy + i, rows[i] + 2, 1, rim);
    r(cx - rows[i] ~/ 2, cy + i, rows[i], 1, water);
  }
  r(cx - 7, cy + 2, 4, 1, glint);
  r(cx + 3, cy + 4, 6, 1, glint);
  r(cx - 10, cy + 5, 3, 1, glint);
  if (!t.winter) {
    r(cx + 6, cy + 1, 3, 2, const Color(0xFF58B14C));
    r(cx + 7, cy + 1, 1, 1, const Color(0xFFFFB3D1));
    r(cx - 4, cy + 6, 3, 1, const Color(0xFF58B14C));
  }
}

// ── Bitkiler (3 salınım karesi: -1, 0, +1) ──

/// Bitki kareleri 24×24; toprağa girdiği nokta (12, 23).
const int kPlantSize = 24;

PixelCanvas paintPlant(GardenPlant plant, int sway, GardenTime t) {
  final c = PixelCanvas(kPlantSize, kPlantSize);
  void r(int x, int y, int w, int h, Color col) => c.fillRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      t.shade(col));
  const stem = Color(0xFF3F8F3A), leaf = Color(0xFF58B14C);
  switch (plant) {
    case GardenPlant.tulipBush:
      // Kraft kâğıda sarılı lale buketi, kurdeleli.
      const heads = [
        (-6, 11, Color(0xFFFF8FB3)),
        (-3, 15, Color(0xFFE8355F)),
        (0, 17, Color(0xFFFF5D8F)),
        (3, 14, Color(0xFFFFB3CC)),
        (6, 11, Color(0xFFD9304F)),
      ];
      for (var i = 0; i < heads.length; i++) {
        final (dx, h, col) = heads[i];
        final s = i.isOdd ? sway : (i == 2 ? -sway : 0);
        final x = 12 + dx, top = 23 - h;
        r(x, top + 3, 1, h - 3, stem);
        r(x + s, top + 2, 1, 1, stem);
        r(x - 1 + s, top, 3, 2, col);
        r(x - 1 + s, top - 1, 1, 1, col);
        r(x + 1 + s, top - 1, 1, 1, col);
        r(x + s, top, 1, 1, Color.lerp(col, const Color(0xFFFFFFFF), .45)!);
      }
      r(5, 13, 3, 2, leaf);
      r(16, 12, 3, 2, leaf);
      r(8, 11, 2, 2, leaf);
      // Kâğıt: yukarıda geniş, aşağıda dar.
      for (var y = 0; y < 7; y++) {
        final w = 12 - y;
        r(12 - w ~/ 2, 16 + y, w, 1,
            y.isEven ? const Color(0xFFF0D9A8) : const Color(0xFFE3C68E));
      }
      r(9, 18, 6, 1, const Color(0xFFFF5D8F));
      r(11, 19, 2, 2, const Color(0xFFFF5D8F));
      r(14, 19, 1, 2, const Color(0xFFE8355F));
    case GardenPlant.poemFlower:
      // Uzun saplı mor çiçek; sapına kurdeleyle bağlı küçük şiir rulosu.
      r(12, 6, 1, 17, stem);
      r(12 + sway, 5, 1, 1, stem);
      r(9, 15, 3, 2, leaf);
      r(13, 11, 3, 2, leaf);
      r(8, 14, 1, 1, leaf);
      r(16, 10, 1, 1, leaf);
      final fx = 12 + sway;
      const petal = Color(0xFF8B7CF6), petalLight = Color(0xFFB4A9FF);
      r(fx - 1, -0 + 0, 3, 1, petal);
      r(fx - 3, 1, 7, 3, petal);
      r(fx - 1, 4, 3, 1, petal);
      r(fx - 2, 0, 1, 1, petalLight);
      r(fx + 2, 1, 1, 1, petalLight);
      r(fx - 1, 1, 3, 3, const Color(0xFFFFE27A));
      r(fx, 2, 1, 1, const Color(0xFFF2A83A));
      r(14, 16, 5, 4, const Color(0xFFFFF6D8));
      r(14, 16, 5, 1, const Color(0xFFE8D9A8));
      r(14, 19, 5, 1, const Color(0xFFE8D9A8));
      r(13, 17, 2, 1, const Color(0xFFE8355F));
  }
  return c;
}

// ── Kedi (sağa bakar; sola giderken aynalanır) ──

/// Kedi kareleri 16×12; ayakların ortası (8, 11).
const int kCatW = 16, kCatH = 12;

PixelCanvas paintCat(CatPose pose, GardenTime t) {
  final c = PixelCanvas(kCatW, kCatH);
  void r(int x, int y, int w, int h, Color col) => c.fillRect(
      Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
      t.shade(col));
  const o = Color(0xFFF2A24E), d = Color(0xFFCF7B33), w = Color(0xFFFFF4E2);
  const p = Color(0xFFFF9FB2), e = Color(0xFF2A1A10);

  void head(int x, int y, {bool blink = false, bool mouth = false}) {
    r(x, y + 1, 7, 5, _k);
    r(x + 1, y + 2, 5, 3, o);
    r(x, y, 2, 2, _k);
    r(x + 5, y, 2, 2, _k);
    r(x + 1, y + 1, 1, 1, p);
    r(x + 5, y + 1, 1, 1, p);
    r(x + 3, y + 2, 1, 1, d);
    r(x + 2, y + 3, 1, 1, blink ? d : e);
    r(x + 4, y + 3, 1, 1, blink ? d : e);
    r(x + 1, y + 4, 5, 1, w);
    r(x + 3, y + 4, 1, 1, p);
    if (mouth) r(x + 2, y + 5, 3, 1, const Color(0xFF8A2D3B));
  }

  switch (pose) {
    case CatPose.walk0 || CatPose.walk1 || CatPose.walk2 || CatPose.walk3:
      final f = pose.index - CatPose.walk0.index;
      final legs = const [
        [2, 8, 4, 10],
        [3, 9, 3, 9],
        [4, 10, 2, 8],
        [3, 9, 3, 9],
      ][f];
      final bob = f.isOdd ? -1 : 0;
      // Arkadaki bacaklar koyu, öndekiler açık.
      for (var i = 0; i < 4; i++) {
        r(legs[i], 9 + bob, 2, 2 - bob, i < 2 ? d : o);
        r(legs[i], 11, 2, 1, w);
      }
      r(0, 2 + bob + (f == 2 ? 1 : 0), 2, 4, _k);
      r(1, 3 + bob + (f == 2 ? 1 : 0), 1, 3, o);
      r(1, 4 + bob, 10, 5, _k);
      r(2, 5 + bob, 8, 3, o);
      r(4, 5 + bob, 1, 2, d);
      r(6, 5 + bob, 1, 2, d);
      r(8, 5 + bob, 1, 1, d);
      r(3, 7 + bob, 6, 1, w);
      head(9, 1 + bob);
    case CatPose.sit || CatPose.sitBlink || CatPose.sitTail || CatPose.meow:
      if (pose == CatPose.sitTail) {
        r(0, 7, 2, 4, _k);
        r(1, 8, 1, 2, o);
      }
      r(0, 9, 6, 3, _k);
      r(1, 10, 4, 1, o);
      r(1, 10, 1, 1, d);
      r(4, 5, 8, 7, _k);
      r(5, 6, 6, 5, o);
      r(5, 7, 1, 2, d);
      r(6, 6, 1, 1, d);
      r(8, 7, 2, 4, w);
      r(8, 11, 2, 1, w);
      r(10, 11, 1, 1, w);
      head(6, pose == CatPose.meow ? -0 : 0,
          blink: pose == CatPose.sitBlink, mouth: pose == CatPose.meow);
    case CatPose.sleep0 || CatPose.sleep1:
      final up = pose == CatPose.sleep1 ? 1 : 0;
      // Yuvarlak köşeli somun.
      r(3, 6 - up, 9, 1, _k);
      r(1, 7 - up, 13, 4 + up, _k);
      r(2, 11, 11, 1, _k);
      r(2, 7 - up, 11, 4 + up, o);
      r(4, 7 - up, 7, 1, o);
      r(4, 7 - up, 1, 2, d);
      r(7, 7 - up, 1, 2, d);
      r(10, 7 - up, 1, 1, d);
      // Başı sağda, kıvrık; gözler kapalı.
      r(10, 5, 5, 5, _k);
      r(11, 6, 3, 3, o);
      r(10, 4, 1, 1, _k);
      r(14, 4, 1, 1, _k);
      r(11, 7, 2, 1, d);
      r(13, 8, 1, 1, p);
      // Kuyruk önden sarılır.
      r(1, 10, 10, 2, _k);
      r(2, 10, 8, 1, o);
      r(2, 10, 1, 1, d);
    case CatPose.stretch0 || CatPose.stretch1:
      // Gerinme: popo yukarıda, ön patiler ileri uzanmış, baş aşağıda.
      final more = pose == CatPose.stretch1 ? 1 : 0;
      r(1 - more, 0, 2, 4 + more, _k);
      r(1 - more, 1, 1, 2, o);
      r(1, 3, 6, 6, _k);
      r(2, 4, 4, 4, o);
      r(3, 4, 1, 2, d);
      r(5, 6, 6, 4, _k);
      r(6, 7, 4, 2, o);
      r(7, 7, 1, 1, d);
      r(2, 9, 2, 2, o);
      r(2, 11, 2, 1, w);
      r(5, 9, 1, 2, d);
      r(5, 11, 1, 1, w);
      r(9, 10, 5 + more, 1, d);
      r(9, 11, 5 + more, 1, o);
      r(13 + more, 11, 2, 1, w);
      r(13 + more, 10, 2, 1, w);
      head(9, 4, mouth: more == 1, blink: more == 1);
  }
  return c;
}

// ── Ana sayfa düğmesi ──

const List<String> kGardenIcon = [
  '............',
  '...rr.rr....',
  '..rhrrrrr...',
  '..rrrrrrr...',
  '...rrrrr....',
  '....rrr.....',
  '.....r......',
  '..gg.G.gg...',
  '.ggggGgggg..',
  '....gGg.....',
  '..ssssssss..',
  '.SSSSSSSSSS.',
];

const Map<String, Color> kGardenIconPalette = {
  'r': Color(0xFFFF5D8F),
  'h': Color(0xFFFFC2D6),
  'g': Color(0xFF58B14C),
  'G': Color(0xFF3F8F3A),
  's': Color(0xFF8B5A3C),
  'S': Color(0xFF5A3826),
};

/// Bahçenin bütün görüntüleri; [GardenArt.load] ile işlemcide üretilir.
class GardenArt {
  GardenArt._(this.time, this.layout, this.background, this.plants, this.cat);

  final GardenTime time;
  final GardenLayout layout;
  final ui.Image background;
  final Map<GardenPlant, List<ui.Image>> plants;
  final Map<CatPose, ui.Image> cat;

  static Future<GardenArt> load(GardenLayout l, GardenTime t) async {
    final bg = paintGardenBackground(l, t).toImage();
    final plants = {
      for (final p in GardenPlant.values)
        p: Future.wait([
          for (final s in const [-1, 0, 1]) paintPlant(p, s, t).toImage()
        ]),
    };
    final cat = {
      for (final pose in CatPose.values) pose: paintCat(pose, t).toImage(),
    };
    return GardenArt._(
      t,
      l,
      await bg,
      {for (final e in plants.entries) e.key: await e.value},
      {for (final e in cat.entries) e.key: await e.value},
    );
  }

  void dispose() {
    background.dispose();
    for (final list in plants.values) {
      for (final i in list) {
        i.dispose();
      }
    }
    for (final i in cat.values) {
      i.dispose();
    }
  }
}
