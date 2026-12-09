import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../core/utils/pixel_canvas.dart';
import 'garden_cat_art.dart';
import 'garden_extras.dart';
import 'garden_props.dart';
import 'garden_px.dart';
import 'garden_time.dart';

export 'garden_cat_art.dart' show CatPose, kCatW, kCatH, kCatFootX;
export 'garden_time.dart';
export 'garden_props.dart' show kPlantSize;

/// Aşk Bahçesi'nin saati, mevsimi, yerleşimi ve durağan sahnesi.
///
/// Her şey "birim" cinsindendir: 1 birim = ekranda tam sayı fiziksel piksel
/// kadar bir kare. Durağan sahne (gökyüzü, toprak, çit, ev, ağaç, yataklar,
/// gölet, lamba ışıkları) tek bir görüntüye; bitki, tabela, lamba, kardan
/// adam, kedi kulübesi ve kedi kareleri küçük görüntülere işlemcide çizilir
/// ([PixelCanvas]): iPhone'da GPU beklemesi olmaz. Küçük görüntüler ayak
/// hizasına göre sıralanır; kedi bir tabelanın önünden de arkasından da
/// doğru geçer.

enum GardenPlant { tulipBush, poemFlower }

/// Bahçe dünyasının yerleşimi (birim). Dünya 240 birim genişliğindedir:
/// tarla, ev, çam ve kulübe ortadaki 120 birimde ([ox]'tan başlar); iki
/// yanda meyve bahçesi, kuyu, bank, el arabası ve çiçekler. Ekran dünyayı
/// kaydırıp yakınlaştırarak gösterir; yerleşim ekran boyuna bağlı değildir.
class GardenLayout {
  GardenLayout(this.gifts, {this.top = 14}) {
    horizon = top + 46;
    y0 = horizon + 26;
    // Her zaman en az bir boş, çapalanmış yatak bekler; en az iki sıra.
    tilled = max(2, (gifts + 3) ~/ 3);
    fieldEnd = y0 + (tilled + 1) * rowGap;
    houseX = ox + 86;
    houseBase = fieldEnd + 10;
    h = houseBase + 112;
  }

  static const bedW = 28, bedH = 12, rowGap = 36;
  final int top, gifts;
  final int w = 240, ox = 60;
  late final int horizon, y0, tilled, fieldEnd, houseX, houseBase, h;

  int get ground => horizon + 12;

  /// [i]. yatağın sol üst köşesi.
  Point<int> bed(int i) =>
      Point(ox + 13 + (i % 3) * 33, y0 + (i ~/ 3) * rowGap);

  /// Bitkinin toprağa girdiği nokta (yatağın ortası).
  Point<int> plantBase(int i) {
    final b = bed(i);
    return Point(b.x + bedW ~/ 2, b.y + 8);
  }

  /// Tabelanın levhası (yazı alanı); ayakları 2 birim aşağı iner.
  Rect plaque(int i) {
    final b = bed(i);
    return Rect.fromLTWH(b.x - 1.0, b.y + 16.0, bedW + 2.0, 9);
  }

  Rect get title => Rect.fromLTWH(ox + 30.0, top + 3.0, 60, 12);

  /// Başlık tabelası görüntüsünün sol üst köşesi (ipler dahil).
  Point<int> get titleOrigin => Point(ox + 29, top);

  /// Evin kapısı ve bacası (dokunma alanları).
  Rect get cottageDoor => Rect.fromLTWH(ox + 13.0, ground - 14.0, 10, 15);
  Rect get cottage => Rect.fromLTWH(ox - 1.0, ground - 33.0, 38, 34);

  /// Kedi kulübesi (dokunma alanı).
  Rect get house => Rect.fromLTWH(houseX - 1.0, houseBase - 24.0, 25, 25);
  Point<int> get door => Point(houseX + 11, houseBase + 1);
  Point<int> get chimney => Point(ox + 26, ground - 32);

  /// Sokak lambalarının dibi.
  List<Point<int>> get lamps => [
        Point(ox + 37, ground + 10),
        Point(ox + 10, y0 + rowGap - 3),
        Point(ox + 113, y0 + tilled * rowGap - 3),
        Point(ox + 81, houseBase + 1),
        Point(ox + 71, houseBase + 33),
        Point(226, y0 + 60),
        Point(46, houseBase + 56),
      ];

  /// Meyve ağaçları (dip noktası, çeşit); ilkinde arı kovanı var.
  List<(Point<int>, int)> get trees => [
        (Point(24, y0 + 12), 0),
        (Point(36, y0 + 76), 1),
        (Point(216, y0 + 10), 2),
        (Point(222, houseBase + 68), 1),
      ];

  /// Arı kovanının ağzı (dünya birimi).
  Point<int> get hive {
    final b = trees.first.$1;
    return Point(b.x - kFruitTreeAnchor.$1 + kHiveSpot.$1,
        b.y - kFruitTreeAnchor.$2 + kHiveSpot.$2);
  }

  Point<int> get well => Point(24, houseBase + 36);
  Point<int> get bench => Point(208, y0 + 64);
  Point<int> get barrow => Point(198, houseBase + 24);

  /// Arka plana basılan çiçek öbekleri (dip, çeşit); arılar bunlara konar.
  List<(Point<int>, int)> get flowers => [
        (Point(8, y0 + 40), 0),
        (Point(50, y0 + 26), 1),
        (Point(12, y0 + 104), 2),
        (Point(54, y0 + 112), 3),
        (Point(192, y0 + 34), 0),
        (Point(234, y0 + 40), 1),
        (Point(190, y0 + 100), 2),
        (Point(234, y0 + 98), 3),
        (Point(64, houseBase + 72), 0),
        (Point(140, houseBase + 78), 1),
        (Point(12, houseBase + 64), 2),
        (Point(176, houseBase + 64), 3),
      ];

  List<(Point<int>, int)> get rocks => [
        (Point(6, y0 + 62), 0),
        (Point(56, houseBase + 14), 1),
        (Point(186, houseBase + 52), 0),
        (Point(176, houseBase + 102), 1),
        (Point(92, houseBase + 100), 0),
      ];

  List<Point<int>> get mushrooms => [
        Point(50, y0 + 80),
        Point(206, houseBase + 72),
        Point(10, houseBase + 88),
      ];

  /// Kuşların konup seke seke dolaştığı çimen noktaları.
  List<Point<int>> get birdSpots => [
        Point(30, y0 + 52),
        Point(92, houseBase + 44),
        Point(182, y0 + 88),
        Point(150, houseBase + 86),
        Point(60, houseBase + 98),
        Point(214, houseBase + 42),
        Point(120, ground + 6),
        Point(8, houseBase + 20),
      ];

  /// Çalılar (dip noktası).
  List<Point<int>> get bushes => [
        Point(ox + 6, houseBase + 22),
        Point(ox + 104, houseBase + 28),
        Point(ox + 18, houseBase + 50),
        Point(ox + 92, houseBase + 56),
        Point(ox + 54, houseBase + 64),
        Point(20, houseBase + 96),
        Point(104, houseBase + 104),
        Point(184, houseBase + 88),
        Point(144, houseBase + 94),
        Point(232, y0 + 120),
      ];

  /// Kardan adamın dibi (kışın).
  Point<int> get snowman => Point(ox + 28, houseBase + 8);

  Point<int> get pond => Point(ox + 50, houseBase + 25);

  /// Kedinin dolaşabildiği noktalar: yatak sıralarının arası ve çimenlik.
  List<Point<int>> get wander => [
        for (var r = 1; r <= tilled; r++)
          for (final x in [ox + 22, ox + 60, ox + 98])
            Point(x, y0 + r * rowGap - 5),
        Point(ox + 44, houseBase + 6),
        Point(ox + 62, houseBase + 2),
        Point(ox + 16, houseBase + 14),
        Point(42, y0 + 46),
        Point(194, y0 + 82),
        Point(60, houseBase + 42),
        Point(170, houseBase + 80),
        Point(120, houseBase + 98),
        Point(30, houseBase + 72),
        Point(206, houseBase + 44),
      ];

  /// Kedinin gölete girmemesi için: [p] gölet elipsinin içinde mi?
  bool inPond(double x, double y) {
    final dx = (x - pond.x) / 21, dy = (y - pond.y) / 11;
    return dx * dx + dy * dy < 1;
  }

  /// Kedinin hediye bitkisinin dibinde kıvrılıp uyuduğu yer (yatağın
  /// solunda, toprağın üstünde).
  Point<int> napSpot(int i) {
    final b = bed(i);
    return Point(b.x + 7, b.y + 11);
  }
}

int _seedOf(GardenLayout l) => l.w * 31 + l.h;

/// Yıldızlar (arka plan ve göz kırpan yıldızlar aynı tohumla).
List<Point<int>> gardenStars(GardenLayout l) {
  final rng = Random(_seedOf(l));
  return [
    for (var i = 0; i < l.w ~/ 2; i++)
      Point(
          rng.nextInt(l.w), l.top + rng.nextInt(max(1, l.horizon - l.top - 12)))
  ];
}

// ── Noel ampul dizileri ──

/// Bir tel: sarkarak uzar, her [every] birimde bir ampul taşır.
typedef _Str = ({List<Point<int>> wire, List<Point<int>> bulbs});

_Str _string(int x0, int x1, int y, int span, double sag, int every) {
  final wire = <Point<int>>[], bulbs = <Point<int>>[];
  for (var x = x0; x <= x1; x++) {
    final f = ((x - x0) % span) / span;
    final yy = y + (sag * sin(pi * f)).round();
    wire.add(Point(x, yy));
    if ((x - x0) % every == every ~/ 2) bulbs.add(Point(x, yy + 1));
  }
  return (wire: wire, bulbs: bulbs);
}

_Str _eaveString(GardenLayout l) =>
    _string(l.ox + 1, l.ox + 31, l.ground - 16, 10, 1.6, 3);
_Str _fenceString(GardenLayout l) =>
    _string(l.ox + 43, l.ox + 92, l.horizon + 5, 7, 1.8, 3);
_Str _titleString(GardenLayout l) {
  final t = l.title;
  return _string(
      t.left.toInt() - 1, t.right.toInt(), t.bottom.toInt() + 1, 12, 1.6, 4);
}

/// Çamın üzerine sarılmış dizi (sahne birimi).
_Str _pineString(GardenLayout l) {
  final wire = <Point<int>>[], bulbs = <Point<int>>[];
  final (dx, dy) = pineOrigin(l);
  for (final (top, bottom, half) in kPineTiers) {
    final y0 = top + (bottom - top) * .4, y1 = bottom - 1.0;
    final x0 = 16 - half * .55, x1 = 16 + half * .85;
    final n = (x1 - x0).round();
    for (var k = 0; k <= n; k++) {
      final f = k / n;
      final p = Point(
          dx + (x0 + (x1 - x0) * f).round(), dy + (y0 + (y1 - y0) * f).round());
      wire.add(p);
      if (k % 3 == 1) bulbs.add(p);
    }
  }
  return (wire: wire, bulbs: bulbs);
}

/// Çam görüntüsünün sahnedeki sol üst köşesi.
(int, int) pineOrigin(GardenLayout l) => (l.ox + 92, l.ground + 2 - 45);

/// Noel ampulleri (sahne birimi); renkleri sırayla [kBulbColors].
List<Point<int>> gardenLights(GardenLayout l) => [
      ..._eaveString(l).bulbs,
      ..._fenceString(l).bulbs,
      ..._titleString(l).bulbs,
      ..._pineString(l).bulbs,
    ];

/// Ampul grupları: saçak, çit, başlık tabelası, çam ([gardenLights]
/// sırasıyla). Tabela ve çam sallanınca kendi ampulleri ve telleri de
/// sallanır; bu ikisinin teli ekranda çizilir.
List<({List<Point<int>> wire, List<Point<int>> bulbs})> gardenLightGroups(
        GardenLayout l) =>
    [_eaveString(l), _fenceString(l), _titleString(l), _pineString(l)];

const kBulbColors = [
  Color(0xFFFF4A5A),
  Color(0xFFFFD24A),
  Color(0xFF5ADB7A),
  Color(0xFF5AB8FF),
  Color(0xFFFF8AD8),
];

// ── Renkler ──

const _k = Color(0xFF3B2416);
const _wood = Color(0xFFB07A4C), _woodDark = Color(0xFF7A4A2E);
const _woodLight = Color(0xFFD19A68), _woodDeep = Color(0xFF5A3420);
const _snow = Color(0xFFF2F7FD), _snowShadow = Color(0xFFC3D3EA);
const _white = Color(0xFFFFFFFF);
const _warm = Color(0xFFFFD98A);

List<Color> _skyBands(GardenPhase p) => switch (p) {
      GardenPhase.night => const [
          Color(0xFF111A42),
          Color(0xFF172251),
          Color(0xFF1E2B60),
          Color(0xFF28366F),
          Color(0xFF35407E),
          Color(0xFF474C8C),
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
      GardenSeason.winter => (_snow, _white, _snowShadow),
      GardenSeason.spring => (
          const Color(0xFF6CBF4A),
          const Color(0xFF8AD668),
          const Color(0xFF4F9A36)
        ),
      GardenSeason.summer => (
          const Color(0xFF5AAE3B),
          const Color(0xFF76C653),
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
  final px = GPx(PixelCanvas(l.w, l.h), t.shade);
  final rng = Random(_seedOf(l) + 1);
  _sky(px, l, t, rng);
  _hills(px, l, t);
  _ground(px, l, t, rng);
  _fence(px, l, t);
  px.blit(paintCottage(t), l.ox - 1, l.ground - 33);
  _path(px, l, t);
  for (var i = 0; i < l.tilled * 3; i++) {
    _bed(px, l, t, i, rng);
  }
  _plot(px, l, t);
  _pond(px, l, t);
  void stamp(PixelCanvas c, Point<int> p) =>
      px.c.blit(c, p.x - c.width ~/ 2, p.y - (c.height - 1));
  for (final (p, v) in l.flowers) {
    stamp(paintFlowers(t, v), p);
  }
  for (final (p, v) in l.rocks) {
    stamp(paintRock(t, v), p);
  }
  for (final p in l.mushrooms) {
    stamp(paintMushrooms(t), p);
  }
  _bushes(px, l, t, rng);
  if (t.christmas) _wires(px, l, t);
  if (t.dark) _nightLights(px, l, t);
  return px.c;
}

void _sky(GPx px, GardenLayout l, GardenTime t, Random rng) {
  final bands = _skyBands(t.phase), n = bands.length, h = l.horizon;
  for (var y = 0; y < h; y++) {
    final pos = y * n / h;
    final b = pos.floor().clamp(0, n - 1), f = pos - b;
    px.lit(0, y, l.w, 1, bands[b]);
    if (f > .66 && b + 1 < n) {
      for (var x = y % 2; x < l.w; x += 2) {
        px.lit(x, y, 1, 1, bands[b + 1]);
      }
    }
  }
  final arcTop = l.top + 23, arcLow = l.horizon - 17;
  final cx = l.ox + 12 + (t.sky * 96).round();
  final cy = arcLow - (sin(pi * t.sky) * (arcLow - arcTop)).round();
  if (t.night) {
    final stars = gardenStars(l);
    for (var i = 0; i < stars.length; i++) {
      final s = stars[i];
      final col =
          i % 3 == 0 ? const Color(0xFFB9C8FF) : const Color(0xFFFFF4D6);
      if (i % 11 == 0) {
        px.lit(s.x - 1, s.y, 3, 1, col.withAlpha(0x80));
        px.lit(s.x, s.y - 1, 1, 3, col.withAlpha(0x80));
        px.lit(s.x, s.y, 1, 1, _white);
      } else {
        px.lit(s.x, s.y, 1, 1, col);
      }
    }
    // Ay: hale, kraterler, solda parlak kenar.
    px.c.glow(cx + .5, cy + .5, 20, 20, const Color(0xFFC9D6FF), .2, steps: 4);
    px.ellipse(cx + .5, cy + .5, 6.3, 6.3, const Color(0xFFFFF7DC), glow: true);
    px.ellipse(cx + 1.6, cy + 1.4, 4.4, 4.4, const Color(0xFFF1E6C2),
        glow: true);
    const crater = Color(0xFFDCCDA6);
    px.lit(cx - 2, cy - 2, 2, 2, crater);
    px.lit(cx + 2, cy + 1, 2, 2, crater);
    px.lit(cx - 1, cy + 3, 1, 1, crater);
    px.lit(cx + 3, cy - 3, 1, 1, crater);
    px.lit(cx - 5, cy - 1, 1, 3, _white);
    px.lit(cx - 4, cy - 3, 1, 1, _white);
    return;
  }
  final day = t.phase == GardenPhase.day;
  final sun = day ? const Color(0xFFFFE27A) : const Color(0xFFFF9A5A);
  px.c.glow(cx + .5, cy + .5, 16, 16,
      day ? const Color(0xFFFFF8D0) : const Color(0xFFFFC890), .35);
  px.ellipse(cx + .5, cy + .5, 5.2, 5.2, sun, glow: true);
  px.ellipse(cx - .3, cy - .3, 3.2, 3.2,
      day ? const Color(0xFFFFF3B8) : const Color(0xFFFFC08A),
      glow: true);
  if (day) {
    for (var k = 0; k < 8; k++) {
      final a = k * pi / 4;
      px.lit((cx + .5 + cos(a) * 8).floor(), (cy + .5 + sin(a) * 8).floor(), 1,
          1, sun);
    }
  }
  // Bulutlar.
  final (cb, cs, ch) = switch (t.phase) {
    GardenPhase.day => t.winter
        ? (const Color(0xFFE6ECF6), const Color(0xFFC3D0E4), _white)
        : (const Color(0xFFF2F8FF), const Color(0xFFC9DCF0), _white),
    _ => (
        const Color(0xFFFFD0D6),
        const Color(0xFFD996B4),
        const Color(0xFFFFE9E0)
      ),
  };
  for (var i = 0; i < l.w ~/ 45; i++) {
    final x = i * 45.0 + rng.nextInt(24), y = l.top + 18.0 + rng.nextInt(16);
    final w = 16 + rng.nextInt(8);
    for (final (col, dy, k) in [
      (cs, 1.0, 1.0),
      (cb, 0.0, 1.0),
      (ch, -.8, .5)
    ]) {
      px.ellipse(x + w * .28, y + 1 + dy, w * .26 * k, 2.8 * k, col,
          glow: true);
      px.ellipse(x + w * .55, y - .5 + dy, w * .3 * k, 3.6 * k, col,
          glow: true);
      px.ellipse(x + w * .8, y + 1.2 + dy, w * .2 * k, 2.4 * k, col,
          glow: true);
    }
    px.lit(x + 2, y + 3, w - 3, 1, cs);
  }
}

void _hills(GPx px, GardenLayout l, GardenTime t) {
  final hz = l.horizon;
  final (far, farDark, cap, near, nearHi, tree) = switch (t.season) {
    GardenSeason.winter => (
        const Color(0xFFCAD8EC),
        const Color(0xFFAEC0DA),
        _white,
        const Color(0xFFE3ECF7),
        _white,
        const Color(0xFF3E6E5A)
      ),
    GardenSeason.spring => (
        const Color(0xFF9CC7D8),
        const Color(0xFF84B0C6),
        const Color(0xFFB6D9E6),
        const Color(0xFF7FC48A),
        const Color(0xFF98D6A0),
        const Color(0xFF3F8F5A)
      ),
    GardenSeason.summer => (
        const Color(0xFF8FBFD0),
        const Color(0xFF78A8BE),
        const Color(0xFFA9D2E0),
        const Color(0xFF6DB872),
        const Color(0xFF86CA88),
        const Color(0xFF2F7D4A)
      ),
    GardenSeason.autumn => (
        const Color(0xFFC4B0A0),
        const Color(0xFFAA9688),
        const Color(0xFFD8C8B8),
        const Color(0xFFC9A25A),
        const Color(0xFFDAB66E),
        const Color(0xFF8A5A2A)
      ),
  };
  double mount(num x) =>
      14 + 5 * sin(x / 11 + .5) + 3 * sin(x / 4.3) + 2 * sin(x / 23 + 2);
  double hill(num x) => 6 + 2.5 * sin(x / 8 + 2) + 1.2 * sin(x / 3.1);
  for (var x = 0; x < l.w; x++) {
    final m = mount(x).round();
    final lit = mount(x + 1) > mount(x);
    px.r(x, hz - m, 1, m, lit ? far : farDark);
    if (m > 17) px.r(x, hz - m, 1, m - 16, lit ? cap : farDark);
    final n = hill(x).round();
    px.r(x, hz - n + 2, 1, n, near);
    px.p(x, hz - n + 2, nearHi);
  }
  // Uzak tepelerde küçük çamlar.
  for (var x = 3; x < l.w - 3; x += 7 + (x * 5) % 4) {
    final base = hz - hill(x).round() + 3;
    const rows = [1, 1, 3, 3, 5, 5];
    for (var i = 0; i < rows.length; i++) {
      px.r(x - rows[i] ~/ 2, base - rows.length + i, rows[i], 1, tree);
      if (t.winter && i.isEven) {
        px.p(x - rows[i] ~/ 2, base - rows.length + i, _white);
      }
    }
  }
}

void _ground(GPx px, GardenLayout l, GardenTime t, Random rng) {
  final (base, light, dark) = _groundColors(t.season);
  px.r(0, l.horizon + 2, l.w, l.h - l.horizon - 2, base);
  final area = l.w * (l.h - l.horizon);
  int rx() => rng.nextInt(l.w);
  int ry() => l.horizon + 4 + rng.nextInt(l.h - l.horizon - 4);
  if (t.winter) {
    for (var i = 0; i < area ~/ 60; i++) {
      final x = rx(), y = ry(), len = 3 + rng.nextInt(6);
      px.r(x, y, len, 1, _snowShadow);
      px.r(x + 1, y - 1, max(1, len - 2), 1, _white);
    }
    for (var i = 0; i < area ~/ 150; i++) {
      px.lit(rx(), ry(), 1, 1,
          t.dark ? const Color(0xFFDDE8FF) : const Color(0xFFFFFFFF));
    }
    return;
  }
  for (var i = 0; i < area ~/ 40; i++) {
    final x = rx(), y = ry();
    px.p(x, y, dark);
    px.r(x + 1, y - 1, 1, 2, light);
    px.p(x + 2, y, dark);
  }
  final petals = switch (t.season) {
    GardenSeason.spring => const [
        Color(0xFFFFB3D1),
        Color(0xFFFFFFFF),
        Color(0xFFFFE27A)
      ],
    GardenSeason.summer => const [
        Color(0xFFFFE27A),
        Color(0xFFFFFFFF),
        Color(0xFF9AA8FF)
      ],
    _ => const [Color(0xFFE08A2E), Color(0xFFC9452A), Color(0xFFF2B33A)],
  };
  for (var i = 0; i < area ~/ 220; i++) {
    final x = rx(), y = ry();
    final col = petals[rng.nextInt(petals.length)];
    if (t.season == GardenSeason.autumn) {
      px.r(x, y, 2, 1, col);
    } else {
      px.p(x, y, col);
      px.p(x, y + 1, dark);
    }
  }
}

void _fence(GPx px, GardenLayout l, GardenTime t) {
  final top = l.horizon + 2;
  for (final ry in [top + 3, top + 7]) {
    px.r(0, ry - 1, l.w, 4, _woodDeep);
    px.r(0, ry, l.w, 2, _wood);
    px.r(0, ry, l.w, 1, _woodLight);
    if (t.winter) px.r(0, ry - 1, l.w, 1, _snow);
  }
  for (var x = 1; x < l.w + 2; x += 7) {
    px.r(x - 2, top + 1, 5, 11, _woodDeep);
    px.p(x - 1, top, _woodDeep);
    px.p(x + 1, top, _woodDeep);
    px.p(x, top - 1, _woodDeep);
    px.p(x, top, _wood);
    px.r(x - 1, top + 1, 1, 10, _woodLight);
    px.r(x, top + 1, 1, 10, _wood);
    px.r(x + 1, top + 1, 1, 10, _woodDark);
    px.p(x, top + 4, _woodDeep);
    if (t.winter) {
      px.r(x - 1, top, 3, 1, _snow);
      px.p(x, top - 1, _snow);
      px.p(x, top - 2, _snowShadow);
    }
  }
  if (t.christmas) {
    // Çam dallı çelenk; ampuller ekranda yanıp söner.
    for (final p in _fenceString(l).wire) {
      px.r(p.x, p.y - 1, 1, 2, const Color(0xFF2F7D4A));
      if (p.x.isEven) px.p(p.x, p.y - 1, const Color(0xFF4CA864));
      if (p.x % 7 == 3) px.p(p.x, p.y + 1, const Color(0xFF23603A));
    }
  }
}

void _path(GPx px, GardenLayout l, GardenTime t) {
  final door = l.ox + 18;
  final (stone, hi, lo) = t.winter
      ? (
          const Color(0xFFAEB9CC),
          const Color(0xFFFFFFFF),
          const Color(0xFF8592A8)
        )
      : (
          const Color(0xFFB0A898),
          const Color(0xFFD2CABA),
          const Color(0xFF7E7668)
        );
  for (var y = l.ground + 3, k = 0; y < l.houseBase + 12; y += 4, k++) {
    final f = ((y - l.ground) / (l.y0 - l.ground)).clamp(0.0, 1.0);
    final x = door - f * 12 + (k.isOdd ? 1.5 : -1);
    px.ellipse(x, y + 1.6, 2.6, 1.3, lo);
    px.ellipse(x, y + 1, 2.6, 1.3, stone);
    px.r((x - 1).round(), y, 2, 1, hi);
  }
  // Yan yollar: kuyuya ve banka basamak taşları.
  void stones(Point<int> a, Point<int> b) {
    final n = (a.distanceTo(b) / 5).round();
    for (var k = 0; k <= n; k++) {
      final x = a.x + (b.x - a.x) * k / n + (k.isOdd ? 1.0 : -.6);
      final y = a.y + (b.y - a.y) * k / n;
      px.ellipse(x, y + 1.6, 2.6, 1.3, lo);
      px.ellipse(x, y + 1, 2.6, 1.3, stone);
      px.r((x - 1).round(), y.round(), 2, 1, hi);
    }
  }

  stones(Point(l.ox + 2, l.houseBase + 12), Point(l.well.x + 12, l.well.y + 3));
  stones(Point(l.ox + 112, l.y0 + 68), Point(l.bench.x - 8, l.bench.y + 2));
}

void _bed(GPx px, GardenLayout l, GardenTime t, int i, Random rng) {
  final b = l.bed(i);
  final x = b.x, y = b.y;
  const w = GardenLayout.bedW;
  final gift = i < l.gifts;
  const soil = Color(0xFF6B4430), soilDark = Color(0xFF4E2F20);
  px.r(x + 1, y + 16, w, 1, _groundColors(t.season).$3);
  px.r(x - 1, y - 1, w + 2, 17, _k);
  // Üstten görünen tahta çerçeve.
  px.r(x, y, w, 12, _wood);
  px.r(x, y, w, 1, _woodLight);
  px.r(x, y, 1, 11, _woodLight);
  px.r(x + w - 1, y + 1, 1, 11, _woodDark);
  px.r(x + 1, y + 11, w - 2, 1, _woodDark);
  for (var k = 4; k < w - 2; k += 7) {
    px.p(x + k, y, _wood);
    px.p(x + k + 2, y + 11, _wood);
  }
  for (final (cx, cy) in [
    (x, y),
    (x + w - 2, y),
    (x, y + 10),
    (x + w - 2, y + 10)
  ]) {
    px.r(cx, cy, 2, 2, _woodDark);
    px.p(cx, cy, _woodLight);
  }
  // Toprak: işlenmiş, kesekli, taşlı gerçekçi doku; kenarda iç gölge.
  px.c.blit(paintSoilPatch(t, w - 4, 8, i * 7 + 3), x + 2, y + 2);
  px.r(x + 2, y + 2, w - 4, 1, soilDark.withAlpha(0x80));
  px.r(x + 2, y + 3, 1, 7, soilDark.withAlpha(0x80));
  // Ön yüz: tahtalar, çiviler.
  px.r(x, y + 12, w, 3, _wood);
  px.r(x, y + 12, w, 1, _woodDark);
  px.r(x, y + 14, w, 1, _woodDark);
  for (final sx in [x + 9, x + 18]) {
    px.r(sx, y + 12, 1, 3, _woodDeep);
  }
  for (final nx in [x + 1, x + 7, x + 11, x + 16, x + 20, x + w - 2]) {
    px.p(nx, y + 13, const Color(0xFFD8CFC0));
  }
  if (t.winter) {
    px.r(x, y - 1, w, 2, _snow);
    px.r(x + 3, y - 2, 6, 1, _snow);
    px.r(x + 17, y - 2, 8, 1, _snow);
    px.r(x, y + 11, w, 1, _snow);
    if (gift) {
      final p = l.plantBase(i);
      px.ellipse(p.x + .5, p.y + .5, 4, 1.6, soil);
      px.r(p.x - 3, p.y, 7, 1, soilDark);
    }
  } else if (!gift) {
    for (final fy in [y + 3, y + 6]) {
      for (var sx = x + 5; sx < x + w - 4; sx += 6) {
        px.p(sx, fy, const Color(0xFF7CCB5A));
        px.p(sx + 1, fy - 1, const Color(0xFF9ADB6E));
      }
    }
  } else {
    final p = l.plantBase(i);
    px.r(p.x - 4, p.y, 9, 1, soilDark);
  }
}

/// Genişleme sırası: köşelerde kazık, aralarında ip.
void _plot(GPx px, GardenLayout l, GardenTime t) {
  const string = Color(0xFFFFF0D0);
  for (var k = 0; k < 3; k++) {
    final b = l.bed(l.tilled * 3 + k);
    const w = GardenLayout.bedW;
    for (var x = 2; x < w - 2; x += 2) {
      px.p(b.x + x, b.y + 1, string);
      px.p(b.x + x, b.y + 13, string);
    }
    for (var y = 3; y < 13; y += 2) {
      px.p(b.x, b.y + y, string);
      px.p(b.x + w - 1, b.y + y, string);
    }
    for (final (sx, sy) in [
      (b.x, b.y),
      (b.x + w - 1, b.y),
      (b.x, b.y + 12),
      (b.x + w - 1, b.y + 12)
    ]) {
      px.r(sx - 1, sy - 2, 3, 5, _k);
      px.r(sx, sy - 1, 1, 3, _wood);
      px.p(sx, sy - 1, t.winter ? _snow : _woodLight);
    }
  }
}

/// Başlık tabelası (62×17; sol üst köşesi [GardenLayout.titleOrigin]).
/// Sallanabilsin diye ayrı görüntüdür; yazısı ekranda üstüne çizilir.
PixelCanvas paintTitleBoard(GardenTime t) {
  final px = GPx.size(62, 17, t.shade);
  const x = 1, y = 3;
  const w = 60, h = 12;
  const rope = Color(0xFFC9A26A);
  for (final rx in [x + 8, x + 51]) {
    px.r(rx - 1, y - 3, 3, 3, _k);
    px.r(rx, y - 3, 1, 3, rope);
  }
  px.r(x - 1, y - 1, w + 2, h + 2, _k);
  px.r(x, y, w, h, _wood);
  px.r(x, y, w, 1, _woodLight);
  px.r(x, y + 5, w, 1, _woodDark);
  px.r(x, y + 6, w, 1, _woodLight);
  px.r(x, y + h - 1, w, 1, _woodDark);
  px.r(x, y, 1, h, _woodLight);
  px.r(x + w - 1, y, 1, h, _woodDark);
  for (final (nx, ny) in [
    (x + 2, y + 2),
    (x + w - 3, y + 2),
    (x + 2, y + 8),
    (x + w - 3, y + 8)
  ]) {
    px.p(nx, ny, const Color(0xFFE6DCCB));
    px.p(nx + 1, ny + 1, _woodDeep);
  }
  if (t.winter) {
    px.r(x - 1, y - 2, w + 2, 2, _snow);
    px.r(x + 4, y - 3, 10, 1, _snow);
    px.r(x + 36, y - 3, 14, 1, _snow);
    px.r(x - 1, y - 1, w + 2, 1, _snowShadow);
    for (final dx in [6, 21, 44, 55]) {
      px.p(x + dx, y, _snow);
    }
  }
  if (t.christmas) {
    // Köşelerde çobanpüskülü.
    for (final hx in [x - 1, x + w - 4]) {
      px.r(hx, y - 2, 5, 2, const Color(0xFF2F7D4A));
      px.r(hx + 1, y - 3, 3, 1, const Color(0xFF4CA864));
      px.p(hx + 2, y - 2, const Color(0xFFE23A4A));
      px.p(hx + 3, y - 1, const Color(0xFFE23A4A));
    }
  }
  return px.c;
}

void _pond(GPx px, GardenLayout l, GardenTime t) {
  final c = l.pond;
  final cx = c.x + .5, cy = c.y + .5;
  final (stone, stoneDark) = t.winter
      ? (const Color(0xFFB9C4D6), const Color(0xFF8E9BB2))
      : (const Color(0xFFA59C8C), const Color(0xFF7E7668));
  px.ellipse(cx, cy + 1, 17.5, 7.2, _k);
  px.ellipse(cx, cy + .6, 16.6, 6.5, stone);
  for (var a = 0; a < 40; a++) {
    final ang = a / 40 * 2 * pi;
    if (a.isEven) {
      px.p((cx + cos(ang) * 15.6).floor(), (cy + .6 + sin(ang) * 5.8).floor(),
          stoneDark);
    }
  }
  if (t.winter) {
    px.ellipse(cx, cy, 14.2, 4.8, const Color(0xFFCFE6F5));
    px.ellipse(cx - 1, cy - .6, 12, 3.6, const Color(0xFFE2F1FA));
    px.line(c.x - 8, c.y - 1, c.x - 3, c.y + 2, const Color(0xFF9DB4CC));
    px.line(c.x - 3, c.y + 2, c.x + 2, c.y, const Color(0xFF9DB4CC));
    px.line(c.x + 5, c.y - 2, c.x + 9, c.y + 1, const Color(0xFF9DB4CC));
    px.r(c.x - 9, c.y - 3, 5, 1, _white);
    px.r(c.x + 2, c.y + 2, 6, 1, _white);
    px.r(c.x - 14, c.y - 3, 9, 1, _snow);
    px.r(c.x + 6, c.y - 4, 10, 1, _snow);
    px.r(c.x - 16, c.y - 1, 3, 2, _snow);
    return;
  }
  px.ellipse(cx, cy, 14.2, 4.8, const Color(0xFF3A86C4));
  px.ellipse(cx, cy + .6, 13.4, 3.8, const Color(0xFF4FA3D9));
  px.r(c.x - 8, c.y - 2, 4, 1, const Color(0xFF8FD0F6));
  px.r(c.x + 2, c.y + 1, 6, 1, const Color(0xFF8FD0F6));
  px.r(c.x - 11, c.y + 2, 3, 1, const Color(0xFF8FD0F6));
  // Nilüferler ve kamışlar.
  for (final (lx, ly) in [(c.x + 6, c.y - 2), (c.x - 5, c.y + 2)]) {
    px.ellipse(lx + .5, ly + .5, 2.2, 1.1, const Color(0xFF58B14C));
    px.p(lx + 1, ly, const Color(0xFF3F8F3A));
  }
  px.p(c.x + 6, c.y - 3, const Color(0xFFFFB3D1));
  px.p(c.x + 7, c.y - 3, const Color(0xFFFF8FB3));
  for (final (kx, kh) in [(c.x - 15, 7), (c.x - 13, 9), (c.x + 15, 8)]) {
    px.r(kx, c.y - kh + 2, 1, kh, const Color(0xFF3F8F3A));
    px.r(kx, c.y - kh, 1, 3, const Color(0xFF7A4A2E));
  }
}

void _bushes(GPx px, GardenLayout l, GardenTime t, Random rng) {
  final spots = l.bushes;
  final (dk, md, lt, deco) = switch (t.season) {
    GardenSeason.winter => (
        const Color(0xFF23603A),
        const Color(0xFF2F7D4A),
        const Color(0xFF3F9A5A),
        const Color(0xFFE23A4A)
      ),
    GardenSeason.spring => (
        const Color(0xFF3F8F3A),
        const Color(0xFF58B14C),
        const Color(0xFF7CCB5A),
        const Color(0xFFFF9FC6)
      ),
    GardenSeason.summer => (
        const Color(0xFF3D7F2E),
        const Color(0xFF4F9A3A),
        const Color(0xFF6CBF4A),
        const Color(0xFFFFE27A)
      ),
    GardenSeason.autumn => (
        const Color(0xFFA8521E),
        const Color(0xFFC9762A),
        const Color(0xFFE6A03A),
        const Color(0xFFE23A4A)
      ),
  };
  for (final p in spots) {
    final cx = p.x + .5, cy = p.y - 3.0;
    px.ellipse(cx, cy + .5, 7.2, 4.8, _k);
    px.ellipse(cx, cy, 6.2, 3.9, dk);
    px.ellipse(cx - .8, cy - .7, 5, 3, md);
    px.ellipse(cx - 2, cy - 1.6, 2.6, 1.5, lt);
    for (var k = 0; k < 4; k++) {
      final dx = rng.nextInt(9) - 4, dy = rng.nextInt(4) - 2;
      px.p(p.x + dx, p.y - 3 + dy, deco);
      if (t.winter) px.p(p.x + dx + 1, p.y - 3 + dy, deco);
    }
    if (t.winter) {
      px.ellipse(cx - .5, cy - 2.6, 5, 1.6, _snow);
      px.r(p.x - 3, p.y - 7, 5, 1, _white);
    }
  }
}

/// Ev saçağındaki ampul teli (tabela ve çamın teli ekranda çizilir).
void _wires(GPx px, GardenLayout l, GardenTime t) {
  const wire = Color(0xFF243626);
  for (final s in [_eaveString(l)]) {
    for (final p in s.wire) {
      px.p(p.x, p.y, wire);
    }
  }
}

/// Akşam ve gece: lamba ışık havuzları, pencerelerden düşen ışık, hediye
/// yataklarının pembe parıltısı, ampullerin renkli halesi.
void _nightLights(GPx px, GardenLayout l, GardenTime t) {
  final c = px.c;
  final k = t.night ? 1.0 : .7;
  for (final p in l.lamps) {
    c.glow(p.x + .5, p.y - .5, 16, 7, _warm, .45 * k);
    c.glow(p.x + .5, p.y - 21.5, 8, 8, const Color(0xFFFFE6A8), .4 * k);
  }
  final g = l.ground, x0 = l.ox;
  for (final wx in [x0 + 8.5, x0 + 27.5]) {
    c.glow(wx, g + 2.5, 7, 3.5, _warm, .35 * k);
  }
  c.glow(x0 + 18, g + 3, 6, 3.5, _warm, .3 * k);
  for (var i = 0; i < l.gifts; i++) {
    final b = l.plantBase(i);
    c.glow(b.x + .5, b.y - 4.0, 14, 12, const Color(0xFFFFB8DC), .18 * k);
  }
  if (t.christmas) {
    final lights = gardenLights(l);
    for (var i = 0; i < lights.length; i++) {
      c.glow(lights[i].x + .5, lights[i].y + .5, 3.5, 3.5,
          kBulbColors[i % kBulbColors.length], .3 * k,
          steps: 2);
    }
    final (tx, ty) = pineOrigin(l);
    c.glow(tx + 16.5, ty + 2.5, 7, 7, const Color(0xFFFFF0A0), .5 * k);
  }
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
  GardenArt._(this.time, this.layout, this.background, this.plants, this.cat,
      this.lamp, this.house, this.plaque, this.snowman, this.props);

  final GardenTime time;
  final GardenLayout layout;
  final ui.Image background, lamp, house, plaque;
  final ui.Image? snowman;
  final Map<GardenPlant, List<ui.Image>> plants;
  final Map<CatPose, ui.Image> cat;

  /// Sallanan ve hareket eden nesneler: 'pine', 'title', 'tree0'… (ağaç
  /// başına; ilki kovanlı), 'bench', 'well', 'barrow', 'bee0..1',
  /// 'bird0..4'.
  final Map<String, ui.Image> props;

  static Future<GardenArt> load(GardenLayout l, GardenTime t) async {
    final bg = paintGardenBackground(l, t).toImage();
    final plants = {
      for (final p in GardenPlant.values)
        p: Future.wait([
          for (final s in const [-1, 0, 1]) paintPlant(p, s, t).toImage()
        ]),
    };
    final cat = {
      for (final pose in CatPose.values) pose: paintCat(pose, t.soft).toImage(),
    };
    final lamp = paintLamp(t).toImage(), house = paintCatHouse(t).toImage();
    final plaque = paintPlaque(t).toImage();
    final snowman = t.winter ? paintSnowman(t).toImage() : null;
    final props = <String, Future<ui.Image>>{
      'pine': paintBigTree(t).c.toImage(),
      'title': paintTitleBoard(t).toImage(),
      for (final (i, (_, v)) in l.trees.indexed)
        'tree$i': paintFruitTree(t, variant: v, hive: i == 0).toImage(),
      'bench': paintBench(t).toImage(),
      'well': paintWell(t).toImage(),
      'barrow': paintWheelbarrow(t).toImage(),
      for (var f = 0; f < 2; f++) 'bee$f': paintBee(f).toImage(),
      for (var f = 0; f < 5; f++) 'bird$f': paintBird(f, t).toImage(),
    };
    return GardenArt._(
      t,
      l,
      await bg,
      {for (final e in plants.entries) e.key: await e.value},
      {for (final e in cat.entries) e.key: await e.value},
      await lamp,
      await house,
      await plaque,
      await snowman,
      {for (final e in props.entries) e.key: await e.value},
    );
  }

  void dispose() {
    background.dispose();
    lamp.dispose();
    house.dispose();
    plaque.dispose();
    snowman?.dispose();
    for (final i in props.values) {
      i.dispose();
    }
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
