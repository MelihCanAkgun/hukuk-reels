import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_px.dart';
import 'garden_world.dart';

/// Bahçenin nesneleri: ev, büyük ağaç (arka plana basılır); bitkiler,
/// tabela, sokak lambası, kardan adam ve kedi kulübesi (ayrı görüntüler,
/// derinliğe göre sıralanır). Hepsi dış hatlı, üstten-soldan ışıklı.

const _k = Color(0xFF3B2416);
const _wood = Color(0xFFB07A4C), _woodDark = Color(0xFF7A4A2E);
const _woodLight = Color(0xFFD19A68), _woodDeep = Color(0xFF5A3420);
const _snow = Color(0xFFF2F7FD), _snowShadow = Color(0xFFC3D3EA);
const _icicle = Color(0xFFDDEFFF);
const _white = Color(0xFFFFFFFF), _black = Color(0xFF000000);
const _red = Color(0xFFE23A4A), _green = Color(0xFF2F7D4A);
const _greenLight = Color(0xFF4CA864), _gold = Color(0xFFFFD24A);
const _coal = Color(0xFF2A2A35);

Color _lighter(Color c, double k) => Color.lerp(c, _white, k)!;
Color _darker(Color c, double k) => Color.lerp(c, _black, k)!;

// ── Ev ──

/// Kır evi, 38×34; alt satır zemin. Sahneye (ox - 1, ground - 33).
GPx paintCottage(GardenTime t) {
  final px = GPx.size(38, 34, t.shade);
  const cx = 19.0;
  const brick = Color(0xFF9A4A3A), brickDark = Color(0xFF6E3328);
  const plaster = Color(0xFFF2E3C4), plasterDark = Color(0xFFE2CDA4);
  const stone = Color(0xFFA59C8C), stoneDark = Color(0xFF7E7668);
  const stoneLight = Color(0xFFC6BEAE);
  const roof = Color(0xFFC9505C), roofDark = Color(0xFFA53D4A);
  const roofEdge = Color(0xFF7E2A36), roofHi = Color(0xFFE0707A);
  // Baca (çatının arkasından çıkar).
  px.r(25, 1, 4, 10, brick);
  for (var y = 2; y < 10; y += 2) {
    px.r(25, y, 4, 1, brickDark);
    px.p(y % 4 == 0 ? 26 : 28, y + 1, brickDark);
  }
  px.r(24, 0, 6, 2, brickDark);
  // Duvar: sıva, köşe direkleri, saçak gölgesi.
  px.r(4, 17, 30, 13, plaster);
  for (var k = 0; k < 18; k++) {
    px.p(6 + (k * 7) % 26, 19 + (k * 5) % 10, plasterDark);
  }
  px.r(4, 17, 30, 1, plasterDark);
  px.r(4, 17, 2, 13, _woodDark);
  px.r(4, 17, 1, 13, _wood);
  px.r(32, 17, 2, 13, _woodDark);
  // Pencereler.
  for (final wx in [6, 25]) {
    px.r(wx, 19, 7, 7, _woodDeep);
    if (t.dark) {
      px.lit(wx + 1, 20, 5, 2, const Color(0xFFFFE9A8));
      px.lit(wx + 1, 22, 5, 3, const Color(0xFFFFC867));
      px.lit(wx + 1, 20, 1, 5, const Color(0xFFE8788E));
      px.lit(wx + 5, 20, 1, 5, const Color(0xFFE8788E));
    } else {
      px.r(wx + 1, 20, 5, 5, const Color(0xFF9FD3E6));
      px.p(wx + 2, 21, _white);
      px.p(wx + 4, 23, const Color(0xFFD2EEF8));
      px.r(wx + 1, 20, 1, 4, const Color(0xFFFFB3C1));
      px.r(wx + 5, 20, 1, 4, const Color(0xFFFFB3C1));
    }
    px.r(wx + 3, 20, 1, 5, _woodDeep);
    px.r(wx + 1, 22, 5, 1, _woodDeep);
    px.r(wx - 1, 26, 9, 1, _woodLight);
    px.r(wx, 27, 7, 2, _wood);
    px.r(wx, 28, 7, 1, _woodDark);
    if (t.winter) {
      px.r(wx - 1, 26, 9, 1, _snow);
      px.r(wx, 18, 7, 1, _snow);
      if (t.christmas) {
        px.r(wx + 1, 26, 5, 1, _green);
        px.p(wx + 2, 26, _red);
        px.p(wx + 5, 26, _red);
      }
    } else {
      const flowers = [
        Color(0xFFFF5D8F),
        Color(0xFFFFE27A),
        Color(0xFFFFFFFF),
        Color(0xFFB4A9FF)
      ];
      for (var f = 0; f < 4; f++) {
        px.p(wx + f * 2, 26, flowers[f]);
        px.p(wx + f * 2 + 1, 26, const Color(0xFF58B14C));
      }
    }
  }
  // Kapı: kemerli, tahta, pirinç tokmak.
  px.r(16, 19, 6, 11, _woodDeep);
  px.p(16, 19, plaster);
  px.p(21, 19, plaster);
  px.r(17, 20, 4, 10, const Color(0xFF8E5A36));
  px.r(19, 20, 1, 10, const Color(0xFF6E4428));
  px.r(17, 20, 1, 10, const Color(0xFFA06A42));
  px.p(20, 25, const Color(0xFFFFD76A));
  if (t.christmas) {
    px.ellipse(19.0, 23.5, 2.6, 2.6, _green);
    px.ellipse(19.0, 23.5, 1.2, 1.2, const Color(0xFF8E5A36));
    px.p(17, 22, _greenLight);
    px.p(20, 22, _greenLight);
    px.p(18, 21, _red);
    px.p(21, 23, _red);
    px.r(18, 25, 2, 1, _red);
    px.p(17, 26, _red);
    px.p(20, 26, _red);
  } else {
    px.r(18, 21, 2, 2,
        t.dark ? const Color(0xFFFFD98A) : const Color(0xFF9FD3E6));
  }
  // Temel taşları ve basamak.
  px.r(3, 30, 32, 4, stone);
  for (final by in [30, 32]) {
    px.r(3, by, 32, 1, stoneLight);
    for (var x = 3 + (by == 30 ? 1 : 3); x < 35; x += 5) {
      px.r(x, by, 1, 2, stoneDark);
    }
  }
  px.r(3, 33, 32, 1, stoneDark);
  px.r(15, 30, 8, 1, stoneLight);
  px.r(15, 31, 8, 1, stone);
  // Çatı: kiremit sıraları, soldan ışık.
  for (var y = 5; y <= 16; y++) {
    final half = 19 - (16 - y) * 1.35;
    final x0 = (cx - half).round(), x1 = (cx + half).round();
    final course = (16 - y) ~/ 2, lower = (16 - y).isEven;
    for (var x = x0; x < x1; x++) {
      var col = lower ? roofDark : roof;
      if (!lower && (x + course * 2) % 4 == 0) col = roofDark;
      if (!lower && x < cx - half * .45 && (x + course) % 4 == 1) col = roofHi;
      if (x == x0 || x == x1 - 1 || y == 16) col = roofEdge;
      if (t.winter && y <= 11 + (x ~/ 3) % 2) {
        col = x > cx + half * .45 ? _snowShadow : _snow;
        if (y == 5) col = _white;
      }
      px.p(x, y, col);
    }
  }
  px.r(16, 4, 6, 1, t.winter ? _snow : roofEdge);
  if (t.winter) px.r(24, 0, 6, 1, _snow);
  px.outline(_k);
  if (t.winter) {
    for (final ix in [2, 6, 10, 13, 24, 28, 31, 35]) {
      px.r(ix, 17, 1, 1 + ix % 3, _icicle);
    }
  }
  return px;
}

// ── Büyük ağaç ──

/// Büyük ağacın tuvali (meyve ağaçlarından belirgin biçimde büyük).
const int kBigTreeW = 48, kBigTreeH = 72;

/// Gövde ortası (x).
const int kBigTreeCx = kBigTreeW ~/ 2;

/// Çam katları: üst y, alt y, alttaki yarı genişlik (orta [kBigTreeCx]).
const kPineTiers = [
  (5, 16, 7),
  (11, 25, 10),
  (18, 34, 13),
  (26, 44, 16),
  (35, 54, 19),
  (45, 63, 22),
];

/// Kışın karlı çam (Noel'de yıldızlı, süslü, altında hediyeler); diğer
/// mevsimlerde yapraklı ağaç. 48×72; alt satır zemin.
GPx paintBigTree(GardenTime t) {
  final px = GPx.size(kBigTreeW, kBigTreeH, t.shade);
  const trunk = Color(0xFF6B4226), trunkLight = Color(0xFF8A5A36);
  const trunkDark = Color(0xFF4E2E1A);
  const cx = kBigTreeCx;
  if (!t.winter) {
    _leafTree(px, t);
    return px;
  }
  px.r(cx - 3, 62, 6, 10, trunk);
  px.r(cx - 3, 62, 2, 10, trunkLight);
  px.r(cx + 2, 62, 1, 10, trunkDark);
  px.r(cx - 5, 70, 10, 2, trunk);
  const pine = Color(0xFF2E7D4A), pineLight = Color(0xFF3FA05E);
  const pineDark = Color(0xFF1F5A36);
  for (final (top, bottom, half) in kPineTiers.reversed) {
    for (var y = top; y <= bottom; y++) {
      final f = (y - top) / (bottom - top);
      final hw = 1 + (half - 1) * f;
      final x0 = (cx - hw).round(), x1 = (cx + hw).round();
      for (var x = x0; x <= x1; x++) {
        if (y == bottom && (x - x0).isOdd) continue;
        final rel = (x - cx) / hw;
        var col = rel < -.4
            ? pineLight
            : rel > .35
                ? pineDark
                : pine;
        // İğne dokusu: her katta seyrek koyu çizgiler.
        if ((x * 3 + y * 5) % 11 == 0 && col == pine) col = pineDark;
        if (y >= bottom - 1 || y <= top + 1) {
          col = rel < .25 ? _snow : _snowShadow;
        } else if (y == bottom - 2 && (x - x0) % 4 == 1) {
          col = _snow; // kar damlaları
        }
        px.p(x, y, col);
      }
    }
  }
  if (t.christmas) {
    void gift(int x, int y, int w, int h, Color c, Color rib) {
      px.r(x, y, w, h, c);
      px.r(x, y, w, 1, _lighter(c, .3));
      px.r(x + w - 1, y, 1, h, _darker(c, .2));
      px.r(x + w ~/ 2, y, 1, h, rib);
      px.r(x, y + h ~/ 2, w, 1, rib);
      px.p(x + w ~/ 2 - 1, y - 1, rib);
      px.p(x + w ~/ 2 + 1, y - 1, rib);
    }

    gift(3, 63, 10, 9, const Color(0xFFD93A4A), _gold);
    gift(33, 61, 11, 11, const Color(0xFF4A7AD9), _white);
    gift(14, 66, 7, 6, const Color(0xFF3FA05E), _red);
    gift(27, 67, 6, 5, const Color(0xFFE8B23A), _red);
  }
  px.outline(_k);
  if (t.christmas) {
    const balls = [
      (19, 14, _red),
      (28, 19, _gold),
      (16, 24, Color(0xFF5AB8FF)),
      (31, 28, _red),
      (21, 32, Color(0xFFFF8AD8)),
      (11, 38, _gold),
      (35, 39, Color(0xFF5AB8FF)),
      (17, 43, _red),
      (28, 46, _gold),
      (39, 50, Color(0xFFFF8AD8)),
      (8, 50, Color(0xFF5AB8FF)),
      (22, 53, _red),
      (13, 59, _gold),
      (33, 58, _red),
      (42, 60, Color(0xFF5AB8FF)),
    ];
    for (final (x, y, c) in balls) {
      px.p(x, y, _lighter(c, .5));
      px.p(x + 1, y, c);
      px.p(x, y + 1, c);
      px.p(x + 1, y + 1, _darker(c, .3));
    }
    const star = Color(0xFFFFE27A), starHi = Color(0xFFFFF8D0);
    const starEdge = Color(0xFFD9A030);
    px.lit(cx, 0, 1, 1, star);
    px.lit(cx - 1, 1, 3, 1, star);
    px.lit(cx - 2, 2, 5, 1, star);
    px.lit(cx - 1, 3, 3, 1, star);
    px.lit(cx - 1, 4, 1, 1, starEdge);
    px.lit(cx + 1, 4, 1, 1, starEdge);
    px.lit(cx, 2, 1, 1, starHi);
  }
  return px;
}

void _leafTree(GPx px, GardenTime t) {
  const trunk = Color(0xFF6B4226), trunkLight = Color(0xFF8A5A36);
  const trunkDark = Color(0xFF4E2E1A);
  const cx = kBigTreeCx;
  px.r(cx - 3, 38, 6, 34, trunk);
  px.r(cx - 3, 38, 2, 34, trunkLight);
  px.r(cx + 2, 38, 1, 34, trunkDark);
  px.r(cx - 6, 67, 12, 5, trunk);
  px.r(cx - 8, 70, 2, 2, trunk);
  px.r(cx + 6, 70, 2, 2, trunk);
  for (final (x, y) in [(cx - 1, 46), (cx, 53), (cx - 1, 60)]) {
    px.r(x, y, 1, 3, trunkDark);
  }
  px.line(cx - 3, 45, cx - 11, 35, trunk);
  px.line(cx - 3, 46, cx - 10, 37, trunkDark);
  px.line(cx + 2, 43, cx + 11, 34, trunk);
  final (dk, md, lt, deco) = switch (t.season) {
    GardenSeason.spring => (
        const Color(0xFFE47AA6),
        const Color(0xFFF59AC0),
        const Color(0xFFFFC2DA),
        _white
      ),
    GardenSeason.summer => (
        const Color(0xFF3D7F2E),
        const Color(0xFF4F9A3A),
        const Color(0xFF6CBF4A),
        _red
      ),
    _ => (
        const Color(0xFFC9652A),
        const Color(0xFFE08A2E),
        const Color(0xFFF2B33A),
        const Color(0xFFC9452A)
      ),
  };
  const blobs = [
    (24.0, 22.0, 18.5, 14.5),
    (11.0, 30.0, 10.0, 8.5),
    (37.0, 30.0, 10.0, 8.5),
    (16.0, 12.0, 11.0, 8.5),
    (32.0, 12.0, 11.0, 8.5),
    (24.0, 35.0, 13.0, 7.0),
    (24.0, 6.0, 8.0, 5.5),
  ];
  for (final (x, y, rx, ry) in blobs) {
    px.ellipse(x, y, rx, ry, dk);
  }
  for (final (x, y, rx, ry) in blobs) {
    px.ellipse(x - 1.2, y - 1.5, rx * .8, ry * .78, md);
  }
  for (final (x, y, rx, ry) in blobs) {
    px.ellipse(x - 3, y - 3.6, rx * .42, ry * .4, lt);
  }
  final rng = Random(9);
  for (var i = 0; i < 58; i++) {
    final x = 8 + rng.nextInt(32), y = 6 + rng.nextInt(32);
    px.r(x, y, 2, 1, rng.nextBool() ? lt : dk);
  }
  for (var i = 0; i < 16; i++) {
    final x = 8 + rng.nextInt(31), y = 7 + rng.nextInt(28);
    if (t.season == GardenSeason.summer) {
      px.p(x, y, _lighter(deco, .4));
      px.p(x + 1, y, deco);
      px.p(x, y + 1, deco);
      px.p(x + 1, y + 1, _darker(deco, .3));
    } else {
      px.p(x, y, deco);
    }
  }
  px.outline(_k);
}

// ── Hediye bitkileri ──

/// Bitki kareleri 28×28; toprağa girdiği nokta (14, 27).
const int kPlantSize = 28;

PixelCanvas paintPlant(GardenPlant plant, int sway, GardenTime t) {
  final px = GPx.size(kPlantSize, kPlantSize, t.soft);
  switch (plant) {
    case GardenPlant.tulipBush:
      _bouquet(px, sway);
    case GardenPlant.poemFlower:
      _poemFlower(px, sway);
  }
  return px.c;
}

const _stem = Color(0xFF2E7A33), _leaf = Color(0xFF58B14C);
const _leafDark = Color(0xFF3F8F3A), _leafLight = Color(0xFF7CCB5A);

void _tulip(GPx px, int x, int y, Color c) {
  final hi = _lighter(c, .5), lt = _lighter(c, .22), lo = _darker(c, .22);
  px.p(x - 2, y, lt);
  px.p(x, y, c);
  px.p(x + 2, y, lo);
  px.r(x - 2, y + 1, 5, 3, c);
  px.r(x - 2, y + 1, 1, 3, lt);
  px.r(x + 2, y + 1, 1, 3, lo);
  px.r(x - 1, y + 1, 1, 2, hi);
  px.p(x + 1, y + 3, lo);
  px.r(x - 1, y + 4, 3, 1, lo);
}

/// Kraft kâğıda sarılı, saten kurdeleli lale buketi.
void _bouquet(GPx px, int s) {
  const paper = Color(0xFFE9CF98), paperLight = Color(0xFFF7E3B6);
  const paperDark = Color(0xFFD2B077), fold = Color(0xFFD9BC84);
  const ribbon = Color(0xFFFF5D8F), ribbonDark = Color(0xFFE8355F);
  // Çiçeklerin arkasında yükselen kâğıt.
  for (var y = 8; y <= 14; y++) {
    final w = 6 + (y - 8) * 2;
    px.r(14 - w ~/ 2, y, w ~/ 2, 1, paperLight);
    px.r(14, y, w - w ~/ 2, 1, paperDark);
  }
  // Uzun lale yaprakları.
  px.line(10, 16, 3, 9, _leaf);
  px.line(10, 17, 4, 11, _leafDark);
  px.p(4, 9, _leafLight);
  px.line(18, 16, 25, 10, _leaf);
  px.line(18, 17, 24, 12, _leafDark);
  const heads = [
    (4, 7, Color(0xFFFF8FB3)),
    (9, 3, Color(0xFFE8355F)),
    (14, 1, Color(0xFFFF5D8F)),
    (19, 4, Color(0xFFFFB3CC)),
    (24, 8, Color(0xFFD9304F)),
  ];
  for (var i = 0; i < heads.length; i++) {
    final (x, y, c) = heads[i];
    _tulip(px, x + (i == 2 ? -s : (i.isOdd ? s : 0)), y, c);
  }
  // Ön kâğıt: yukarıda geniş, aşağıda sivri; kıvrımlar.
  for (var y = 14; y <= 26; y++) {
    final w = 16 - (y - 14);
    final x0 = 14 - w ~/ 2;
    px.r(x0, y, w, 1, paper);
    px.r(x0, y, 2, 1, paperLight);
    px.r(x0 + w - 3, y, 3, 1, paperDark);
  }
  for (var x = 6; x < 22; x += 2) {
    px.p(x, 13, paper);
  }
  px.line(9, 14, 13, 26, fold);
  px.line(19, 14, 15, 26, fold);
  // Kurdele ve fiyonk.
  px.r(8, 19, 13, 2, ribbon);
  px.r(8, 20, 13, 1, ribbonDark);
  px.ellipse(10.5, 19.5, 2.6, 1.7, ribbon);
  px.ellipse(18.5, 19.5, 2.6, 1.7, ribbon);
  px.p(9, 19, const Color(0xFFFFA3C2));
  px.p(17, 19, const Color(0xFFFFA3C2));
  px.r(13, 19, 2, 2, ribbonDark);
  px.line(13, 21, 11, 25, ribbon);
  px.line(15, 21, 17, 24, ribbon);
  px.outline(_k);
  for (var i = 0; i < heads.length; i++) {
    final (x, y, _) = heads[i];
    final hx = x + (i == 2 ? -s : (i.isOdd ? s : 0));
    px.line(hx, y + 5, 14 + (hx - 14) ~/ 3, 13, _stem);
  }
  for (final (x, y) in [(7, 12), (21, 12), (12, 9), (16, 8)]) {
    px.p(x, y, _white);
  }
}

/// Uzun saplı mor çiçek; sapına kurdeleyle bağlı şiir rulosu.
void _poemFlower(GPx px, int s) {
  const petal = Color(0xFF8B7CF6), petalLight = Color(0xFFB4A9FF);
  const petalDark = Color(0xFF6A5AD8);
  px.ellipse(10.5, 19.5, 3.6, 1.3, _leaf);
  px.r(8, 20, 4, 1, _leafDark);
  px.p(8, 19, _leafLight);
  px.ellipse(18.5, 14.5, 3.2, 1.2, _leaf);
  px.r(18, 15, 3, 1, _leafDark);
  // Yan tomurcuk.
  px.ellipse(8.5 + s, 11, 1.5, 2.1, petal);
  px.p(8 + s, 10, petalLight);
  px.r(7 + s, 12, 3, 1, _leaf);
  // Çiçek: beş taç yaprak, sarı göbek.
  final fx = 14.5 + s;
  const fy = 6.5;
  const petals = [
    (0.0, -3.2),
    (-3.2, -1.0),
    (3.2, -1.0),
    (-2.0, 2.6),
    (2.0, 2.6)
  ];
  for (final (dx, dy) in petals) {
    px.ellipse(fx + dx, fy + dy, 2.3, 2.1, dy > 0 ? petalDark : petal);
  }
  for (final (dx, dy) in petals) {
    px.ellipse(fx + dx - .5, fy + dy - .6, 1.0, .9, petalLight);
  }
  px.ellipse(fx, fy, 1.8, 1.6, const Color(0xFFFFE27A));
  px.p(fx.floor() + 1, fy.floor() + 1, const Color(0xFFF2A83A));
  px.p(fx.floor() - 1, fy.floor() - 1, const Color(0xFFFFF6C0));
  // Şiir rulosu.
  px.r(16, 18, 6, 4, const Color(0xFFFFF6D8));
  px.r(15, 17, 8, 1, const Color(0xFFE8D9A8));
  px.r(15, 22, 8, 1, const Color(0xFFE8D9A8));
  px.p(15, 17, const Color(0xFFCDB880));
  px.p(15, 22, const Color(0xFFCDB880));
  px.r(17, 19, 3, 1, const Color(0xFFC8B88A));
  px.r(17, 21, 2, 1, const Color(0xFFC8B88A));
  px.r(20, 17, 1, 6, _red);
  px.p(19, 16, _red);
  px.p(21, 16, _red);
  px.outline(_k);
  px.line(14, 27, 14 + s, 11, _stem);
  px.line(14, 21, 9 + s, 13, _stem);
}

// ── Tabela ──

/// Hediye tabelası 30×13: levha 1..9. satırlar, ayaklar 10..12.
PixelCanvas paintPlaque(GardenTime t) {
  final px = GPx.size(30, 13, t.soft);
  px.r(4, 10, 2, 3, _woodDark);
  px.r(24, 10, 2, 3, _woodDark);
  px.r(0, 1, 30, 9, _woodDeep);
  px.r(1, 2, 28, 7, _wood);
  px.r(1, 2, 28, 1, _woodLight);
  px.r(1, 8, 28, 1, _woodDark);
  px.r(1, 2, 1, 7, _woodLight);
  for (final (nx, ny) in [(2, 3), (27, 3), (2, 7), (27, 7)]) {
    px.p(nx, ny, const Color(0xFFE6DCCB));
  }
  if (t.winter) {
    px.r(1, 0, 28, 1, _snow);
    px.r(0, 1, 30, 1, _snow);
    px.p(6, 2, _snow);
    px.p(21, 2, _snow);
  }
  return px.c;
}

// ── Sokak lambası ──

const int kLampW = 9, kLampH = 28;

/// Viktorya tarzı sokak lambası 9×28; dibi (4, 27). Karanlıkta camı yanar.
PixelCanvas paintLamp(GardenTime t) {
  final px = GPx.size(kLampW, kLampH, t.soft);
  const iron = Color(0xFF3E3C4A), ironHi = Color(0xFF6A6878);
  px.r(2, 25, 5, 3, iron);
  px.r(2, 25, 5, 1, ironHi);
  px.r(3, 23, 3, 2, iron);
  px.r(4, 9, 1, 14, iron);
  px.r(3, 17, 3, 1, ironHi);
  px.r(3, 9, 3, 1, iron);
  px.p(4, 0, iron);
  px.r(3, 1, 3, 1, iron);
  px.r(2, 2, 5, 1, ironHi);
  px.r(1, 3, 7, 1, iron);
  px.r(2, 4, 1, 4, iron);
  px.r(6, 4, 1, 4, iron);
  px.r(3, 4, 3, 4, iron);
  px.r(2, 8, 5, 1, iron);
  if (t.winter) {
    px.r(2, 2, 5, 1, _snow);
    px.r(1, 3, 7, 1, _snowShadow);
    px.r(2, 25, 5, 1, _snow);
  }
  if (t.christmas) {
    px.r(3, 12, 3, 2, _green);
    px.p(4, 12, _greenLight);
    px.r(3, 14, 3, 1, _red);
    px.p(2, 15, _red);
    px.p(6, 15, _red);
  }
  px.outline(const Color(0xFF1C1A22));
  if (t.dark) {
    px.lit(3, 4, 3, 4, const Color(0xFFFFE08A));
    px.lit(4, 5, 1, 2, const Color(0xFFFFFBE0));
  } else {
    px.r(3, 4, 3, 4, const Color(0xFFCFE0EA));
    px.p(3, 4, _white);
  }
  return px.c;
}

// ── Kardan adam ──

/// Kardan adam 19×24; dibi (9, 23). Noel'de Noel Baba şapkalı.
PixelCanvas paintSnowman(GardenTime t) {
  final px = GPx.size(19, 24, t.soft);
  void ball(double cx, double cy, double r) {
    px.ellipse(cx, cy, r, r * .92, _snowShadow);
    px.ellipse(cx - .6, cy - .6, r * .82, r * .76, _snow);
    px.ellipse(cx - r * .35, cy - r * .4, r * .3, r * .25, _white);
  }

  ball(9.5, 18.6, 5.6);
  ball(9.5, 11.4, 4.3);
  ball(9.5, 5.8, 3.3);
  const scarf = Color(0xFFE23A4A), scarfDark = Color(0xFFB52A3A);
  px.r(6, 8, 8, 2, scarf);
  px.r(6, 9, 8, 1, scarfDark);
  px.p(8, 8, const Color(0xFFFF7A86));
  px.r(11, 10, 2, 4, scarf);
  px.r(12, 10, 1, 4, scarfDark);
  if (t.christmas) {
    px.r(9, 0, 3, 1, scarf);
    px.r(7, 1, 6, 1, scarf);
    px.p(12, 0, scarf);
    px.r(13, 0, 2, 1, scarfDark);
    px.r(15, 0, 2, 2, _white);
    px.r(6, 2, 8, 1, _white);
  } else {
    px.r(7, 0, 5, 2, _coal);
    px.r(7, 1, 5, 1, scarf);
    px.r(5, 2, 9, 1, _coal);
  }
  px.outline(const Color(0xFF8E9EBE));
  for (final (x, y) in [(8, 5), (11, 5), (9, 12), (9, 15), (9, 18)]) {
    px.p(x, y, _coal);
  }
  px.r(10, 6, 2, 1, const Color(0xFFFF8A2A));
  px.p(12, 6, const Color(0xFFE06A1A));
  px.p(8, 7, _coal);
  px.p(11, 7, _coal);
  const stick = Color(0xFF6B4226);
  px.line(5, 11, 1, 8, stick);
  px.p(2, 7, stick);
  px.line(14, 11, 18, 8, stick);
  px.p(17, 7, stick);
  return px.c;
}

// ── Kedi kulübesi ──

/// Kedi kulübesi 32×27; kapının dibi (13, 26). Yanında mama kabı.
PixelCanvas paintCatHouse(GardenTime t) {
  final px = GPx.size(32, 27, t.soft);
  const plank = Color(0xFFC98A52), plankDark = Color(0xFFA8744C);
  const roof = Color(0xFFC9505C), roofDark = Color(0xFFA53D4A);
  const roofEdge = Color(0xFF7E2A36);
  px.r(3, 12, 21, 15, plank);
  for (var y = 14; y < 26; y += 3) {
    px.r(3, y, 21, 1, plankDark);
  }
  px.r(3, 12, 1, 15, const Color(0xFFDDA46A));
  px.r(23, 12, 1, 15, const Color(0xFF8E5A36));
  px.r(3, 26, 21, 1, _woodDark);
  // Yuvarlak kapı, içinde battaniye.
  px.ellipse(13.5, 21.2, 5.2, 5.4, _woodDark);
  px.r(8, 21, 11, 6, _woodDark);
  px.ellipse(13.5, 21.4, 4.2, 4.6, const Color(0xFF2A1A10));
  px.r(10, 21, 8, 6, const Color(0xFF2A1A10));
  px.r(10, 25, 8, 2, const Color(0xFFFF9FB2));
  px.r(10, 25, 8, 1, const Color(0xFFFFC2D0));
  px.p(12, 26, const Color(0xFFE87A90));
  px.p(15, 26, const Color(0xFFE87A90));
  // Kapının üstünde kalp.
  const heart = Color(0xFFFF6B8F);
  px.p(12, 13, heart);
  px.p(14, 13, heart);
  px.r(12, 14, 3, 1, heart);
  px.p(13, 15, heart);
  // Mama kabı.
  px.r(25, 23, 6, 1, const Color(0xFF8FD0FF));
  px.r(26, 24, 4, 2, const Color(0xFF5AB8FF));
  px.r(27, 26, 2, 1, const Color(0xFF3A86C4));
  px.r(26, 22, 4, 1, const Color(0xFFB07A4C));
  px.p(27, 21, const Color(0xFF8A5A36));
  // Çatı.
  for (var y = 1; y <= 12; y++) {
    final half = .6 + (y - 1) * 1.15;
    final x0 = (13.5 - half).round(), x1 = (13.5 + half).round();
    final lower = (12 - y).isEven;
    for (var x = x0; x < x1; x++) {
      var col = lower ? roofDark : roof;
      if (!lower && (x + y) % 4 == 0) col = roofDark;
      if (x == x0 || x == x1 - 1 || y == 12) col = roofEdge;
      if (t.winter && y <= 8 + (x ~/ 3) % 2) {
        col = x > 16 ? _snowShadow : _snow;
      }
      px.p(x, y, col);
    }
  }
  if (t.christmas) {
    px.ellipse(13.5, 6.5, 2.4, 2.4, _green);
    px.ellipse(13.5, 6.5, 1.1, 1.1, roofEdge);
    px.p(12, 5, _greenLight);
    px.r(13, 8, 2, 1, _red);
    px.p(12, 9, _red);
    px.p(15, 9, _red);
  }
  px.outline(_k);
  if (t.winter) {
    for (final ix in [2, 6, 20, 24]) {
      px.r(ix, 13, 1, 1 + ix % 3, _icicle);
    }
  }
  if (t.christmas) {
    // Saçakta küçük ampuller (karanlıkta yanar).
    for (var y = 3; y <= 11; y += 2) {
      final half = .6 + (y - 1) * 1.15;
      final c = kBulbColors[y % kBulbColors.length];
      for (final x in [(13.5 - half).round() - 1, (13.5 + half).round()]) {
        t.dark ? px.lit(x, y, 1, 1, c) : px.p(x, y, c);
      }
    }
  }
  return px.c;
}
