// Görünüş çizimleri (houses): catHouse, toolShed, birdhouse, mailbox,
// apiary, well, gazebo — her biri 1..5 seviye ve yönlerine göre.
// Sözleşme: garden_look.dart, garden_facing.dart.

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_look.dart';
import 'garden_px.dart';
import 'garden_time.dart';

/// Bu dosyanın türleri için [kind]'ın [variant] varyantını [dir] (0 ön,
/// 1 sağ yan, 2 arka) yönünde, [level] (1..5) seviyesinde çizer; tam
/// `lookBox(kind, dir)` boyutunda. Bu dosyanın türü değilse null.
PixelCanvas? paintHousesLook(
    String kind, int variant, int dir, int level, GardenTime t) {
  final lv = level.clamp(1, kLookMaxLevel);
  final d = dir == 1 || dir == 2 ? dir : 0;
  return switch (kind) {
    'catHouse' => _paintCatHouse(d, lv, t),
    'toolShed' => _paintToolShed(d, lv, t),
    'birdhouse' => _paintBirdhouse(variant, d, lv, t),
    'mailbox' => _paintMailbox(d, lv, t),
    'apiary' => _paintApiary(d, lv, t),
    'well' => _paintWell(lv, t),
    'gazebo' => _paintGazebo(lv, t),
    _ => null,
  };
}

// ── Ortak palet (garden_decor_built.dart / garden_extras.dart ile uyumlu) ──

const _k = Color(0xFF2E2018);

const _woodHi = Color(0xFFE2B07E);
const _woodLt = Color(0xFFD19A68);
const _wood = Color(0xFFB07A4C);
const _woodDk = Color(0xFF7A4A2E);
const _woodDp = Color(0xFF5A3420);

const _barkLt = Color(0xFF8C5B38);
const _bark = Color(0xFF6B4226);
const _barkDk = Color(0xFF4D2D19);

const _creamHi = Color(0xFFFFFCF2);
const _cream = Color(0xFFF3EBDC);
const _creamMid = Color(0xFFDCD0BC);
const _creamDk = Color(0xFFB8A994);
const _creamDp = Color(0xFF8F806C);

const _marbleHi = Color(0xFFFFFFFF);
const _marble = Color(0xFFF4F1EC);
const _marbleMd = Color(0xFFDFDAD2);
const _marbleDk = Color(0xFFB8B2A8);
const _marbleDp = Color(0xFF8B857C);

const _stHi = Color(0xFFDFD8C8);
const _stLt = Color(0xFFC8C0B0);
const _stMd = Color(0xFFA59C8C);
const _stDk = Color(0xFF7D7567);
const _stDp = Color(0xFF595247);

const _stWHi = Color(0xFFBAC4D4);
const _stWLt = Color(0xFF98A3B6);
const _stWMd = Color(0xFF788396);
const _stWDk = Color(0xFF5A6476);
const _stWDp = Color(0xFF3E4656);

const _brickHi = Color(0xFFD6785E);
const _brick = Color(0xFFB0523D);
const _brickDk = Color(0xFF82392A);
const _brickDp = Color(0xFF5B261C);

const _sageHi = Color(0xFFA4D0A0);
const _sage = Color(0xFF6F9F72);
const _sageDk = Color(0xFF4C7650);
const _sageDp = Color(0xFF335238);

const _skyHi = Color(0xFFB2E2F7);
const _sky = Color(0xFF72B4D4);
const _skyDk = Color(0xFF4B84A4);
const _skyDp = Color(0xFF335E78);

const _tileHi = Color(0xFFE0707A);
const _tile = Color(0xFFC9505C);
const _tileDk = Color(0xFFA53D4A);
const _tileEdge = Color(0xFF7E2A36);

const _shingleHi = Color(0xFFC28254);
const _shingle = Color(0xFF9C5E3A);
const _shingleDk = Color(0xFF703E24);
const _shingleEdge = Color(0xFF502A18);

const _slateHi = Color(0xFF8696B2);
const _slate = Color(0xFF5F6E8A);
const _slateDk = Color(0xFF424E66);
const _slateEdge = Color(0xFF2B3446);

const _plumHi = Color(0xFFB86C8E);
const _plum = Color(0xFF8F4568);
const _plumDk = Color(0xFF682D4A);
const _plumEdge = Color(0xFF461C32);

const _ironHi = Color(0xFF727084);
const _iron = Color(0xFF434150);
const _ironDk = Color(0xFF272532);

const _brassHi = Color(0xFFF6DC86);
const _brass = Color(0xFFC89A3A);
const _brassDk = Color(0xFF8A621E);

const _goldHi = Color(0xFFFFF6BE);
const _goldLt = Color(0xFFFFE26E);
const _gold = Color(0xFFFFC533);
const _goldDk = Color(0xFFC8881E);
const _goldDp = Color(0xFF8E5A10);

const _honeyHi = Color(0xFFFFE884);
const _honey = Color(0xFFF2AE2E);
const _honeyDk = Color(0xFFC47A18);

const _glassHi = Color(0xFFE6F8FF);
const _glass = Color(0xFFA2D8EE);
const _glassDk = Color(0xFF6FAAC6);

const _waterLt = Color(0xFF84CCF0);
const _water = Color(0xFF4CA0D6);
const _waterDp = Color(0xFF1D466E);
const _iceLt = Color(0xFFDDF2FF);
const _ice = Color(0xFFAAD4EC);

const _roseHi = Color(0xFFFFCCE0);
const _rose = Color(0xFFFF6E9C);
const _roseDk = Color(0xFFD03E6E);

const _redHi = Color(0xFFFF8290);
const _red = Color(0xFFE23A4A);
const _redDk = Color(0xFFB02636);
const _redDp = Color(0xFF781826);

const _leafHi = Color(0xFF94DC68);
const _leaf = Color(0xFF58B14C);
const _leafDk = Color(0xFF3C8A36);
const _pineLt = Color(0xFF4CA864);
const _pine = Color(0xFF2F7D4A);
const _pineDk = Color(0xFF1F5A34);

const _autHi = Color(0xFFFFD662);
const _aut = Color(0xFFE07F28);
const _autRed = Color(0xFFC43A22);

const _white = Color(0xFFFFFFFF);
const _snow = Color(0xFFF2F7FD);
const _snowSh = Color(0xFFC3D3EA);
const _snowDp = Color(0xFF9EB3D0);
const _icicle = Color(0xFFDDEFFF);

const _rope = Color(0xFFD9BC84);
const _ropeDk = Color(0xFFA68652);

const _glowCore = Color(0xFFFFFBE0);
const _glowHi = Color(0xFFFFE9A8);
const _glow = Color(0xFFFFC867);
const _glowHalo = Color(0x48FFD870);

const _gemCore = Color(0xFFFFF4FA);
const _gemLit = Color(0xFFFF6EA4);
const _gemHalo = Color(0x4CFF6E9C);
const _gemDayHi = Color(0xFFFFC8DC);
const _gemDay = Color(0xFFE83868);

const _emeraldDayHi = Color(0xFFA8F8C4);
const _emeraldDay = Color(0xFF32B868);
const _emeraldLit = Color(0xFF66FFA0);
const _emeraldHalo = Color(0x444AE884);

const _amberCore = Color(0xFFFFFCE0);
const _amberLit = Color(0xFFFFD458);

const _bulbs = [
  Color(0xFFFF4A5A),
  Color(0xFFFFD24A),
  Color(0xFF5ADB7A),
  Color(0xFF5AB8FF),
  Color(0xFFFF8AD8),
];

(Color hi, Color lt, Color md, Color dk, Color dp) _stone(GardenTime t) =>
    t.winter
        ? (_stWHi, _stWLt, _stWMd, _stWDk, _stWDp)
        : (_stHi, _stLt, _stMd, _stDk, _stDp);

(Color lfDk, Color lf, Color lfHi, Color flA, Color flB) _flora(GardenTime t) =>
    switch (t.season) {
      GardenSeason.spring => (_leafDk, _leaf, _leafHi, _rose, _goldLt),
      GardenSeason.summer => (_leafDk, _leaf, _leafHi, _redHi, _roseHi),
      GardenSeason.autumn => (_woodDk, _aut, _autHi, _autRed, _autHi),
      GardenSeason.winter => (_pineDk, _pine, _pineLt, _red, _redHi),
    };

// ── Ortak çizim yardımcıları ──

void _bulb(GPx px, int x, int y, Color col, GardenTime t) {
  if (t.dark) {
    px.lit(x, y, 1, 1, col);
  } else {
    px.p(x, y, col);
  }
}

void _fairyLight(GPx px, int x, int y, GardenTime t,
    {bool rose = false, bool halo = false}) {
  if (t.dark) {
    if (halo) {
      final h = rose ? _gemHalo : _glowHalo;
      px.lit(x - 1, y, 1, 1, h);
      px.lit(x + 1, y, 1, 1, h);
      px.lit(x, y - 1, 1, 1, h);
      px.lit(x, y + 1, 1, 1, h);
    }
    px.lit(x, y, 1, 1, rose ? _gemLit : _glowCore);
  } else {
    px.p(x, y, rose ? _roseHi : _goldHi);
  }
}

void _gem(GPx px, int x, int y, GardenTime t,
    {bool amber = false, bool emerald = false, bool halo = true}) {
  if (t.dark) {
    if (halo) {
      final h = amber ? _glowHalo : (emerald ? _emeraldHalo : _gemHalo);
      px.lit(x - 1, y, 1, 1, h);
      px.lit(x + 1, y, 1, 1, h);
      px.lit(x, y - 1, 1, 1, h);
      px.lit(x, y + 1, 1, 1, h);
    }
    px.lit(x, y, 1, 1, amber ? _amberCore : (emerald ? _emeraldLit : _gemCore));
  } else {
    px.p(x, y, amber ? _honeyHi : (emerald ? _emeraldDayHi : _gemDayHi));
  }
}

void _snowCap(GPx px, int x, int y, int w) {
  if (w <= 0) return;
  px.r(x, y, w, 1, _snow);
  px.r(x, y, max(1, (w * 2) ~/ 3), 1, _white);
  if (w >= 4) px.p(x + w - 1, y, _snowSh);
}

void _stonePlinth(GPx px, int x, int y, int w, int h, GardenTime t,
    {int step = 5}) {
  final (hi, lt, md, dk, dp) = _stone(t);
  px.r(x, y, w, h, md);
  px.r(x, y, w, 1, lt);
  px.r(x, y, max(1, w ~/ 2), 1, hi);
  if (h >= 2) px.r(x, y + h - 1, w, 1, dk);
  px.r(x + w - 1, y, 1, h, dk);
  if (step > 0) {
    for (var jx = x + step; jx < x + w - 1; jx += step) {
      px.r(jx, y, 1, h, dp);
    }
  }
}

void _brickWall(GPx px, int x, int y, int w, int h) {
  px.r(x, y, w, h, _brick);
  for (var ry = y; ry < y + h; ry++) {
    if ((ry - y) % 2 == 1) {
      px.r(x, ry, w, 1, _brickDk);
    } else {
      final off = ((ry - y) ~/ 2).isEven ? 0 : 2;
      for (var rx = x + off; rx < x + w; rx += 4) {
        px.p(rx, ry, _brickDp);
      }
    }
  }
  px.r(x, y, 1, h, _brickHi);
  px.r(x + w - 1, y, 1, h, _brickDp);
}

void _stoneWall(GPx px, int x, int y, int w, int h, GardenTime t) {
  final (hi, lt, md, dk, dp) = _stone(t);
  px.r(x, y, w, h, md);
  for (var ry = y; ry < y + h; ry++) {
    if ((ry - y) % 3 == 2) {
      px.r(x, ry, w, 1, dp);
    } else {
      final off = ((ry - y) ~/ 3).isEven ? 1 : 3;
      for (var rx = x + off; rx < x + w; rx += 5) {
        px.p(rx, ry, dp);
      }
    }
  }
  px.r(x, y, 2, h, lt);
  px.r(x, y, 1, h, hi);
  px.r(x + w - 2, y, 2, h, dk);
}

void _heart3(GPx px, int cx, int topY, {bool bright = false}) {
  px.p(cx - 1, topY, bright ? _roseHi : _rose);
  px.p(cx + 1, topY, _red);
  px.r(cx - 1, topY + 1, 3, 1, _red);
  px.p(cx - 1, topY + 1, _rose);
  px.p(cx + 1, topY + 1, _redDk);
  px.p(cx, topY + 2, _redDk);
}

void _heart5(GPx px, int cx, int topY, GardenTime t, {bool lit = false}) {
  px.p(cx - 1, topY, _roseHi);
  px.p(cx + 1, topY, _red);
  px.r(cx - 2, topY + 1, 5, 1, _red);
  px.p(cx - 2, topY + 1, _roseHi);
  px.p(cx - 1, topY + 1, _rose);
  px.p(cx + 2, topY + 1, _redDk);
  px.r(cx - 1, topY + 2, 3, 1, _red);
  px.p(cx + 1, topY + 2, _redDk);
  px.p(cx, topY + 3, _redDp);
  if (lit && t.dark) {
    px.lit(cx - 1, topY + 1, 3, 1, _gemLit);
    px.lit(cx, topY + 1, 1, 2, _gemCore);
  }
}

void _flowerBox(GPx px, int x, int y, int w, GardenTime t,
    {bool gold = false}) {
  final (lfDk, lf, lfHi, flA, flB) = _flora(t);
  px.r(x, y, w, 2, _wood);
  px.r(x, y, w, 1, gold ? _gold : _woodHi);
  px.r(x, y + 1, w, 1, _woodDk);
  px.r(x, y - 1, w, 1, lfDk);
  for (var fx = x; fx < x + w; fx++) {
    final i = fx - x;
    if (i.isEven) px.p(fx, y - 1, lf);
    if (i % 2 == 1 && fx < x + w - 1) {
      px.p(fx, y - 2, i % 4 == 1 ? flA : flB);
      px.p(fx - 1, y - 1, lfHi);
    }
  }
  if (t.winter) {
    _snowCap(px, x, y - 1, w);
    if (w >= 4) {
      px.p(x + 1, y - 1, _red);
      px.p(x + w - 2, y - 1, _redHi);
    }
  }
}

/// Asılı minik fener (3×4); dış hat sonrası gece sıcak parlar.
void _drawLanternBody(GPx px, int x, int y, {bool gold = true}) {
  final hi = gold ? _goldHi : _ironHi;
  final md = gold ? _gold : _iron;
  final dk = gold ? _goldDk : _ironDk;
  px.r(x, y, 3, 1, md);
  px.p(x, y, hi);
  px.r(x, y + 1, 1, 2, md);
  px.r(x + 2, y + 1, 1, 2, dk);
  px.r(x, y + 3, 3, 1, dk);
  px.r(x + 1, y + 1, 1, 2, _glass);
  px.p(x + 1, y + 1, _glassHi);
}

void _litLantern(GPx px, int x, int y, GardenTime t, {bool rose = false}) {
  if (!t.dark) return;
  px.lit(x - 1, y + 1, 5, 2, rose ? _gemHalo : _glowHalo);
  px.lit(x, y + 1, 3, 2, rose ? _gemLit : _glow);
  px.lit(x + 1, y + 1, 1, 2, rose ? _gemCore : _glowCore);
}

/// Pencere gövdesi (dış hattan önce); gece parlaması için `_litWindow` çağrılır.
void _drawWindow(GPx px, int x, int y, int w, int h,
    {Color frame = _woodDp, bool cross = true}) {
  px.r(x, y, w, h, frame);
  px.r(x + 1, y + 1, w - 2, h - 2, _glass);
  px.p(x + 1, y + 1, _glassHi);
  if (w >= 5 && h >= 5) px.p(x + w - 3, y + h - 3, _glassHi);
  if (cross && w >= 5 && h >= 5) {
    px.r(x + w ~/ 2, y + 1, 1, h - 2, frame);
    px.r(x + 1, y + h ~/ 2, w - 2, 1, frame);
  }
}

void _litWindow(GPx px, int x, int y, int w, int h, GardenTime t,
    {Color frame = _woodDp, bool cross = true}) {
  if (!t.dark) return;
  px.lit(x + 1, y + 1, w - 2, h - 2, _glowHi);
  if (h >= 5) px.lit(x + 1, y + h - 3, w - 2, 2, _glow);
  if (cross && w >= 5 && h >= 5) {
    px.lit(x + w ~/ 2, y + 1, 1, h - 2, frame);
    px.lit(x + 1, y + h ~/ 2, w - 2, 1, frame);
  }
}

/// Beşik (üçgen) çatı; kış kar şapkalı.
void _gableRoof(
  GPx px,
  double cx,
  int topY,
  int botY,
  double topHalf,
  double botHalf,
  Color hi,
  Color md,
  Color dk,
  Color edge,
  GardenTime t, {
  int snowDepthOffset = 3,
}) {
  final span = max(1, botY - topY);
  for (var y = topY; y <= botY; y++) {
    final f = (y - topY) / span;
    final half = topHalf + (botHalf - topHalf) * f;
    final x0 = (cx - half).round();
    final x1 = (cx + half).round();
    final lower = (botY - y).isEven;
    for (var x = x0; x <= x1; x++) {
      var col = lower ? dk : md;
      if (!lower && (x + y) % 4 == 0) col = dk;
      if (!lower && x < cx - half * 0.15) col = hi;
      if (x == x0 || x == x1 || y == botY) col = edge;
      if (t.winter && y <= botY - snowDepthOffset + (x ~/ 3) % 2) {
        col = x > cx + half * 0.35 ? _snowSh : (y <= topY + 2 ? _white : _snow);
      }
      px.p(x, y, col);
    }
  }
}

/// Yan görünüm (yatay mahyalı eğimli kiremit çatı); kış kar şapkalı.
void _sideSlopeRoof(
  GPx px,
  int x0,
  int x1,
  int topY,
  int botY,
  Color hi,
  Color md,
  Color dk,
  Color edge,
  GardenTime t, {
  int topInsetL = 1,
  int topInsetR = 1,
  int snowDepthOffset = 3,
}) {
  final span = max(1, botY - topY);
  for (var y = topY; y <= botY; y++) {
    final f = (y - topY) / span;
    final lx = x0 + ((1 - f) * topInsetL).round();
    final rx = x1 - ((1 - f) * topInsetR).round();
    final lower = (botY - y).isEven;
    for (var x = lx; x <= rx; x++) {
      var col = lower ? dk : md;
      if (!lower && (x + y) % 4 == 0) col = dk;
      if (!lower && x < lx + (rx - lx) * 0.45) col = hi;
      if (x == lx || x == rx || y == botY || y == topY) col = edge;
      if (t.winter && y <= botY - snowDepthOffset + (x ~/ 3) % 2) {
        col = x > lx + (rx - lx) * 0.65
            ? _snowSh
            : (y <= topY + 2 ? _white : _snow);
      }
      px.p(x, y, col);
    }
  }
}

void _drawBowl(GPx px, int x, int y,
    {bool gold = false, bool ceramic = false}) {
  if (gold) {
    px.r(x, y + 1, 6, 1, _goldHi);
    px.r(x + 1, y + 2, 4, 2, _gold);
    px.r(x + 2, y + 4, 2, 1, _goldDk);
    px.r(x + 1, y, 4, 1, _wood);
    px.p(x + 2, y - 1, _woodDk);
  } else if (ceramic) {
    px.r(x, y + 1, 6, 1, _roseHi);
    px.r(x + 1, y + 2, 4, 2, _rose);
    px.r(x + 2, y + 4, 2, 1, _roseDk);
    px.r(x + 1, y, 4, 1, _wood);
    px.p(x + 2, y - 1, _woodDk);
  } else {
    px.r(x, y + 1, 6, 1, const Color(0xFF8FD0FF));
    px.r(x + 1, y + 2, 4, 2, const Color(0xFF5AB8FF));
    px.r(x + 2, y + 4, 2, 1, const Color(0xFF3A86C4));
    px.r(x + 1, y, 4, 1, _wood);
    px.p(x + 2, y - 1, _woodDk);
  }
}

/// Kedi kulübesi kemerli kapısı (ön gözler lookBox (15,31) ve (19,31)'de
/// hep koyu kapı boşluğunun içinde kalır!).
void _catDoorOpening(GPx px, int cx, int floorY,
    {Color frame = _woodDk,
    Color frameHi = _woodLt,
    Color blanket = const Color(0xFFFF9FB2),
    Color blanketHi = const Color(0xFFFFC2D0),
    Color blanketDk = const Color(0xFFE87A90)}) {
  // Dış çerçeve
  px.ellipse(cx + 0.5, floorY - 4.8, 5.2, 5.4, frame);
  px.r(cx - 5, floorY - 5, 11, 6, frame);
  px.p(cx - 5, floorY - 5, frameHi);
  px.p(cx - 4, floorY - 8, frameHi);
  // Koyu iç boşluk (gözler x=15,19 y=31 burada)
  px.ellipse(cx + 0.5, floorY - 4.6, 4.2, 4.6, const Color(0xFF24160E));
  px.r(cx - 3, floorY - 5, 8, 6, const Color(0xFF24160E));
  // İçeride battaniye / kadife yastık
  px.r(cx - 3, floorY - 1, 8, 2, blanket);
  px.r(cx - 3, floorY - 1, 8, 1, blanketHi);
  px.p(cx - 1, floorY, blanketDk);
  px.p(cx + 2, floorY, blanketDk);
}

// ============================================================================
// 1. KEDİ KULÜBESİ — catHouse (40×37, ax=20, ay=36, dirs 0, 1, 2)
// L1: Ahşap kulübe → L2: Boyalı kır evi + çiçeklik → L3: Tuğla ev + baca →
// L4: İki katlı balkonlu villa → L5: Kuleli, flamalı, kalp pencereli şato
// ============================================================================

PixelCanvas _paintCatHouse(int dir, int lv, GardenTime t) {
  final px = GPx.size(40, 37, t.soft);
  switch (lv) {
    case 1:
      _catHouseL1(px, dir, t);
    case 2:
      _catHouseL2(px, dir, t);
    case 3:
      _catHouseL3(px, dir, t);
    case 4:
      _catHouseL4(px, dir, t);
    default:
      _catHouseL5(px, dir, t);
  }
  return px.c;
}

void _catHouseL1(GPx px, int dir, GardenTime t) {
  // Eski 32×27 sprite lookBox içinde (ox=4, oy=10) konumunda.
  const plank = Color(0xFFC98A52), plankDk = Color(0xFFA8744C);
  const plankHi = Color(0xFFDDA46A);

  if (dir == 0) {
    // Ön: eski paintCatHouse ile birebir uyumlu, gözler (15,31) & (19,31).
    px.r(7, 22, 21, 14, plank);
    for (var y = 24; y < 35; y += 3) {
      px.r(7, y, 21, 1, plankDk);
    }
    px.r(7, 22, 1, 14, plankHi);
    px.r(27, 22, 1, 14, _barkLt);
    px.r(7, 35, 21, 1, _woodDk);
    _catDoorOpening(px, 17, 35);
    _heart3(px, 17, 23);
    _drawBowl(px, 29, 31);
    _gableRoof(
        px, 17.5, 11, 22, 0.8, 13.4, _tileHi, _tile, _tileDk, _tileEdge, t,
        snowDepthOffset: 4);
    if (t.christmas) {
      px.ellipse(17.5, 16.5, 2.3, 2.3, _pine);
      px.ellipse(17.5, 16.5, 1.0, 1.0, _tileEdge);
      px.p(16, 15, _pineLt);
      px.r(17, 18, 2, 1, _red);
    }
    px.outline(_k);
    if (t.winter) {
      for (final ix in const [6, 10, 24, 28]) {
        px.r(ix, 23, 1, 1 + ix % 3, _icicle);
      }
    }
    if (t.christmas) {
      for (var y = 13; y <= 21; y += 2) {
        final half = 0.8 + (y - 11) * 1.15;
        final c = _bulbs[y % _bulbs.length];
        _bulb(px, (17.5 - half).round() - 1, y, c, t);
        _bulb(px, (17.5 + half).round() + 1, y, c, t);
      }
    }
  } else if (dir == 1) {
    // Sağ yan (ön SAĞA bakar): yatay tahta yan duvar, sağda kapı çıkıntısı + kase.
    px.r(7, 22, 22, 14, plank);
    for (var y = 24; y < 35; y += 3) {
      px.r(7, y, 22, 1, plankDk);
    }
    px.r(7, 22, 2, 14, plankHi);
    px.r(27, 22, 2, 14, _woodDk);
    px.r(7, 35, 22, 1, _woodDk);
    // Sağ ön yüzde görünen kapı eşiği ve pembe battaniye ucu.
    px.r(28, 27, 1, 8, const Color(0xFF24160E));
    px.r(28, 34, 1, 2, const Color(0xFFFF9FB2));
    // Yan duvarda küçük yuvarlak kedi penceresi / pati oyması.
    px.ellipse(16.5, 28.0, 2.5, 2.5, _woodDk);
    px.ellipse(16.5, 28.0, 1.5, 1.5, const Color(0xFF24160E));
    // Ön sağda mama kabı.
    _drawBowl(px, 30, 31);
    // Yatay eğimli kiremit çatı.
    _sideSlopeRoof(px, 5, 30, 11, 22, _tileHi, _tile, _tileDk, _tileEdge, t,
        topInsetL: 2, topInsetR: 1, snowDepthOffset: 4);
    if (t.christmas) {
      px.r(9, 22, 18, 1, _pine);
      px.p(13, 22, _red);
      px.p(21, 22, _red);
    }
    px.outline(_k);
    if (t.winter) {
      for (final ix in const [7, 14, 21, 28]) {
        px.r(ix, 23, 1, 1 + ix % 2, _icicle);
      }
    }
  } else {
    // Arka: beşik çatı + kapalı arka tahta duvar + çapraz destek, solda kase ucu.
    _drawBowl(px, 4, 31);
    px.r(9, 22, 21, 14, plank);
    for (var y = 24; y < 35; y += 3) {
      px.r(9, y, 21, 1, plankDk);
    }
    px.r(9, 22, 2, 14, plankHi);
    px.r(28, 22, 2, 14, _woodDk);
    px.r(9, 35, 21, 1, _woodDk);
    // Arka çapraz ahşap kuşak ve küçük pati havalandırması.
    px.line(11, 24, 27, 33, plankDk);
    px.line(27, 24, 11, 33, plankDk);
    px.r(18, 25, 3, 2, _woodDp);
    _gableRoof(
        px, 19.5, 11, 22, 0.8, 13.4, _tileHi, _tile, _tileDk, _tileEdge, t,
        snowDepthOffset: 4);
    px.outline(_k);
    if (t.winter) {
      for (final ix in const [8, 15, 24, 30]) {
        px.r(ix, 23, 1, 1 + ix % 3, _icicle);
      }
    }
  }
}

void _catHouseL2(GPx px, int dir, GardenTime t) {
  // Boyalı kır evi (krem duvarlar + adaçayı köşeler + taş temel + çiçeklik).
  if (dir == 0) {
    px.r(6, 20, 25, 14, _cream);
    for (var y = 22; y < 34; y += 3) {
      px.r(6, y, 25, 1, _creamMid);
    }
    px.r(6, 20, 2, 14, _sage);
    px.r(6, 20, 1, 14, _sageHi);
    px.r(29, 20, 2, 14, _sageDk);
    _stonePlinth(px, 5, 34, 27, 2, t, step: 5);
    // Kapı göz hizasında (15,31) & (19,31) korunur.
    _catDoorOpening(px, 17, 35,
        frame: _sageDk, frameHi: _sageHi, blanket: _rose, blanketHi: _roseHi);
    // Sağ pencerede çiçeklik.
    _drawWindow(px, 23, 23, 5, 5, frame: _sageDk, cross: false);
    _flowerBox(px, 22, 29, 7, t);
    // Sol köşede küçük sıcak fener.
    _drawLanternBody(px, 8, 24, gold: false);
    // Seramik mama kabı.
    _drawBowl(px, 31, 31, ceramic: true);
    // Pirinç mahyalı daha yüksek çatı + krem saçak.
    _gableRoof(
        px, 18.5, 8, 20, 1.0, 15.2, _tileHi, _tile, _tileDk, _tileEdge, t,
        snowDepthOffset: 3);
    px.r(4, 20, 29, 1, _creamHi);
    px.r(17, 7, 3, 2, _brass);
    px.p(17, 7, _brassHi);
    _heart3(px, 17, 22, bright: true);
    if (t.christmas) {
      px.r(7, 21, 23, 1, _pine);
      px.p(12, 21, _red);
      px.p(24, 21, _red);
    }
    px.outline(_k);
    _litWindow(px, 23, 23, 5, 5, t, frame: _sageDk, cross: false);
    _litLantern(px, 8, 24, t);
    if (t.dark) {
      px.c.glow(25.5, 25.5, 5.0, 4.5, const Color(0xFFFFD478), 0.32, steps: 2);
    }
    if (t.winter) {
      for (final ix in const [5, 11, 25, 31]) {
        px.r(ix, 21, 1, 1 + ix % 3, _icicle);
      }
    }
  } else if (dir == 1) {
    // Yan görünüm: krem yan cephe + çiçeklikli pencere + sağda ön kapı çıkıntısı.
    px.r(6, 20, 24, 14, _cream);
    for (var y = 22; y < 34; y += 3) {
      px.r(6, y, 24, 1, _creamMid);
    }
    px.r(6, 20, 2, 14, _sage);
    px.r(6, 20, 1, 14, _sageHi);
    px.r(28, 20, 2, 14, _sageDk);
    _stonePlinth(px, 5, 34, 26, 2, t, step: 5);
    // Ortada pencere + çiçeklik.
    _drawWindow(px, 14, 23, 7, 5, frame: _sageDk);
    _flowerBox(px, 13, 29, 9, t);
    // Sağ kenarda ön kapı çıkıntısı ve fener + mama kabı.
    px.r(29, 27, 1, 7, const Color(0xFF24160E));
    px.r(29, 33, 1, 2, _rose);
    _drawLanternBody(px, 29, 22, gold: false);
    _drawBowl(px, 31, 31, ceramic: true);
    // Eğimli yan çatı + pirinç mahya.
    _sideSlopeRoof(px, 4, 32, 8, 20, _tileHi, _tile, _tileDk, _tileEdge, t,
        topInsetL: 2, topInsetR: 2, snowDepthOffset: 3);
    px.r(6, 8, 24, 1, _brass);
    px.r(4, 20, 29, 1, _creamHi);
    px.outline(_k);
    _litWindow(px, 14, 23, 7, 5, t, frame: _sageDk);
    _litLantern(px, 29, 22, t);
    if (t.winter) {
      for (final ix in const [6, 14, 22, 30]) {
        px.r(ix, 21, 1, 1 + ix % 2, _icicle);
      }
    }
  } else {
    // Arka: krem arka duvar + panjurlu küçük pencere + sarmaşık + taş temel.
    _drawBowl(px, 3, 31, ceramic: true);
    px.r(8, 20, 25, 14, _cream);
    for (var y = 22; y < 34; y += 3) {
      px.r(8, y, 25, 1, _creamMid);
    }
    px.r(8, 20, 2, 14, _sage);
    px.r(31, 20, 2, 14, _sageDk);
    _stonePlinth(px, 7, 34, 27, 2, t, step: 5);
    _drawWindow(px, 17, 23, 7, 5, frame: _sageDk);
    _flowerBox(px, 16, 29, 9, t);
    // Köşeden tırmanan sarmaşık.
    final (lfDk, lf, lfHi, flA, _) = _flora(t);
    for (final (vx, vy) in const [
      (11, 33),
      (12, 31),
      (11, 29),
      (12, 27),
      (11, 25),
      (13, 24)
    ]) {
      px.p(vx, vy, lfDk);
      px.p(vx + 1, vy, lf);
    }
    px.p(12, 26, flA);
    px.p(11, 30, lfHi);
    _gableRoof(
        px, 20.5, 8, 20, 1.0, 15.2, _tileHi, _tile, _tileDk, _tileEdge, t,
        snowDepthOffset: 3);
    px.r(6, 20, 29, 1, _creamHi);
    px.r(19, 7, 3, 2, _brass);
    px.outline(_k);
    _litWindow(px, 17, 23, 7, 5, t, frame: _sageDk);
    if (t.winter) {
      for (final ix in const [7, 15, 25, 32]) {
        px.r(ix, 21, 1, 1 + ix % 3, _icicle);
      }
    }
  }
}

void _catHouseL3(GPx px, int dir, GardenTime t) {
  // Tuğla ev + baca + dik kayrak çatı + tavan arası penceresi.
  if (dir == 0) {
    // Sağ arka baca (çatının arkasından çıkar).
    _brickWall(px, 25, 3, 5, 11);
    px.r(24, 2, 7, 2, _stone(t).$2);
    if (t.winter) _snowCap(px, 24, 2, 7);

    _brickWall(px, 5, 19, 27, 15);
    // Köşe taşları (quoin).
    final (sHi, sLt, _, sDk, _) = _stone(t);
    for (var y = 19; y < 34; y += 3) {
      px.r(5, y, 2, 2, sLt);
      px.p(5, y, sHi);
      px.r(30, y, 2, 2, sDk);
    }
    _stonePlinth(px, 4, 34, 29, 2, t, step: 4);
    // Taş kemerli kedi kapısı (gözler 15,31 & 19,31).
    _catDoorOpening(px, 17, 35,
        frame: sDk, frameHi: sHi, blanket: _rose, blanketHi: _roseHi);
    // Sağ alt çiçeklikli pencere + sol fener.
    _drawWindow(px, 23, 23, 6, 5, frame: _woodDp);
    _flowerBox(px, 22, 29, 8, t);
    _drawLanternBody(px, 7, 24, gold: false);
    // Çift seramik mama kabı standı.
    px.r(32, 33, 6, 3, _woodDk);
    px.r(32, 33, 6, 1, _woodLt);
    _drawBowl(px, 32, 29, ceramic: true);
    // Kayrak mavi-gri dik beşik çatı + ışıklı tavan arası yuvarlak penceresi.
    _gableRoof(
        px, 18.5, 6, 19, 1.0, 16.2, _slateHi, _slate, _slateDk, _slateEdge, t,
        snowDepthOffset: 3);
    px.r(3, 19, 31, 1, sLt);
    // Çatı kalkanında yuvarlak çatı penceresi.
    px.ellipse(18.5, 14.0, 2.6, 2.6, _cream);
    px.ellipse(18.5, 14.0, 1.6, 1.6, _glass);
    px.p(17, 13, _glassHi);
    px.outline(_k);
    _litWindow(px, 23, 23, 6, 5, t, frame: _woodDp);
    _litLantern(px, 7, 24, t);
    if (t.dark) {
      px.lit(17, 13, 3, 3, _glowHi);
      px.lit(18, 14, 1, 1, _glowCore);
      px.c.glow(26.0, 25.5, 5.5, 4.5, const Color(0xFFFFD478), 0.32, steps: 2);
    }
    if (t.winter) {
      for (final ix in const [4, 11, 25, 32]) {
        px.r(ix, 20, 1, 1 + ix % 3, _icicle);
      }
    }
  } else if (dir == 1) {
    // Yan: tuğla yan cephe + çatı üstünde baca + sağda ön kapı çıkıntısı + kase.
    _brickWall(px, 12, 3, 5, 9);
    px.r(11, 2, 7, 2, _stone(t).$2);
    if (t.winter) _snowCap(px, 11, 2, 7);

    _brickWall(px, 5, 19, 26, 15);
    final (_, sLt, _, sDk, _) = _stone(t);
    for (var y = 19; y < 34; y += 3) {
      px.r(5, y, 2, 2, sLt);
      px.r(29, y, 2, 2, sDk);
    }
    _stonePlinth(px, 4, 34, 28, 2, t, step: 4);
    _drawWindow(px, 13, 22, 8, 6, frame: _woodDp);
    _flowerBox(px, 12, 29, 10, t);
    // Sağda ön giriş kemeri & fener.
    px.r(30, 26, 1, 8, const Color(0xFF24160E));
    px.r(30, 33, 1, 2, _rose);
    _drawLanternBody(px, 29, 21, gold: false);
    _drawBowl(px, 32, 31, ceramic: true);
    _sideSlopeRoof(px, 3, 33, 6, 19, _slateHi, _slate, _slateDk, _slateEdge, t,
        topInsetL: 2, topInsetR: 2, snowDepthOffset: 3);
    px.r(3, 19, 31, 1, sLt);
    // Çatı pencereli küçük dormer.
    px.r(19, 10, 5, 5, _cream);
    px.r(20, 11, 3, 3, _glass);
    px.r(18, 9, 7, 2, _slateDk);
    px.outline(_k);
    _litWindow(px, 13, 22, 8, 6, t, frame: _woodDp);
    _litLantern(px, 29, 21, t);
    if (t.dark) px.lit(20, 11, 3, 3, _glowHi);
    if (t.winter) {
      for (final ix in const [5, 14, 24, 31]) {
        px.r(ix, 20, 1, 1 + ix % 2, _icicle);
      }
    }
  } else {
    // Arka: belirgin tuğla baca sütunu + arka pencere + taş temel.
    _drawBowl(px, 2, 31, ceramic: true);
    _brickWall(px, 7, 19, 27, 15);
    _stonePlinth(px, 6, 34, 29, 2, t, step: 4);
    _drawWindow(px, 22, 22, 7, 6, frame: _woodDp);
    _flowerBox(px, 21, 29, 9, t);
    _gableRoof(
        px, 20.5, 6, 19, 1.0, 16.2, _slateHi, _slate, _slateDk, _slateEdge, t,
        snowDepthOffset: 3);
    // Arka duvardan yükselen güçlü baca gövdesi (ön sağın aynası: sol).
    _brickWall(px, 10, 3, 6, 31);
    px.r(9, 2, 8, 2, _stone(t).$2);
    if (t.winter) _snowCap(px, 9, 2, 8);
    px.outline(_k);
    _litWindow(px, 22, 22, 7, 6, t, frame: _woodDp);
  }
}

void _catHouseL4(GPx px, int dir, GardenTime t) {
  // İki katlı balkonlu villa: alt kat taş+sıva, üst kat balkonu & ferforje korkuluk,
  // mansard mor-gül çatı + tırmanan güller.
  final (lfDk, lf, lfHi, flA, flB) = _flora(t);
  final (_, sLt, _, sDk, _) = _stone(t);

  if (dir == 0) {
    // Alt kat (y=24..35)
    _stoneWall(px, 4, 24, 30, 11, t);
    _stonePlinth(px, 3, 34, 32, 2, t, step: 4);
    _catDoorOpening(px, 17, 35,
        frame: _marbleDk,
        frameHi: _marbleHi,
        blanket: _red,
        blanketHi: _redHi,
        blanketDk: _redDk);
    // Üst kat duvarı (y=13..24) + krem sıva.
    px.r(5, 13, 28, 11, _cream);
    px.r(5, 13, 2, 11, _creamHi);
    px.r(31, 13, 2, 11, _creamDk);
    // Üst balkon kapı-penceresi (x=13..24, y=15..22).
    _drawWindow(px, 13, 15, 12, 8, frame: _iron);
    // Çıkıntılı balkon tabanı ve ferforje korkuluk (y=21..24).
    px.r(8, 23, 22, 2, _marble);
    px.r(8, 23, 22, 1, _marbleHi);
    px.r(8, 24, 22, 1, _marbleDk);
    px.r(9, 20, 20, 1, _ironHi);
    for (var x = 10; x <= 27; x += 2) {
      px.r(x, 21, 1, 2, _iron);
    }
    // Yanlardan tırmanan gül sarmaşıkları.
    for (final vx in const [6, 31]) {
      for (var y = 15; y <= 33; y += 2) {
        px.p(vx, y, lfDk);
        px.p(vx + (vx < 20 ? 1 : -1), y, lf);
        if (y % 4 == 1) px.p(vx, y - 1, y % 8 == 1 ? flA : flB);
      }
    }
    // Alt kat iki yanında fener + sağda pirinç mama kabı.
    _drawLanternBody(px, 9, 26, gold: true);
    _drawLanternBody(px, 26, 26, gold: true);
    _drawBowl(px, 33, 31, gold: true);
    // Mansard gül-erik çatısı + demir taç korkuluğu (y=3..13).
    _sideSlopeRoof(px, 3, 35, 5, 13, _plumHi, _plum, _plumDk, _plumEdge, t,
        topInsetL: 4, topInsetR: 4, snowDepthOffset: 2);
    px.r(8, 3, 22, 1, _ironHi);
    for (var x = 9; x <= 29; x += 3) {
      px.p(x, 2, _gold);
      px.p(x, 4, _iron);
    }
    px.r(3, 13, 33, 1, _marbleHi);
    px.outline(_k);
    _litWindow(px, 13, 15, 12, 8, t, frame: _iron);
    _litLantern(px, 9, 26, t);
    _litLantern(px, 26, 26, t);
    if (t.dark) {
      px.c.glow(19.0, 19.0, 9.0, 6.0, const Color(0xFFFFD478), 0.35, steps: 2);
    }
    if (t.winter) {
      for (final ix in const [4, 12, 26, 34]) {
        px.r(ix, 14, 1, 1 + ix % 2, _icicle);
      }
    }
  } else if (dir == 1) {
    // Yan: iki katlı villa profili, SAĞDA öne taşan kedi balkonu & kapı.
    _stoneWall(px, 4, 24, 27, 11, t);
    _stonePlinth(px, 3, 34, 29, 2, t, step: 4);
    px.r(5, 13, 25, 11, _cream);
    px.r(5, 13, 2, 11, _creamHi);
    px.r(28, 13, 2, 11, _creamDk);
    // Yan duvar alt ve üst pencereler.
    _drawWindow(px, 12, 26, 7, 6, frame: _iron);
    _drawWindow(px, 12, 15, 7, 6, frame: _iron);
    // Sağda çıkıntılı üst balkon (x=28..35, y=20..24) + gül sarmaşığı.
    px.r(28, 23, 7, 2, _marble);
    px.r(28, 23, 7, 1, _marbleHi);
    px.r(28, 20, 7, 1, _ironHi);
    for (var x = 29; x <= 34; x += 2) {
      px.r(x, 21, 1, 2, _iron);
    }
    px.r(30, 26, 1, 8, const Color(0xFF24160E));
    _drawLanternBody(px, 31, 25, gold: true);
    _drawBowl(px, 33, 31, gold: true);
    for (var y = 16; y <= 33; y += 3) {
      px.p(7, y, lf);
      px.p(8, y + 1, lfDk);
      if (y % 6 == 1) px.p(7, y - 1, flA);
    }
    _sideSlopeRoof(px, 3, 33, 5, 13, _plumHi, _plum, _plumDk, _plumEdge, t,
        topInsetL: 3, topInsetR: 3, snowDepthOffset: 2);
    px.r(7, 3, 22, 1, _ironHi);
    for (var x = 8; x <= 28; x += 4) {
      px.p(x, 2, _gold);
      px.p(x, 4, _iron);
    }
    px.r(3, 13, 31, 1, _marbleHi);
    px.outline(_k);
    _litWindow(px, 12, 26, 7, 6, t, frame: _iron);
    _litWindow(px, 12, 15, 7, 6, t, frame: _iron);
    _litLantern(px, 31, 25, t);
  } else {
    // Arka: iki katlı villa arka cephe + büyük gül kafesi + üst pencere.
    _drawBowl(px, 2, 31, gold: true);
    _stoneWall(px, 6, 24, 30, 11, t);
    _stonePlinth(px, 5, 34, 32, 2, t, step: 4);
    px.r(7, 13, 28, 11, _cream);
    px.r(7, 13, 2, 11, _creamHi);
    px.r(33, 13, 2, 11, _creamDk);
    _drawWindow(px, 16, 15, 10, 7, frame: _iron);
    // Arka duvarda gül kafesi (trellis).
    for (var y = 24; y <= 33; y += 2) {
      px.r(14, y, 14, 1, _woodDk);
    }
    for (var x = 16; x <= 26; x += 3) {
      px.r(x, 24, 1, 10, _woodDk);
    }
    for (final (rx, ry) in const [
      (16, 26),
      (20, 25),
      (25, 27),
      (18, 30),
      (23, 31),
      (21, 28)
    ]) {
      px.p(rx, ry, lf);
      px.p(rx + 1, ry, flA);
      px.p(rx, ry - 1, lfHi);
    }
    _sideSlopeRoof(px, 5, 37, 5, 13, _plumHi, _plum, _plumDk, _plumEdge, t,
        topInsetL: 4, topInsetR: 4, snowDepthOffset: 2);
    px.r(10, 3, 22, 1, _ironHi);
    px.r(5, 13, 33, 1, sLt);
    px.p(14, 2, _gold);
    px.p(21, 2, _gold);
    px.p(28, 2, _gold);
    px.p(6, 25, sDk);
    px.outline(_k);
    _litWindow(px, 16, 15, 10, 7, t, frame: _iron);
  }
}

void _catHouseL5(GPx px, int dir, GardenTime t) {
  // Şato: fildişi mermer kale duvarları, mazgallı burç, sivri kule + dalgalanan flama,
  // parlayan kalp vitray pencere, altın taç kemer, peri ışıkları.
  void drawTurret(int cx, int topY, int botY, {required bool flagRight}) {
    // Kule gövdesi
    px.r(cx - 3, topY + 9, 7, botY - (topY + 9), _marble);
    px.r(cx - 3, topY + 9, 2, botY - (topY + 9), _marbleHi);
    px.r(cx + 2, topY + 9, 2, botY - (topY + 9), _marbleDk);
    // Mazgal kemeri
    px.r(cx - 4, topY + 8, 9, 2, _gold);
    px.r(cx - 4, topY + 8, 4, 1, _goldHi);
    // Konik gül-kırmızı kule külahı
    _gableRoof(px, cx.toDouble(), topY + 1, topY + 8, 0.5, 4.4, _tileHi, _tile,
        _tileDk, _tileEdge, t,
        snowDepthOffset: 2);
    // Altın alem + flama bayrağı
    px.r(cx, topY - 2, 1, 4, _goldHi);
    final dirSign = flagRight ? 1 : -1;
    px.r(cx + (flagRight ? 1 : -4), topY - 2, 4, 2, _rose);
    px.p(cx + dirSign * 2, topY - 2, _roseHi);
    px.p(cx + dirSign * 4, topY - 1, _red);
    // Kule küçük penceresi
    px.r(cx - 1, topY + 13, 3, 4, _ironDk);
    px.r(cx, topY + 14, 1, 2, _glass);
  }

  if (dir == 0) {
    // Sol alçak mazgallı burç (x=3..10, y=15..35)
    px.r(3, 17, 7, 18, _marbleMd);
    px.r(3, 17, 2, 18, _marbleHi);
    px.r(8, 17, 2, 18, _marbleDk);
    px.r(2, 15, 9, 2, _marble);
    px.r(2, 14, 2, 1, _marbleHi);
    px.r(6, 14, 2, 1, _marble);
    px.r(9, 14, 2, 1, _marbleDk);
    px.r(3, 17, 7, 1, _gold);
    // Sol burç küçük mazgal penceresi
    px.r(5, 21, 2, 4, _ironDk);
    px.r(5, 22, 1, 2, _glass);
    // Ana kale gövdesi (x=9..27, y=12..35)
    px.r(9, 12, 19, 23, _marble);
    px.r(9, 12, 2, 23, _marbleHi);
    px.r(26, 12, 2, 23, _marbleDk);
    // İnce mermer taş derz dokusu
    for (var y = 15; y < 34; y += 4) {
      px.r(10, y, 16, 1, _marbleMd);
    }
    // Mazgallar (y=10..12) + altın şerit
    px.r(8, 11, 21, 2, _marble);
    for (var x = 9; x <= 26; x += 4) {
      px.r(x, 9, 2, 2, _marbleHi);
    }
    px.r(8, 12, 21, 1, _gold);
    px.r(9, 13, 19, 1, _marbleDk);
    // Merkez çatı kalkanı (y=4..10)
    _gableRoof(px, 18.0, 4, 10, 1.0, 8.2, _plumHi, _plum, _plumDk, _plumEdge, t,
        snowDepthOffset: 2);
    px.p(18, 2, _goldHi);
    px.r(17, 3, 3, 1, _gold);
    // Sağ yüksek kule + flama (cx=31, topY=3)
    drawTurret(31, 3, 35, flagRight: true);
    px.r(27, 12, 1, 23, _marbleDp); // kule birleşim gölgesi
    // Mermer temel
    _stonePlinth(px, 2, 34, 34, 2, t, step: 4);
    px.r(2, 34, 34, 1, _gold);
    // Altın taçlı kedi kapısı (gözler 15,31 & 19,31 korunur!)
    _catDoorOpening(px, 17, 35,
        frame: _goldDk,
        frameHi: _goldHi,
        blanket: _red,
        blanketHi: _roseHi,
        blanketDk: _redDp);
    px.r(15, 25, 5, 1, _gold);
    px.p(17, 24, _goldHi);
    // Üst merkezde büyük KALP vitray penceresi (cx=18, y=15..18)
    px.r(15, 14, 7, 6, _goldDk);
    _heart5(px, 18, 15, t, lit: false);
    // İki yan fener + altın kupa mama kabı
    _drawLanternBody(px, 9, 25, gold: true);
    _drawLanternBody(px, 24, 25, gold: true);
    _drawBowl(px, 33, 31, gold: true);
    px.outline(_k);
    // Gece parlamaları: kalp vitray + kule penceresi + fenerler + peri ışıkları
    _heart5(px, 18, 15, t, lit: true);
    _litLantern(px, 9, 25, t, rose: true);
    _litLantern(px, 24, 25, t, rose: true);
    if (t.dark) {
      px.lit(5, 22, 1, 2, _glowHi);
      px.lit(31, 17, 1, 2, _glowCore);
      px.c.glow(18.0, 17.0, 8.0, 6.0, const Color(0xFFFF88B8), 0.38, steps: 2);
    }
    if (t.winter) {
      for (final ix in const [4, 11, 25, 34]) {
        px.r(ix, 13, 1, 1 + ix % 2, _icicle);
      }
    }
    for (final (lx, ly, r) in const [
      (5, 17, false),
      (11, 13, true),
      (15, 13, false),
      (21, 13, false),
      (25, 13, true),
      (31, 11, false),
    ]) {
      _fairyLight(px, lx, ly, t, rose: r);
    }
    _gem(px, 18, 2, t);
  } else if (dir == 1) {
    // Yan görünüm: sol ana kale gövdesi, SAĞDA öne çıkan görkemli kule + kapı + kase!
    px.r(4, 12, 22, 23, _marble);
    px.r(4, 12, 3, 23, _marbleHi);
    px.r(24, 12, 2, 23, _marbleDk);
    for (var y = 16; y < 34; y += 4) {
      px.r(6, y, 18, 1, _marbleMd);
    }
    for (var x = 4; x <= 24; x += 4) {
      px.r(x, 10, 2, 2, _marbleHi);
    }
    px.r(4, 12, 22, 1, _gold);
    px.r(4, 13, 22, 1, _marbleDk);
    _sideSlopeRoof(px, 4, 25, 5, 10, _plumHi, _plum, _plumDk, _plumEdge, t,
        topInsetL: 2, topInsetR: 1, snowDepthOffset: 2);
    // Yan duvarda kalp vitray pencere
    px.r(11, 15, 7, 6, _goldDk);
    _heart5(px, 14, 16, t, lit: false);
    _drawWindow(px, 11, 24, 7, 6, frame: _goldDk);
    // Sağ önde büyük şato kulesi + flama sağa dalgalanır
    drawTurret(28, 3, 35, flagRight: true);
    px.r(24, 12, 1, 23, _marbleDp);
    // Sağ ön kapı çıkıntısı + altın kemer + altın kase
    px.r(31, 25, 2, 1, _gold);
    px.r(31, 26, 2, 8, const Color(0xFF24160E));
    px.r(31, 33, 2, 2, _red);
    _drawBowl(px, 33, 31, gold: true);
    _stonePlinth(px, 3, 34, 30, 2, t, step: 4);
    px.r(3, 34, 30, 1, _gold);
    px.outline(_k);
    _heart5(px, 14, 16, t, lit: true);
    _litWindow(px, 11, 24, 7, 6, t, frame: _goldDk);
    if (t.dark) px.lit(28, 17, 1, 2, _glowCore);
    for (final (lx, ly, r) in const [
      (6, 13, false),
      (12, 13, true),
      (18, 13, false),
      (28, 11, true),
    ]) {
      _fairyLight(px, lx, ly, t, rose: r);
    }
  } else {
    // Arka: kule solda (ön sağın aynası), merkezde mazgallı kale arka duvarı + vitray.
    _drawBowl(px, 2, 31, gold: true);
    drawTurret(8, 3, 35, flagRight: false);
    px.r(12, 12, 20, 23, _marble);
    px.r(12, 12, 2, 23, _marbleHi);
    px.r(30, 12, 2, 23, _marbleDk);
    for (var y = 16; y < 34; y += 4) {
      px.r(14, y, 16, 1, _marbleMd);
    }
    px.r(12, 12, 1, 23, _marbleDp);
    px.r(31, 17, 6, 18, _marbleMd);
    px.r(30, 15, 8, 2, _marble);
    px.r(31, 17, 6, 1, _gold);
    for (var x = 13; x <= 29; x += 4) {
      px.r(x, 9, 2, 2, _marbleHi);
    }
    px.r(11, 12, 22, 1, _gold);
    px.r(12, 13, 20, 1, _marbleDk);
    _gableRoof(px, 22.0, 4, 10, 1.0, 8.2, _plumHi, _plum, _plumDk, _plumEdge, t,
        snowDepthOffset: 2);
    px.p(22, 2, _goldHi);
    // Arka kemerli vitray pencere
    _drawWindow(px, 19, 17, 7, 9, frame: _goldDk);
    _stonePlinth(px, 4, 34, 34, 2, t, step: 4);
    px.r(4, 34, 34, 1, _gold);
    px.outline(_k);
    _litWindow(px, 19, 17, 7, 9, t, frame: _goldDk);
    if (t.dark) px.lit(8, 17, 1, 2, _glowCore);
    for (final (lx, ly, r) in const [
      (8, 11, false),
      (15, 13, true),
      (22, 13, false),
      (29, 13, true),
    ]) {
      _fairyLight(px, lx, ly, t, rose: r);
    }
  }
}

// ============================================================================
// 2. ALET KULÜBESİ — toolShed (40×42, ax=20, ay=41, dirs 0, 1, 2)
// L1: Tahta kulübe → L2: Boyalı kulübe + çiçeklik → L3: Taş atölye + baca →
// L4: Sera kanatlı kulübe → L5: Rüzgar güllü ve altın bezemeli büyük atölye
// ============================================================================

PixelCanvas _paintToolShed(int dir, int lv, GardenTime t) {
  final px = GPx.size(40, 42, t.soft);
  switch (lv) {
    case 1:
      _toolShedL1(px, dir, t);
    case 2:
      _toolShedL2(px, dir, t);
    case 3:
      _toolShedL3(px, dir, t);
    case 4:
      _toolShedL4(px, dir, t);
    default:
      _toolShedL5(px, dir, t);
  }
  return px.c;
}

void _shedToolsRight(GPx px, int x, int floorY, GardenTime t) {
  // Tırmık + kürek sağ duvara yaslı.
  px.line(x + 1, floorY - 14, x, floorY - 1, _wood);
  px.r(x, floorY - 15, 4, 1, _ironHi);
  px.p(x, floorY - 16, _iron);
  px.p(x + 2, floorY - 16, _ironHi);
  px.p(x + 3, floorY - 16, _ironDk);
  px.line(x + 1, floorY - 9, x + 3, floorY - 4, _woodLt);
  px.r(x, floorY - 10, 3, 1, _iron);
  px.r(x + 2, floorY - 4, 3, 4, _iron);
  px.r(x + 2, floorY - 4, 1, 3, _ironHi);
  px.r(x + 4, floorY - 3, 1, 3, _ironDk);
  if (t.winter) px.r(x + 2, floorY - 4, 3, 1, _white);
}

void _toolShedL1(GPx px, int dir, GardenTime t) {
  // Eski 32×32 sprite lookBox (40×42) içinde ox=4, oy=10.
  if (dir == 0) {
    px.r(8, 23, 22, 17, _wood);
    for (var x = 8; x <= 29; x++) {
      if (x % 3 == 2) px.r(x, 23, 1, 17, _woodDk);
      if (x == 8 || x == 9) px.r(x, 23, 1, 17, _woodLt);
      if (x == 28 || x == 29) px.r(x, 23, 1, 17, _woodDk);
    }
    px.r(8, 23, 22, 2, _woodDp);
    px.r(8, 23, 2, 17, _woodDk);
    px.r(8, 23, 1, 17, _woodLt);
    px.r(28, 23, 2, 17, _woodDp);
    _stonePlinth(px, 7, 39, 24, 2, t, step: 5);
    // Z-çıtalarla tahta kapı
    px.r(11, 26, 8, 14, _woodDp);
    px.r(12, 27, 6, 13, _bark);
    px.r(12, 27, 1, 13, _barkLt);
    px.r(14, 27, 1, 13, _barkDk);
    px.r(16, 27, 1, 13, _barkDk);
    px.r(12, 28, 6, 1, _barkLt);
    px.r(12, 37, 6, 1, _barkDk);
    px.line(12, 36, 17, 29, _barkDk);
    px.r(12, 29, 2, 1, _iron);
    px.r(12, 36, 2, 1, _iron);
    px.p(17, 33, _gold);
    // Pencere
    _drawWindow(px, 20, 27, 7, 7, frame: _woodDp);
    px.r(19, 34, 9, 1, _woodLt);
    px.r(20, 35, 7, 1, _woodDk);
    _shedToolsRight(px, 30, 40, t);
    _gableRoof(px, 18.5, 12, 23, 1.5, 13.0, _shingleHi, _shingle, _shingleDk,
        _shingleEdge, t,
        snowDepthOffset: 4);
    if (t.winter) px.r(19, 33, 9, 1, _snow);
    if (t.christmas) {
      px.ellipse(15.0, 32.0, 2.2, 2.2, _pine);
      px.ellipse(15.0, 32.0, 1.0, 1.0, _bark);
      px.p(15, 34, _red);
    }
    px.outline(_k);
    _litWindow(px, 20, 27, 7, 7, t, frame: _woodDp);
    if (t.dark) {
      px.c.glow(23.5, 30.5, 6.0, 5.5, const Color(0xFFFFD27A), 0.36, steps: 2);
    }
    if (t.winter) {
      for (final (ix, len) in const [(7, 2), (13, 1), (20, 2), (28, 2)]) {
        px.r(ix, 24, 1, len, _icicle);
      }
    }
    if (t.christmas) {
      for (var i = 0; i < 6; i++) {
        _bulb(px, 8 + i * 4, 23, _bulbs[i % _bulbs.length], t);
      }
    }
  } else if (dir == 1) {
    // Yan: dikey tahta yan cephe + odun rafı, SAĞDA ön saçak & kapı pervazı + aletler.
    px.r(6, 23, 25, 17, _wood);
    for (var x = 6; x <= 30; x += 3) {
      px.r(x, 23, 1, 17, _woodDk);
    }
    px.r(6, 23, 2, 17, _woodLt);
    px.r(29, 23, 2, 17, _woodDp);
    px.r(6, 23, 25, 2, _woodDp);
    _stonePlinth(px, 5, 39, 27, 2, t, step: 5);
    // Yan duvarda küçük kare pencere + altta odun yığını
    _drawWindow(px, 14, 26, 6, 6, frame: _woodDp, cross: false);
    px.r(9, 34, 14, 5, _barkDk);
    for (var lx = 10; lx <= 20; lx += 3) {
      px.r(lx, 35, 2, 3, _woodLt);
      px.p(lx + 1, 36, _woodDk);
    }
    // Sağ ön yüzde aletler ve kapı eşiği.
    _shedToolsRight(px, 31, 40, t);
    _sideSlopeRoof(
        px, 4, 33, 12, 23, _shingleHi, _shingle, _shingleDk, _shingleEdge, t,
        topInsetL: 2, topInsetR: 1, snowDepthOffset: 4);
    px.outline(_k);
    _litWindow(px, 14, 26, 6, 6, t, frame: _woodDp, cross: false);
    if (t.winter) {
      for (final ix in const [6, 14, 22, 30]) {
        px.r(ix, 24, 1, 1 + ix % 2, _icicle);
      }
    }
  } else {
    // Arka: dikey tahta arka duvar, tavan arası menfez, solda alet ucu.
    px.line(7, 26, 8, 39, _wood);
    px.r(5, 25, 4, 1, _ironHi);
    px.r(9, 23, 22, 17, _wood);
    for (var x = 9; x <= 30; x += 3) {
      px.r(x, 23, 1, 17, _woodDk);
    }
    px.r(9, 23, 2, 17, _woodLt);
    px.r(29, 23, 2, 17, _woodDp);
    _stonePlinth(px, 8, 39, 24, 2, t, step: 5);
    // Arka menfez ve çapraz tahta destek
    px.r(17, 26, 6, 4, _woodDp);
    px.r(18, 27, 4, 1, _woodLt);
    px.r(18, 29, 4, 1, _woodLt);
    _gableRoof(px, 19.5, 12, 23, 1.5, 13.0, _shingleHi, _shingle, _shingleDk,
        _shingleEdge, t,
        snowDepthOffset: 4);
    px.outline(_k);
    if (t.winter) {
      for (final ix in const [8, 16, 24, 31]) {
        px.r(ix, 24, 1, 1 + ix % 2, _icicle);
      }
    }
  }
}

void _toolShedL2(GPx px, int dir, GardenTime t) {
  // Adaçayı yeşili boyalı kulübe + krem köşe pervazları + çiçeklikli pencere + sulama kabı.
  if (dir == 0) {
    px.r(6, 21, 26, 18, _sage);
    for (var y = 23; y < 39; y += 3) {
      px.r(6, y, 26, 1, _sageDk);
    }
    px.r(6, 21, 2, 18, _cream);
    px.r(6, 21, 1, 18, _creamHi);
    px.r(30, 21, 2, 18, _creamDk);
    _stonePlinth(px, 5, 39, 28, 2, t, step: 5);
    // Krem çerçeveli boyalı kapı + pirinç nal & kulp
    px.r(9, 25, 9, 14, _cream);
    px.r(10, 26, 7, 13, _wood);
    px.r(10, 26, 1, 13, _woodHi);
    px.r(13, 26, 1, 13, _woodDk);
    px.r(16, 26, 1, 13, _woodDk);
    px.r(12, 28, 3, 1, _brassHi); // at nalı
    px.p(12, 29, _brass);
    px.p(14, 29, _brass);
    px.p(16, 33, _brassHi);
    // Büyük pencere + dolgun çiçeklik
    _drawWindow(px, 20, 25, 8, 7, frame: _cream);
    _flowerBox(px, 19, 33, 10, t);
    // Sağda metal sulama kabı + alet askısı
    px.r(33, 36, 4, 4, _sky);
    px.r(33, 36, 2, 4, _skyHi);
    px.p(37, 36, _skyDk);
    px.p(32, 37, _skyHi);
    px.r(33, 34, 4, 1, _ironHi);
    _shedToolsRight(px, 32, 35, t);
    // Koyu kayrak-sedir çatı + krem saçak
    _gableRoof(
        px, 19.0, 9, 21, 1.5, 15.2, _slateHi, _slate, _slateDk, _slateEdge, t,
        snowDepthOffset: 3);
    px.r(4, 21, 30, 1, _creamHi);
    px.r(17, 8, 4, 2, _brass);
    px.outline(_k);
    _litWindow(px, 20, 25, 8, 7, t, frame: _cream);
    if (t.dark) {
      px.c.glow(24.0, 28.5, 6.5, 5.5, const Color(0xFFFFD478), 0.36, steps: 2);
    }
    if (t.winter) {
      for (final ix in const [5, 12, 25, 32]) {
        px.r(ix, 22, 1, 1 + ix % 3, _icicle);
      }
    }
  } else if (dir == 1) {
    // Yan: adaçayı yan cephe + geniş çiçeklikli pencere + saksı rafı + sağ ön aletler.
    px.r(5, 21, 27, 18, _sage);
    for (var y = 23; y < 39; y += 3) {
      px.r(5, y, 27, 1, _sageDk);
    }
    px.r(5, 21, 2, 18, _creamHi);
    px.r(30, 21, 2, 18, _creamDk);
    _stonePlinth(px, 4, 39, 29, 2, t, step: 5);
    _drawWindow(px, 13, 24, 9, 7, frame: _cream);
    _flowerBox(px, 12, 32, 11, t);
    // Sağda saksı ve aletler
    px.r(32, 36, 4, 4, _sky);
    px.r(32, 36, 2, 4, _skyHi);
    _shedToolsRight(px, 32, 35, t);
    _sideSlopeRoof(px, 3, 34, 9, 21, _slateHi, _slate, _slateDk, _slateEdge, t,
        topInsetL: 2, topInsetR: 1, snowDepthOffset: 3);
    px.r(3, 21, 32, 1, _creamHi);
    px.r(5, 9, 27, 1, _brass);
    px.outline(_k);
    _litWindow(px, 13, 24, 9, 7, t, frame: _cream);
  } else {
    // Arka: boyalı adaçayı arka duvar + panjurlu pencere + çiçeklik.
    px.r(7, 21, 26, 18, _sage);
    for (var y = 23; y < 39; y += 3) {
      px.r(7, y, 26, 1, _sageDk);
    }
    px.r(7, 21, 2, 18, _creamHi);
    px.r(31, 21, 2, 18, _creamDk);
    _stonePlinth(px, 6, 39, 28, 2, t, step: 5);
    _drawWindow(px, 16, 25, 8, 7, frame: _cream);
    _flowerBox(px, 15, 33, 10, t);
    _gableRoof(
        px, 20.0, 9, 21, 1.5, 15.2, _slateHi, _slate, _slateDk, _slateEdge, t,
        snowDepthOffset: 3);
    px.r(5, 21, 30, 1, _creamHi);
    px.outline(_k);
    _litWindow(px, 16, 25, 8, 7, t, frame: _cream);
  }
}

void _toolShedL3(GPx px, int dir, GardenTime t) {
  // Taş atölye + tuğla baca + ahşap dikmeler + kemerli meşe kapı + tezgah.
  if (dir == 0) {
    // Sol arka tuğla baca
    _brickWall(px, 8, 3, 5, 14);
    px.r(7, 2, 7, 2, _stone(t).$2);
    if (t.winter) _snowCap(px, 7, 2, 7);

    _stoneWall(px, 5, 20, 28, 19, t);
    // Ahşap köşe dikmeleri ve yatay kuşak
    px.r(5, 20, 2, 19, _bark);
    px.r(31, 20, 2, 19, _barkDk);
    px.r(5, 20, 28, 2, _barkDk);
    _stonePlinth(px, 4, 39, 30, 2, t, step: 4);
    // Kemerli ağır meşe kapı + demir menteşe şeritleri
    px.r(9, 25, 9, 14, _woodDp);
    px.ellipse(13.5, 26.0, 4.5, 2.5, _woodDp);
    px.r(10, 26, 7, 13, _bark);
    px.r(10, 26, 2, 13, _barkLt);
    px.r(10, 29, 5, 1, _iron);
    px.r(10, 35, 5, 1, _iron);
    px.p(16, 32, _brassHi);
    // Demir çerçeveli atölye penceresi + saksı
    _drawWindow(px, 21, 24, 8, 8, frame: _iron);
    _flowerBox(px, 20, 33, 10, t);
    _drawLanternBody(px, 18, 24, gold: false);
    // Sağda küçük ahşap tezgah + aletler
    px.r(33, 33, 5, 2, _woodLt);
    px.r(33, 35, 1, 5, _woodDk);
    px.r(37, 35, 1, 5, _woodDp);
    px.r(34, 31, 3, 2, _iron); // örs/mengene
    px.p(34, 31, _ironHi);
    // Dik gül-kiremit çatı
    _gableRoof(
        px, 19.0, 7, 20, 1.5, 16.0, _tileHi, _tile, _tileDk, _tileEdge, t,
        snowDepthOffset: 3);
    px.r(3, 20, 32, 1, _woodLt);
    px.outline(_k);
    _litWindow(px, 21, 24, 8, 8, t, frame: _iron);
    _litLantern(px, 18, 24, t);
    if (t.dark) {
      px.c.glow(24.0, 28.0, 7.5, 6.0, const Color(0xFFFFD070), 0.38, steps: 2);
    }
    if (t.winter) {
      for (final ix in const [4, 12, 24, 33]) {
        px.r(ix, 21, 1, 1 + ix % 3, _icicle);
      }
    }
  } else if (dir == 1) {
    // Yan: taş atölye yan cephe + baca + büyük atölye penceresi + sağda fener & tezgah.
    _brickWall(px, 10, 3, 5, 11);
    px.r(9, 2, 7, 2, _stone(t).$2);
    if (t.winter) _snowCap(px, 9, 2, 7);

    _stoneWall(px, 4, 20, 28, 19, t);
    px.r(4, 20, 2, 19, _bark);
    px.r(30, 20, 2, 19, _barkDk);
    _stonePlinth(px, 3, 39, 30, 2, t, step: 4);
    _drawWindow(px, 12, 24, 10, 8, frame: _iron);
    _flowerBox(px, 11, 33, 12, t);
    _drawLanternBody(px, 31, 24, gold: false);
    px.r(32, 33, 5, 2, _woodLt);
    px.r(33, 35, 1, 5, _woodDk);
    px.r(36, 35, 1, 5, _woodDp);
    px.r(33, 31, 3, 2, _iron);
    _sideSlopeRoof(px, 2, 34, 7, 20, _tileHi, _tile, _tileDk, _tileEdge, t,
        topInsetL: 2, topInsetR: 1, snowDepthOffset: 3);
    px.r(2, 20, 33, 1, _woodLt);
    px.outline(_k);
    _litWindow(px, 12, 24, 10, 8, t, frame: _iron);
    _litLantern(px, 31, 24, t);
  } else {
    // Arka: taş duvar + büyük arka tuğla baca sütunu + arka pencere.
    _stoneWall(px, 6, 20, 28, 19, t);
    _stonePlinth(px, 5, 39, 30, 2, t, step: 4);
    _drawWindow(px, 10, 24, 9, 8, frame: _iron);
    _gableRoof(
        px, 20.0, 7, 20, 1.5, 16.0, _tileHi, _tile, _tileDk, _tileEdge, t,
        snowDepthOffset: 3);
    // Sağ arka baca (ön solun aynası)
    _brickWall(px, 24, 3, 6, 36);
    px.r(23, 2, 8, 2, _stone(t).$2);
    if (t.winter) _snowCap(px, 23, 2, 8);
    px.outline(_k);
    _litWindow(px, 10, 24, 9, 8, t, frame: _iron);
  }
}

void _toolShedL4(GPx px, int dir, GardenTime t) {
  // Sera kanatlı kulübe: sol ana taş/ahşap atölye + sağda cam-demir SERA kanadı!
  final (lfDk, lf, lfHi, flA, flB) = _flora(t);

  void drawGreenhouseWing(int x0, int w, int topY, int botY,
      {required bool slopeRight}) {
    // Alt taş duvar (y=34..botY)
    _stoneWall(px, x0, botY - 5, w, 6, t);
    // Cam gövde (y=topY+4..botY-5)
    px.r(x0, topY + 4, w, botY - topY - 9, _glass);
    px.r(x0 + 1, topY + 5, w - 2, 3, _glassHi);
    // İçerideki bitkiler ve çiçekler
    px.r(x0 + 1, botY - 8, w - 2, 3, lf);
    px.r(x0 + 2, botY - 9, w - 4, 2, lfHi);
    px.p(x0 + 2, botY - 9, flA);
    if (w >= 8) px.p(x0 + w - 3, botY - 8, flB);
    if (w >= 10) px.p(x0 + w ~/ 2, botY - 10, flA);
    // Eğimli cam sera çatısı
    for (var dy = 0; dy <= 5; dy++) {
      final y = topY + dy;
      final sx = slopeRight ? x0 : x0 + (5 - dy);
      final sw = max(2, w - (5 - dy));
      px.r(sx, y, sw, 1, dy.isEven ? _glassHi : _glass);
      if (t.winter && dy <= 2) _snowCap(px, sx, y, sw);
    }
    // Demir sera çerçevesi ve dikmeler
    px.r(x0, topY + 4, w, 1, _iron);
    px.r(x0, botY - 5, w, 1, _iron);
    for (var mx = x0; mx < x0 + w; mx += 4) {
      px.r(mx, topY + 4, 1, botY - topY - 9, _iron);
    }
    px.r(x0 + w - 1, topY + 4, 1, botY - topY - 9, _ironDk);
  }

  void litGreenhouseWing(int x0, int w, int topY, int botY) {
    if (!t.dark) return;
    px.lit(x0 + 1, topY + 5, w - 2, botY - topY - 11, const Color(0xCCFFD87A));
    px.lit(x0 + 2, botY - 8, w - 4, 2, lfDk);
    for (var mx = x0 + 4; mx < x0 + w - 1; mx += 4) {
      px.lit(mx, topY + 5, 1, botY - topY - 10, _ironDk);
    }
    px.c.glow(x0 + w / 2, (topY + botY) / 2, w * 0.9, 8.0,
        const Color(0xFFFFCF70), 0.38,
        steps: 2);
  }

  if (dir == 0) {
    // Sol ana atölye (x=3..24) + sağ sera kanadı (x=24..37)
    _brickWall(px, 6, 3, 4, 10);
    px.r(5, 2, 6, 2, _stone(t).$2);
    if (t.winter) _snowCap(px, 5, 2, 6);

    _stoneWall(px, 3, 18, 21, 21, t);
    px.r(3, 18, 21, 10, _cream);
    px.r(3, 18, 2, 10, _creamHi);
    px.r(3, 27, 21, 2, _bark);
    px.r(3, 18, 2, 21, _bark);
    px.r(22, 18, 2, 21, _barkDk);
    // Kemerli kapı + fener + üst pencere
    px.r(6, 27, 8, 12, _woodDp);
    px.r(7, 28, 6, 11, _bark);
    px.r(7, 28, 2, 11, _barkLt);
    px.p(12, 33, _gold);
    _drawWindow(px, 15, 20, 6, 6, frame: _iron);
    _drawLanternBody(px, 15, 29, gold: true);
    // Sağ sera kanadı
    drawGreenhouseWing(24, 13, 21, 39, slopeRight: true);
    _stonePlinth(px, 2, 39, 36, 2, t, step: 4);
    // Ana dik çatı
    _gableRoof(
        px, 13.5, 5, 18, 1.5, 12.2, _plumHi, _plum, _plumDk, _plumEdge, t,
        snowDepthOffset: 3);
    px.r(2, 18, 23, 1, _creamHi);
    px.r(12, 4, 3, 2, _gold);
    px.outline(_k);
    _litWindow(px, 15, 20, 6, 6, t, frame: _iron);
    _litLantern(px, 15, 29, t);
    litGreenhouseWing(24, 13, 21, 39);
  } else if (dir == 1) {
    // Yan: arka/sol taş atölye + ön/sağda parlak cam sera cephesi!
    _brickWall(px, 8, 3, 4, 9);
    px.r(7, 2, 6, 2, _stone(t).$2);
    if (t.winter) _snowCap(px, 7, 2, 6);

    _stoneWall(px, 3, 18, 19, 21, t);
    px.r(3, 18, 19, 10, _cream);
    px.r(3, 27, 19, 2, _bark);
    _drawWindow(px, 7, 20, 7, 6, frame: _iron);
    _sideSlopeRoof(px, 2, 23, 5, 18, _plumHi, _plum, _plumDk, _plumEdge, t,
        topInsetL: 2, topInsetR: 1, snowDepthOffset: 3);
    // Sağda sera bölümü (front facing right!)
    drawGreenhouseWing(21, 16, 19, 39, slopeRight: true);
    _drawLanternBody(px, 34, 24, gold: true);
    _stonePlinth(px, 2, 39, 36, 2, t, step: 4);
    px.outline(_k);
    _litWindow(px, 7, 20, 7, 6, t, frame: _iron);
    _litLantern(px, 34, 24, t);
    litGreenhouseWing(21, 16, 19, 39);
  } else {
    // Arka: sera solda, ana taş atölye sağda (ön görünümün geometrik aynası!).
    drawGreenhouseWing(3, 13, 21, 39, slopeRight: false);
    _stoneWall(px, 16, 18, 21, 21, t);
    px.r(16, 18, 21, 10, _cream);
    px.r(16, 27, 21, 2, _bark);
    _drawWindow(px, 19, 20, 8, 6, frame: _iron);
    _gableRoof(
        px, 26.5, 5, 18, 1.5, 12.2, _plumHi, _plum, _plumDk, _plumEdge, t,
        snowDepthOffset: 3);
    _brickWall(px, 30, 3, 4, 36);
    px.r(29, 2, 6, 2, _stone(t).$2);
    if (t.winter) _snowCap(px, 29, 2, 6);
    _stonePlinth(px, 2, 39, 36, 2, t, step: 4);
    px.outline(_k);
    _litWindow(px, 19, 20, 8, 6, t, frame: _iron);
    litGreenhouseWing(3, 13, 21, 39);
  }
}

void _toolShedL5(GPx px, int dir, GardenTime t) {
  // Büyük Botanik Atölyesi: fildişi mermer + cam kemerler + çatı kubbe feneri +
  // altın RÜZGAR GÜLÜ (weather vane) + altın süsler + peri ışıkları!
  void drawCupolaAndVane(int cx, int vaneDir) {
    // Camlı çatı kubbesi (y=7..13)
    px.r(cx - 4, 9, 9, 5, _marble);
    px.r(cx - 3, 10, 7, 3, _glass);
    px.p(cx - 2, 10, _glassHi);
    px.r(cx, 10, 1, 3, _gold);
    px.r(cx - 5, 8, 11, 2, _gold);
    px.r(cx - 4, 7, 9, 1, _goldHi);
    px.r(cx - 2, 6, 5, 1, _gold);
    // Rüzgar gülü direği ve altın ok (y=1..6)
    px.r(cx, 1, 1, 6, _goldHi);
    px.r(cx - 3, 3, 7, 1, _gold);
    px.p(cx + vaneDir * 3, 2, _goldHi);
    px.p(cx + vaneDir * 4, 3, _goldHi);
    px.p(cx + vaneDir * 3, 4, _goldDk);
    // Kuyruk kalp/kanat
    px.p(cx - vaneDir * 3, 2, _rose);
    px.p(cx - vaneDir * 3, 4, _roseDk);
    px.p(cx, 1, _goldHi);
  }

  final (lfDk, lf, _, flA, flB) = _flora(t);

  if (dir == 0) {
    // Ana görkemli mermer cephe + iki yanda kemerli cam sera kanatları (x=2..37)
    px.r(2, 21, 36, 18, _marble);
    px.r(2, 21, 3, 18, _marbleHi);
    px.r(35, 21, 3, 18, _marbleDk);
    px.r(2, 22, 36, 1, _marbleDk); // saçak gölgesi
    px.r(2, 36, 36, 1, _marbleMd); // alt silme
    px.r(12, 22, 2, 17, _marbleMd); // kapı yanı pilasterler
    px.r(26, 22, 2, 17, _marbleMd);
    // Sol ve sağ kemerli cam kanatlar
    for (final bx in const [4, 29]) {
      px.r(bx, 23, 7, 13, _iron);
      px.r(bx + 1, 24, 5, 11, _glass);
      px.p(bx + 1, 24, _glassHi);
      px.r(bx + 3, 24, 1, 11, _gold);
      px.r(bx + 1, 29, 5, 1, _gold);
      // İçeride çiçekler
      px.r(bx + 1, 33, 5, 2, lf);
      px.p(bx + 2, 32, flA);
      px.p(bx + 4, 33, flB);
    }
    // Merkezde kemerli çift altın-cam atölye kapısı
    px.r(14, 24, 12, 15, _goldDk);
    px.r(15, 25, 10, 14, _bark);
    px.r(16, 26, 3, 6, _glass);
    px.r(21, 26, 3, 6, _glass);
    px.r(19, 25, 2, 14, _gold);
    px.r(14, 23, 12, 2, _gold);
    px.r(15, 23, 10, 1, _goldHi);
    _heart3(px, 20, 20, bright: true);
    // Altın fenerler
    _drawLanternBody(px, 11, 26, gold: true);
    _drawLanternBody(px, 26, 26, gold: true);
    // Mermer ve altın kaide
    _stonePlinth(px, 1, 39, 38, 2, t, step: 4);
    px.r(1, 39, 38, 1, _gold);
    // İki katmanlı gül-kiremit & altın kornişli büyük çatı (y=12..21)
    _sideSlopeRoof(px, 1, 38, 12, 21, _tileHi, _tile, _tileDk, _tileEdge, t,
        topInsetL: 5, topInsetR: 5, snowDepthOffset: 3);
    px.r(1, 21, 38, 1, _gold);
    px.r(2, 21, 18, 1, _goldHi);
    drawCupolaAndVane(20, 1);
    px.outline(_k);
    // Gece ışıkları: kubbe + yan camlar + kapı camları + fenerler + peri ışıkları
    if (t.dark) {
      px.lit(17, 10, 7, 3, _glowHi);
      px.lit(20, 10, 1, 3, _gold);
      for (final bx in const [4, 29]) {
        px.lit(bx + 1, 24, 5, 11, const Color(0xDDFFE082));
        px.lit(bx + 3, 24, 1, 11, _goldDk);
        px.lit(bx + 1, 29, 5, 1, _goldDk);
        px.lit(bx + 1, 33, 5, 2, lfDk);
      }
      px.lit(16, 26, 3, 6, _glowHi);
      px.lit(21, 26, 3, 6, _glowHi);
      px.c.glow(20.0, 28.0, 14.0, 9.0, const Color(0xFFFFD070), 0.35, steps: 2);
    }
    _litLantern(px, 11, 26, t);
    _litLantern(px, 26, 26, t);
    for (final (lx, ly, r) in const [
      (4, 22, false),
      (9, 22, true),
      (15, 22, false),
      (25, 22, false),
      (31, 22, true),
      (35, 22, false),
    ]) {
      _fairyLight(px, lx, ly, t, rose: r);
    }
    _gem(px, 20, 1, t, amber: true);
  } else if (dir == 1) {
    // Yan: mermer + kemerli uzun cam cephe + kubbe & sağa dönük rüzgar gülü + sağda ön portiko!
    px.r(2, 21, 34, 18, _marble);
    px.r(2, 21, 3, 18, _marbleHi);
    px.r(33, 21, 3, 18, _marbleDk);
    px.r(2, 22, 34, 1, _marbleDk);
    px.r(2, 36, 34, 1, _marbleMd);
    for (final bx in const [6, 15, 24]) {
      px.r(bx, 23, 7, 12, _iron);
      px.r(bx + 1, 24, 5, 10, _glass);
      px.p(bx + 1, 24, _glassHi);
      px.r(bx + 3, 24, 1, 10, _gold);
      px.r(bx + 1, 32, 5, 2, lf);
      px.p(bx + 2, 31, flA);
    }
    // Sağ ön giriş portikosu + fener
    px.r(35, 24, 3, 15, _gold);
    px.r(36, 25, 2, 14, _bark);
    _drawLanternBody(px, 32, 24, gold: false);
    _stonePlinth(px, 1, 39, 38, 2, t, step: 4);
    px.r(1, 39, 38, 1, _gold);
    _sideSlopeRoof(px, 1, 38, 12, 21, _tileHi, _tile, _tileDk, _tileEdge, t,
        topInsetL: 4, topInsetR: 3, snowDepthOffset: 3);
    px.r(1, 21, 38, 1, _gold);
    drawCupolaAndVane(19, 1);
    px.outline(_k);
    if (t.dark) {
      px.lit(16, 10, 7, 3, _glowHi);
      for (final bx in const [6, 15, 24]) {
        px.lit(bx + 1, 24, 5, 10, const Color(0xDDFFE082));
        px.lit(bx + 3, 24, 1, 10, _goldDk);
      }
    }
    _litLantern(px, 32, 24, t);
    for (final lx in const [5, 13, 21, 29, 35]) {
      _fairyLight(px, lx, 22, t, rose: lx == 13 || lx == 29);
    }
  } else {
    // Arka: simetrik büyük botanik cam apsis + kubbe & rüzgar gülü.
    px.r(2, 21, 36, 18, _marble);
    px.r(2, 21, 3, 18, _marbleHi);
    px.r(35, 21, 3, 18, _marbleDk);
    px.r(2, 22, 36, 1, _marbleDk);
    px.r(2, 36, 36, 1, _marbleMd);
    // Geniş kemerli arka sera vitrayı
    px.r(9, 23, 22, 13, _iron);
    px.r(10, 24, 20, 11, _glass);
    px.r(10, 24, 10, 3, _glassHi);
    for (final mx in const [15, 20, 25]) {
      px.r(mx, 24, 1, 11, _gold);
    }
    px.r(10, 29, 20, 1, _gold);
    px.r(10, 33, 20, 2, lf);
    px.p(13, 32, flA);
    px.p(20, 32, flB);
    px.p(27, 32, flA);
    _stonePlinth(px, 1, 39, 38, 2, t, step: 4);
    px.r(1, 39, 38, 1, _gold);
    _sideSlopeRoof(px, 1, 38, 12, 21, _tileHi, _tile, _tileDk, _tileEdge, t,
        topInsetL: 5, topInsetR: 5, snowDepthOffset: 3);
    px.r(1, 21, 38, 1, _gold);
    drawCupolaAndVane(20, -1);
    px.outline(_k);
    if (t.dark) {
      px.lit(17, 10, 7, 3, _glowHi);
      px.lit(10, 24, 20, 11, const Color(0xDDFFE082));
      for (final mx in const [15, 20, 25]) {
        px.lit(mx, 24, 1, 11, _goldDk);
      }
      px.lit(10, 29, 20, 1, _goldDk);
    }
    for (final lx in const [5, 12, 20, 28, 34]) {
      _fairyLight(px, lx, 22, t, rose: lx == 12 || lx == 28);
    }
  }
}

// ============================================================================
// 3. KUŞ EVİ — birdhouse (14×32, ax=7, ay=31, dirs 0, 1, 2, 2 varyant)
// L1: Direkte kutu → L2: Boyalı dağ evi → L3: Çift delikli dubleks →
// L4: Balkonlu kule → L5: Kubbeli ve mücevherli minik saray
// ============================================================================

PixelCanvas _paintBirdhouse(int variant, int dir, int lv, GardenTime t) {
  final px = GPx.size(14, 32, t.soft);
  final v = variant.isOdd ? 1 : 0;
  // v0: gök mavisi + gül kırmızısı; v1: sıcak sarı + kır yeşili.
  final (wHi, wMd, wDk, rHi, rMd, rDk, rEd) = v == 0
      ? (_skyHi, _sky, _skyDk, _tileHi, _tile, _tileDk, _tileEdge)
      : (
          const Color(0xFFFFEC9E),
          const Color(0xFFF2C85B),
          const Color(0xFFC49432),
          const Color(0xFF72C484),
          const Color(0xFF48945A),
          const Color(0xFF2E6A3E),
          const Color(0xFF1E482A),
        );

  switch (lv) {
    case 1:
      _birdhouseL1(px, dir, wHi, wMd, wDk, rHi, rMd, rDk, t);
    case 2:
      _birdhouseL2(px, dir, wHi, wMd, wDk, rHi, rMd, rDk, rEd, t);
    case 3:
      _birdhouseL3(px, dir, wHi, wMd, wDk, rHi, rMd, rDk, rEd, t);
    case 4:
      _birdhouseL4(px, dir, v, wHi, wMd, wDk, rHi, rMd, rDk, rEd, t);
    default:
      _birdhouseL5(px, dir, v, wHi, wMd, wDk, rHi, rMd, rDk, rEd, t);
  }
  return px.c;
}

void _birdhouseL1(GPx px, int dir, Color wHi, Color wMd, Color wDk, Color rHi,
    Color rMd, Color rDk, GardenTime t) {
  // Eski 10×26 sprite lookBox (14×32) içinde ox=2, oy=6.
  // Direk ve taban
  px.r(6, 18, 2, 13, _wood);
  px.r(6, 18, 1, 13, _woodLt);
  px.r(7, 18, 1, 13, _woodDk);
  px.r(5, 28, 4, 3, _woodDk);
  px.r(5, 28, 2, 3, _wood);
  px.r(4, 30, 6, 1, _woodDp);
  px.r(5, 18, 4, 1, _woodDk);

  // Kutu gövdesi (x=4..9, y=11..17)
  px.r(4, 11, 6, 7, wMd);
  px.r(4, 11, 2, 7, wHi);
  px.r(9, 11, 1, 7, wDk);
  px.r(4, 17, 6, 1, _cream);
  px.r(8, 17, 2, 1, _creamDk);

  if (dir == 0) {
    // Ön: giriş deliği + tünek
    px.r(6, 12, 2, 2, const Color(0xFF24130A));
    px.r(6, 15, 3, 1, _woodHi);
    px.p(8, 15, _woodDk);
    _gableRoof(px, 6.5, 7, 11, 0.8, 3.8, rHi, rMd, rDk, rDk, t,
        snowDepthOffset: 1);
  } else if (dir == 1) {
    // Sağ yan (ön SAĞA bakar): sağa uzanan tünek + yatay eğimli çatı
    px.r(10, 15, 2, 1, _woodHi);
    px.p(11, 15, _woodDk);
    px.p(9, 13, const Color(0xFF24130A));
    _sideSlopeRoof(px, 3, 10, 7, 11, rHi, rMd, rDk, rDk, t,
        topInsetL: 1, topInsetR: 0, snowDepthOffset: 1);
  } else {
    // Arka: deliksiz kapalı arka duvar + direk kelepçesi
    px.r(6, 15, 2, 2, _woodDk);
    _gableRoof(px, 6.5, 7, 11, 0.8, 3.8, rHi, rMd, rDk, rDk, t,
        snowDepthOffset: 1);
  }
  if (t.winter) px.r(4, 29, 3, 1, _snow);
  if (t.christmas) {
    px.r(5, 11, 4, 1, _pine);
    px.p(6, 11, _red);
  }
  px.outline(_k);
}

void _birdhouseL2(GPx px, int dir, Color wHi, Color wMd, Color wDk, Color rHi,
    Color rMd, Color rDk, Color rEd, GardenTime t) {
  // Boyalı dağ evi (chalet): krem direk + taş kaide + geniş saçak + çiçekli tünek.
  px.r(6, 17, 2, 12, _cream);
  px.r(6, 17, 1, 12, _creamHi);
  px.r(7, 17, 1, 12, _creamDk);
  px.p(5, 18, _brass);
  px.p(8, 18, _brassDk);
  _stonePlinth(px, 3, 29, 8, 2, t, step: 3);

  // Daha geniş dağ evi gövdesi (x=3..10, y=10..17)
  px.r(3, 10, 8, 7, wMd);
  px.r(3, 10, 2, 7, wHi);
  px.r(10, 10, 1, 7, wDk);
  px.r(3, 16, 8, 1, _creamHi);
  px.r(9, 16, 2, 1, _creamDk);

  final (_, lf, _, flA, _) = _flora(t);
  if (dir == 0) {
    px.r(5, 11, 4, 3, _cream);
    px.r(6, 12, 2, 2, const Color(0xFF24130A));
    px.r(5, 15, 4, 1, _brassHi);
    px.p(4, 16, lf);
    px.p(5, 15, flA);
    px.p(9, 16, lf);
    // Küçük baca
    px.r(9, 5, 2, 4, _brick);
    _gableRoof(px, 6.5, 5, 10, 1.0, 4.8, rHi, rMd, rDk, rEd, t,
        snowDepthOffset: 1);
    px.r(2, 10, 10, 1, _creamHi);
  } else if (dir == 1) {
    // Yan: minik yan pencere + sağa uzanan tünek & saçak
    px.r(5, 12, 3, 3, _cream);
    px.r(6, 13, 1, 1, _glass);
    px.r(11, 15, 2, 1, _brassHi);
    px.p(10, 16, flA);
    px.r(4, 5, 2, 4, _brick);
    _sideSlopeRoof(px, 2, 11, 5, 10, rHi, rMd, rDk, rEd, t,
        topInsetL: 1, topInsetR: 0, snowDepthOffset: 1);
    px.r(2, 10, 10, 1, _creamHi);
  } else {
    // Arka: çapraz dağ evi çıtaları
    px.line(4, 11, 9, 15, _creamDk);
    px.line(9, 11, 4, 15, _creamDk);
    px.r(3, 5, 2, 4, _brick);
    _gableRoof(px, 6.5, 5, 10, 1.0, 4.8, rHi, rMd, rDk, rEd, t,
        snowDepthOffset: 1);
    px.r(2, 10, 10, 1, _creamHi);
  }
  px.outline(_k);
  if (dir == 1 && t.dark) px.lit(6, 13, 1, 1, _glowCore);
}

void _birdhouseL3(GPx px, int dir, Color wHi, Color wMd, Color wDk, Color rHi,
    Color rMd, Color rDk, Color rEd, GardenTime t) {
  // Çift delikli dubleks kuş evi (iki kat/çift yuva + sarmaşıklı direk + taş kaide).
  final (_, lf, lfHi, flA, flB) = _flora(t);
  px.r(5, 18, 4, 11, _cream);
  px.r(5, 18, 1, 11, _creamHi);
  px.r(8, 18, 1, 11, _creamDk);
  // Direğe dolanan sarmaşık
  for (final (vx, vy) in const [(5, 26), (6, 24), (8, 22), (7, 20)]) {
    px.p(vx, vy, lf);
    px.p(vx, vy - 1, vx == 6 ? flA : lfHi);
  }
  _stonePlinth(px, 2, 29, 10, 2, t, step: 3);

  // Geniş dubleks gövde (x=2..11, y=9..18)
  px.r(2, 9, 10, 9, wMd);
  px.r(2, 9, 2, 9, wHi);
  px.r(10, 9, 2, 9, wDk);
  px.r(2, 13, 10, 1, _cream); // kat ayrım silmesi
  px.r(2, 17, 10, 1, _creamHi);

  if (dir == 0) {
    // İki ayrı giriş deliği (üst merkez + alt iki yuva!)
    px.r(6, 10, 2, 2, const Color(0xFF24130A));
    px.r(6, 12, 2, 1, _brassHi);
    px.r(3, 14, 2, 2, const Color(0xFF24130A));
    px.r(9, 14, 2, 2, const Color(0xFF24130A));
    px.r(3, 16, 3, 1, _woodHi);
    px.r(8, 16, 3, 1, _woodHi);
    _gableRoof(px, 6.5, 3, 9, 1.0, 5.5, rHi, rMd, rDk, rEd, t,
        snowDepthOffset: 2);
    px.r(6, 2, 2, 2, _brassHi);
  } else if (dir == 1) {
    // Yan: iki katlı pencere + sağa çıkan çift tünek (üst & alt)!
    px.r(5, 10, 3, 2, _glass);
    px.r(5, 14, 3, 2, _glass);
    px.r(11, 12, 2, 1, _brassHi);
    px.r(11, 16, 2, 1, _woodHi);
    px.p(11, 10, const Color(0xFF24130A));
    px.p(11, 14, const Color(0xFF24130A));
    _sideSlopeRoof(px, 1, 12, 3, 9, rHi, rMd, rDk, rEd, t,
        topInsetL: 2, topInsetR: 1, snowDepthOffset: 2);
  } else {
    // Arka: iki katlı ahşap çerçeve + küçük pencere
    px.r(6, 9, 2, 9, _creamDk);
    px.r(5, 10, 4, 2, _glass);
    px.p(3, 28, flB);
    px.p(10, 28, flA);
    _gableRoof(px, 6.5, 3, 9, 1.0, 5.5, rHi, rMd, rDk, rEd, t,
        snowDepthOffset: 2);
    px.r(6, 2, 2, 2, _brassHi);
  }
  px.outline(_k);
  if (t.dark && dir != 0) {
    px.lit(5, 10, 3, 2, _glowHi);
    if (dir == 1) px.lit(5, 14, 3, 2, _glowHi);
  }
}

void _birdhouseL4(GPx px, int dir, int v, Color wHi, Color wMd, Color wDk,
    Color rHi, Color rMd, Color rDk, Color rEd, GardenTime t) {
  // Balkonlu kule: mermer sütun + sarılı sarmaşık + çevresel balkon korkuluğu +
  // simetrik ferforje dirsekler + sivri kule çatısı.
  final (lfDk, lf, _, flA, flB) = _flora(t);
  // Mermer sütun + simetrik ferforje kıvrık dirsekler
  px.r(5, 19, 4, 10, _marble);
  px.r(5, 19, 1, 10, _marbleHi);
  px.r(8, 19, 1, 10, _marbleDk);
  px.r(3, 19, 2, 1, _ironHi);
  px.p(4, 20, _iron);
  px.r(9, 19, 2, 1, _iron);
  px.p(9, 20, _ironDk);
  _stonePlinth(px, 2, 29, 10, 2, t, step: 3);
  // Kesintisiz sarmal sarmaşık sütunda
  px.line(5, 28, 8, 25, lfDk);
  px.line(8, 25, 5, 22, lf);
  px.p(6, 26, v == 0 ? flA : flB);
  px.p(7, 23, v == 0 ? flB : flA);

  // Uzun iki katlı kule gövdesi (x=3..10, y=7..19)
  px.r(3, 7, 8, 12, wMd);
  px.r(3, 7, 2, 12, wHi);
  px.r(10, 7, 1, 12, wDk);

  // Çevresel balkon (y=13..15)
  final balX0 = dir == 1 ? 2 : 1;
  final balW = dir == 1 ? 11 : 12;
  px.r(balX0, 15, balW, 1, _marbleHi);
  px.r(balX0, 13, balW, 1, _ironHi);
  for (var x = balX0; x < balX0 + balW; x += 2) {
    px.p(x, 14, _iron);
  }

  if (dir == 0) {
    px.r(6, 9, 2, 3, const Color(0xFF24130A));
    px.r(6, 16, 2, 2, const Color(0xFF24130A));
    // Üst balkon girişi yanında sıcak minik aplik feneri
    px.p(4, 10, _gold);
    px.p(9, 10, _gold);
  } else if (dir == 1) {
    // Yan: ışıklı yan pencere + sağa taşan balkon + altın tünek
    px.r(5, 9, 3, 3, _glass);
    px.r(5, 16, 3, 2, _glass);
    px.r(11, 16, 2, 1, _gold);
    px.p(11, 11, _gold);
  } else {
    // Arka: uzun kemerli vitray pencere
    px.r(6, 9, 2, 4, _glass);
    px.r(6, 16, 2, 2, _marbleDk);
  }

  // Sivri kule çatısı + ferforje alem (y=2..7)
  _gableRoof(px, 6.5, 2, 7, 0.5, 5.2, rHi, rMd, rDk, rEd, t,
      snowDepthOffset: 1);
  px.r(6, 1, 2, 2, _goldHi);

  px.outline(_k);
  if (t.dark) {
    if (dir == 0) {
      px.lit(4, 10, 1, 1, _glowCore);
      px.lit(9, 10, 1, 1, _glowCore);
    } else if (dir == 1) {
      px.lit(5, 9, 3, 3, _glowHi);
      px.lit(11, 11, 1, 1, _glowCore);
    } else {
      px.lit(6, 9, 2, 4, _glowHi);
    }
  }
}

void _birdhouseL5(GPx px, int dir, int v, Color wHi, Color wMd, Color wDk,
    Color rHi, Color rMd, Color rDk, Color rEd, GardenTime t) {
  // Minik Saray: yivli mermer-altın sütun + altın kemerli saray gövdesi +
  // soğan biçimli KUBBE + köşe kulecikleri + tepede parlayan MÜCEVHER + peri ışıkları!
  final (_, lf, _, flA, flB) = _flora(t);
  // Mermer + altın kaide ve sütun
  px.r(5, 20, 4, 9, _marble);
  px.r(5, 20, 1, 9, _marbleHi);
  px.r(8, 20, 1, 9, _marbleDk);
  px.r(3, 19, 8, 1, _gold);
  px.r(4, 20, 6, 1, _goldDk);
  _stonePlinth(px, 1, 29, 12, 2, t, step: 3);
  px.r(1, 29, 12, 1, _gold);
  px.p(2, 28, lf);
  px.p(3, 28, v == 0 ? flA : flB);
  px.p(11, 28, lf);
  px.p(10, 28, v == 0 ? flB : flA);

  // Saray gövdesi (x=2..11, y=9..19) + zarif yan altın sütunlar
  px.r(2, 10, 10, 9, wMd);
  px.r(2, 10, 2, 9, wHi);
  px.r(10, 10, 2, 9, wDk);
  px.r(1, 11, 1, 8, _goldHi);
  px.r(12, 11, 1, 8, _goldDk);
  px.r(1, 14, 12, 1, _gold);
  px.r(2, 18, 10, 1, _gold);
  // Köşe altın minik kulecik uçları
  px.p(1, 9, _goldHi);
  px.p(1, 10, _gold);
  px.p(12, 9, _gold);
  px.p(12, 10, _goldDk);

  if (dir == 0) {
    // Ön: altın kemerli kraliyet girişi + üstte ışıltılı pencere kemeri
    px.r(5, 10, 4, 4, _gold);
    px.r(6, 11, 2, 3, const Color(0xFF24130A));
    px.r(5, 15, 4, 3, _goldDk);
    px.r(6, 15, 2, 2, const Color(0xFF24130A));
    px.r(5, 17, 4, 1, _goldHi);
  } else if (dir == 1) {
    // Yan: kemerli parlayan saray pencereleri + sağda altın balkon & tünek
    px.r(4, 11, 4, 3, _glass);
    px.r(4, 15, 4, 3, _glass);
    px.r(12, 14, 1, 1, _goldHi);
    px.r(12, 17, 1, 1, _goldHi);
  } else {
    // Arka: büyük vitray pencere
    px.r(5, 11, 4, 6, _glass);
    px.r(6, 11, 2, 6, _glassHi);
    px.r(6, 14, 2, 1, _gold);
  }

  // Soğan biçimli saray KUBBESİ (y=3..9) — dar tepeden şişip belde toplanır!
  px.r(6, 3, 2, 1, rHi);
  px.r(4, 4, 6, 1, rMd);
  px.r(4, 4, 2, 1, rHi);
  px.r(3, 5, 8, 2, rMd);
  px.r(3, 5, 3, 2, rHi);
  px.r(9, 5, 2, 2, rDk);
  px.r(2, 7, 10, 2, rMd);
  px.r(2, 7, 3, 2, rHi);
  px.r(9, 7, 3, 2, rDk);
  px.r(3, 9, 8, 1, _gold);
  // Altın kubbe kaburgası
  px.r(6, 3, 2, 6, _gold);
  px.r(6, 3, 1, 6, _goldHi);
  if (t.winter) {
    _snowCap(px, 4, 4, 6);
    _snowCap(px, 3, 6, 5);
  }
  // Tepe mücevher kaidesi (y=1..2)
  px.r(6, 2, 2, 1, _goldHi);
  px.r(6, 1, 2, 1, v == 0 ? _gemDay : _emeraldDay);

  px.outline(_k);
  // Parlayan mücevher + gece sıcak giriş parıltısı + peri ışıkları
  _gem(px, 6, 1, t, emerald: v == 1);
  if (t.dark) {
    if (dir == 0) {
      px.lit(5, 10, 4, 1, _glowHi);
      px.lit(5, 14, 4, 1, _glow);
    } else if (dir == 1) {
      px.lit(4, 11, 4, 3, _glowHi);
      px.lit(4, 15, 4, 3, _glowHi);
    } else {
      px.lit(5, 11, 4, 6, _glowHi);
      px.lit(6, 14, 2, 1, _goldDk);
    }
  }
  for (final (lx, ly, r) in const [
    (2, 14, true),
    (6, 9, false),
    (11, 14, true),
    (1, 9, false),
    (12, 9, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: r);
  }
}

// ============================================================================
// 4. POSTA KUTUSU — mailbox (13×22, ax=6, ay=21, dirs 0, 1, 2)
// L1: Teneke kutu → L2: Bayraklı boyalı → L3: Tuğla sütunlu →
// L4: Ferforje süslü → L5: Aşk mektuplu altın kalp posta kutusu
// ============================================================================

PixelCanvas _paintMailbox(int dir, int lv, GardenTime t) {
  final px = GPx.size(13, 22, t.soft);
  switch (lv) {
    case 1:
      _mailboxL1(px, dir, t);
    case 2:
      _mailboxL2(px, dir, t);
    case 3:
      _mailboxL3(px, dir, t);
    case 4:
      _mailboxL4(px, dir, t);
    default:
      _mailboxL5(px, dir, t);
  }
  return px.c;
}

void _mailboxL1(GPx px, int dir, GardenTime t) {
  // Eski 9×16 sprite lookBox (13×22) içinde ox=2, oy=6.
  // Ahşap direk
  px.r(6, 15, 2, 6, _wood);
  px.r(6, 15, 1, 6, _woodLt);
  px.r(7, 15, 1, 6, _woodDk);
  px.r(5, 20, 4, 1, _woodDk);
  px.r(4, 15, 6, 1, _woodDk);
  px.r(4, 15, 3, 1, _woodLt);

  if (dir == 0) {
    // Ön: klasik kırmızı teneke kutu (bugünkü sprite'a yakın)
    px.r(4, 10, 5, 1, _redHi);
    px.r(3, 11, 7, 4, _red);
    px.r(3, 11, 6, 1, _redHi);
    px.r(3, 14, 7, 1, _redDk);
    px.r(9, 11, 1, 4, _redDp);
    px.r(3, 11, 2, 4, _redDp);
    px.p(3, 12, _white); // taşan mektup
    px.p(4, 12, _creamMid);
    px.p(4, 13, _ironHi);
    // Kalkık bayrak
    px.r(7, 7, 1, 5, _ironHi);
    px.r(8, 7, 2, 2, _gold);
    px.p(8, 7, _goldHi);
    if (t.winter) _snowCap(px, 3, 10, 5);
  } else if (dir == 1) {
    // Sağ yan (ön SAĞA bakar): uzun yatay kutu, SAĞDA kapak & mektup, YANDA BAYRAK!
    px.r(3, 10, 7, 1, _redHi);
    px.r(2, 11, 9, 4, _red);
    px.r(2, 11, 7, 1, _redHi);
    px.r(2, 14, 9, 1, _redDk);
    // Sağ ön kapak & taşan beyaz mektup
    px.r(10, 11, 1, 4, _redDp);
    px.p(11, 12, _white);
    px.p(11, 13, _creamMid);
    // Yan yüzde açıkça görünen kalkık bayrak!
    px.r(6, 7, 1, 6, _ironHi);
    px.p(6, 12, _ironDk);
    px.r(7, 7, 3, 2, _gold);
    px.p(7, 7, _goldHi);
    px.p(9, 8, _goldDk);
    if (t.winter) _snowCap(px, 2, 10, 7);
  } else {
    // Arka: kapalı yuvarlak arka yüz, sol yanda bayrak ucu
    px.r(3, 7, 2, 2, _goldDk);
    px.r(5, 7, 1, 5, _iron);
    px.r(4, 10, 5, 1, _redHi);
    px.r(3, 11, 7, 4, _red);
    px.r(3, 11, 3, 4, _redHi);
    px.r(8, 11, 2, 4, _redDk);
    px.r(3, 14, 7, 1, _redDp);
    px.p(5, 12, _redDp);
    px.p(7, 12, _redDp);
    if (t.winter) _snowCap(px, 3, 10, 7);
  }
  if (t.christmas) {
    px.r(5, 16, 3, 2, _pine);
    px.p(6, 16, _red);
  }
  px.outline(_k);
}

void _mailboxL2(GPx px, int dir, GardenTime t) {
  // Boyalı kır evi tipi posta kutusu (krem direk + taş temel + mavi-krem kutu + kırmızı bayrak).
  px.r(5, 14, 3, 5, _cream);
  px.r(5, 14, 1, 5, _creamHi);
  px.r(7, 14, 1, 5, _creamDk);
  px.p(4, 15, _creamMid);
  px.p(8, 15, _creamDk);
  _stonePlinth(px, 3, 19, 7, 2, t, step: 3);

  if (dir == 0) {
    // Ön: üçgen çatılı gök mavisi kutu + ön kapak + mektup + sağda kırmızı bayrak
    px.r(2, 9, 8, 5, _sky);
    px.r(2, 9, 2, 5, _skyHi);
    px.r(9, 9, 1, 5, _skyDk);
    px.r(2, 9, 8, 1, _skyDk); // saçak altı net ayırım
    px.r(3, 10, 6, 3, _skyDp);
    px.r(4, 10, 4, 2, _white); // net beyaz mektup
    px.p(6, 11, _red); // küçük pul
    px.p(6, 12, _brassHi);
    // Üçgen krem çatı
    px.r(4, 7, 4, 1, _creamHi);
    px.r(3, 8, 6, 1, _cream);
    // Sağda kalkık kırmızı bayrak
    px.r(10, 5, 1, 7, _brassHi);
    px.r(11, 5, 1, 3, _red);
    px.p(11, 5, _redHi);
    if (t.winter) _snowCap(px, 3, 7, 6);
  } else if (dir == 1) {
    // Yan: uzun boyalı kutu + önde (SAĞDA) mektup + yanda belirgin kırmızı BAYRAK!
    px.r(2, 9, 9, 5, _sky);
    px.r(2, 9, 3, 5, _skyHi);
    px.r(9, 9, 2, 5, _skyDk);
    px.r(2, 7, 9, 2, _cream);
    px.r(2, 7, 6, 1, _creamHi);
    px.r(10, 10, 1, 3, _creamDk);
    px.r(11, 10, 1, 2, _white); // sağdan taşan mektup
    // Yan yüzde canlı kırmızı bayrak
    px.r(6, 4, 1, 8, _brassHi);
    px.p(6, 11, _brassDk);
    px.r(7, 4, 3, 3, _red);
    px.r(7, 4, 2, 1, _redHi);
    px.p(9, 6, _redDk);
    if (t.winter) _snowCap(px, 2, 7, 9);
  } else {
    // Arka: kapalı boyalı arka yüz, sol yanda bayrak
    px.r(1, 5, 1, 3, _redDk);
    px.r(2, 5, 1, 7, _brass);
    px.r(3, 9, 8, 5, _sky);
    px.r(3, 9, 2, 5, _skyHi);
    px.r(9, 9, 2, 5, _skyDk);
    px.r(5, 7, 4, 1, _creamHi);
    px.r(4, 8, 6, 1, _cream);
    px.r(3, 9, 8, 1, _creamMid);
    if (t.winter) _snowCap(px, 4, 7, 6);
  }
  px.outline(_k);
}

void _mailboxL3(GPx px, int dir, GardenTime t) {
  // Tuğla sütunlu posta kutusu: kalın taş+tuğla gövde, bronz kutu, taş şapka!
  final (sHi, sLt, sMd, sDk, _) = _stone(t);
  final (_, lf, _, flA, _) = _flora(t);
  _brickWall(px, 3, 7, 7, 12);
  _stonePlinth(px, 2, 19, 9, 2, t, step: 3);
  // Taş şapka (y=4..6)
  px.r(4, 4, 5, 1, sHi);
  px.r(2, 5, 9, 2, sLt);
  px.r(7, 5, 4, 2, sDk);
  if (t.winter) _snowCap(px, 3, 4, 7);

  if (dir == 0) {
    // Ön: tuğla içine gömülü kemerli bronz kutu + mektup + sağ bayrak
    px.r(4, 8, 5, 5, _barkDk);
    px.r(5, 8, 3, 1, _brass);
    px.r(5, 9, 3, 3, _iron);
    px.r(5, 10, 3, 1, _white);
    px.p(6, 11, _brassHi);
    // Sağda kalkık pirinç-kırmızı bayrak
    px.r(10, 5, 1, 6, _brassHi);
    px.r(11, 5, 1, 3, _red);
    px.p(2, 18, lf);
    px.p(3, 18, flA);
  } else if (dir == 1) {
    // Yan: tuğla sütun profili + SAĞDA taşan bronz kapak & mektup + YANDA BAYRAK!
    px.r(9, 8, 2, 5, _iron);
    px.r(10, 8, 1, 5, _brass);
    px.r(11, 9, 1, 2, _white);
    // Yan duvarda net bayrak
    px.r(6, 3, 1, 8, _brassHi);
    px.p(6, 10, _ironDk);
    px.r(7, 3, 3, 3, _red);
    px.p(7, 3, _redHi);
    px.p(9, 5, _redDk);
  } else {
    // Arka: düz tuğla arka sütun + tırmanan sarmaşık + solda bayrak
    px.r(1, 5, 1, 3, _redDk);
    px.r(2, 5, 1, 6, _brass);
    for (final (vx, vy) in const [(5, 17), (6, 15), (7, 13), (6, 11)]) {
      px.p(vx, vy, lf);
      if (vy == 13) px.p(vx + 1, vy, flA);
    }
    px.p(3, 6, sMd);
  }
  px.outline(_k);
}

void _mailboxL4(GPx px, int dir, GardenTime t) {
  // Ferforje süslü Viktorya posta kutusu: kıvrımlı demir kaide + yakut-demir kutu +
  // tepede yanan minik fener + güller!
  final (_, lf, _, flA, _) = _flora(t);
  // Mermer kaide + ferforje direk ve kıvrıklar
  _stonePlinth(px, 2, 19, 9, 2, t, step: 3);
  px.r(5, 12, 3, 7, _iron);
  px.r(5, 12, 1, 7, _ironHi);
  px.p(3, 14, _ironHi);
  px.p(4, 13, _iron);
  px.p(9, 14, _iron);
  px.p(8, 13, _ironDk);
  px.p(4, 17, lf);
  px.p(3, 16, flA);
  px.p(8, 17, lf);
  px.p(9, 16, flA);

  // Tepedeki minik fener (y=2..5)
  _drawLanternBody(px, 5, 2, gold: false);

  if (dir == 0) {
    // Ön: kemerli demir-yakut kutu + mühürlü mektup + sağ bayrak
    px.r(2, 6, 9, 6, _iron);
    px.r(2, 6, 2, 6, _ironHi);
    px.r(3, 6, 7, 1, _brassHi);
    px.r(3, 7, 7, 4, _plum);
    px.r(4, 8, 5, 2, _white); // zarf
    px.p(6, 9, _red); // kırmızı mühür
    px.r(11, 5, 1, 6, _brassHi);
    px.p(11, 5, _rose);
  } else if (dir == 1) {
    // Yan: ferforje gövde + SAĞDA zarf & kapak + YANDA kıvrımlı BAYRAK!
    px.r(2, 6, 9, 6, _iron);
    px.r(2, 6, 3, 6, _ironHi);
    px.r(3, 7, 6, 4, _plum);
    px.r(10, 7, 1, 4, _brass);
    px.r(11, 8, 1, 2, _white);
    px.p(11, 9, _red);
    // Yan yüzde ferforje bayrak
    px.r(6, 3, 1, 7, _brassHi);
    px.r(7, 3, 3, 2, _rose);
    px.p(7, 3, _roseHi);
    px.p(9, 4, _red);
  } else {
    // Arka: kapalı ferforje arka yüz + altın rozet
    px.r(1, 5, 1, 6, _brass);
    px.r(2, 6, 9, 6, _iron);
    px.r(2, 6, 2, 6, _ironHi);
    px.r(3, 7, 7, 4, _plumDk);
    px.r(5, 8, 3, 2, _brass);
    px.p(6, 8, _brassHi);
  }
  if (t.winter) _snowCap(px, 3, 6, 7);
  px.outline(_k);
  _litLantern(px, 5, 2, t, rose: true);
}

void _mailboxL5(GPx px, int dir, GardenTime t) {
  // Kalp biçimli altın posta kutusu + taşan aşk mektubu (kırmızı kalp mühürlü) +
  // belirgin KALP silueti + parlayan yakut taş + peri ışıkları!
  final (_, lf, _, flA, _) = _flora(t);
  // Mermer + altın sütun ve kaide
  _stonePlinth(px, 1, 19, 11, 2, t, step: 3);
  px.r(1, 19, 11, 1, _gold);
  px.r(5, 13, 3, 6, _marble);
  px.r(5, 13, 1, 6, _marbleHi);
  px.r(4, 13, 5, 1, _gold);
  px.p(3, 14, _goldHi);
  px.p(9, 14, _goldDk);
  px.p(2, 18, lf);
  px.p(3, 18, flA);
  px.p(10, 18, lf);
  px.p(9, 18, flA);

  if (dir == 0) {
    // Ön: KESKİN, BELİRGİN KALP BİÇİMLİ ALTIN KUTU (üstte derin V çentiği!)
    // İki kalp lobu (x=2..4 ve x=8..10, y=3..4; ortada x=6, y=3..4 boş!)
    px.r(2, 3, 3, 1, _goldHi);
    px.r(8, 3, 3, 1, _gold);
    px.r(1, 4, 4, 2, _gold);
    px.r(1, 4, 3, 1, _goldHi);
    px.r(8, 4, 4, 2, _gold);
    px.r(10, 4, 2, 2, _goldDk);
    // Kalp çentiği (x=5..7, y=5) + orta geniş gövde
    px.r(1, 6, 11, 2, _gold);
    px.r(1, 6, 3, 2, _goldLt);
    px.r(9, 6, 3, 2, _goldDk);
    px.r(2, 8, 9, 2, _gold);
    px.r(2, 8, 2, 2, _goldLt);
    px.r(9, 8, 2, 2, _goldDk);
    px.r(3, 10, 7, 1, _gold);
    px.r(4, 11, 5, 1, _goldDk);
    px.r(5, 12, 3, 1, _goldDp);
    // Yakut iç yuva ve taşan beyaz AŞK MEKTUBU (kırmızı mühürlü!)
    px.r(3, 6, 7, 4, _roseDk);
    px.r(4, 5, 5, 4, _white); // zarf üstten de hafif taşar
    px.r(4, 5, 5, 1, _creamHi);
    px.p(6, 7, _red); // kalp mühür!
    px.p(5, 6, _creamMid);
    px.p(7, 6, _creamMid);
    // Kalp çentiği üzerinde parlayan minik yakut taç
    px.p(6, 2, _gemDay);
    if (t.winter) {
      _snowCap(px, 2, 3, 3);
      _snowCap(px, 8, 3, 3);
    }
  } else if (dir == 1) {
    // Yan: derin altın kalp-sırtlı kutu + SAĞDA taşan aşk mektubu + YANDA KALP BAYRAK!
    px.r(2, 4, 8, 1, _goldHi);
    px.r(1, 5, 10, 4, _gold);
    px.r(1, 5, 4, 2, _goldHi);
    px.r(8, 5, 3, 4, _goldDk);
    px.r(2, 9, 8, 2, _gold);
    px.r(4, 11, 5, 2, _goldDk);
    px.r(3, 6, 6, 3, _rose);
    // Sağdan belirgin taşan beyaz aşk mektubu + kırmızı mühür
    px.r(10, 6, 2, 3, _white);
    px.p(11, 7, _red);
    // Yan yüzde altın saplı pembe bayrak
    px.r(6, 2, 1, 7, _goldHi);
    px.r(7, 2, 3, 2, _rose);
    px.p(7, 2, _roseHi);
    px.p(9, 3, _red);
    if (t.winter) _snowCap(px, 2, 4, 6);
  } else {
    // Arka: belirgin kapalı altın KALP arka yüz + yakut kalp mühür
    px.r(2, 3, 3, 1, _goldHi);
    px.r(8, 3, 3, 1, _gold);
    px.r(1, 4, 4, 2, _gold);
    px.r(1, 4, 3, 1, _goldHi);
    px.r(8, 4, 4, 2, _gold);
    px.r(10, 4, 2, 2, _goldDk);
    px.r(1, 6, 11, 2, _gold);
    px.r(2, 8, 9, 2, _gold);
    px.r(3, 10, 7, 1, _goldDk);
    px.r(4, 11, 5, 1, _goldDk);
    px.r(5, 12, 3, 1, _goldDp);
    _heart3(px, 6, 6, bright: true);
    px.p(6, 2, _gemDay);
    if (t.winter) {
      _snowCap(px, 2, 3, 3);
      _snowCap(px, 8, 3, 3);
    }
  }
  px.outline(_k);
  if (dir != 1) _gem(px, 6, 2, t);
  _fairyLight(px, 2, 8, t, rose: true);
  _fairyLight(px, 10, 8, t, rose: true);
  if (t.dark && dir == 0) {
    px.lit(6, 7, 1, 1, _gemLit);
  }
}

// ============================================================================
// 5. ARI KUTUSU — apiary (18×24, ax=9, ay=23, dirs 0, 1, 2)
// L1: Tek kovan kutusu → L2: İki katlı kutu → L3: Üç katlı + üçgen çatı →
// L4: Çiçek çatılı arı evi → L5: Altın bal sarayı (gece parlayan bal kavanozları)
// ============================================================================

PixelCanvas _paintApiary(int dir, int lv, GardenTime t) {
  final px = GPx.size(18, 24, t.soft);
  switch (lv) {
    case 1:
      _apiaryL1(px, dir, t);
    case 2:
      _apiaryL2(px, dir, t);
    case 3:
      _apiaryL3(px, dir, t);
    case 4:
      _apiaryL4(px, dir, t);
    default:
      _apiaryL5(px, dir, t);
  }
  return px.c;
}

void _drawHoneyJar(GPx px, int x, int y, {bool lit = false, GardenTime? t}) {
  if (lit && t != null && t.dark) {
    px.lit(x - 1, y, 5, 3, _glowHalo);
    px.lit(x, y + 1, 3, 2, _amberLit);
    px.lit(x + 1, y + 1, 1, 1, _amberCore);
    return;
  }
  px.r(x, y, 3, 1, _woodLt); // kapak
  px.r(x, y + 1, 3, 2, _honey);
  px.p(x, y + 1, _honeyHi);
  px.p(x + 2, y + 2, _honeyDk);
}

void _apiaryL1(GPx px, int dir, GardenTime t) {
  // Tek katlı Langstroth kovan kutusu (eski 12×16 içinde ox=3, oy=8).
  // Ahşap ayaklar
  px.r(5, 20, 2, 3, _wood);
  px.r(5, 20, 1, 3, _woodLt);
  px.r(11, 20, 2, 3, _wood);
  px.r(12, 20, 1, 3, _woodDk);
  px.r(5, 20, 8, 1, _woodDk);

  // Tek krem kovan kutusu (x=5..12, y=15..19)
  px.r(5, 15, 8, 5, _cream);
  px.r(5, 15, 2, 5, _creamHi);
  px.r(11, 15, 2, 5, _creamMid);
  px.r(12, 15, 1, 5, _creamDk);

  if (dir == 0) {
    px.r(8, 16, 2, 1, _creamDk);
    px.r(7, 18, 4, 1, t.winter ? _creamMid : const Color(0xFF24130A));
    px.r(5, 19, 8, 1, _wood);
    px.r(10, 19, 3, 1, _woodDk);
    if (!t.winter) {
      px.p(7, 19, _goldHi);
      px.p(8, 19, _k);
    }
  } else if (dir == 1) {
    // Yan: tutamak oyuğu + SAĞA uzanan uçuş tahtası + arı!
    px.r(8, 16, 2, 1, _creamDk);
    px.r(13, 19, 2, 1, _woodLt);
    px.p(12, 18, t.winter ? _creamMid : const Color(0xFF24130A));
    if (!t.winter) {
      px.p(13, 18, _goldHi);
      px.p(14, 18, _k);
    }
  } else {
    // Arka: girişsiz kapalı kutu
    px.r(8, 16, 2, 1, _creamDk);
  }

  // Sedir kapak çatısı (y=12..14)
  px.r(5, 12, 8, 1, _shingleHi);
  px.r(4, 13, 10, 2, _shingle);
  px.r(4, 13, 4, 1, _shingleHi);
  px.r(10, 13, 4, 2, _shingleDk);
  px.r(4, 14, 10, 1, _shingleEdge);
  if (t.winter) {
    _snowCap(px, 5, 11, 8);
    _snowCap(px, 4, 12, 10);
  }
  if (t.christmas) {
    px.r(7, 14, 4, 1, _pine);
    px.p(8, 14, _red);
  }
  px.outline(_k);
}

void _apiaryL2(GPx px, int dir, GardenTime t) {
  // İki üst üste kovan kutusu + taş ayaklar + pirinç mandallar + yan bal kavanozu!
  _stonePlinth(px, 4, 20, 10, 3, t, step: 4);
  // Alt krem kuluçka kutusu (y=16..19)
  px.r(4, 16, 10, 4, _cream);
  px.r(4, 16, 2, 4, _creamHi);
  px.r(12, 16, 2, 4, _creamDk);
  // Üst bal sarısı ballık kutusu (y=12..15)
  px.r(4, 12, 10, 4, const Color(0xFFFFE6A8));
  px.r(4, 12, 2, 4, const Color(0xFFFFF4CC));
  px.r(12, 12, 2, 4, const Color(0xFFE0BA68));
  px.r(4, 15, 10, 1, _woodDk); // kat ayrımı

  if (dir == 0) {
    px.r(8, 13, 2, 1, _brass);
    px.r(7, 18, 4, 1, t.winter ? _creamMid : const Color(0xFF24130A));
    px.r(4, 19, 10, 1, _wood);
    if (!t.winter) {
      px.p(6, 19, _goldHi);
      px.p(7, 19, _k);
      px.p(11, 19, _goldHi);
    }
    _drawHoneyJar(px, 14, 19);
  } else if (dir == 1) {
    px.p(6, 15, _brassHi);
    px.p(11, 15, _brass);
    px.r(14, 19, 2, 1, _woodLt);
    px.p(13, 18, t.winter ? _creamMid : const Color(0xFF24130A));
    if (!t.winter) {
      px.p(14, 18, _goldHi);
      px.p(15, 18, _k);
    }
  } else {
    px.p(5, 15, _brass);
    px.p(12, 15, _brassDk);
  }

  // Overhanging bakır-sedir çatı (y=9..11)
  px.r(4, 9, 10, 1, _shingleHi);
  px.r(3, 10, 12, 2, _shingle);
  px.r(3, 10, 5, 1, _shingleHi);
  px.r(10, 10, 5, 2, _shingleDk);
  px.r(3, 11, 12, 1, _brass);
  if (t.winter) _snowCap(px, 3, 9, 12);
  px.outline(_k);
}

void _apiaryL3(GPx px, int dir, GardenTime t) {
  // Üç üst üste renkli kovan kutusu + üçgen kiremit çatı + taş kaide!
  _stonePlinth(px, 3, 20, 12, 3, t, step: 4);
  // 3 ayrı kat: alt krem (17..19), orta bal (14..16), üst adaçayı (11..13)
  px.r(4, 17, 10, 3, _cream);
  px.r(4, 17, 2, 3, _creamHi);
  px.r(12, 17, 2, 3, _creamDk);

  px.r(4, 14, 10, 3, const Color(0xFFFFE090));
  px.r(4, 14, 2, 3, const Color(0xFFFFF2C2));
  px.r(12, 14, 2, 3, const Color(0xFFD8A84E));

  px.r(4, 11, 10, 3, _sage);
  px.r(4, 11, 2, 3, _sageHi);
  px.r(12, 11, 2, 3, _sageDk);

  px.r(4, 13, 10, 1, _woodDk);
  px.r(4, 16, 10, 1, _woodDk);

  if (dir == 0) {
    px.r(7, 18, 4, 1, t.winter ? _creamMid : const Color(0xFF24130A));
    px.r(3, 19, 12, 1, _wood);
    px.r(8, 12, 2, 1, _brassHi);
    px.r(8, 15, 2, 1, _brass);
    if (!t.winter) {
      px.p(5, 19, _goldHi);
      px.p(6, 19, _k);
      px.p(11, 19, _goldHi);
    }
    _gableRoof(px, 8.5, 5, 11, 1.0, 6.5, _tileHi, _tile, _tileDk, _tileEdge, t,
        snowDepthOffset: 2);
    px.r(8, 8, 2, 2, _gold); // küçük bal arması
  } else if (dir == 1) {
    px.p(6, 13, _brassHi);
    px.p(11, 16, _brass);
    px.r(14, 19, 2, 1, _woodLt);
    px.r(14, 15, 2, 1, _wood);
    if (!t.winter) {
      px.p(15, 18, _goldHi);
      px.p(14, 14, _goldHi);
    }
    _sideSlopeRoof(px, 2, 15, 5, 11, _tileHi, _tile, _tileDk, _tileEdge, t,
        topInsetL: 1, topInsetR: 0, snowDepthOffset: 2);
  } else {
    px.r(7, 12, 4, 1, _sageDp);
    px.r(7, 15, 4, 1, _woodDk);
    _gableRoof(px, 8.5, 5, 11, 1.0, 6.5, _tileHi, _tile, _tileDk, _tileEdge, t,
        snowDepthOffset: 2);
  }
  px.outline(_k);
}

void _apiaryL4(GPx px, int dir, GardenTime t) {
  // Çiçek çatılı arı evi: ahşap çerçeveli arı kulübesi + canlı yeşil ÇİÇEKLİ ÇATI +
  // asılı bal feneri + bal kavanozları!
  final (lfDk, lf, lfHi, flA, flB) = _flora(t);
  _stonePlinth(px, 2, 20, 14, 3, t, step: 4);

  // Ahşap arı evi çerçevesi (x=3..14, y=10..20)
  px.r(3, 10, 12, 10, _wood);
  px.r(3, 10, 2, 10, _woodLt);
  px.r(13, 10, 2, 10, _woodDk);

  if (dir == 0) {
    // 3 katlı petek çekmeceleri içeride
    for (final (ry, c) in const [
      (11, Color(0xFFFFE694)),
      (14, Color(0xFFFFD24A)),
      (17, Color(0xFFF3EBDC)),
    ]) {
      px.r(5, ry, 8, 2, c);
      px.r(7, ry + 1, 4, 1, t.winter ? _creamDk : const Color(0xFF24130A));
    }
    px.r(4, 19, 10, 1, _woodLt);
    _drawHoneyJar(px, 1, 19);
    _drawHoneyJar(px, 14, 19);
  } else if (dir == 1) {
    // Yan: arı gözlem penceresi + sağda uçuş rafları & fener
    px.r(6, 12, 5, 5, _woodDp);
    px.r(7, 13, 3, 3, _honey);
    px.r(15, 15, 2, 1, _woodLt);
    px.r(15, 19, 2, 1, _woodLt);
    if (!t.winter) px.p(15, 14, _goldHi);
    _drawHoneyJar(px, 14, 19);
  } else {
    // Arka: ahşap arka duvar + küçük bal depolama penceresi
    px.r(6, 12, 6, 5, _woodDp);
    px.r(7, 13, 4, 3, _honey);
    px.r(4, 18, 10, 2, _bark);
  }

  // Canlı yeşil ÇİÇEKLİ ÇATI (y=3..10) — yan görünümde eğimli uzun çiçekli çatı!
  if (dir == 1) {
    _sideSlopeRoof(px, 2, 16, 4, 10, lfHi, lf, lfDk, _barkDk, t,
        topInsetL: 1, topInsetR: 0, snowDepthOffset: 2);
  } else {
    _gableRoof(px, 8.5, 4, 10, 1.5, 7.6, lfHi, lf, lfDk, _barkDk, t,
        snowDepthOffset: 2);
  }
  if (!t.winter) {
    for (final (fx, fy, c) in [
      (5, 6, flA),
      (8, 5, flB),
      (11, 6, flA),
      (4, 8, flB),
      (9, 7, flA),
      (13, 8, flB),
      (7, 9, _goldHi),
    ]) {
      px.p(fx, fy, c);
    }
    // Üstte minik arı
    px.p(12, 3, _goldHi);
    px.p(13, 3, _k);
  } else {
    px.p(7, 6, _red);
    px.p(11, 7, _redHi);
  }
  px.outline(_k);
  if (t.dark) {
    if (dir == 0) {
      _drawHoneyJar(px, 1, 19, lit: true, t: t);
      _drawHoneyJar(px, 14, 19, lit: true, t: t);
    } else {
      px.lit(7, 13, dir == 1 ? 3 : 4, 3, _amberLit);
      px.lit(8, 14, 1, 1, _amberCore);
    }
  }
}

void _apiaryL5(GPx px, int dir, GardenTime t) {
  // Altın Bal Sarayı: mermer-altın kaide + belirgin saçaklı saray gövdesi +
  // kaburgalı altın KUBBE & kraliçe taşı + GECE PARLAYAN BAL KAVANOZLARI!
  _stonePlinth(px, 1, 20, 16, 3, t, step: 4);
  px.r(1, 20, 16, 1, _gold);

  // Saray gövdesi (x=3..14, y=10..20 — çatı saçağından dar, net mimari bel!)
  px.r(3, 10, 12, 10, _gold);
  px.r(3, 10, 2, 10, _goldHi);
  px.r(13, 10, 2, 10, _goldDk);
  px.r(5, 11, 8, 8, _honey);
  // Altıgen petek dokusu
  for (var y = 11; y < 19; y += 2) {
    for (var x = 5 + ((y ~/ 2).isEven ? 0 : 1); x < 13; x += 2) {
      px.p(x, y, _honeyDk);
    }
  }
  px.r(3, 10, 12, 1, _goldDp); // saçak altı derin gölge!
  px.r(3, 14, 12, 1, _goldHi);
  px.r(3, 17, 12, 1, _gold);

  if (dir == 0) {
    // Ön: kemerli girişler + kalp rozeti + İKİ YANDA BAL KAVANOZLARI!
    px.r(7, 18, 4, 2, const Color(0xFF24130A));
    px.r(7, 15, 4, 2, const Color(0xFF24130A));
    _heart3(px, 9, 11, bright: true);
    _drawHoneyJar(px, 1, 17);
    _drawHoneyJar(px, 14, 17);
  } else if (dir == 1) {
    // Yan: kemerli bal penceresi + sağda altın uçuş balkonu & parlayan kavanoz!
    px.r(6, 12, 5, 5, _honeyHi);
    px.r(15, 14, 2, 1, _goldHi);
    px.r(15, 18, 2, 1, _goldHi);
    _drawHoneyJar(px, 14, 19);
    _drawHoneyJar(px, 1, 19);
  } else {
    // Arka: parlayan kehribar vitray + altın kaburgalar
    px.r(6, 12, 6, 6, _honeyHi);
    px.r(8, 12, 2, 6, _gold);
    _drawHoneyJar(px, 1, 18);
    _drawHoneyJar(px, 14, 18);
  }

  // Çıkıntılı altın saçak kornişi (x=1..16, y=8..9) + kraliçe kubbesi (y=3..8)!
  px.r(1, 8, 16, 2, _gold);
  px.r(1, 8, 8, 1, _goldHi);
  px.r(12, 8, 5, 2, _goldDk);
  px.r(1, 9, 16, 1, _goldDp);
  // Kubbe (daralıp yükselen soğan kubbe)
  px.r(3, 6, 12, 2, _gold);
  px.r(3, 6, 4, 2, _goldHi);
  px.r(11, 6, 4, 2, _goldDk);
  px.r(5, 4, 8, 2, _gold);
  px.r(5, 4, 3, 2, _goldHi);
  px.r(10, 4, 3, 2, _goldDk);
  px.r(7, 3, 4, 1, _goldHi);
  // Yakut-bal kubbe dilimi kontrastı
  px.r(6, 5, 2, 3, _tile);
  px.r(10, 5, 2, 3, _tileDk);
  px.r(8, 3, 2, 5, _goldHi);
  if (t.winter) _snowCap(px, 4, 4, 10);
  // Tepe kehribar taşı (y=1..2)
  px.r(8, 1, 2, 2, _honeyHi);

  px.outline(_k);
  // Gece parlayan bal kavanozları + kehribar taş + peri ışıkları!
  _gem(px, 8, 1, t, amber: true);
  if (t.dark) {
    if (dir == 0) {
      _drawHoneyJar(px, 1, 17, lit: true, t: t);
      _drawHoneyJar(px, 14, 17, lit: true, t: t);
      px.lit(8, 12, 2, 1, _gemCore);
    } else if (dir == 1) {
      px.lit(6, 12, 5, 5, _amberLit);
      _drawHoneyJar(px, 14, 19, lit: true, t: t);
      _drawHoneyJar(px, 1, 19, lit: true, t: t);
    } else {
      px.lit(6, 12, 6, 6, _amberLit);
      px.lit(8, 12, 2, 6, _goldDk);
      _drawHoneyJar(px, 1, 18, lit: true, t: t);
      _drawHoneyJar(px, 14, 18, lit: true, t: t);
    }
    px.c.glow(9.0, 14.0, 8.0, 6.0, const Color(0xFFFFD050), 0.36, steps: 2);
  }
  for (final (lx, ly) in const [(2, 9), (9, 9), (15, 9)]) {
    _fairyLight(px, lx, ly, t);
  }
}

// ============================================================================
// 6. KUYU — well (30×40, ax=15, ay=39, dir 0 only)
// L1: Taş halka → L2: Çatılı kuyu → L3: Çıkrıklı tuğla kuyu →
// L4: Çiçekli mermer kuyu → L5: Altın çatılı ve parlayan paralı dilek kuyusu
// ============================================================================

PixelCanvas _paintWell(int lv, GardenTime t) {
  final px = GPx.size(30, 40, t.soft);
  switch (lv) {
    case 1:
      _wellL1(px, t);
    case 2:
      _wellL2(px, t);
    case 3:
      _wellL3(px, t);
    case 4:
      _wellL4(px, t);
    default:
      _wellL5(px, t);
  }
  return px.c;
}

/// Yuvarlak kuyu gövdesi (y = rimY..38).
void _wellBasin(
  GPx px,
  int rimY,
  int halfW,
  Color hi,
  Color lt,
  Color md,
  Color dk,
  Color dp,
  GardenTime t, {
  bool brick = false,
  bool marble = false,
  bool goldRim = false,
}) {
  const cx = 15.0;
  // Üst halka ve su yüzeyi
  px.ellipse(cx, rimY + 1.0, halfW + 0.8, 2.2, dk);
  px.ellipse(cx - 0.3, rimY + 0.6, halfW + 0.4, 1.8, goldRim ? _gold : lt);
  if (goldRim) px.ellipse(cx - 1.2, rimY + 0.3, halfW - 1.5, 1.2, _goldHi);
  px.ellipse(cx, rimY + 0.8, halfW - 2.4, 1.1, t.winter ? _ice : _waterDp);
  if (!t.winter) {
    px.r(12, rimY, 6, 1, _water);
    px.r(13, rimY, 3, 1, _waterLt);
  } else {
    px.r(12, rimY, 5, 1, _iceLt);
  }

  // Silindirik duvar (rimY+2 .. 38)
  for (var y = rimY + 2; y <= 38; y++) {
    final inset = y == 38 ? 2 : (y == 37 ? 1 : 0);
    final x0 = (cx - halfW + inset).round();
    final x1 = (cx + halfW - inset).round();
    final mortar = brick
        ? (y - rimY) % 2 == 1
        : (marble ? false : (y == rimY + 4 || y == rimY + 7));
    for (var x = x0; x <= x1; x++) {
      if (mortar) {
        px.p(x, y, dp);
        continue;
      }
      final course = (y - rimY) ~/ (brick ? 2 : 3);
      if (!marble && (x + course * 2) % 4 == 0) {
        px.p(x, y, dp);
        continue;
      }
      final rel = (x - cx) / halfW;
      Color col;
      if (rel < -0.35) {
        col = (y - rimY) % 3 == 0 ? hi : lt;
      } else if (rel > 0.35) {
        col = dk;
      } else {
        col = md;
      }
      if (marble && (x - cx.round()).abs() % 4 == 0) col = dk; // yiv
      px.p(x, y, col);
    }
  }
  if (goldRim) {
    px.r(15 - halfW + 1, rimY + 2, halfW * 2 - 1, 1, _gold);
    px.r(15 - halfW + 2, 37, halfW * 2 - 3, 1, _goldDk);
  }
}

void _wellBucket(GPx px, int x, int y, GardenTime t, {bool gold = false}) {
  final hi = gold ? _goldHi : _woodLt;
  final md = gold ? _gold : _wood;
  final dk = gold ? _goldDk : _woodDk;
  final band = gold ? _goldDp : _iron;
  px.r(x + 1, y, 4, 1, gold ? _goldHi : _ironHi);
  px.r(x, y + 1, 6, 2, md);
  px.r(x, y + 1, 2, 2, hi);
  px.r(x + 5, y + 1, 1, 2, dk);
  px.r(x + 1, y + 1, 4, 1, t.winter ? _iceLt : (gold ? _goldHi : _water));
  px.r(x, y + 2, 6, 1, band);
  px.r(x + 1, y + 3, 4, 1, md);
  px.p(x + 1, y + 3, hi);
  px.p(x + 4, y + 3, dk);
}

void _wellL1(GPx px, GardenTime t) {
  // L1: Açık, sade taş halka kuyu + kenarda duran ahşap kova!
  final (sHi, sLt, sMd, sDk, sDp) = _stone(t);
  _wellBasin(px, 29, 8, sHi, sLt, sMd, sDk, sDp, t);
  if (!t.winter) {
    px.p(9, 37, _leafDk);
    px.p(10, 37, _leaf);
    px.p(19, 36, _leafDk);
  } else {
    _snowCap(px, 7, 28, 5);
    _snowCap(px, 19, 28, 4);
  }
  // Kuyu kenarında dinlenen küçük ahşap kova ve kısa ip.
  _wellBucket(px, 17, 25, t);
  px.r(19, 24, 1, 2, _rope);
  px.outline(_k);
}

void _wellL2(GPx px, GardenTime t) {
  // L2: Klasik çatılı taş kuyu (eski paintWell formunda, ox=3, oy=10).
  final (sHi, sLt, sMd, sDk, sDp) = _stone(t);
  // İki ahşap çatı direği
  for (final x in const [7, 21]) {
    px.r(x, 19, 2, 11, _wood);
    px.r(x, 19, 1, 11, _woodLt);
    px.r(x + 1, 19, 1, 11, _woodDk);
  }
  // Çıkrık mili, ip ve kova
  px.r(9, 22, 12, 2, _wood);
  px.r(9, 22, 12, 1, _woodLt);
  px.r(13, 22, 4, 2, _rope);
  px.r(23, 22, 2, 1, _ironHi);
  px.r(24, 22, 1, 4, _iron);
  px.r(24, 25, 2, 1, _woodLt);
  px.r(14, 24, 1, 2, _rope);
  _wellBucket(px, 12, 25, t);
  // Taş halka
  _wellBasin(px, 30, 8, sHi, sLt, sMd, sDk, sDp, t);
  if (!t.winter) {
    px.p(9, 37, _leafDk);
    px.p(10, 37, _leaf);
  } else {
    _snowCap(px, 7, 29, 4);
    _snowCap(px, 19, 29, 4);
  }
  // Ahşap kiremit çatı (y=11..19)
  _gableRoof(px, 15.0, 11, 19, 1.0, 10.6, _shingleHi, _shingle, _shingleDk,
      _shingleEdge, t,
      snowDepthOffset: 2);
  px.r(7, 19, 16, 1, _woodDp);
  if (t.christmas) {
    for (var x = 8; x <= 21; x++) {
      px.p(x, 19 + ((x >= 11 && x <= 18) ? 1 : 0), x.isEven ? _pine : _pineDk);
    }
    px.r(14, 19, 2, 2, _red);
  }
  px.outline(_k);
  if (t.winter) {
    for (final (ix, len) in const [(6, 2), (10, 1), (19, 2), (23, 2)]) {
      px.r(ix, 20, 1, len, _icicle);
    }
  }
}

void _wellL3(GPx px, GardenTime t) {
  // L3: Tuğla kuyu + büyük demir dişli çıkrık + gül kiremitli dik çatı!
  final (sHi, sLt, _, sDk, _) = _stone(t);
  // Sağlam koyu meşe direkler + çapraz payandalar
  for (final x in const [6, 22]) {
    px.r(x, 17, 2, 12, _bark);
    px.r(x, 17, 1, 12, _barkLt);
    px.r(x + 1, 17, 1, 12, _barkDk);
  }
  px.p(8, 18, _barkDk);
  px.p(21, 18, _barkDk);

  // Güçlü demir-ahşap çıkrık mili ve sağda büyük çevirme çarkı!
  px.r(8, 20, 14, 2, _bark);
  px.r(8, 20, 14, 1, _woodLt);
  px.r(12, 20, 6, 2, _rope);
  px.p(13, 20, _ropeDk);
  px.p(16, 21, _ropeDk);
  // Büyük demir çıkrık çarkı (sağda x=24..27, y=18..24)
  px.r(24, 20, 3, 2, _iron);
  px.ellipse(25.5, 21.0, 2.4, 2.8, _iron);
  px.ellipse(25.5, 21.0, 1.3, 1.5, _ironHi);
  px.p(25, 21, _brassHi);
  px.r(26, 21, 2, 1, _woodHi); // kol sapı

  // İp ve demir çemberli kova
  px.r(14, 22, 1, 3, _rope);
  _wellBucket(px, 12, 24, t);

  // Tuğla kuyu gövdesi + taş kenarlık + taş taban
  _wellBasin(px, 29, 9, _brickHi, _brickHi, _brick, _brickDk, _brickDp, t,
      brick: true);
  px.ellipse(15.0, 29.6, 9.4, 1.7, sLt);
  px.ellipse(15.0, 29.8, 6.4, 1.0, t.winter ? _ice : _waterDp);
  if (!t.winter) px.r(12, 29, 5, 1, _waterLt);
  _stonePlinth(px, 5, 37, 20, 2, t, step: 4);

  // Gül kiremitli daha yüksek dik çatı (y=7..17) + pirinç mahya
  _gableRoof(px, 15.0, 7, 17, 1.2, 11.8, _tileHi, _tile, _tileDk, _tileEdge, t,
      snowDepthOffset: 2);
  px.r(14, 6, 2, 2, _brassHi);
  px.r(5, 17, 20, 1, _woodLt);
  px.p(6, 17, sHi);
  px.p(23, 17, sDk);
  px.outline(_k);
  if (t.winter) {
    for (final (ix, len) in const [(4, 2), (10, 1), (19, 2), (25, 2)]) {
      px.r(ix, 18, 1, len, _icicle);
    }
  }
}

void _wellL4(GPx px, GardenTime t) {
  // L4: Çiçekli mermer kuyu: yivli mermer sütunlar, kavisli kayrak-mor çatı,
  // direklere sarılı güller, ön çiçek kutusu ve asılı fener!
  final (lfDk, lf, lfHi, flA, flB) = _flora(t);
  // Mermer sütunlar
  for (final x in const [5, 22]) {
    px.r(x, 15, 3, 14, _marble);
    px.r(x, 15, 1, 14, _marbleHi);
    px.r(x + 2, 15, 1, 14, _marbleDk);
    px.r(x - 1, 15, 5, 1, _marbleHi);
  }
  // Zarif ferforje kemer ve çıkrık
  px.r(8, 16, 14, 1, _ironHi);
  px.p(9, 17, _iron);
  px.p(20, 17, _iron);
  px.r(8, 19, 14, 2, _iron);
  px.r(13, 19, 4, 2, _rope);
  px.r(14, 21, 1, 3, _rope);
  _wellBucket(px, 12, 23, t);
  // Asılı fener (sol iç kemerde)
  _drawLanternBody(px, 8, 20, gold: true);

  // Yivli mermer kuyu gövdesi + mermer kaide
  _wellBasin(px, 28, 10, _marbleHi, _marbleHi, _marble, _marbleDk, _marbleDp, t,
      marble: true);
  _stonePlinth(px, 4, 37, 22, 2, t, step: 4);

  // Sütunlara çapraz dolanan organik gül sarmaşıkları ve önde çiçek çelengi!
  px.line(5, 28, 7, 24, lfDk);
  px.line(7, 24, 5, 20, lf);
  px.line(5, 20, 7, 17, lfDk);
  px.p(6, 25, flA);
  px.p(5, 21, flB);
  px.p(7, 18, flA);
  px.line(24, 28, 22, 24, lfDk);
  px.line(22, 24, 24, 20, lf);
  px.line(24, 20, 22, 17, lfDk);
  px.p(23, 25, flB);
  px.p(24, 21, flA);
  px.p(22, 18, flB);
  // Kuyu önünde çiçek şeridi
  for (var x = 10; x <= 20; x++) {
    px.p(x, 31, x.isEven ? lf : lfDk);
    if (x % 3 == 1) px.p(x, 30, x % 2 == 0 ? flA : flB);
    if (x % 4 == 2) px.p(x, 31, lfHi);
  }

  // Kavisli pagoda esintili mor-erik çatı (y=4..15) + pirinç alem
  for (var y = 5; y <= 15; y++) {
    final f = (y - 5) / 10.0;
    final half = 1.5 + f * f * 11.8 + f * 0.8;
    final x0 = (15.0 - half).round();
    final x1 = (15.0 + half).round();
    final lower = (15 - y).isEven;
    for (var x = x0; x <= x1; x++) {
      var col = lower ? _plumDk : _plum;
      if (!lower && x < 14) col = _plumHi;
      if (x == x0 || x == x1 || y == 15) col = _plumEdge;
      if (t.winter && y <= 12 + (x ~/ 3) % 2) {
        col = x > 18 ? _snowSh : (y <= 7 ? _white : _snow);
      }
      px.p(x, y, col);
    }
  }
  px.r(14, 3, 2, 2, _gold);
  px.p(14, 3, _goldHi);
  px.r(3, 15, 24, 1, _marbleHi);

  px.outline(_k);
  _litLantern(px, 8, 20, t, rose: true);
  if (t.dark) {
    px.c.glow(9.5, 22.0, 5.5, 4.5, const Color(0xFFFFA0C0), 0.32, steps: 2);
  }
}

void _wellL5(GPx px, GardenTime t) {
  // L5: Romantik Dilek Kuyusu: mermer-altın sekizgen hazne, altın kova,
  // ALTIN ÇATI + yakut kalp tacı, ikiz fenerler + PARLAYAN DİLEK PARALARI!
  final (_, lf, _, flA, flB) = _flora(t);
  // Yivli mermer-altın sütunlar
  for (final x in const [4, 23]) {
    px.r(x, 14, 3, 14, _marble);
    px.r(x, 14, 1, 14, _marbleHi);
    px.r(x + 2, 14, 1, 14, _marbleDk);
    px.r(x - 1, 14, 5, 1, _gold);
    px.r(x, 26, 3, 1, _gold);
  }
  // Altın kemer + çıkrık + altın kova
  px.r(7, 15, 16, 1, _goldHi);
  px.r(7, 18, 16, 2, _gold);
  px.r(13, 18, 4, 2, _goldHi);
  px.r(14, 20, 1, 3, _goldLt);
  _wellBucket(px, 12, 22, t, gold: true);
  // İki yanda altın fener
  _drawLanternBody(px, 7, 18, gold: true);
  _drawLanternBody(px, 20, 18, gold: true);

  // Altın kenarlıklı mermer dilek kuyusu haznesi + iki basamaklı mermer kaide
  _wellBasin(px, 27, 10, _marbleHi, _marbleHi, _marble, _marbleDk, _marbleDp, t,
      marble: true, goldRim: true);
  // Hazne önünde küçük kalp madalyon
  _heart3(px, 15, 32, bright: true);
  // İki basamaklı kaide
  px.r(3, 36, 24, 2, _marble);
  px.r(3, 36, 12, 1, _marbleHi);
  px.r(2, 37, 26, 2, _marbleDk);
  px.r(2, 37, 26, 1, _gold);

  // Sütunlarda güller
  for (final sx in const [5, 24]) {
    px.p(sx, 22, lf);
    px.p(sx, 21, flA);
    px.p(sx, 25, lf);
    px.p(sx, 24, flB);
  }

  // Görkemli ALTIN KUBBE / ÇATI (y=5..14)!
  for (var y = 5; y <= 14; y++) {
    final f = (y - 5) / 9.0;
    final half = 2.0 + sin(f * pi * 0.55) * 11.5;
    final x0 = (15.0 - half).round();
    final x1 = (15.0 + half).round();
    final lower = (14 - y).isEven;
    for (var x = x0; x <= x1; x++) {
      var col = lower ? _goldDk : _gold;
      if (!lower && x < 14) col = _goldLt;
      if (x == 14 || x == 15) col = _goldHi;
      if (x == x0 || x == x1 || y == 14) col = _goldDp;
      if (t.winter && y <= 10 + (x ~/ 3) % 2) {
        col = x > 18 ? _snowSh : (y <= 6 ? _white : _snow);
      }
      px.p(x, y, col);
    }
  }
  px.r(2, 14, 26, 1, _goldHi);
  // Tepede altın-yakut kalp tacı (y=1..5)
  _heart5(px, 15, 1, t, lit: false);

  px.outline(_k);
  // Gece parlayan kalp tacı, ikiz fenerler, peri ışıkları ve DİLEK PARALARI!
  _heart5(px, 15, 1, t, lit: true);
  _litLantern(px, 7, 18, t, rose: true);
  _litLantern(px, 20, 18, t, rose: true);

  // Suda ve kuyu kenarında parlayan altın dilek paraları!
  const coins = [
    (11, 27),
    (13, 28),
    (15, 27),
    (17, 28),
    (19, 27),
    (14, 23), // kovadan parlayan para
    (8, 29),
    (22, 29),
  ];
  for (final (cx, cy) in coins) {
    if (t.dark) {
      px.lit(cx - 1, cy, 3, 1, _glowHalo);
      px.lit(cx, cy - 1, 1, 3, _glowHalo);
      px.lit(cx, cy, 1, 1, _glowCore);
    } else {
      px.p(cx, cy, _goldHi);
    }
  }
  if (t.dark) {
    px.c.glow(15.0, 27.5, 9.0, 4.5, const Color(0xFFFFDE66), 0.48, steps: 2);
    px.c.glow(15.0, 16.0, 10.0, 6.0, const Color(0xFFFFB0C8), 0.28, steps: 2);
  }
  for (final (lx, ly, r) in const [
    (4, 15, false),
    (11, 15, true),
    (19, 15, true),
    (25, 15, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: r);
  }
}

// ============================================================================
// 7. ÇARDAK — gazebo (54×54, ax=27, ay=53, dir 0 only)
// L1: Ahşap pergola (bugünkü çatı sınırına yakın, gece ışıkları uyar!) →
// L2: Boyalı çardak → L3: Taş pavyon → L4: Cam-demir kış bahçesi →
// L5: Külahlı, perdeli ve kalp fenerli büyük altın pavyon
// ============================================================================

PixelCanvas _paintGazebo(int lv, GardenTime t) {
  final px = GPx.size(54, 54, t.soft);
  switch (lv) {
    case 1:
      _gazeboL1(px, t);
    case 2:
      _gazeboL2(px, t);
    case 3:
      _gazeboL3(px, t);
    case 4:
      _gazeboL4(px, t);
    default:
      _gazeboL5(px, t);
  }
  return px.c;
}

void _gazeboBaseDeck(
    GPx px, Color topHi, Color topMd, Color sideMd, Color sideDk, GardenTime t,
    {bool stoneBase = true, bool carpet = false, bool wide = false}) {
  final ex = wide ? 2 : 0;
  px.r(10 - ex, 46, 34 + ex * 2, 1, sideMd);
  px.r(8 - ex, 47, 38 + ex * 2, 1, topMd);
  px.r(8 - ex, 47, 14 + ex, 1, topHi);
  px.r(8 - ex, 48, 38 + ex * 2, 4, sideMd);
  px.r(8 - ex, 48, 12 + ex, 4, topMd);
  px.r(34 + ex, 48, 12, 4, sideDk);
  if (stoneBase) {
    _stonePlinth(px, 9 - ex, 51, 36 + ex * 2, 2, t, step: 6);
  } else {
    px.r(9 - ex, 51, 36 + ex * 2, 2, _woodDp);
  }
  // Giriş basamakları
  px.r(22, 48, 10, 2, topHi);
  px.r(22, 49, 10, 1, sideDk);
  px.r(21, 50, 12, 2, topMd);
  px.r(21, 50, 12, 1, topHi);
  px.r(20, 52, 14, 1, sideDk);
  if (carpet) {
    px.r(24, 47, 6, 6, _red);
    px.r(24, 47, 1, 6, _gold);
    px.r(29, 47, 1, 6, _gold);
    px.r(25, 48, 4, 1, _redHi);
    px.r(25, 50, 4, 1, _redHi);
  }
}

void _gazeboStringLights(GPx px, GardenTime t, {int eaveY = 30}) {
  const spans = [(11, 18), (22, 31), (35, 42)];
  for (final (x0, x1) in spans) {
    final len = x1 - x0;
    for (var x = x0; x <= x1; x++) {
      final f = (x - x0) / len;
      final sy = eaveY + 1 + (sin(pi * f) * 2.1).round();
      px.p(x, sy, _iron);
    }
  }
  const bulbs = [
    (13, 33),
    (15, 34),
    (17, 33),
    (23, 33),
    (25, 34),
    (28, 34),
    (30, 33),
    (36, 33),
    (38, 34),
    (40, 33),
  ];
  if (t.dark) {
    px.c.glow(27.0, 38.0, 18.0, 12.0, const Color(0xFFFFCF7A), 0.42, steps: 3);
  }
  for (var i = 0; i < bulbs.length; i++) {
    final (bx, by) = bulbs[i];
    final col = t.christmas
        ? _bulbs[i % _bulbs.length]
        : (t.dark ? (i.isEven ? _glowCore : _glowHi) : _goldHi);
    if (t.dark || t.christmas) {
      px.lit(bx, by, 1, 1, col);
    } else {
      px.p(bx, by, col);
    }
  }
}

void _gazeboL1(GPx px, GardenTime t) {
  // L1: Rustik ahşap pergola / çardak — eski 46×42 çatı sınırında (ox=4, oy=12)!
  // Arka direkler ve korkuluk
  px.r(17, 30, 2, 16, _woodDp);
  px.r(35, 30, 2, 16, _woodDp);
  px.r(18, 40, 18, 1, _woodDk);
  for (var x = 20; x <= 33; x += 3) {
    px.r(x, 41, 1, 5, _woodDp);
  }
  _gazeboBaseDeck(px, _woodHi, _woodLt, _wood, _woodDk, t, stoneBase: false);

  // Ahşap kafes yan korkuluklar
  for (final (x0, x1) in const [(10, 19), (34, 43)]) {
    px.r(x0, 39, x1 - x0 + 1, 2, _woodLt);
    px.r(x0, 40, x1 - x0 + 1, 1, _woodDk);
    for (var x = x0 + 1; x < x1; x += 2) {
      px.r(x, 41, 1, 5, _wood);
    }
  }

  // Dört ahşap direk
  for (final (x, w, lit) in const [
    (9, 2, true),
    (19, 3, true),
    (32, 3, false),
    (43, 2, false)
  ]) {
    px.r(x, 30, w, 18, lit ? _wood : _woodDk);
    px.r(x, 30, 1, 18, lit ? _woodLt : _wood);
    px.r(x + w - 1, 30, 1, 18, _woodDp);
  }

  // Ahşap sedir kiremitli pergola çatısı (y=17..29 — eski saçak y=29 ile tam uyumlu!)
  _gableRoof(px, 27.0, 17, 29, 2.0, 21.5, _shingleHi, _shingle, _shingleDk,
      _shingleEdge, t,
      snowDepthOffset: 3);
  px.r(7, 29, 40, 1, _woodLt);
  px.r(25, 16, 4, 2, _wood);

  if (t.winter) {
    _snowCap(px, 11, 39, 8);
    _snowCap(px, 35, 39, 8);
  }
  if (t.christmas) {
    for (var x = 9; x <= 44; x++) {
      px.p(x, 30, x.isEven ? _pine : _pineDk);
    }
    px.r(26, 30, 2, 2, _red);
  }
  px.outline(_k);
  _gazeboStringLights(px, t);
  if (t.winter) {
    for (final ix in const [8, 17, 27, 37, 45]) {
      px.r(ix, 30, 1, 1 + ix % 2, _icicle);
    }
  }
}

void _gazeboL2(GPx px, GardenTime t) {
  // L2: Boyalı krem kır çardağı (gül kiremitli sekizgen çatı + taş temel + çiçekler).
  const cx = 27.0;
  px.r(17, 30, 2, 16, _creamDp);
  px.r(35, 30, 2, 16, _creamDp);
  px.r(18, 40, 18, 1, _creamDk);
  for (var x = 20; x <= 33; x += 3) {
    px.r(x, 41, 1, 5, _creamDp);
  }
  _gazeboBaseDeck(px, _creamHi, _cream, _creamMid, _creamDk, t);

  // Boyalı korkuluklar
  for (final (x0, x1, lit) in const [(10, 19, true), (34, 43, false)]) {
    px.r(x0, 39, x1 - x0 + 1, 2, lit ? _creamHi : _cream);
    px.r(x0, 40, x1 - x0 + 1, 1, _creamDk);
    for (var x = x0 + 1; x < x1; x += 2) {
      px.r(x, 41, 1, 5, lit ? _cream : _creamMid);
    }
  }
  // Dört beyaz sütun
  for (final (x, w, lit) in const [
    (9, 2, true),
    (19, 3, true),
    (32, 3, false),
    (43, 2, false)
  ]) {
    px.r(x, 30, w, 18, lit ? _cream : _creamMid);
    px.r(x, 30, 1, 18, lit ? _creamHi : _cream);
    px.r(x + w - 1, 30, 1, 18, _creamDk);
    px.r(x - 1, 30, w + 2, 1, _creamHi);
  }
  // Sütun başı çiçek saksıları
  final (_, lf, _, flA, flB) = _flora(t);
  for (final fx in const [18, 35]) {
    px.r(fx, 34, 1, 2, lf);
    px.p(fx, 33, fx < 25 ? flA : flB);
  }

  // Sekizgen gül kiremitli çatı (y=15..29) + krem kubbecik
  for (var y = 15; y <= 29; y++) {
    final f = (y - 15) / 14.0;
    final half = 1.8 + f * 20.8;
    final x0 = (cx - half).round();
    final x1 = (cx + half).round();
    final ridgeL = cx - half * 0.36;
    final ridgeR = cx + half * 0.36;
    final lower = (29 - y).isEven;
    for (var x = x0; x <= x1; x++) {
      Color col;
      if (x == x0 || x == x1 || y == 29) {
        col = _tileEdge;
      } else if ((x - ridgeL).abs() < 0.7 || (x - ridgeR).abs() < 0.7) {
        col = x < cx ? _tileHi : _tileEdge;
      } else if (x < ridgeL) {
        col = lower ? _tile : _tileHi;
      } else if (x > ridgeR) {
        col = lower ? _tileEdge : _tileDk;
      } else {
        col = lower ? _tileDk : _tile;
      }
      if (t.winter && y <= 25 + (x ~/ 4) % 2) {
        col = x > ridgeR ? _snowDp : (x < ridgeL ? _white : _snow);
      }
      px.p(x, y, col);
    }
  }
  px.r(6, 29, 42, 1, _creamHi);
  px.r(25, 13, 4, 2, _cream);
  px.r(26, 11, 2, 2, _brassHi);

  px.outline(_k);
  _gazeboStringLights(px, t);
  if (t.winter) {
    for (final ix in const [7, 16, 27, 38, 46]) {
      px.r(ix, 30, 1, 1 + ix % 2, _icicle);
    }
  }
}

void _gazeboL3(GPx px, GardenTime t) {
  // L3: Klasik Taş Pavyon: kalın yontma taş sütunlar, taş korkuluklar,
  // kemerli taş alınlık, dik kayrak çatı + ışıklı taş tepe feneri!
  final (sHi, sLt, sMd, sDk, sDp) = _stone(t);
  final (_, lf, _, flA, flB) = _flora(t);

  // Arka sütunlar
  px.r(16, 29, 3, 17, sDp);
  px.r(35, 29, 3, 17, sDp);
  px.r(18, 40, 18, 2, sDk);
  _gazeboBaseDeck(px, sHi, sLt, sMd, sDk, t, wide: true);

  // Taş korkuluklar (balustrade)
  for (final (x0, x1) in const [(8, 18), (35, 45)]) {
    px.r(x0, 39, x1 - x0 + 1, 2, sLt);
    px.r(x0, 39, x1 - x0 + 1, 1, sHi);
    for (var x = x0 + 1; x < x1; x += 3) {
      px.r(x, 41, 2, 5, sMd);
      px.p(x, 41, sHi);
    }
  }

  // Dört kalın taş sütun + kemerler
  for (final (x, w, lit) in const [
    (6, 3, true),
    (18, 3, true),
    (33, 3, false),
    (45, 3, false)
  ]) {
    px.r(x, 29, w, 19, lit ? sLt : sMd);
    px.r(x, 29, 1, 19, lit ? sHi : sLt);
    px.r(x + w - 1, 29, 1, 19, sDp);
    px.r(x - 1, 29, w + 2, 2, sHi);
    px.r(x - 1, 46, w + 2, 1, sDk);
  }
  // Üst taş kemer alınlıkları
  for (final (x0, x1) in const [(9, 17), (21, 32), (36, 44)]) {
    px.r(x0, 29, x1 - x0 + 1, 2, sMd);
    px.p(x0, 31, sDk);
    px.p(x1, 31, sDk);
  }
  // Sütunlara tırmanan sarmaşık & çiçekler
  for (final sx in const [7, 46]) {
    for (var y = 32; y <= 45; y += 3) {
      px.p(sx, y, lf);
      px.p(sx + 1, y - 1, y.isEven ? flA : flB);
    }
  }

  // Dik kayrak mavi-gri sekizgen pavyon çatısı (y=12..29)
  _gableRoof(
      px, 27.0, 12, 29, 2.5, 22.8, _slateHi, _slate, _slateDk, _slateEdge, t,
      snowDepthOffset: 3);
  px.r(4, 29, 46, 1, sHi);
  // Taş tepe feneri (cupola, y=7..12)
  px.r(24, 9, 6, 4, sLt);
  px.r(25, 10, 4, 2, _glass);
  px.r(23, 8, 8, 1, _slateDk);
  px.r(25, 7, 4, 1, _slateHi);
  px.p(26, 6, _brassHi);
  px.p(27, 6, _brass);

  px.outline(_k);
  _gazeboStringLights(px, t);
  if (t.dark) {
    px.lit(25, 10, 4, 2, _glowHi);
    px.lit(26, 10, 2, 2, _glowCore);
  }
}

void _gazeboL4(GPx px, GardenTime t) {
  // L4: Cam-Demir Kış Bahçesi (Victorian Conservatory): zarif ferforje sütunlar,
  // güllü ferforje korkuluklar, ışıl ışıl CAM KUBBE ÇATI, cam fener kubbecik!
  final (_, lf, lfHi, flA, flB) = _flora(t);
  // Arka ferforje sütunlar
  px.r(16, 29, 2, 17, _ironDk);
  px.r(36, 29, 2, 17, _ironDk);
  _gazeboBaseDeck(px, _marbleHi, _marble, _marbleMd, _marbleDk, t, wide: true);

  // Güllü ferforje korkuluklar
  for (final (x0, x1) in const [(7, 18), (35, 46)]) {
    px.r(x0, 39, x1 - x0 + 1, 1, _ironHi);
    px.r(x0, 45, x1 - x0 + 1, 1, _iron);
    for (var x = x0 + 1; x < x1; x += 2) {
      px.r(x, 40, 1, 5, _iron);
    }
    // Korkuluğa dolanan pembe güller
    for (var x = x0 + 2; x < x1 - 1; x += 3) {
      px.p(x, 39, lf);
      px.p(x, 38, x.isEven ? flA : flB);
      px.p(x + 1, 40, lfHi);
    }
  }

  // Ferforje sütunlar ve kıvrık dirsekler
  for (final (x, lit) in const [
    (6, true),
    (18, true),
    (34, false),
    (46, false)
  ]) {
    px.r(x, 29, 2, 19, lit ? _iron : _ironDk);
    px.r(x, 29, 1, 19, _ironHi);
    px.p(x - 1, 30, _ironHi);
    px.p(x + 2, 30, _iron);
  }
  // Yan aralarda asılı ferforje fenerler
  _drawLanternBody(px, 11, 31, gold: false);
  _drawLanternBody(px, 40, 31, gold: false);

  // Kavisli Viktorya CAM VE DEMİR KUBBE ÇATI (y=9..29)!
  for (var y = 9; y <= 29; y++) {
    final f = (y - 9) / 20.0;
    final half = 2.5 + sin(f * pi * 0.52) * 21.2;
    final x0 = (27.0 - half).round();
    final x1 = (27.0 + half).round();
    for (var x = x0; x <= x1; x++) {
      final rel = (x - 27.0) / max(1.0, half);
      final onRib = x == x0 ||
          x == x1 ||
          y == 29 ||
          y == 19 ||
          (rel.abs() < 0.05) ||
          ((rel.abs() - 0.45).abs() < 0.05) ||
          ((rel.abs() - 0.78).abs() < 0.05);
      Color col;
      if (onRib) {
        col = x < 27 ? _ironHi : _iron;
      } else {
        col = x < 23 ? _glassHi : (x > 33 ? _glassDk : _glass);
      }
      if (t.winter && y <= 14 && !onRib) {
        col = x < 29 ? _white : _snow;
      }
      px.p(x, y, col);
    }
  }
  px.r(3, 29, 48, 1, _ironHi);

  // Üst cam kubbecik & demir alem (y=4..9)
  px.r(24, 6, 6, 3, _iron);
  px.r(25, 7, 4, 2, _glassHi);
  px.r(25, 5, 4, 1, _ironHi);
  px.r(26, 3, 2, 2, _goldHi);

  px.outline(_k);
  // Gece tüm cam kubbe sıcacık sera gibi parlar!
  if (t.dark) {
    for (var y = 10; y <= 28; y++) {
      final f = (y - 9) / 20.0;
      final half = 2.5 + sin(f * pi * 0.52) * 21.2;
      final x0 = (27.0 - half).round() + 1;
      final x1 = (27.0 + half).round() - 1;
      for (var x = x0; x <= x1; x++) {
        final rel = (x - 27.0) / max(1.0, half);
        final onRib = y == 19 ||
            rel.abs() < 0.05 ||
            (rel.abs() - 0.45).abs() < 0.05 ||
            (rel.abs() - 0.78).abs() < 0.05;
        if (!onRib) {
          px.lit(x, y, 1, 1, y < 19 ? _glowHi : _glow);
        }
      }
    }
    px.lit(25, 7, 4, 2, _glowCore);
    px.c.glow(27.0, 22.0, 22.0, 14.0, const Color(0xFFFFD070), 0.34, steps: 2);
  }
  _litLantern(px, 11, 31, t);
  _litLantern(px, 40, 31, t);
  _gazeboStringLights(px, t);
}

void _gazeboL5(GPx px, GardenTime t) {
  // L5: Görkemli Altın Pavyon: mermer-altın iki basamaklı platform & kırmızı halı,
  // kıvrımlı gül-kırmızı ipek PERDELER, altın-yakut İMPARATORLUK KUBBESİ & KÜLAH,
  // parlayan KALP FENERLER ve peri ışıkları!
  // Arka mermer sütunlar
  px.r(15, 29, 3, 17, _marbleDp);
  px.r(36, 29, 3, 17, _marbleDp);
  px.r(17, 40, 20, 1, _goldDk);
  _gazeboBaseDeck(px, _marbleHi, _marble, _marbleMd, _marbleDk, t,
      wide: true, carpet: true);
  px.r(6, 47, 42, 1, _gold);
  px.r(7, 51, 40, 1, _goldDk);

  // Altın bezemeli mermer korkuluklar
  for (final (x0, x1) in const [(6, 17), (36, 47)]) {
    px.r(x0, 39, x1 - x0 + 1, 2, _marbleHi);
    px.r(x0, 39, x1 - x0 + 1, 1, _gold);
    for (var x = x0 + 1; x < x1; x += 2) {
      px.r(x, 41, 1, 5, _marble);
    }
  }

  // Yivli fildişi mermer sütunlar & altın başlıklar
  for (final (x, w) in const [(4, 3), (17, 3), (34, 3), (47, 3)]) {
    px.r(x, 29, w, 19, _marble);
    px.r(x, 29, 1, 19, _marbleHi);
    px.r(x + w - 1, 29, 1, 19, _marbleDk);
    px.r(x - 1, 29, w + 2, 2, _gold);
    px.r(x - 1, 29, w + 1, 1, _goldHi);
    px.r(x - 1, 46, w + 2, 1, _goldDk);
  }

  // İpek gül-kırmızı PERDELER (sütun kenarlarına toplanmış, altın püsküllü!)
  void drawDrape(int x, bool tieLeft) {
    final s = tieLeft ? -1 : 1;
    px.r(x, 30, 3, 4, _red);
    px.r(x, 30, 1, 4, _redHi);
    px.r(x + s, 34, 2, 4, _red);
    px.p(x + s, 36, _goldHi); // altın bağ püskülü
    px.r(x + s, 38, 2, 8, _redDk);
    px.p(x + s, 38, _rose);
  }

  drawDrape(7, true);
  drawDrape(20, true);
  drawDrape(31, false);
  drawDrape(44, false);

  // Üç açık kemerin tam ortasında ışık dizisinin ALTINDA sarkan KALP FENERLER!
  for (final lx in const [12, 27, 41]) {
    px.r(lx, 31, 1, 4, _goldHi);
    _heart3(px, lx, 35, bright: true);
  }

  // Görkemli iki kademeli ALTIN KUBBE + YAKUT DİLİMLİ ÇATI (y=9..29)!
  for (var y = 11; y <= 29; y++) {
    final f = (y - 11) / 18.0;
    final half = 3.0 + sin(f * pi * 0.54) * 22.5;
    final x0 = (27.0 - half).round();
    final x1 = (27.0 + half).round();
    final lower = (29 - y).isEven;
    for (var x = x0; x <= x1; x++) {
      final rel = (x - 27.0) / max(1.0, half);
      final onGoldRib = x == x0 ||
          x == x1 ||
          y == 29 ||
          y == 20 ||
          rel.abs() < 0.08 ||
          (rel.abs() - 0.5).abs() < 0.07;
      Color col;
      if (onGoldRib) {
        col = x < 27 ? _goldHi : _gold;
      } else {
        col = lower ? _goldDk : _gold;
        if (!lower && x < 24) col = _goldLt;
        // Üst şeritte romantik yakut vurgusu
        if (y >= 16 && y <= 19 && !onGoldRib) {
          col = x < 25 ? _tileHi : (x > 31 ? _tileDk : _tile);
        }
      }
      if (t.winter && y <= 16 && !onGoldRib) {
        col = x < 29 ? _white : _snow;
      }
      px.p(x, y, col);
    }
  }
  // Altın saçak kornişi
  px.r(2, 29, 50, 1, _goldHi);
  px.r(32, 29, 20, 1, _goldDk);

  // Üst altın kubbecik + uzun ALTIN KÜLAH (spire) + tepede yakut yıldız (y=1..11)!
  px.r(23, 8, 8, 3, _gold);
  px.r(23, 8, 3, 3, _goldHi);
  px.r(25, 9, 4, 2, _rose);
  px.r(24, 7, 6, 1, _goldHi);
  px.r(25, 6, 4, 1, _gold);
  px.r(26, 4, 2, 2, _goldHi);
  px.r(25, 3, 4, 1, _gold); // külah yıldız kolu
  px.r(26, 1, 2, 3, _goldHi); // uzun sivri külah
  px.p(27, 1, _gemDay);

  px.outline(_k);

  // Gece: kalp fenerler, üst yakut pencere, tepe taşı & peri ışıkları ışıl ışıl!
  _gem(px, 27, 1, t);
  if (t.dark) {
    px.lit(25, 9, 4, 2, _gemLit);
    px.lit(26, 9, 2, 1, _gemCore);
    for (final lx in const [12, 27, 41]) {
      px.lit(lx - 2, 35, 5, 3, _gemHalo);
      px.lit(lx - 1, 35, 3, 2, _gemLit);
      px.lit(lx, 36, 1, 1, _gemCore);
    }
    px.c.glow(27.0, 36.0, 22.0, 14.0, const Color(0xFFFFB0C8), 0.36, steps: 3);
  }
  for (final (lx, ly, r) in const [
    (5, 30, false),
    (10, 30, true),
    (16, 30, false),
    (22, 30, true),
    (32, 30, true),
    (38, 30, false),
    (44, 30, true),
    (48, 30, false),
  ]) {
    _fairyLight(px, lx, ly, t, rose: r);
  }
  _gazeboStringLights(px, t);
}
