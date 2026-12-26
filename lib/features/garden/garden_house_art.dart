import 'dart:math';
import 'dart:ui';

import '../look2/garden/homes.dart';
import '../look2/look.dart';
import 'garden_props.dart' show paintCottage;
import 'garden_px.dart';
import 'garden_time.dart';

/// Evin bir seviyedeki ölçüleri. Bütün x'ler resmin içindedir; kapının
/// ortası [door] her seviyede köyün ana yoluna oturur.
typedef HouseLook = ({
  int w,
  int h,
  int door,
  Point<int> chimney,
  List<int> windows,

  /// Saçak ampullerinin asıldığı çizgi: x0, x1, zeminden yüksekliği.
  (int, int, int) eave,
});

const List<HouseLook> _looks = [
  (
    w: 38,
    h: 34,
    door: 19,
    chimney: Point(27, 3),
    windows: [28],
    eave: (3, 34, 15)
  ),
  (
    w: 38,
    h: 34,
    door: 19,
    chimney: Point(27, 1),
    windows: [9, 28],
    eave: (2, 32, 16)
  ),
  (
    w: 54,
    h: 38,
    door: 19,
    chimney: Point(28, 1),
    windows: [9, 28, 43],
    eave: (3, 34, 18)
  ),
  (
    w: 56,
    h: 49,
    door: 28,
    chimney: Point(42, 1),
    windows: [13, 42],
    eave: (4, 51, 17)
  ),
  (
    w: 70,
    h: 58,
    door: 35,
    chimney: Point(50, 7),
    windows: [9, 23, 47, 60],
    eave: (17, 53, 18)
  ),
];

HouseLook houseLook(int level) =>
    newLook.value ? homeLook(level.clamp(1, 5)) : _looks[level.clamp(1, 5) - 1];

const _k = Color(0xFF3B2416);
const _wood = Color(0xFFB07A4C), _woodDark = Color(0xFF7A4A2E);
const _woodLight = Color(0xFFD19A68), _woodDeep = Color(0xFF5A3420);
const _snow = Color(0xFFF2F7FD), _snowShade = Color(0xFFC3D3EA);
const _white = Color(0xFFFFFFFF);
const _plaster = Color(0xFFF2E3C4), _plasterDark = Color(0xFFE2CDA4);
const _stone = Color(0xFFA59C8C), _stoneDark = Color(0xFF7E7668);
const _stoneLight = Color(0xFFC6BEAE);
const _roof = Color(0xFFC9505C), _roofDark = Color(0xFFA53D4A);
const _roofEdge = Color(0xFF7E2A36), _roofHi = Color(0xFFE0707A);
const _brick = Color(0xFF9A4A3A), _brickDark = Color(0xFF6E3328);
const _gold = Color(0xFFFFD24A), _leaf = Color(0xFF58B14C);
const _leafDark = Color(0xFF3B8038);

/// Evin [level] görünüşü; alt satır zemindir.
GPx paintHouse(int level, GardenTime t) => newLook.value
    ? GPx(bakePiece(homePiece(level.clamp(1, 5), t.season), t))
    : switch (level) {
        <= 1 => _shack(t),
        2 => paintCottage(t),
        3 => _wide(t),
        4 => _twoStorey(t),
        _ => _manor(t),
      };

// ── Parçalar ──

/// Kiremit çatı: [top] satırından [bottom]'a genişler.
void _tiles(GPx px, GardenTime t, num cx, int top, num topHalf, int bottom,
    num botHalf) {
  final n = bottom - top;
  for (var i = 0; i <= n; i++) {
    final half = topHalf + (botHalf - topHalf) * i / n;
    final x0 = (cx - half).round(), w = (half * 2).round(), y = top + i;
    px.r(x0, y, w, 1, i % 3 == 2 ? _roofDark : _roof);
    if (i % 3 != 2) {
      // Kiremit ağızları her sırada yarım kayar.
      for (var x = x0 + 1 + (i ~/ 3).isOdd.toInt * 2; x < x0 + w - 1; x += 4) {
        px.p(x, y, _roofDark);
      }
    }
    px.p(x0 + 1, y, _roofHi);
    px.p(x0 + w - 1, y, _roofEdge);
  }
  px.r((cx - topHalf).round(), top, (topHalf * 2).round(), 1, _roofHi);
  final bx = (cx - botHalf).round(), bw = (botHalf * 2).round();
  px.r(bx, bottom, bw, 1, _roofEdge);
  if (t.winter) {
    for (var i = 0; i < n * .55; i++) {
      final half = topHalf + (botHalf - topHalf) * i / n;
      final x0 = (cx - half).round(), w = (half * 2).round();
      px.r(x0, top + i, w, 1, _snow);
      if (i > n * .4) px.r(x0 + w ~/ 2, top + i, w - w ~/ 2, 1, _snowShade);
    }
    for (var x = bx + 1; x < bx + bw - 1; x += 3) {
      px.r(x, bottom, 2, 1, _snow);
    }
  }
}

void _chimney(GPx px, GardenTime t, int x, int y, int h) {
  px.r(x, y + 1, 5, h, _brick);
  for (var i = 2; i < h; i += 2) {
    px.r(x, y + i, 5, 1, _brickDark);
    px.p(x + (i % 4 == 0 ? 1 : 3), y + i + 1, _brickDark);
  }
  px.r(x - 1, y, 7, 2, _brickDark);
  if (t.winter) px.r(x - 1, y, 7, 1, _snow);
}

void _wall(GPx px, int x, int y, int w, int h, {bool timber = false}) {
  px.r(x, y, w, h, _plaster);
  for (var k = 0; k < w * h ~/ 22; k++) {
    px.p(x + 2 + (k * 7) % (w - 4), y + 2 + (k * 5) % (h - 2), _plasterDark);
  }
  px.r(x, y, w, 1, _plasterDark);
  px.r(x + w - 4, y + 1, 2, h - 1, _plasterDark);
  for (final (px0, light) in [(x, true), (x + w - 2, false)]) {
    px.r(px0, y, 2, h, _woodDark);
    if (light) px.r(px0, y, 1, h, _wood);
  }
  if (timber) px.r(x, y + h - 2, w, 2, _woodDark);
  if (timber) px.r(x, y + h - 2, w, 1, _wood);
}

/// Taş temel: iki sıra.
void _base(GPx px, int x, int y, int w) {
  px.r(x, y, w, 3, _stone);
  px.r(x, y + 2, w, 1, _stoneDark);
  for (var i = 0; i < w; i += 5) {
    px.p(x + i, y, _stoneDark);
    px.p(x + (i + 2) % w, y + 1, _stoneDark);
    px.r(x + i + 1, y, min(2, w - i - 1), 1, _stoneLight);
  }
}

void _window(GPx px, GardenTime t, int x, int y,
    {int w = 7, int h = 7, bool box = true}) {
  px.r(x, y, w, h, _woodDeep);
  if (t.dark) {
    px.lit(x + 1, y + 1, w - 2, h - 2, const Color(0xFFFFC867));
    px.lit(x + 1, y + 1, w - 2, 2, const Color(0xFFFFE9A8));
    px.lit(x + 1, y + 1, 1, h - 2, const Color(0xFFE8788E));
    px.lit(x + w - 2, y + 1, 1, h - 2, const Color(0xFFE8788E));
  } else {
    px.r(x + 1, y + 1, w - 2, h - 2, const Color(0xFF9FD3E6));
    px.p(x + 2, y + 2, _white);
    px.p(x + w - 3, y + h - 3, const Color(0xFFD2EEF8));
    px.r(x + 1, y + 1, 1, h - 3, const Color(0xFFFFB3C1));
    px.r(x + w - 2, y + 1, 1, h - 3, const Color(0xFFFFB3C1));
  }
  px.r(x + w ~/ 2, y + 1, 1, h - 2, _woodDeep);
  px.r(x + 1, y + h ~/ 2, w - 2, 1, _woodDeep);
  px.r(x - 1, y + h, w + 2, 1, _woodLight);
  if (t.winter) {
    px.r(x - 1, y + h, w + 2, 1, _snow);
    px.r(x, y - 1, w, 1, _snow);
    return;
  }
  if (!box) return;
  px.r(x, y + h + 1, w, 1, _woodDark);
  const flowers = [
    Color(0xFFFF5D8F),
    Color(0xFFFFE27A),
    Color(0xFFFFFFFF),
    Color(0xFFB4A9FF)
  ];
  for (var i = 0; i < w; i++) {
    px.p(x + i, y + h, i.isEven ? flowers[(i ~/ 2) % 4] : _leaf);
  }
}

/// Kapı: [x] sol kenar, [bottom] eşiğin üstü.
void _door(GPx px, GardenTime t, int x, int bottom, {int w = 6, int h = 12}) {
  final y = bottom - h;
  px.r(x, y, w, h, _woodDeep);
  px.p(x, y, _plaster);
  px.p(x + w - 1, y, _plaster);
  px.r(x + 1, y + 1, w - 2, h - 1, const Color(0xFF8E5A36));
  px.r(x + 1, y + 1, 1, h - 1, const Color(0xFFA06A42));
  px.r(x + w ~/ 2, y + 1, 1, h - 1, const Color(0xFF6E4428));
  px.p(x + w - 2, bottom - 6, const Color(0xFFFFD76A));
  if (w > 6) px.p(x + w ~/ 2 - 1, bottom - 6, const Color(0xFFFFD76A));
  if (t.christmas) {
    final cx = x + w / 2, cy = y + 4.5;
    px.ellipse(cx, cy, 2.6, 2.6, const Color(0xFF2F7D4A));
    px.ellipse(cx, cy, 1.2, 1.2, const Color(0xFF8E5A36));
    px.p(cx.floor() - 2, cy.floor(), const Color(0xFFE23A4A));
    px.p(cx.floor() + 1, cy.floor() + 1, const Color(0xFFE23A4A));
  }
}

void _steps(GPx px, GardenTime t, int cx, int y, int w) {
  px.r(cx - w ~/ 2, y, w, 1, _stoneLight);
  px.r(cx - w ~/ 2 - 1, y + 1, w + 2, 1, t.winter ? _snow : _stone);
}

void _ivy(GPx px, GardenTime t, int x, int y, int h) {
  if (t.winter) return;
  for (var i = 0; i < h; i++) {
    final w = 1 + (i * 5 + x) % 3;
    px.r(x + (i * 3) % 2, y + i, w, 1, i % 3 == 0 ? _leafDark : _leaf);
    if (i % 5 == 2) px.p(x + 1, y + i, const Color(0xFFFFB8DC));
  }
}

void _icicles(GPx px, GardenTime t, int x0, int x1, int y) {
  if (!t.winter) return;
  for (var x = x0; x < x1; x += 4) {
    px.r(x, y, 1, 1 + x % 3, const Color(0xFFDDEFFF));
  }
}

// ── Görünüşler ──

/// 1: yıllardır kimsenin girmediği kulübe. Eğri çatı, tahtalı pencere, otlar.
GPx _shack(GardenTime t) {
  final px = GPx.size(38, 34, t.shade);
  const plank = Color(0xFF9C8871), plankDark = Color(0xFF776552);
  const plankLight = Color(0xFFB6A38A), moss = Color(0xFF7C8A56);
  const slate = Color(0xFF8A7A78), slateDark = Color(0xFF675A5C);
  const slateHi = Color(0xFFA4949A), hole = Color(0xFF2E2428);
  // Yana yatmış, tepesi kırık baca.
  for (var i = 0; i < 8; i++) {
    px.r(26 - i ~/ 4, 9 - i, i == 7 ? 2 : 4, 1, i.isEven ? _brick : _brickDark);
  }
  // Duvar tahtaları, araları açılmış.
  px.r(4, 17, 30, 14, plank);
  for (var x = 4; x < 34; x += 4) {
    px.r(x, 17, 1, 14, plankDark);
    px.r(x + 1, 18 + x % 3, 1, 6, plankLight);
  }
  px.r(4, 17, 30, 1, plankDark);
  for (final (x, y, w) in [(12, 28, 3), (24, 29, 5), (5, 22, 2)]) {
    px.r(x, y, w, 1, plankDark);
  }
  // Çatı: ortası çökmüş, bir yerinde delik, yosunlu.
  for (var i = 0; i <= 13; i++) {
    final half = 9 + i * .72;
    final sag = i < 4 ? 1 : 0;
    final x0 = (19 - half).round(), w = (half * 2).round();
    px.r(x0, 4 + i, w, 1, i % 3 == 2 ? slateDark : slate);
    if (sag == 1) px.r(15, 4 + i, 9, 1, i == 0 ? _clear : slateDark);
    for (var x = x0 + (i ~/ 3).isOdd.toInt * 2; x < x0 + w; x += 4) {
      if (i % 3 != 2) px.p(x, 4 + i, slateDark);
    }
    px.p(x0 + 1, 4 + i, slateHi);
  }
  px.r(25, 9, 5, 3, hole);
  px.r(26, 8, 3, 1, hole);
  px.r(24, 10, 7, 1, plankLight);
  px.r(7, 12, 5, 2, plankLight); // yama
  px.p(7, 12, hole);
  px.p(11, 13, hole);
  if (t.winter) {
    px.r(10, 4, 5, 3, _snow);
    px.r(24, 4, 4, 3, _snow);
    px.r(7, 9, 8, 2, _snowShade);
  } else {
    for (final (x, y, w) in [
      (11, 6, 3),
      (5, 15, 4),
      (20, 14, 5),
      (31, 14, 2)
    ]) {
      px.r(x, y, w, 1, moss);
    }
  }
  px.r(3, 17, 32, 1, slateDark);
  // Sol pencere: çakılmış tahtalar.
  px.r(6, 20, 7, 7, _woodDeep);
  px.r(7, 21, 5, 5, hole);
  px.line(5, 21, 13, 25, _woodLight);
  px.line(5, 22, 13, 26, _wood);
  px.line(5, 25, 13, 21, _woodLight);
  // Sağ pencere: camı çatlak, içeride tek mum.
  px.r(25, 20, 7, 7, _woodDeep);
  if (t.dark) {
    px.lit(26, 21, 5, 5, const Color(0xFF8A5A3A));
    px.lit(27, 22, 3, 4, const Color(0xFFE09A4A));
    px.lit(28, 23, 1, 2, const Color(0xFFFFE9A8));
  } else {
    px.r(26, 21, 5, 5, const Color(0xFF8FA9AE));
    px.line(26, 21, 30, 25, const Color(0xFFD2E2E4));
    px.p(29, 22, _white);
  }
  px.r(28, 21, 1, 5, _woodDeep);
  px.r(24, 27, 9, 1, plankLight);
  // Kapı: üst menteşesi çıkmış.
  px.r(15, 19, 8, 12, _woodDeep);
  for (var y = 0; y < 11; y++) {
    px.r(16 + (y < 5 ? 1 : 0), 20 + y, 5, 1,
        y == 3 || y == 8 ? _woodDeep : const Color(0xFF7E5A3E));
  }
  px.p(20, 25, const Color(0xFFB09A5A));
  px.r(14, 31, 10, 1, _stoneDark);
  _base(px, 4, 30, 10);
  _base(px, 25, 30, 9);
  // Otlar kapıya kadar yürümüş.
  final weed = t.winter ? _snow : const Color(0xFF6F8F4A);
  final weedDark = t.winter ? _snowShade : const Color(0xFF55733A);
  for (final (x, h) in [
    (4, 4),
    (6, 6),
    (9, 3),
    (12, 5),
    (25, 3),
    (28, 5),
    (31, 7),
    (33, 4)
  ]) {
    px.r(x, 33 - h, 1, h, weed);
    px.r(x + 1, 34 - h, 1, h - 1, weedDark);
  }
  px.outline(_k);
  _icicles(px, t, 4, 34, 18);
  return px;
}

const _clear = Color(0x00000000);

/// 3: bahçe evi yükselir, yanına güneşli bir oda eklenir.
GPx _wide(GardenTime t) {
  final px = GPx.size(54, 38, t.shade);
  _chimney(px, t, 26, 1, 11);
  // Yan oda.
  _wall(px, 33, 22, 18, 13);
  _tiles(px, t, 42, 14, 7, 22, 10.5);
  _window(px, t, 38, 25, w: 9, h: 6);
  _base(px, 33, 34, 18);
  // Ana gövde.
  _wall(px, 4, 19, 30, 15);
  _tiles(px, t, 19, 3, 9, 19, 17.5);
  // Çatı penceresi.
  px.r(14, 8, 10, 8, _roofEdge);
  _window(px, t, 16, 9, w: 6, h: 6, box: false);
  _tiles(px, t, 19, 5, 2, 8, 6);
  _window(px, t, 6, 22);
  _window(px, t, 25, 22);
  _base(px, 4, 34, 30);
  _door(px, t, 16, 35, h: 13);
  // Kapı üstü sundurma.
  px.r(13, 20, 12, 1, _roofHi);
  px.r(12, 21, 14, 2, _roof);
  px.r(12, 22, 14, 1, _roofEdge);
  if (t.winter) px.r(13, 20, 12, 1, _snow);
  _steps(px, t, 19, 35, 8);
  _ivy(px, t, 33, 23, 11);
  px.outline(_k);
  _icicles(px, t, 4, 34, 20);
  return px;
}

/// 4: iki kat, kapının üstünde balkon.
GPx _twoStorey(GardenTime t) {
  final px = GPx.size(56, 49, t.shade);
  _chimney(px, t, 40, 1, 10);
  _wall(px, 5, 18, 46, 13, timber: true);
  _wall(px, 4, 31, 48, 15);
  _tiles(px, t, 28, 3, 15, 18, 26.5);
  // Orta alınlık.
  _tiles(px, t, 28, 6, 1, 17, 10);
  px.r(23, 14, 10, 4, _plaster);
  px.ellipse(28, 14.5, 2.4, 2.4, _woodDeep);
  if (t.dark) {
    px.ellipse(28, 14.5, 1.5, 1.5, const Color(0xFFFFD98A), glow: true);
  } else {
    px.ellipse(28, 14.5, 1.5, 1.5, const Color(0xFF9FD3E6));
  }
  // Üst kat: ahşap çatkı ve pencereler.
  for (final x in [18, 37]) {
    px.r(x, 19, 1, 10, _wood);
  }
  _window(px, t, 9, 20, h: 6);
  _window(px, t, 40, 20, h: 6);
  // Balkon kapısı ve korkuluk.
  px.r(24, 20, 8, 10, _woodDeep);
  if (t.dark) {
    px.lit(25, 21, 6, 8, const Color(0xFFFFD98A));
  } else {
    px.r(25, 21, 6, 8, const Color(0xFF9FD3E6));
    px.p(26, 22, _white);
  }
  px.r(28, 21, 1, 8, _woodDeep);
  px.r(19, 30, 18, 2, _woodDark);
  px.r(19, 30, 18, 1, _woodLight);
  px.r(20, 26, 16, 1, _woodLight);
  for (var x = 20; x < 36; x += 2) {
    px.r(x, 27, 1, 3, _white);
  }
  if (!t.winter) {
    for (var x = 20; x < 36; x += 3) {
      px.p(x, 25, const Color(0xFFFF5D8F));
      px.p(x + 1, 25, _leaf);
    }
  } else {
    px.r(20, 26, 16, 1, _snow);
  }
  // Alt kat.
  _window(px, t, 8, 34, w: 10, h: 7);
  _window(px, t, 38, 34, w: 10, h: 7);
  _base(px, 4, 45, 48);
  _door(px, t, 25, 46, h: 13);
  for (final x in [21, 34]) {
    px.r(x, 32, 1, 14, _woodLight);
    px.r(x + 1, 32, 1, 14, _woodDark);
  }
  _lantern(px, t, 23, 36);
  _steps(px, t, 28, 46, 10);
  _ivy(px, t, 4, 24, 20);
  _ivy(px, t, 49, 34, 11);
  px.outline(_k);
  _icicles(px, t, 4, 52, 19);
  return px;
}

void _lantern(GPx px, GardenTime t, int x, int y) {
  px.p(x, y - 1, _woodDeep);
  px.r(x, y, 1, 2, _gold);
  if (t.dark) px.lit(x, y, 1, 2, const Color(0xFFFFF0B0));
}

/// 5: köşk. Solda bayraklı kule, sağda kış bahçesi, ortada çift kanat kapı.
GPx _manor(GardenTime t) {
  final px = GPx.size(70, 58, t.shade);
  _chimney(px, t, 48, 7, 10);
  // Sağ kanat: camlı kış bahçesi.
  _wall(px, 52, 34, 16, 20);
  px.r(54, 37, 12, 14, _woodLight);
  for (var i = 0; i < 3; i++) {
    final x = 55 + i * 4;
    if (t.dark) {
      px.lit(x, 38, 3, 12, const Color(0xFFFFD98A));
    } else {
      px.r(x, 38, 3, 12, const Color(0xFFB4E0EC));
      px.r(x, 38, 1, 5, _white);
    }
    px.r(x, 46 - i, 3, 4 + i, _leafDark);
    px.r(x + 1, 45 - i, 1, 3, _leaf);
    px.p(x + 1, 44 - i, const Color(0xFFFF5D8F));
  }
  px.r(54, 43, 12, 1, _woodLight);
  _tiles(px, t, 60, 28, 6, 34, 9);
  // Orta gövde: iki kat ve üçgen alınlık.
  _wall(px, 16, 22, 38, 15, timber: true);
  _wall(px, 16, 37, 38, 17);
  _tiles(px, t, 35, 10, 12, 22, 20.5);
  _tiles(px, t, 35, 9, 1, 24, 12);
  for (var i = 0; i < 6; i++) {
    px.r(35 - 2 - i, 18 + i, 4 + i * 2, 1, _plaster);
  }
  // Alınlıkta kiraz arması.
  px.p(34, 19, _leafDark);
  px.p(35, 18, _leaf);
  px.r(33, 21, 2, 2, const Color(0xFFD63F5A));
  px.r(36, 21, 2, 2, const Color(0xFFD63F5A));
  px.p(35, 20, _leafDark);
  _window(px, t, 19, 26, h: 7);
  _window(px, t, 44, 26, h: 7);
  _window(px, t, 31, 26, w: 8, h: 7, box: false);
  // Kapı üstü balkon korkuluğu ve sütunlar.
  px.r(26, 36, 18, 2, _stoneLight);
  px.r(26, 37, 18, 1, _stone);
  px.r(27, 33, 16, 1, _white);
  for (var x = 27; x < 43; x += 2) {
    px.r(x, 34, 1, 2, _white);
  }
  if (t.winter) px.r(27, 33, 16, 1, _snow);
  _window(px, t, 18, 41, h: 8);
  _window(px, t, 45, 41, h: 8);
  _base(px, 16, 53, 38);
  _base(px, 52, 53, 16);
  _door(px, t, 30, 54, w: 10, h: 14);
  px.r(
      32, 42, 1, 5, t.dark ? const Color(0xFFFFE9A8) : const Color(0xFF9FD3E6));
  px.r(
      37, 42, 1, 5, t.dark ? const Color(0xFFFFE9A8) : const Color(0xFF9FD3E6));
  for (final x in [27, 41]) {
    px.r(x, 38, 2, 16, _white);
    px.r(x + 1, 38, 1, 16, _stoneLight);
    px.r(x - 1, 53, 4, 1, _stoneLight);
  }
  _lantern(px, t, 29, 45);
  _lantern(px, t, 40, 45);
  // Kule.
  _wall(px, 3, 20, 14, 34, timber: true);
  px.r(3, 36, 14, 1, _wood);
  _window(px, t, 7, 24, w: 6, h: 8);
  _window(px, t, 7, 41, w: 6, h: 7);
  _base(px, 3, 53, 14);
  _tiles(px, t, 10, 7, .6, 20, 8.5);
  px.r(10, 2, 1, 6, _woodDark);
  px.r(11, 2, 4, 1, const Color(0xFFFF8FB4));
  px.r(11, 3, 5, 1, const Color(0xFFF2668E));
  px.r(11, 4, 3, 1, const Color(0xFFF2668E));
  px.p(10, 1, _gold);
  _steps(px, t, 35, 54, 14);
  px.r(26, 56, 18, 1, t.winter ? _snow : _stoneLight);
  _ivy(px, t, 15, 30, 22);
  _ivy(px, t, 51, 38, 15);
  px.outline(_k);
  _icicles(px, t, 17, 53, 23);
  return px;
}

extension on bool {
  int get toInt => this ? 1 : 0;
}
