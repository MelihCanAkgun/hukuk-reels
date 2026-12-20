// Çiftlik yapılarının görünüşleri (tarla, kümes, ambar, taş fırın), 1-5.
// seviye. Sözleşme: garden_look.dart, garden_shop_kinds.dart.
//
// - paintFarmLook(kind, variant, dir, level, t): [kind] çiftlik türü değilse
//   null. Tuval boyutu TAM OLARAK lookBox(kind, 0) (k.w + 2*side × k.h + top).
//   Ayak noktası alt orta (lookBox.ax/ay). dir yalnız 0 gelir (ayna çağıran
//   tarafından yapılır). Seviye 1 temel kutu içinde kalır; 2..5 başlık payına
//   büyüyebilir.
// - paintFarmBase(kind, t): 1. seviyenin temel boyutta (k.w × k.h, paysız)
//   görünüşü (market küçük resmi ve yedek çizim).

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_look.dart' show kLookMaxLevel, kTierHeadroom;
import 'garden_px.dart';
import 'garden_shop_kinds.dart';
import 'garden_time.dart';

const Set<String> kFarmLookKinds = {
  'cropPlot',
  'chickenCoop',
  'barn',
  'stoneOven',
};

PixelCanvas? paintFarmLook(
    String kind, int variant, int dir, int level, GardenTime t) {
  if (!kFarmLookKinds.contains(kind)) return null;
  final lv = level.clamp(1, kLookMaxLevel);
  return switch (kind) {
    'cropPlot' => _paintCropPlot(lv, t),
    'chickenCoop' => _paintChickenCoop(lv, t),
    'barn' => _paintBarn(lv, t),
    'stoneOven' => _paintStoneOven(lv, t),
    _ => null,
  };
}

PixelCanvas paintFarmBase(String kind, GardenTime t) {
  final k = kShopOnlyKinds[kind]!;
  final (top, side) = kTierHeadroom[kind] ?? (0, 0);
  final full = paintFarmLook(kind, 0, 0, 1, t)!;
  final out = PixelCanvas(k.w, k.h);
  out.blit(full, -side, -top);
  return out;
}

// ── Ortak palet (mevcut bahçe ressamlarıyla uyumlu) ──

const _k = Color(0xFF2E2018);

// Toprak (tarla)
const _soilHi = Color(0xFF96633D);
const _soilLt = Color(0xFF805130);
const _soil = Color(0xFF683F24);
const _soilDk = Color(0xFF4D2D18);
const _soilDp = Color(0xFF381F10);

// Sıcak ahşap & kabuk
const _woodHi = Color(0xFFE2B07E);
const _woodLt = Color(0xFFD19A68);
const _wood = Color(0xFFB07A4C);
const _woodDk = Color(0xFF7A4A2E);
const _woodDp = Color(0xFF5A3420);

const _barkLt = Color(0xFF8C5B38);
const _bark = Color(0xFF6B4226);
const _barkDk = Color(0xFF4D2D19);

// Krem, beyaz taş / mermer
const _creamHi = Color(0xFFFFFCF2);
const _cream = Color(0xFFF3EBDC);
const _creamMid = Color(0xFFDCD0BC);
const _creamDk = Color(0xFFB8A994);

const _marbleHi = Color(0xFFFFFFFF);
const _marble = Color(0xFFF4F1EC);
const _marbleMd = Color(0xFFDFDAD2);
const _marbleDk = Color(0xFFB8B2A8);
const _marbleDp = Color(0xFF8B857C);

// Taş (gündüz sıcak, kışın serin)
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

// Kil & tuğla
const _clayHi = Color(0xFFE0A47A);
const _clay = Color(0xFFC68258);
const _clayDk = Color(0xFF965B3A);
const _clayDp = Color(0xFF6B3E26);

const _brickHi = Color(0xFFD6785E);
const _brick = Color(0xFFB0523D);
const _brickDk = Color(0xFF82392A);
const _brickDp = Color(0xFF5B261C);

// Ambar / kümes kırmızısı
const _barnHi = Color(0xFFD9534F);
const _barn = Color(0xFFB83232);
const _barnDk = Color(0xFF8C2124);
const _barnDp = Color(0xFF5E1519);

// Soluk / eskitilmiş ahşap-kırmızı (L1 ambar)
const _agedHi = Color(0xFFB86B58);
const _aged = Color(0xFF944C3E);
const _agedDk = Color(0xFF6E352B);
const _agedDp = Color(0xFF4C231C);

// Kiremit, sedir, kayrak, teneke, bakır, demir, altın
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

const _tinHi = Color(0xFFC4CEDB);
const _tin = Color(0xFF96A3B4);
const _tinDk = Color(0xFF6A7789);
const _tinDp = Color(0xFF4A5464);

const _copperHi = Color(0xFFF2A46E);
const _copper = Color(0xFFCC6E3D);
const _copperDk = Color(0xFF944622);
const _copperDp = Color(0xFF642D14);

const _ironHi = Color(0xFF727084);
const _iron = Color(0xFF434150);
const _ironDk = Color(0xFF272532);

const _goldHi = Color(0xFFFFF6BE);
const _goldLt = Color(0xFFFFE26E);
const _gold = Color(0xFFFFC533);
const _goldDk = Color(0xFFC8881E);
const _goldDp = Color(0xFF8E5A10);

// Adaçayı, mavi sulama kabı, saman, ekmek
const _sageHi = Color(0xFFA4D0A0);
const _sage = Color(0xFF6F9F72);
const _sageDk = Color(0xFF4C7650);

const _canHi = Color(0xFFA8D8F0);
const _can = Color(0xFF64A4CC);
const _canDk = Color(0xFF3E749A);

const _strawHi = Color(0xFFFFEC94);
const _straw = Color(0xFFDDB04A);
const _strawDk = Color(0xFFB5822E);

const _breadHi = Color(0xFFF6C674);
const _bread = Color(0xFFD68D3E);
const _breadDk = Color(0xFF9C5C20);

// Cam, gül, kırmızı, yapraklar, kar
const _glassHi = Color(0xFFE6F8FF);
const _glass = Color(0xFFA2D8EE);

const _roseHi = Color(0xFFFFCCE0);
const _rose = Color(0xFFFF6E9C);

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
const _icicle = Color(0xFFDDEFFF);

// Ateş & ışıklar
const _emberDeep = Color(0xFF4A1812);
const _emberRed = Color(0xFFD93C1E);
const _emberOrg = Color(0xFFFF8224);
const _emberYel = Color(0xFFFFD64A);
const _glowCore = Color(0xFFFFFBE0);
const _glowHi = Color(0xFFFFE9A8);
const _glow = Color(0xFFFFC867);
const _glowWarm = Color(0xFFFF9A3C);
const _glowHalo = Color(0x48FFD870);

const _gemCore = Color(0xFFFFF4FA);
const _gemLit = Color(0xFFFF6EA4);
const _gemHalo = Color(0x4CFF6E9C);

const _buntingCols = [
  Color(0xFFFF5E78),
  Color(0xFFFFD24A),
  Color(0xFF66D284),
  Color(0xFF64B8FF),
  Color(0xFFFF96C8),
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

void _snowCap(GPx px, int x, int y, int w) {
  if (w <= 0) return;
  px.r(x, y, w, 1, _snow);
  px.r(x, y, max(1, (w * 2) ~/ 3), 1, _white);
  if (w >= 4) px.p(x + w - 1, y, _snowSh);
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

void _heart3(GPx px, int cx, int topY, GardenTime t, {bool lit = false}) {
  if (lit && t.dark) {
    px.lit(cx - 1, topY, 1, 1, _gemCore);
    px.lit(cx + 1, topY, 1, 1, _gemLit);
    px.lit(cx - 1, topY + 1, 3, 1, _gemLit);
    px.lit(cx, topY + 1, 1, 1, _gemCore);
    px.lit(cx, topY + 2, 1, 1, _rose);
  } else {
    px.p(cx - 1, topY, _roseHi);
    px.p(cx + 1, topY, _red);
    px.r(cx - 1, topY + 1, 3, 1, _red);
    px.p(cx - 1, topY + 1, _rose);
    px.p(cx + 1, topY + 1, _redDk);
    px.p(cx, topY + 2, _redDk);
  }
}

void _heart5(GPx px, int cx, int topY, GardenTime t, {bool lit = false}) {
  if (lit && t.dark) {
    px.lit(cx - 1, topY, 1, 1, _gemCore);
    px.lit(cx + 1, topY, 1, 1, _gemLit);
    px.lit(cx - 2, topY + 1, 5, 1, _gemLit);
    px.lit(cx - 1, topY + 1, 2, 1, _gemCore);
    px.lit(cx - 1, topY + 2, 3, 1, _rose);
    px.lit(cx, topY + 2, 1, 1, _gemCore);
    px.lit(cx, topY + 3, 1, 1, _red);
  } else {
    px.p(cx - 1, topY, _roseHi);
    px.p(cx + 1, topY, _red);
    px.r(cx - 2, topY + 1, 5, 1, _red);
    px.p(cx - 2, topY + 1, _roseHi);
    px.p(cx - 1, topY + 1, _rose);
    px.p(cx + 2, topY + 1, _redDk);
    px.r(cx - 1, topY + 2, 3, 1, _red);
    px.p(cx + 1, topY + 2, _redDk);
    px.p(cx, topY + 3, _redDp);
  }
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

void _brickRect(GPx px, int x, int y, int w, int h) {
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

void _flowerBox(GPx px, int x, int y, int w, GardenTime t) {
  final (lfDk, lf, lfHi, flA, flB) = _flora(t);
  px.r(x, y, w, 2, _wood);
  px.r(x, y, w, 1, _woodHi);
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
  }
}

void _drawWindow(GPx px, int x, int y, int w, int h,
    {Color frame = _cream, bool cross = true}) {
  px.r(x, y, w, h, frame);
  px.r(x + 1, y + 1, w - 2, h - 2, _glass);
  px.p(x + 1, y + 1, _glassHi);
  if (cross && w >= 5 && h >= 5) {
    px.r(x + w ~/ 2, y + 1, 1, h - 2, frame);
    px.r(x + 1, y + h ~/ 2, w - 2, 1, frame);
  }
}

void _litWindow(GPx px, int x, int y, int w, int h, GardenTime t,
    {Color frame = _cream, bool cross = true}) {
  if (!t.dark) return;
  px.lit(x + 1, y + 1, w - 2, h - 2, _glowHi);
  if (h >= 5) px.lit(x + 1, y + h - 3, w - 2, 2, _glow);
  if (cross && w >= 5 && h >= 5) {
    px.lit(x + w ~/ 2, y + 1, 1, h - 2, frame);
    px.lit(x + 1, y + h ~/ 2, w - 2, 1, frame);
  }
}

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

/// Klasik iki eğimli (kırık/gambrel) ambar çatısı; kışın kar şapkalı.
void _gambrelRoof(
  GPx px,
  double cx,
  int topY,
  int midY,
  int botY,
  double midHalf,
  double botHalf,
  Color hi,
  Color md,
  Color dk,
  Color edge,
  GardenTime t, {
  int snowDepthOffset = 3,
}) {
  final upperSpan = max(1, midY - topY);
  final lowerSpan = max(1, botY - midY);
  for (var y = topY; y <= botY; y++) {
    final double half;
    if (y <= midY) {
      final f = (y - topY) / upperSpan;
      half = 1.0 + (midHalf - 1.0) * f;
    } else {
      final f = (y - midY) / lowerSpan;
      half = midHalf + (botHalf - midHalf) * f;
    }
    final x0 = (cx - half).round();
    final x1 = (cx + half).round();
    final lower = (botY - y).isEven;
    for (var x = x0; x <= x1; x++) {
      var col = lower ? dk : md;
      if (!lower && (x + y) % 4 == 0) col = dk;
      if (!lower && x < cx - half * 0.12) col = hi;
      if (y == midY && x > x0 && x < x1) col = edge;
      if (x == x0 || x == x1 || y == botY) col = edge;
      if (t.winter && y <= botY - snowDepthOffset + (x ~/ 3) % 2) {
        col = x > cx + half * 0.35 ? _snowSh : (y <= topY + 2 ? _white : _snow);
      }
      px.p(x, y, col);
    }
  }
}

/// Dikey tahta duvar (ambar ve kümes için).
void _plankWall(
    GPx px, int x, int y, int w, int h, Color hi, Color md, Color dk, Color dp,
    {int step = 3}) {
  px.r(x, y, w, h, md);
  px.r(x, y, 2, h, hi);
  px.r(x + w - 2, y, 2, h, dk);
  for (var pxX = x + step; pxX < x + w - 1; pxX += step) {
    px.r(pxX, y, 1, h, dp);
  }
  px.r(x, y, w, 1, dp); // saçak altı gölgesi
}

// ============================================================================
// 1. TARLA — cropPlot (lookBox 34×20, base 30×16 @ ox=2, oy=4)
//    Ekin katmanı üstüne çizilir (28×24, alt kenar y=17, ortalı x=3..30).
//    Orta toprak alanı temiz ve okunaklı kalır; seviye merdiveni ÇERÇEVEDİR.
// ============================================================================

PixelCanvas _paintCropPlot(int lv, GardenTime t) {
  final px = GPx.size(34, 20, t.soft);
  final (stHi, stLt, stMd, stDk, stDp) = _stone(t);

  /// 3-4 yatay karıklı temiz sürülmüş toprak yatağı.
  void drawFurrows(int x0, int y0, int w, int h) {
    px.r(x0, y0, w, h, _soil);
    px.r(x0, y0, w, 1, _soilDp); // üst çerçeve iç gölgesi
    // Yatay karıklar (her 2-3px'te bir aydınlık sırt + koyu yarık).
    var row = 0;
    for (var y = y0 + 1; y < y0 + h; y++) {
      final phase = (y - (y0 + 1)) % 3;
      if (phase == 0) {
        px.r(x0 + 1, y, w - 2, 1, _soilLt);
        for (var x = x0 + 2; x < x0 + w - 2; x += 4) {
          px.p(x + (row.isOdd ? 1 : 0), y, _soilHi);
        }
        row++;
      } else if (phase == 2) {
        px.r(x0 + 1, y, w - 2, 1, _soilDk);
        for (var x = x0 + 3; x < x0 + w - 2; x += 5) {
          px.p(x, y, _soilDp);
        }
      }
    }
    // Yan iç gölgeler.
    px.r(x0, y0, 1, h, _soilDp);
    px.r(x0 + w - 1, y0, 1, h, _soilDk);
    // Kışın hafif don ışıltısı (toprak yine ekilebilir kahverengi kalır).
    if (t.winter) {
      px.p(x0 + 2, y0 + 1, _snowSh);
      px.p(x0 + w - 3, y0 + 1, _icicle);
      px.p(x0 + 4, y0 + h - 2, _icicle);
      px.p(x0 + w - 5, y0 + h - 1, _snowSh);
    }
  }

  switch (lv) {
    case 1:
      // L1: Temel kutu içinde (x=2..31, y=4..19) gevşek toprak yatağı + birkaç taş.
      // Ovalleştirilmiş doğal toprak yaması (x=5..28, y=7..16).
      px.r(6, 7, 22, 10, _soilDk);
      px.r(5, 8, 24, 8, _soilDk);
      drawFurrows(6, 8, 22, 8);
      // Kenarlarda küçük tarla taşları ve toprak kesekleri.
      px.r(4, 9, 2, 2, stMd);
      px.p(4, 9, stHi);
      px.r(28, 8, 2, 2, stDk);
      px.p(28, 8, stLt);
      px.r(7, 16, 3, 2, stMd);
      px.p(7, 16, stHi);
      px.p(9, 17, stDk);
      px.r(24, 16, 2, 2, stLt);
      px.p(25, 17, stDk);
      px.p(15, 7, stLt);
      px.p(22, 7, _soilDp);
      px.p(5, 15, _soilLt);
      if (t.winter) {
        px.p(4, 9, _white);
        px.p(7, 16, _snow);
        px.p(28, 8, _snow);
      }
      px.outline(_k);

    case 2:
      // L2: Ahşap kalas çerçeveli tarla (x=3..30, y=6..18).
      // Dış ahşap çerçeve + önde 2px derinlik.
      px.r(3, 6, 28, 12, _wood);
      px.r(3, 6, 28, 1, _woodHi);
      px.r(3, 6, 1, 12, _woodLt);
      px.r(30, 6, 1, 12, _woodDk);
      // Ön 3/4 kalas yüzeyi (y=16..18).
      px.r(3, 16, 28, 2, _woodDk);
      px.r(3, 16, 28, 1, _wood);
      px.r(3, 17, 28, 1, _woodDp);
      // Kalas ek yerleri ve çiviler.
      for (final nx in const [4, 16, 29]) {
        px.p(nx, 6, _woodDp);
        px.p(nx, 16, _woodDp);
      }
      drawFurrows(5, 7, 24, 9);
      if (t.winter) {
        _snowCap(px, 3, 6, 10);
        _snowCap(px, 21, 6, 10);
        px.r(4, 16, 6, 1, _snow);
      }
      px.outline(_k);

    case 3:
      // L3: Boyalı (adaçayı & krem) ahşap çerçeve + 4 köşe direği (x=2..31, y=4..18).
      // Ana çerçeve (x=2..31, y=6..18).
      px.r(2, 6, 30, 12, _sage);
      px.r(2, 6, 30, 1, _sageHi);
      px.r(2, 6, 2, 12, _sageHi);
      px.r(30, 6, 2, 12, _sageDk);
      // Ön boyalı duvar (3px derinlik: y=16..18).
      px.r(2, 16, 30, 3, _sage);
      px.r(2, 16, 30, 1, _creamHi);
      px.r(2, 18, 30, 1, _sageDk);
      for (var sx = 8; sx <= 26; sx += 6) {
        px.r(sx, 17, 1, 2, _sageDk);
      }
      // 4 köşe direği (arka direkler biraz yükselir).
      for (final cx in const [2, 29]) {
        px.r(cx, 4, 3, 3, _cream);
        px.r(cx, 4, 3, 1, _creamHi);
        px.r(cx + 2, 4, 1, 3, _creamDk);
        // Ön köşe direkleri
        px.r(cx, 15, 3, 4, _cream);
        px.r(cx, 15, 2, 1, _creamHi);
        px.r(cx + 2, 15, 1, 4, _creamDk);
      }
      drawFurrows(5, 7, 24, 9);
      if (t.winter) {
        _snowCap(px, 2, 4, 3);
        _snowCap(px, 29, 4, 3);
        _snowCap(px, 7, 6, 20);
      }
      px.outline(_k);

    case 4:
      // L4: Taş ve tuğla yükseltilmiş tarh + sağ köşede net sulama kabı (x=1..32, y=2..18).
      // Tuğla/taş gövde (x=1..31, y=6..18).
      _brickRect(px, 1, 6, 30, 13);
      // Üst kesme taş kenar pervazı.
      px.r(1, 5, 30, 2, stLt);
      px.r(1, 5, 16, 1, stHi);
      px.r(27, 5, 4, 2, stDk);
      for (var sx = 6; sx < 30; sx += 6) {
        px.r(sx, 5, 1, 2, stDp);
      }
      // Ön alt taş kaide çizgisi.
      _stonePlinth(px, 1, 17, 30, 2, t, step: 6);
      drawFurrows(4, 7, 24, 9);
      // Sağ arka köşede sevimli mavi teneke sulama kabı (başlık payında net siluet, y=2..8).
      // Kulp (sağda kavisli)
      px.r(31, 4, 2, 1, _canDk);
      px.r(32, 5, 1, 2, _canDk);
      px.p(31, 7, _canDk);
      // Gövde (x=28..31, y=4..8)
      px.r(28, 4, 4, 5, _can);
      px.r(28, 4, 2, 5, _canHi);
      px.r(31, 4, 1, 5, _canDk);
      px.r(28, 3, 3, 1, _canDk); // üst ağız kenarı
      // Yukarı-sola uzanan uzun emzik + altın süzgeç ucu (çim üstünde net okunur!)
      px.p(27, 6, _canHi);
      px.p(26, 5, _canHi);
      px.p(25, 4, _can);
      px.r(24, 2, 2, 2, _gold); // süzgeç başlığı
      px.p(24, 2, _goldHi);
      if (t.winter) {
        _snowCap(px, 2, 5, 20);
        px.p(29, 3, _white);
      }
      px.outline(_k);

    default:
      // L5: Beyaz mermer/taş yükseltilmiş tarh + altın şerit + köşelerde kalp
      // işaretleri + sol arka köşede zarif fener direği (başlık payını kullanır!).
      // Sol arka fener direği: ince 1px demir direk + kavisli kol + 1px boşlukla asılı fener!
      px.r(2, 1, 1, 6, _iron);
      px.p(2, 1, _ironHi);
      px.r(2, 1, 5, 1, _gold); // üst kol
      px.p(2, 1, _goldHi);
      px.p(5, 2, _goldDk); // asma halkası
      // Asılı minik fener (x=4..6, y=3..6, x=3 boş kalır -> net fener direği silueti!)
      px.r(4, 3, 3, 1, _gold);
      px.p(4, 3, _goldHi);
      px.r(4, 4, 3, 2, _glass);
      px.p(4, 4, _glassHi);
      px.r(4, 6, 3, 1, _goldDk);

      // Mermer yükseltilmiş yatak (x=1..32, y=6..18).
      px.r(1, 6, 32, 13, _marble);
      px.r(1, 6, 18, 1, _marbleHi);
      px.r(1, 6, 2, 13, _marbleHi);
      px.r(31, 6, 2, 13, _marbleDk);
      // Ön duvar mermer derzleri ve belirgin ALTIN şerit.
      px.r(1, 16, 32, 3, _marbleMd);
      px.r(1, 16, 32, 1, _gold);
      px.r(1, 16, 12, 1, _goldLt);
      px.r(1, 17, 32, 1, _goldDk);
      px.r(1, 18, 32, 1, _marbleDp);
      for (var mx = 7; mx <= 27; mx += 5) {
        px.p(mx, 18, _marbleDk);
      }
      // Sağ arka altın süs topuzu.
      px.r(30, 4, 3, 2, _gold);
      px.p(30, 4, _goldHi);
      // Toprak içi (temiz, ferah 24×9).
      drawFurrows(5, 7, 24, 9);
      // Ön köşelerde minik kalp işaretleri!
      _heart3(px, 2, 14, t, lit: true);
      _heart3(px, 31, 14, t, lit: true);
      if (t.winter) {
        _snowCap(px, 8, 6, 20);
        px.p(4, 3, _white);
      }
      px.outline(_k);
      // Gece fener ve köşe kalpleri sıcak parlar.
      if (t.dark) {
        px.lit(4, 4, 3, 2, _glowHi);
        px.lit(5, 4, 1, 2, _glowCore);
        px.lit(3, 4, 1, 2, _glowHalo);
        px.lit(7, 4, 1, 2, _glowHalo);
        px.c.glow(5.0, 5.0, 6.0, 5.0, _glowWarm, 0.36, steps: 2);
        _heart3(px, 2, 14, t, lit: true);
        _heart3(px, 31, 14, t, lit: true);
      }
  }
  return px.c;
}

// ============================================================================
// 2. KÜMES — chickenCoop (lookBox 36×38, base 30×28 @ ox=3, oy=10)
//    L1: Kaba tahta, kısa ayaklar, rampa, folluk, saman, teneke çatı
//    L2: Kırmızı boyalı + beyaz pervaz, daha düzenli çatı & rampa
//    L3: Daha büyük, kiremit çatı, çitli mini gezinme avlusu
//    L4: İki katlı, çiçeklikli pencere, rüzgar gülü
//    L5: Masalsı kır evi kümesi, kalp pencere, altın horoz rüzgar gülü, peri ışıkları
// ============================================================================

PixelCanvas _paintChickenCoop(int lv, GardenTime t) {
  final px = GPx.size(36, 38, t.soft);
  final (_, stLt, _, _, _) = _stone(t);

  /// Küçük tavuk rampası (çıtalarıyla).
  void drawRamp(int xTop, int yTop, int len, Color woodCol, Color hiCol) {
    for (var i = 0; i < len; i++) {
      final rx = xTop - i ~/ 2;
      final ry = yTop + i;
      px.r(rx, ry, 5, 1, i.isEven ? woodCol : hiCol);
      px.p(rx + 4, ry, _woodDp);
    }
  }

  /// Saman demeti tutamları (düz tabanlı, yukarı tutamlı).
  void drawStraw(int x, int y, int w) {
    px.r(x, y, w, 1, _strawDk);
    px.r(x, y - 1, w, 1, _straw);
    for (var sx = x; sx < x + w; sx += 2) {
      px.p(sx, y - 1, _strawHi);
    }
  }

  /// Altın horoz rüzgar gülü (L5 zirve, cx ortalı).
  void drawRoosterVane(int cx, int poleBotY) {
    // Direk ve yön kolu
    px.r(cx, poleBotY - 5, 1, 6, _goldDk);
    px.p(cx, poleBotY - 5, _goldHi);
    px.r(cx - 3, poleBotY - 2, 7, 1, _gold);
    px.p(cx - 3, poleBotY - 2, _goldHi);
    // Minik altın horoz silueti (sağa bakan, keskin kuyruk & ibik)
    px.r(cx - 1, poleBotY - 5, 3, 2, _gold);
    px.p(cx - 2, poleBotY - 6, _goldLt);
    px.p(cx - 3, poleBotY - 6, _goldHi);
    px.p(cx - 2, poleBotY - 5, _goldDk);
    px.p(cx + 1, poleBotY - 6, _goldHi);
    px.p(cx + 2, poleBotY - 6, _red);
    px.p(cx + 1, poleBotY - 7, _redHi);
  }

  switch (lv) {
    case 1:
      // L1: Temel kutu içinde (x=3..32, y=10..37) kaba tahta kümes + teneke çatı.
      // 4 kısa ahşap ayak (y=31..36).
      for (final lx in const [8, 22]) {
        px.r(lx, 31, 2, 6, _bark);
        px.r(lx, 31, 1, 6, _wood);
      }
      // Yerde dağınık saman.
      drawStraw(12, 35, 9);
      // Ana kaba tahta kümes gövdesi (x=7..24, y=19..31).
      _plankWall(px, 7, 19, 18, 12, _woodLt, _wood, _woodDk, _barkDk, step: 3);
      // Sağ yan folluk kutusu (x=25..30, y=24..30) + saman + kapak.
      px.r(25, 25, 5, 5, _wood);
      px.r(25, 25, 5, 1, _woodHi);
      px.r(29, 25, 1, 5, _woodDp);
      px.r(25, 24, 6, 1, _barkLt); // eğimli kapak
      drawStraw(26, 26, 3);
      // Küçük kemerli tavuk kapısı (x=10..14, y=24..30) + rampa.
      px.r(10, 24, 5, 7, _woodDp);
      px.r(11, 25, 3, 6, const Color(0xFF24160E));
      px.p(12, 24, const Color(0xFF24160E));
      drawRamp(9, 31, 6, _wood, _woodHi);
      // Küçük havalandırma delikleri.
      px.r(18, 22, 4, 3, _woodDp);
      px.r(19, 23, 2, 1, const Color(0xFF24160E));
      // Oluklu teneke eğimli çatı (x=5..26, y=13..19).
      for (var y = 13; y <= 19; y++) {
        final f = (y - 13) / 6.0;
        final x0 = (13 - 8 * f).round();
        final x1 = (18 + 8 * f).round();
        for (var x = x0; x <= x1; x++) {
          var col = (x % 2 == 0) ? _tin : _tinDk;
          if (x < 14 && x % 2 == 0) col = _tinHi;
          if (y == 19) col = _tinDp;
          if (t.winter && y <= 16 + (x ~/ 3) % 2) {
            col = x > 18 ? _snowSh : (y <= 14 ? _white : _snow);
          }
          px.p(x, y, col);
        }
      }
      if (t.winter) {
        _snowCap(px, 25, 24, 6);
        px.r(16, 35, 5, 1, _snow);
      }
      px.outline(_k);

    case 2:
      // L2: Kırmızı boyalı kümes + beyaz pervaz + daha düzgün beşik çatı (x=3..32, y=9..37).
      for (final lx in const [7, 23]) {
        px.r(lx, 31, 2, 6, _woodDk);
        px.r(lx, 31, 1, 6, _woodLt);
      }
      drawStraw(12, 35, 11);
      // Kırmızı gövde (x=6..25, y=18..31) + beyaz köşe pervazları.
      _plankWall(px, 6, 18, 20, 13, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(6, 18, 2, 13, _cream);
      px.r(6, 18, 1, 13, _creamHi);
      px.r(24, 18, 2, 13, _creamMid);
      px.r(6, 30, 20, 1, _cream);
      // Yan folluk (kırmızı + beyaz kapak + saman + minik yumurta).
      px.r(26, 24, 6, 6, _barn);
      px.r(26, 23, 7, 2, _cream);
      px.r(26, 23, 5, 1, _creamHi);
      drawStraw(27, 26, 4);
      px.p(28, 25, _white); // yumurta ucu
      // Beyaz çerçeveli kapı + düzgün rampa.
      px.r(9, 23, 6, 8, _cream);
      px.r(10, 24, 4, 7, const Color(0xFF24160E));
      drawRamp(9, 31, 6, _woodLt, _woodHi);
      // Küçük kare pencere (gece yanar).
      _drawWindow(px, 18, 21, 5, 5, frame: _cream);
      // Sedir kiremit beşik çatı + beyaz saçak.
      _gableRoof(px, 15.5, 9, 18, 1.0, 12.2, _shingleHi, _shingle, _shingleDk,
          _shingleEdge, t,
          snowDepthOffset: 3);
      px.r(4, 18, 24, 1, _creamHi);
      if (t.winter) {
        _snowCap(px, 26, 23, 7);
      }
      px.outline(_k);
      _litWindow(px, 18, 21, 5, 5, t, frame: _cream);
      if (t.dark) {
        px.c.glow(20.5, 23.5, 5.0, 4.5, _glowWarm, 0.30, steps: 2);
      }

    case 3:
      // L3: Daha büyük kırmızı kümes + kiremit çatı + sağda çitli mini gezinme avlusu (x=1..34, y=6..37).
      // Sağda ferah çitli mini gezinme avlusu (x=21..34, y=26..36).
      px.r(21, 35, 13, 1, _woodDk); // avlu alt eşiği
      drawStraw(22, 34, 11);
      // Yerde küçük mavi yemlik kabı
      px.r(26, 33, 4, 2, _can);
      px.r(26, 33, 4, 1, _strawHi);
      // İnce aralıklı çit çıtaları + iki yatay kuşak (havalı görünüm)
      px.r(22, 27, 12, 1, _woodLt);
      px.r(22, 31, 12, 1, _wood);
      for (var fx = 23; fx <= 33; fx += 3) {
        px.r(fx, 26, 1, 10, _woodHi);
      }
      px.r(33, 25, 2, 11, _wood);
      px.r(33, 25, 1, 11, _woodHi);

      // Sol/orta büyük kümes gövdesi (x=3..23, y=16..31) + kısa ayaklar.
      for (final lx in const [4, 20]) {
        px.r(lx, 31, 2, 6, _woodDk);
        px.r(lx, 31, 1, 6, _woodLt);
      }
      drawStraw(6, 35, 13);
      _plankWall(px, 3, 16, 20, 15, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(3, 16, 2, 15, _cream);
      px.r(21, 16, 2, 15, _creamMid);
      px.r(3, 30, 20, 1, _cream);
      // Kapı + avlu tarafına bakan rampa
      px.r(7, 22, 6, 9, _cream);
      px.r(8, 23, 4, 8, const Color(0xFF24160E));
      drawRamp(7, 31, 6, _woodLt, _woodHi);
      // Pencere
      _drawWindow(px, 14, 19, 6, 5, frame: _cream);
      // Kiremit gül-kırmızı çatı (y=6..16).
      _gableRoof(
          px, 12.5, 6, 16, 1.0, 12.2, _tileHi, _tile, _tileDk, _tileEdge, t,
          snowDepthOffset: 3);
      px.r(1, 16, 24, 1, _creamHi);
      if (t.winter) {
        _snowCap(px, 22, 25, 12);
      }
      px.outline(_k);
      _litWindow(px, 14, 19, 6, 5, t, frame: _cream);
      if (t.dark) {
        px.c.glow(17.0, 21.5, 5.5, 4.5, _glowWarm, 0.32, steps: 2);
      }

    case 4:
      // L4: İki katlı ahşap-krem & kırmızı kümes + çiçeklikli pencere + ince rüzgar gülü (x=1..34, y=1..37).
      // Rüzgar gülü (çatı tepesinde net siluet, x=17, y=1..7).
      px.r(17, 1, 1, 7, _iron);
      px.p(17, 1, _goldHi); // tepe topuzu
      px.r(13, 3, 9, 1, _ironHi); // yön oku
      px.p(21, 2, _ironHi); // ok ucu
      px.p(21, 4, _iron);
      px.p(13, 2, _ironDk); // kuyruk kanadı
      px.p(13, 4, _ironDk);

      // Alt kat: taş temel + yarı-açık çitli gezinme katı (x=3..32, y=26..36).
      _stonePlinth(px, 2, 35, 32, 2, t, step: 5);
      px.r(3, 26, 30, 9, _woodDk);
      px.r(5, 27, 26, 8, const Color(0xFF2D1D14)); // alt gölge boşluk
      drawStraw(6, 33, 24);
      // Alt kat çit direkleri & rampa
      for (var fx = 5; fx <= 29; fx += 4) {
        px.r(fx, 26, 1, 9, _woodLt);
      }
      px.r(4, 29, 28, 1, _wood);
      drawRamp(9, 26, 9, _wood, _woodHi);

      // Üst kat: krem + kırmızı kır evi gövdesi (x=4..31, y=15..26).
      px.r(4, 15, 28, 11, _cream);
      px.r(4, 15, 2, 11, _barn);
      px.r(30, 15, 2, 11, _barnDk);
      px.r(4, 25, 28, 2, _barn);
      px.r(4, 25, 28, 1, _barnHi);
      // Üst kapıcık (sol) + çiçeklikli pencere (sağ)
      px.r(8, 19, 5, 6, _woodDk);
      px.r(9, 20, 3, 5, const Color(0xFF24160E));
      _drawWindow(px, 18, 16, 7, 6, frame: _barnDk);
      _flowerBox(px, 17, 23, 9, t);
      // Sağ yanda çıkıntılı folluk
      px.r(31, 20, 4, 6, _barn);
      px.r(31, 19, 4, 1, _slateHi);
      drawStraw(32, 22, 2);

      // Kayrak mavi-gri dik beşik çatı (y=7..15).
      _gableRoof(
          px, 17.5, 7, 15, 1.5, 15.8, _slateHi, _slate, _slateDk, _slateEdge, t,
          snowDepthOffset: 3);
      px.r(2, 15, 32, 1, _creamHi);
      if (t.winter) {
        _snowCap(px, 31, 19, 4);
      }
      px.outline(_k);
      _litWindow(px, 18, 16, 7, 6, t, frame: _barnDk);
      if (t.dark) {
        px.c.glow(21.5, 19.0, 6.5, 5.0, _glowWarm, 0.34, steps: 2);
      }

    default:
      // L5: Masalsı kır evi kümesi — altın horoz rüzgar gülü, kalp pencere,
      // çiçeklik, taş kaideli alt avlu ve peri ışıkları (TAM 36×38).
      drawRoosterVane(18, 7);

      // Alt kat taş kaide & kemerli mini avlu (x=2..33, y=26..36).
      _stonePlinth(px, 1, 35, 34, 2, t, step: 5);
      px.r(2, 26, 32, 9, _marbleMd);
      px.r(2, 26, 2, 9, _marbleHi);
      px.r(32, 26, 2, 9, _marbleDk);
      // Avlu iç boşluğu + altın detaylı çit + saman + rampa.
      px.r(5, 27, 26, 8, const Color(0xFF342218));
      drawStraw(6, 33, 24);
      for (var fx = 6; fx <= 29; fx += 3) {
        px.r(fx, 27, 1, 8, _cream);
      }
      px.r(5, 29, 26, 1, _gold);
      drawRamp(9, 26, 9, _woodLt, _woodHi);

      // Üst kat krem-mermer kır evi gövdesi (x=3..32, y=14..26) + gül-kırmızı çerçeve.
      px.r(3, 14, 30, 12, _cream);
      px.r(3, 14, 2, 12, _creamHi);
      px.r(31, 14, 2, 12, _creamDk);
      px.r(3, 25, 30, 2, _gold);
      px.r(3, 25, 14, 1, _goldHi);
      // Sol küçük tavuk kapısı (altın çerçeveli)
      px.r(7, 18, 6, 7, _goldDk);
      px.r(8, 19, 4, 6, const Color(0xFF24160E));
      // Sağ pencere + çiçeklik
      _drawWindow(px, 22, 16, 7, 6, frame: _goldDk);
      _flowerBox(px, 21, 23, 9, t);
      // Sağ folluk + altın kenar
      px.r(32, 20, 3, 6, _cream);
      px.r(32, 19, 3, 1, _tileHi);
      drawStraw(33, 22, 2);

      // Gül-kırmızı şık kır evi çatısı + altın mahya (y=7..15).
      _gableRoof(
          px, 17.5, 7, 15, 1.5, 16.2, _tileHi, _tile, _tileDk, _tileEdge, t,
          snowDepthOffset: 3);
      px.r(2, 15, 32, 1, _goldHi);
      px.r(16, 7, 4, 1, _goldHi);
      // Çatı kalkanı ortasında KALP PENCERE! (x=15..20, y=10..14).
      px.r(14, 9, 8, 6, _cream);
      px.r(14, 9, 8, 1, _gold);
      _heart5(px, 18, 10, t, lit: true);

      if (t.winter) {
        _snowCap(px, 32, 19, 3);
        px.p(2, 16, stLt);
      }
      px.outline(_k);
      _litWindow(px, 22, 16, 7, 6, t, frame: _goldDk);
      _heart5(px, 18, 10, t, lit: true);
      // Saçak boyunca peri ışıkları!
      for (var i = 0; i < 8; i++) {
        final lx = 4 + i * 4;
        final ly = 16 + (i.isOdd ? 1 : 0);
        if (!t.dark) {
          px.p(lx, ly, i.isOdd ? _rose : _gold);
        } else {
          _fairyLight(px, lx, ly, t, rose: i.isOdd, halo: true);
        }
      }
      if (t.dark) {
        px.c.glow(18.0, 12.0, 6.5, 5.5, _gemLit, 0.30, steps: 2);
        px.c.glow(25.5, 19.0, 6.0, 5.0, _glowWarm, 0.34, steps: 2);
      }
  }
  return px.c;
}

// ============================================================================
// 3. AMBAR — barn (lookBox 48×52, base 40×40 @ ox=4, oy=12)
//    L1: Küçük eskitilmiş ahşap ambar kulübesi
//    L2: Klasik kırmızı ambar + büyük beyaz X kapılar + samanlık
//    L3: Daha büyük kırmızı ambar + yanda tahıl silosu
//    L4: Taş alt kat, iki yanda iki silo, çatıda kubbe (cupola)
//    L5: Görkemli ambar, altın tepeli kubbe, samanlıkta kalp amblemi, bayrak süsü
// ============================================================================

PixelCanvas _paintBarn(int lv, GardenTime t) {
  final px = GPx.size(48, 52, t.soft);
  final (stHi, stLt, stMd, stDk, stDp) = _stone(t);

  /// İkonik çift kanatlı X-kuşaklı ambar kapısı.
  void drawXDoors(int x, int y, int w, int h,
      {required Color panel,
      required Color panelDk,
      required Color trim,
      required Color trimHi,
      Color hinge = _iron}) {
    // Dış çerçeve
    px.r(x, y, w, h, trim);
    px.r(x, y, w, 1, trimHi);
    px.r(x, y, 1, h, trimHi);
    // İki kapı kanadı (koyu panel üstünde keskin X çaprazları)
    final half = (w - 3) ~/ 2;
    final lx0 = x + 1, rx0 = x + 2 + half;
    px.r(lx0, y + 1, half, h - 2, panelDk);
    px.r(rx0, y + 1, half, h - 2, panelDk);
    px.r(lx0 + 1, y + 2, max(1, half - 2), max(1, h - 4), panel);
    px.r(rx0 + 1, y + 2, max(1, half - 2), max(1, h - 4), panel);
    px.r(x + 1 + half, y + 1, 1, h - 2, _barnDp); // orta birleşim
    // Her kanatta net X çapraz kuşaklar
    px.line(lx0, y + 1, lx0 + half - 1, y + h - 2, trim);
    px.line(lx0 + half - 1, y + 1, lx0, y + h - 2, trim);
    px.line(rx0, y + 1, rx0 + half - 1, y + h - 2, trim);
    px.line(rx0 + half - 1, y + 1, rx0, y + h - 2, trim);
    // Menteşeler & kapı kolları (X'i kesmeden)
    px.p(lx0, y + 3, hinge);
    px.p(lx0, y + h - 4, hinge);
    px.p(rx0 + half - 1, y + 3, hinge);
    px.p(rx0 + half - 1, y + h - 4, hinge);
    px.r(lx0 + half - 1, y + h ~/ 2 - 1, 1, 2, hinge);
    px.r(rx0, y + h ~/ 2 - 1, 1, 2, hinge);
  }

  /// Silindirik tahıl silosu (x0..x0+w-1, topY..botY).
  void drawSilo(int x0, int w, int topY, int botY,
      {required Color domeHi,
      required Color dome,
      required Color domeDk,
      bool goldTrim = false}) {
    final domeH = 5;
    final bodyTop = topY + domeH;
    // Silo gövdesi (yatay kuşaklı taş/metal)
    px.r(x0, bodyTop, w, botY - bodyTop + 1, stMd);
    px.r(x0, bodyTop, 2, botY - bodyTop + 1, stLt);
    px.r(x0, bodyTop, 1, botY - bodyTop + 1, stHi);
    px.r(x0 + w - 2, bodyTop, 2, botY - bodyTop + 1, stDk);
    for (var y = bodyTop + 3; y < botY - 1; y += 4) {
      px.r(x0, y, w, 1, goldTrim ? _goldDk : stDp);
      if (goldTrim) px.p(x0 + 1, y, _goldHi);
    }
    // Küçük dikey silo pencereleri
    final mx = x0 + w ~/ 2;
    for (var y = bodyTop + 6; y < botY - 8; y += 8) {
      px.r(mx - 1, y, 2, 3, _ironDk);
      px.p(mx - 1, y, _glass);
    }
    // Kubbeli tepe
    final cx = x0 + (w - 1) / 2.0;
    for (var dy = 0; dy < domeH; dy++) {
      final f = (dy + 1) / domeH;
      final half = (w / 2.0) * sqrt(f);
      final lx = (cx - half + 0.5).floor();
      final rx = (cx + half - 0.5).ceil();
      for (var x = lx; x <= rx; x++) {
        var col = x < cx - 0.5 ? domeHi : (x > cx + 1.2 ? domeDk : dome);
        if (t.winter && dy <= 2) {
          col = x > cx + 1 ? _snowSh : (dy == 0 ? _white : _snow);
        }
        px.p(x, topY + dy, col);
      }
    }
    px.r(x0, bodyTop, w, 1, goldTrim ? _gold : domeDk);
    // Tepe alemi
    px.r(mx, topY - 2, 1, 2, goldTrim ? _goldHi : _ironHi);
  }

  /// Çatı üstü kubbe (cupola).
  void drawCupola(int cx, int topY, int botY, {bool goldTop = false}) {
    final w = 10;
    final x0 = cx - w ~/ 2;
    // Gövde
    px.r(x0 + 1, topY + 4, w - 2, botY - (topY + 4) + 1, _cream);
    px.r(x0 + 1, topY + 4, 1, botY - (topY + 4) + 1, _creamHi);
    px.r(x0 + w - 2, topY + 4, 1, botY - (topY + 4) + 1, _creamDk);
    // Panjur/cam pencere (2px yüksek net cam)
    px.r(cx - 2, topY + 5, 5, 4, _ironDk);
    px.r(cx - 1, topY + 6, 3, 2, _glass);
    px.p(cx - 1, topY + 6, _glassHi);
    // Çatı şapkası
    _gableRoof(
      px,
      cx.toDouble(),
      topY + 1,
      topY + 4,
      0.8,
      5.2,
      goldTop ? _goldHi : _slateHi,
      goldTop ? _gold : _slate,
      goldTop ? _goldDk : _slateDk,
      goldTop ? _goldDp : _slateEdge,
      t,
      snowDepthOffset: 2,
    );
    // Tepe alemi
    px.r(cx, topY - 1, 1, 3, goldTop ? _goldHi : _ironHi);
    if (goldTop) {
      px.p(cx - 1, topY, _gold);
      px.p(cx + 1, topY, _goldDk);
    }
  }

  /// Samanlık kapısı ve içinden taşan saman.
  void drawHayLoft(int cx, int y) {
    px.r(cx - 4, y, 8, 6, _cream);
    px.r(cx - 3, y + 1, 6, 4, const Color(0xFF281810));
    px.r(cx - 3, y + 3, 6, 2, _straw);
    px.r(cx - 2, y + 3, 4, 1, _strawHi);
    px.p(cx + 1, y + 4, _strawDk);
    // Üst makara kirişi
    px.r(cx - 1, y - 2, 2, 2, _woodDk);
    px.p(cx, y - 1, _ironHi);
  }

  switch (lv) {
    case 1:
      // L1: Temel kutu içinde (x=4..43, y=12..51) küçük eskitilmiş ahşap ambar.
      // Gövde (x=10..37, y=28..49) + basit ahşap taban.
      _plankWall(px, 10, 28, 28, 22, _agedHi, _aged, _agedDk, _agedDp, step: 3);
      px.r(9, 49, 30, 2, _woodDp);
      // Kaba ahşap X-kapı (x=18..29, y=37..49).
      drawXDoors(18, 37, 12, 13,
          panel: _agedDk, panelDk: _agedDp, trim: _wood, trimHi: _woodLt);
      // Küçük samanlık penceresi (y=29..34).
      px.r(21, 29, 6, 5, _woodDk);
      px.r(22, 30, 4, 3, const Color(0xFF24160E));
      px.r(22, 32, 4, 1, _straw);
      px.p(23, 32, _strawHi);
      // Sağda küçük saman balyası.
      px.r(38, 46, 5, 4, _straw);
      px.r(38, 46, 5, 1, _strawHi);
      px.r(38, 49, 5, 1, _strawDk);
      px.r(40, 46, 1, 4, _woodDk);
      // Eski sedir gambrel çatı (y=15..28).
      _gambrelRoof(px, 23.5, 15, 20, 28, 10.5, 15.5, _shingleHi, _shingle,
          _shingleDk, _shingleEdge, t,
          snowDepthOffset: 3);
      if (t.winter) {
        _snowCap(px, 38, 45, 5);
      }
      px.outline(_k);

    case 2:
      // L2: Klasik canlı kırmızı ambar + büyük beyaz X-kapılar + samanlık (x=5..42, y=10..50).
      _plankWall(px, 7, 25, 34, 24, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      // Beyaz köşe şeritleri + taş taban.
      px.r(7, 25, 2, 24, _cream);
      px.r(7, 25, 1, 24, _creamHi);
      px.r(39, 25, 2, 24, _creamMid);
      _stonePlinth(px, 6, 49, 36, 2, t, step: 6);
      // Büyük beyaz X-kapılar (x=17..30, y=35..49).
      drawXDoors(17, 35, 14, 14,
          panel: _barn, panelDk: _barnDk, trim: _cream, trimHi: _creamHi);
      // Yanlarda iki küçük pencere.
      _drawWindow(px, 10, 36, 5, 5, frame: _cream);
      _drawWindow(px, 33, 36, 5, 5, frame: _cream);
      // Üst kalkan duvarı & samanlık (çatı içine oturan üçgen kalkan).
      _gambrelRoof(px, 23.5, 10, 16, 25, 12.5, 18.5, _shingleHi, _shingle,
          _shingleDk, _shingleEdge, t,
          snowDepthOffset: 3);
      // Kalkan üçgenini kırmızı doldur & beyaz saçak çiz.
      for (var y = 14; y <= 25; y++) {
        final half = y <= 18 ? 2.0 + (y - 14) * 2.2 : 10.8 + (y - 18) * 0.72;
        final x0 = (23.5 - half).round();
        final x1 = (23.5 + half).round();
        px.r(x0, y, x1 - x0 + 1, 1, _barn);
        px.p(x0, y, _creamHi);
        px.p(x1, y, _creamMid);
      }
      drawHayLoft(24, 22);
      px.r(5, 25, 38, 1, _creamHi);
      px.outline(_k);
      _litWindow(px, 10, 36, 5, 5, t, frame: _cream);
      _litWindow(px, 33, 36, 5, 5, t, frame: _cream);
      if (t.dark) {
        px.c.glow(12.5, 38.5, 5.0, 4.5, _glowWarm, 0.30, steps: 2);
        px.c.glow(35.5, 38.5, 5.0, 4.5, _glowWarm, 0.30, steps: 2);
      }

    case 3:
      // L3: Daha büyük kırmızı ambar + sağ yanda yüksek tahıl silosu (x=2..45, y=6..50).
      // Sağ tahıl silosu (x=35..44, y=8..49).
      drawSilo(35, 10, 8, 49, domeHi: _tinHi, dome: _tin, domeDk: _tinDk);

      // Ana ambar (x=3..35, y=24..49).
      _plankWall(px, 3, 24, 33, 25, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(3, 24, 2, 25, _cream);
      px.r(34, 24, 2, 25, _creamMid);
      _stonePlinth(px, 2, 49, 43, 2, t, step: 6);
      // Büyük beyaz X-kapılar (x=12..26, y=35..49).
      drawXDoors(12, 35, 15, 14,
          panel: _barn, panelDk: _barnDk, trim: _cream, trimHi: _creamHi);
      _drawWindow(px, 6, 36, 5, 5, frame: _cream);
      _drawWindow(px, 28, 36, 5, 5, frame: _cream);
      // Gambrel çatı (cx=19.0, y=8..24).
      _gambrelRoof(px, 19.0, 8, 15, 24, 12.2, 18.0, _slateHi, _slate, _slateDk,
          _slateEdge, t,
          snowDepthOffset: 3);
      for (var y = 12; y <= 24; y++) {
        final half = y <= 17 ? 2.0 + (y - 12) * 2.0 : 12.0 + (y - 17) * 0.52;
        final x0 = (19.0 - half).round();
        final x1 = (19.0 + half).round();
        px.r(x0, y, x1 - x0 + 1, 1, _barn);
        px.p(x0, y, _creamHi);
        px.p(x1, y, _creamMid);
      }
      drawHayLoft(19, 20);
      px.r(1, 24, 36, 1, _creamHi);
      // Kapı üstü asılı fener.
      px.r(18, 32, 3, 2, _iron);
      px.p(19, 33, _glass);
      px.outline(_k);
      _litWindow(px, 6, 36, 5, 5, t, frame: _cream);
      _litWindow(px, 28, 36, 5, 5, t, frame: _cream);
      if (t.dark) {
        px.lit(19, 33, 1, 1, _glowCore);
        px.lit(18, 33, 3, 1, _glowHalo);
        px.c.glow(19.0, 33.0, 6.0, 5.0, _glowWarm, 0.34, steps: 2);
        px.c.glow(8.5, 38.5, 4.5, 4.5, _glowWarm, 0.28, steps: 2);
        px.c.glow(30.5, 38.5, 4.5, 4.5, _glowWarm, 0.28, steps: 2);
      }

    case 4:
      // L4: Taş alt kat + İKİ yanda iki tahıl silosu + çatıda kubbe (cupola) (x=1..46, y=2..50).
      // İki yan silo (x=1..9 ve x=38..46, y=10..49).
      drawSilo(1, 9, 10, 49,
          domeHi: _copperHi, dome: _copper, domeDk: _copperDk);
      drawSilo(38, 9, 10, 49,
          domeHi: _copperHi, dome: _copper, domeDk: _copperDk);

      // Ana ambar: alt kat taş (y=36..49), üst kat kırmızı ahşap (y=24..36).
      _stoneWall(px, 9, 36, 30, 13, t);
      _plankWall(px, 9, 24, 30, 12, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(9, 24, 2, 12, _cream);
      px.r(37, 24, 2, 12, _creamMid);
      px.r(9, 35, 30, 1, stHi); // kat silmesi
      _stonePlinth(px, 1, 49, 46, 2, t, step: 6);
      // Büyük beyaz X-kapılar (x=17..30, y=35..49).
      drawXDoors(17, 35, 14, 14,
          panel: _barn, panelDk: _barnDk, trim: _cream, trimHi: _creamHi);
      // Pencereler
      _drawWindow(px, 11, 38, 5, 5, frame: _cream);
      _drawWindow(px, 32, 38, 5, 5, frame: _cream);
      _drawWindow(px, 11, 27, 5, 5, frame: _cream);
      _drawWindow(px, 32, 27, 5, 5, frame: _cream);
      // Çatı (y=11..24) + kalkan + samanlık.
      _gambrelRoof(px, 23.5, 11, 16, 24, 11.2, 16.5, _slateHi, _slate, _slateDk,
          _slateEdge, t,
          snowDepthOffset: 3);
      for (var y = 14; y <= 24; y++) {
        final half = y <= 18 ? 2.0 + (y - 14) * 2.0 : 10.0 + (y - 18) * 0.72;
        final x0 = (23.5 - half).round();
        final x1 = (23.5 + half).round();
        px.r(x0, y, x1 - x0 + 1, 1, _barn);
        px.p(x0, y, _creamHi);
        px.p(x1, y, _creamMid);
      }
      drawHayLoft(24, 22);
      px.r(8, 24, 32, 1, _creamHi);
      // Çatı üstü kubbe (cupola, y=3..11).
      drawCupola(24, 3, 11);
      px.outline(_k);
      for (final (wx, wy) in const [(11, 38), (32, 38), (11, 27), (32, 27)]) {
        _litWindow(px, wx, wy, 5, 5, t, frame: _cream);
      }
      if (t.dark) {
        px.lit(23, 9, 3, 2, _glowHi);
        px.lit(24, 9, 1, 1, _glowCore);
        px.c.glow(24.0, 9.5, 5.0, 4.0, _glowWarm, 0.32, steps: 2);
        px.c.glow(13.5, 35.0, 6.0, 7.0, _glowWarm, 0.28, steps: 2);
        px.c.glow(34.5, 35.0, 6.0, 7.0, _glowWarm, 0.28, steps: 2);
      }

    default:
      // L5: Görkemli Aşk Bahçesi ambarı — altın tepeli kubbe, iki görkemli silo,
      // samanlıkta KALP amblemi, renkli bayrak süsü (bunting) ve peri ışıkları (TAM 48×52).
      // İki altın şeritli görkemli silo (x=1..9 ve x=38..46, y=8..49).
      drawSilo(1, 9, 8, 49,
          domeHi: _tileHi, dome: _tile, domeDk: _tileDk, goldTrim: true);
      drawSilo(38, 9, 8, 49,
          domeHi: _tileHi, dome: _tile, domeDk: _tileDk, goldTrim: true);

      // Alt kat beyaz-mermer kesme taş (y=36..49), üst kat canlı kırmızı (y=23..36).
      px.r(9, 36, 30, 13, _marble);
      px.r(9, 36, 2, 13, _marbleHi);
      px.r(37, 36, 2, 13, _marbleDk);
      for (var y = 39; y < 49; y += 3) {
        px.r(10, y, 28, 1, _marbleMd);
      }
      _plankWall(px, 9, 23, 30, 13, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(9, 23, 2, 13, _creamHi);
      px.r(37, 23, 2, 13, _cream);
      px.r(9, 35, 30, 1, _gold);
      px.r(9, 35, 16, 1, _goldHi);
      _stonePlinth(px, 1, 49, 46, 2, t, step: 5);
      // Büyük beyaz & altın donanımlı X-kapılar (x=17..30, y=35..49).
      drawXDoors(17, 35, 14, 14,
          panel: _barn,
          panelDk: _barnDk,
          trim: _cream,
          trimHi: _creamHi,
          hinge: _gold);
      // Altın çerçeveli pencereler (üst pencereler bayrak süsünün altında temiz durur).
      _drawWindow(px, 11, 38, 5, 5, frame: _goldDk);
      _drawWindow(px, 32, 38, 5, 5, frame: _goldDk);
      _drawWindow(px, 11, 29, 5, 5, frame: _goldDk);
      _drawWindow(px, 32, 29, 5, 5, frame: _goldDk);
      // Gül-kırmızı gambrel çatı (y=10..23) + beyaz/altın saçak.
      _gambrelRoof(px, 23.5, 10, 15, 23, 11.4, 16.8, _tileHi, _tile, _tileDk,
          _tileEdge, t,
          snowDepthOffset: 3);
      for (var y = 13; y <= 23; y++) {
        final half = y <= 17 ? 2.2 + (y - 13) * 2.1 : 10.6 + (y - 17) * 0.72;
        final x0 = (23.5 - half).round();
        final x1 = (23.5 + half).round();
        px.r(x0, y, x1 - x0 + 1, 1, _barn);
        px.p(x0, y, _goldHi);
        px.p(x1, y, _gold);
      }
      // Samanlıkta altın çerçeveli KALP AMBLEMİ! (cx=24, y=18..23).
      px.r(20, 18, 9, 6, _creamHi);
      px.r(20, 18, 9, 1, _gold);
      px.r(20, 23, 9, 1, _goldDk);
      _heart5(px, 24, 19, t, lit: true);

      // Renkli bayrak süsü (bunting) ön cephede (x=10..37, y=24..27).
      for (var x = 10; x <= 37; x++) {
        final u = (x - 23.5) / 13.5;
        final sag = (2 * (1 - u * u)).round();
        px.p(x, 24 + sag, _creamHi);
      }
      var bi = 0;
      for (var x = 11; x <= 35; x += 4, bi++) {
        final u = (x + 1 - 23.5) / 13.5;
        final sy = 25 + (2 * (1 - u * u)).round();
        final c = _buntingCols[bi % _buntingCols.length];
        px.r(x, sy, 3, 1, c);
        px.p(x + 1, sy + 1, c);
      }

      // Altın tepeli kubbe (cupola, y=2..10).
      drawCupola(24, 2, 10, goldTop: true);
      px.outline(_k);
      for (final (wx, wy) in const [(11, 38), (32, 38), (11, 29), (32, 29)]) {
        _litWindow(px, wx, wy, 5, 5, t, frame: _goldDk);
      }
      _heart5(px, 24, 19, t, lit: true);
      // Peri ışıkları + kubbe parıltısı.
      for (var i = 0; i < 7; i++) {
        _fairyLight(px, 11 + i * 4, 35, t, rose: i.isOdd, halo: false);
      }
      if (t.dark) {
        px.lit(23, 8, 3, 2, _glowHi);
        px.lit(24, 8, 1, 1, _glowCore);
        px.c.glow(24.0, 8.5, 6.0, 5.0, _glowWarm, 0.36, steps: 2);
        px.c.glow(24.0, 20.5, 6.5, 5.0, _gemLit, 0.34, steps: 2);
        px.c.glow(13.5, 36.0, 6.0, 7.0, _glowWarm, 0.30, steps: 2);
        px.c.glow(34.5, 36.0, 6.0, 7.0, _glowWarm, 0.30, steps: 2);
      }
  }
  return px.c;
}

// ============================================================================
// 4. TAŞ FIRIN — stoneOven (lookBox 30×36, base 24×26 @ ox=3, oy=10)
//    Kubbe biçimli kil/taş ekmek fırını, kemerli ağız, baca, içte kor ateş!
//    L1: Kil kubbe
//    L2: Taş kubbe + ahşap fırıncı küreği (peel)
//    L3: Tuğla fırın + küçük kiremit çatı + ekmek rafı
//    L4: Bakır baca davlumbazı + yan tezgah
//    L5: Süslü beyaz-altın fırın + kalp biçimli baca şapkası + sıcak parıltı
// ============================================================================

PixelCanvas _paintStoneOven(int lv, GardenTime t) {
  final px = GPx.size(30, 36, t.soft);
  final (stHi, stLt, stMd, stDk, stDp) = _stone(t);

  /// Kubbe şekli çizer (üstten sola aydınlık, altta gölgeli).
  void drawDome(double cx, int topY, int botY, double rx, Color hi, Color md,
      Color dk, Color dp,
      {bool stoneJoints = false, bool brickJoints = false, bool snow = true}) {
    final ry = (botY - topY).toDouble();
    for (var y = topY; y <= botY; y++) {
      final dy = (botY - y) / max(1.0, ry);
      final half = rx * sqrt(max(0.0, 1.0 - dy * dy * 0.92));
      final x0 = (cx - half).round();
      final x1 = (cx + half).round();
      for (var x = x0; x <= x1; x++) {
        var col = md;
        if (x < cx - half * 0.28 && y < botY - 2) {
          col = hi;
        } else if (x > cx + half * 0.42) {
          col = dk;
        }
        if (x == x1 || y == botY) col = dp;
        if (stoneJoints && ((y - topY) % 3 == 2 || (x + y * 2) % 6 == 0)) {
          col = dk;
        }
        if (brickJoints) {
          if ((y - topY) % 2 == 1) {
            col = dk;
          } else if ((x + ((y - topY) ~/ 2) * 2) % 4 == 0) {
            col = dp;
          }
        }
        if (snow && t.winter && y <= topY + 2 + (x ~/ 4) % 2) {
          col =
              x > cx + half * 0.25 ? _snowSh : (y <= topY + 1 ? _white : _snow);
        }
        px.p(x, y, col);
      }
    }
  }

  /// Kemerli fırın ağzı ve içinde kor ateş (gece parlar!).
  void drawOvenMouth(int cx, int botY,
      {required Color archHi, required Color archDk, bool warmGold = false}) {
    // Kemer dış çerçevesi (7×7)
    px.ellipse(cx + 0.0, botY - 3.0, 4.2, 4.2, archDk);
    px.r(cx - 4, botY - 3, 9, 4, archDk);
    px.p(cx - 3, botY - 6, archHi);
    px.p(cx - 2, botY - 7, archHi);
    px.p(cx, botY - 7, archHi);
    // Koyu fırın içi
    px.ellipse(cx + 0.0, botY - 2.6, 3.0, 3.2, _emberDeep);
    px.r(cx - 3, botY - 3, 7, 4, _emberDeep);
    // Fırın taşı eşiği
    px.r(cx - 4, botY + 1, 9, 1, warmGold ? _goldHi : stHi);
  }

  /// Dış hattan sonra fırın içindeki canlı kor ve alev (gece `px.lit` + `glow`).
  void drawEmbers(int cx, int botY, {double glowR = 8.5}) {
    void f(num x, num y, num w, num h, Color col) =>
        t.dark ? px.lit(x, y, w, h, col) : px.r(x, y, w, h, col);
    // Kor yatağı
    f(cx - 2, botY, 5, 1, _emberRed);
    f(cx - 2, botY - 1, 5, 1, _emberOrg);
    f(cx - 1, botY - 2, 3, 1, _emberOrg);
    f(cx - 1, botY - 1, 3, 1, _emberYel);
    f(cx, botY - 3, 1, 1, _emberYel);
    f(cx, botY - 1, 1, 1, _glowCore);
    if (t.dark) {
      px.c.glow(cx + 0.5, botY - 1.5, glowR, glowR * 0.8, _glowWarm, 0.44,
          steps: 3);
    }
  }

  /// Alt odunluk kemeri (istifli odun kütükleri).
  void drawWoodNook(int x, int y, int w, int h) {
    px.r(x, y, w, h, const Color(0xFF281912));
    for (var rx = x + 1; rx < x + w - 1; rx += 2) {
      px.r(rx, y + h - 2, 2, 2, _bark);
      px.p(rx, y + h - 2, _woodLt);
    }
    if (h >= 4 && w >= 6) {
      for (var rx = x + 2; rx < x + w - 2; rx += 2) {
        px.r(rx, y + h - 4, 2, 2, _barkDk);
        px.p(rx, y + h - 4, _wood);
      }
    }
  }

  /// Küçük altın kızarmış ekmek somunu.
  void drawLoaf(int x, int y) {
    px.r(x, y, 4, 2, _bread);
    px.r(x, y, 3, 1, _breadHi);
    px.p(x + 3, y + 1, _breadDk);
    px.p(x + 1, y, _strawHi); // çizik parlama
  }

  switch (lv) {
    case 1:
      // L1: Temel kutu içinde (x=3..26, y=10..35) sade kil kubbe fırın.
      // Kısa kil baca (x=13..16, y=11..18).
      px.r(13, 12, 4, 7, _clay);
      px.r(13, 12, 1, 7, _clayHi);
      px.r(16, 12, 1, 7, _clayDk);
      px.r(12, 11, 6, 1, _clayDk);
      if (t.winter) _snowCap(px, 12, 11, 6);
      // Alçak taş/toprak kaide (x=6..23, y=28..34) + odunluk.
      _stonePlinth(px, 6, 28, 18, 7, t, step: 4);
      drawWoodNook(11, 30, 8, 4);
      // Kil kubbe (cx=14.5, y=17..28).
      drawDome(14.5, 17, 28, 8.2, _clayHi, _clay, _clayDk, _clayDp);
      drawOvenMouth(14, 27, archHi: _clayHi, archDk: _clayDp);
      px.outline(_k);
      drawEmbers(14, 27, glowR: 7.0);

    case 2:
      // L2: Taş kubbe fırın + yanda ahşap fırıncı küreği (wooden peel) (x=3..27, y=8..35).
      // Taş baca (x=11..15, y=9..17).
      px.r(11, 10, 5, 8, stMd);
      px.r(11, 10, 1, 8, stHi);
      px.r(15, 10, 1, 8, stDk);
      px.r(10, 9, 7, 2, stLt);
      if (t.winter) _snowCap(px, 10, 9, 7);
      // Sağlam taş kaide (x=4..22, y=27..35) + odunluk.
      _stoneWall(px, 4, 27, 19, 8, t);
      _stonePlinth(px, 3, 34, 21, 1, t, step: 5);
      drawWoodNook(9, 29, 9, 5);
      // Taş kubbe (cx=13.0, y=16..27).
      drawDome(13.0, 16, 27, 8.8, stHi, stMd, stDk, stDp, stoneJoints: true);
      drawOvenMouth(13, 26, archHi: stHi, archDk: stDp);
      // Sağ yanda yaslanmış ahşap fırıncı küreği (peel, x=23..27, y=14..34).
      px.r(25, 14, 1, 15, _wood); // uzun sap
      px.p(25, 14, _woodHi);
      px.r(23, 28, 5, 6, _woodLt); // düz kürek başı
      px.r(23, 28, 2, 6, _woodHi);
      px.r(27, 28, 1, 6, _woodDk);
      px.r(24, 34, 3, 1, _woodDk);
      px.outline(_k);
      drawEmbers(13, 26, glowR: 8.0);

    case 3:
      // L3: Tuğla fırın + küçük kiremit çatı sundurma + yan ekmek rafı (x=1..28, y=4..35).
      // Tuğla baca (çatıdan yükselir, x=10..14, y=4..12).
      _brickRect(px, 10, 5, 5, 8);
      px.r(9, 4, 7, 1, stLt);
      if (t.winter) _snowCap(px, 9, 4, 7);
      // Taş kaide + odunluk (x=2..21, y=27..35).
      _stoneWall(px, 2, 27, 20, 8, t);
      drawWoodNook(7, 29, 10, 5);
      // Tuğla kubbe fırın (sundurma altında olduğu için kar birikmez).
      drawDome(12.0, 16, 27, 9.0, _brickHi, _brick, _brickDk, _brickDp,
          brickJoints: true, snow: false);
      drawOvenMouth(12, 26, archHi: stHi, archDk: _brickDp);
      // Sundurma ahşap köşe direkleri (x=2 ve x=21, y=14..27).
      px.r(2, 14, 2, 14, _wood);
      px.r(2, 14, 1, 14, _woodHi);
      px.r(20, 14, 2, 14, _woodDk);
      // Küçük kiremit sundurma çatısı (y=8..14).
      _gableRoof(
          px, 11.5, 8, 14, 1.5, 10.8, _tileHi, _tile, _tileDk, _tileEdge, t,
          snowDepthOffset: 2);
      // Sağ yanda ahşap ekmek rafı (x=22..28, y=21..34) + kızarmış ekmekler!
      px.r(22, 21, 7, 1, _woodLt); // üst kapak rafı
      px.r(22, 22, 1, 13, _wood);
      px.r(27, 22, 1, 13, _woodDk);
      px.r(22, 25, 6, 1, _woodLt);
      px.r(22, 30, 6, 1, _woodLt);
      drawLoaf(23, 23);
      drawLoaf(23, 28);
      if (t.winter) _snowCap(px, 22, 20, 7);
      px.outline(_k);
      drawEmbers(12, 26, glowR: 8.5);

    case 4:
      // L4: Bakır baca davlumbazı + tuğla-taş fırın + yan hazırlık tezgahı (x=1..28, y=2..35).
      // Bakır baca borusu (x=10..13, y=2..10).
      px.r(10, 3, 4, 8, _copper);
      px.r(10, 3, 2, 8, _copperHi);
      px.r(13, 3, 1, 8, _copperDk);
      px.r(9, 2, 6, 2, _copperDk);
      px.r(9, 2, 3, 1, _copperHi);
      if (t.winter) _snowCap(px, 9, 2, 6);
      // Konik bakır davlumbaz (hood, y=10..17, x=4..19).
      for (var y = 10; y <= 17; y++) {
        final f = (y - 10) / 7.0;
        final half = 2.0 + 6.5 * f;
        final x0 = (11.5 - half).round();
        final x1 = (11.5 + half).round();
        for (var x = x0; x <= x1; x++) {
          var col = x < 10 ? _copperHi : (x > 14 ? _copperDk : _copper);
          if (y == 17) col = _copperDp;
          if (t.winter && y <= 12) col = x > 13 ? _snowSh : _snow;
          px.p(x, y, col);
        }
      }
      // Taş-tuğla fırın gövdesi (x=2..20, y=17..35).
      _stoneWall(px, 2, 27, 19, 8, t);
      _brickRect(px, 3, 17, 17, 10);
      drawWoodNook(7, 29, 9, 5);
      drawOvenMouth(11, 26, archHi: _copperHi, archDk: _copperDp);

      // Sağda ahşap hazırlık tezgahı + ekmek + küçük tente (x=20..28, y=22..35).
      px.r(20, 26, 9, 9, _wood);
      px.r(20, 26, 2, 9, _woodLt);
      px.r(27, 26, 2, 9, _woodDk);
      px.r(20, 25, 9, 2, stHi); // taş tezgah tablası
      px.r(20, 26, 9, 1, stMd);
      px.r(22, 29, 5, 4, _woodDp); // raf
      drawLoaf(21, 23);
      // Tezgah üstünde un kasesi
      px.r(26, 23, 3, 2, _cream);
      px.p(27, 22, _white);
      // Küçük çizgili tente / sundurma (x=20..28, y=17..20)
      for (var x = 20; x <= 28; x++) {
        px.r(x, 18, 1, 2, x.isEven ? _barn : _cream);
      }
      if (t.winter) _snowCap(px, 20, 17, 9);
      px.outline(_k);
      drawEmbers(11, 26, glowR: 9.0);

    default:
      // L5: Süslü BEYAZ & ALTIN fırın + KALP BİÇİMLİ baca şapkası + sıcak parıltı (TAM 30×36).
      // Mermer baca (x=10..14, y=7..14) + altın bilezik.
      px.r(10, 7, 5, 7, _marble);
      px.r(10, 7, 2, 7, _marbleHi);
      px.r(14, 7, 1, 7, _marbleDk);
      px.r(9, 7, 7, 1, _gold);
      px.r(9, 7, 3, 1, _goldHi);
      // Gerçek KALP siluetli altın çerçeveli baca şapkası (cx=12, y=1..6)!
      px.r(9, 1, 3, 1, _goldHi); // sol lob tepe
      px.r(13, 1, 3, 1, _gold); // sağ lob tepe
      px.r(8, 2, 9, 2, _gold); // geniş orta kısım
      px.r(8, 2, 3, 2, _goldHi);
      px.r(15, 2, 2, 2, _goldDk);
      px.r(9, 4, 7, 1, _gold); // alt daralma
      px.r(10, 5, 5, 1, _goldDk);
      px.r(11, 6, 3, 1, _goldDp); // kalp ucu bacaya oturur
      _heart5(px, 12, 2, t, lit: true);

      // Alt beyaz-mermer kaide + altın şerit + odunluk (x=1..20, y=26..35).
      px.r(1, 26, 20, 9, _marble);
      px.r(1, 26, 2, 9, _marbleHi);
      px.r(19, 26, 2, 9, _marbleDk);
      px.r(1, 26, 20, 1, _gold);
      px.r(1, 26, 10, 1, _goldHi);
      px.r(1, 34, 20, 1, _marbleDp);
      drawWoodNook(6, 29, 10, 5);

      // Beyaz-mermer kubbe + altın süs kemeri (cx=11.0, y=13..26).
      drawDome(11.0, 13, 26, 9.6, _marbleHi, _marble, _marbleMd, _marbleDk);
      // Kubbe üzerinde altın kuşak.
      px.r(4, 17, 15, 1, _gold);
      px.r(4, 17, 7, 1, _goldHi);
      drawOvenMouth(11, 25, archHi: _goldHi, archDk: _goldDk, warmGold: true);

      // Sağda mermer & altın pasta/ekmek tezgahı (x=20..28, y=22..35).
      px.r(20, 25, 9, 10, _marble);
      px.r(20, 25, 9, 1, _goldHi);
      px.r(27, 25, 2, 10, _marbleDk);
      px.r(20, 34, 9, 1, _marbleDp);
      // Ekmek & çilekli pasta!
      drawLoaf(21, 23);
      px.r(25, 22, 3, 3, _creamHi);
      px.r(25, 22, 3, 1, _rose);
      px.p(26, 21, _red);
      // Üstte şık altın direkli küçük kubbe tente (x=20..28, y=17..25).
      px.r(27, 18, 1, 7, _gold);
      px.r(20, 17, 9, 2, _tile);
      px.r(20, 17, 5, 1, _tileHi);
      px.r(20, 19, 9, 1, _gold);
      if (t.winter) _snowCap(px, 20, 16, 9);

      px.outline(_k);
      _heart5(px, 12, 2, t, lit: true);
      drawEmbers(11, 25, glowR: 9.5);
      // Yanlarda sıcak parlayan altın aplik/peri ışıkları!
      _fairyLight(px, 3, 22, t, halo: true);
      _fairyLight(px, 19, 22, t, halo: true);
      _fairyLight(px, 24, 19, t, rose: true, halo: true);
      if (t.dark) {
        px.c.glow(12.0, 3.5, 5.5, 4.5, _gemLit, 0.34, steps: 2);
      }
  }
  return px.c;
}
