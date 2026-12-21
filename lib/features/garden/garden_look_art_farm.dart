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
// 2. KÜMES — chickenCoop (lookBox 44×44, base 36×34 @ ox=4, oy=10)
//    L1: Kaba tahta, kısa ayaklar, rampa, folluk, saman, teneke çatı
//    L2: Kırmızı boyalı + beyaz pervaz, daha düzenli çatı & rampa
//    L3: Daha büyük, kiremit çatı, çitli mini gezinme avlusu
//    L4: İki katlı, çiçeklikli pencere, rüzgar gülü
//    L5: Masalsı kır evi kümesi, kalp pencere, altın horoz rüzgar gülü, peri ışıkları
// ============================================================================

PixelCanvas _paintChickenCoop(int lv, GardenTime t) {
  final px = GPx.size(44, 44, t.soft);
  final (_, stLt, _, _, _) = _stone(t);

  /// Küçük tavuk rampası (çıtalarıyla).
  void drawRamp(int xTop, int yTop, int len, Color woodCol, Color hiCol) {
    for (var i = 0; i < len; i++) {
      final rx = xTop - i ~/ 2;
      final ry = yTop + i;
      px.r(rx, ry, 6, 1, i.isEven ? woodCol : hiCol);
      px.p(rx + 5, ry, _woodDp);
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
    px.r(cx, poleBotY - 6, 1, 7, _goldDk);
    px.p(cx, poleBotY - 6, _goldHi);
    px.r(cx - 4, poleBotY - 2, 9, 1, _gold);
    px.p(cx - 4, poleBotY - 2, _goldHi);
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
      // L1: Temel kutu içinde (x=4..39, y=10..43; iç x=5..38, y=11..42)
      // kaba tahta kümes + teneke çatı.
      for (final lx in const [10, 27]) {
        px.r(lx, 36, 2, 7, _bark);
        px.r(lx, 36, 1, 7, _wood);
      }
      drawStraw(14, 41, 11);
      // Kaba tahta kümes gövdesi (x=9..30, y=22..36).
      _plankWall(px, 9, 22, 22, 14, _woodLt, _wood, _woodDk, _barkDk, step: 3);
      // Sağ yan folluk kutusu (x=31..37, y=28..34) + saman + kapak.
      px.r(31, 29, 6, 6, _wood);
      px.r(31, 29, 6, 1, _woodHi);
      px.r(36, 29, 1, 6, _woodDp);
      px.r(31, 28, 7, 1, _barkLt);
      drawStraw(32, 31, 4);
      // Kemerli tavuk kapısı (x=12..17, y=28..35) + rampa.
      px.r(12, 28, 6, 8, _woodDp);
      px.r(13, 29, 4, 7, const Color(0xFF24160E));
      px.r(14, 28, 2, 1, const Color(0xFF24160E));
      drawRamp(11, 36, 7, _wood, _woodHi);
      // Havalandırma panjuru.
      px.r(22, 25, 5, 4, _woodDp);
      px.r(23, 26, 3, 1, const Color(0xFF24160E));
      px.r(23, 28, 3, 1, const Color(0xFF24160E));
      // Oluklu teneke beşik çatı (x=7..32, y=15..22).
      for (var y = 15; y <= 22; y++) {
        final f = (y - 15) / 7.0;
        final x0 = (16 - 9 * f).round();
        final x1 = (23 + 9 * f).round();
        for (var x = x0; x <= x1; x++) {
          var col = (x % 2 == 0) ? _tin : _tinDk;
          if (x < 18 && x % 2 == 0) col = _tinHi;
          if (y == 22) col = _tinDp;
          if (t.winter && y <= 18 + (x ~/ 3) % 2) {
            col = x > 23 ? _snowSh : (y <= 16 ? _white : _snow);
          }
          px.p(x, y, col);
        }
      }
      if (t.winter) {
        _snowCap(px, 31, 28, 7);
        px.r(19, 41, 6, 1, _snow);
      }
      px.outline(_k);

    case 2:
      // L2: Kırmızı boyalı kümes + beyaz pervaz + sedir beşik çatı (x=4..39, y=10..43).
      for (final lx in const [8, 28]) {
        px.r(lx, 36, 2, 7, _woodDk);
        px.r(lx, 36, 1, 7, _woodLt);
      }
      drawStraw(14, 41, 13);
      _plankWall(px, 7, 21, 24, 15, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(7, 21, 2, 15, _cream);
      px.r(7, 21, 1, 15, _creamHi);
      px.r(29, 21, 2, 15, _creamMid);
      px.r(7, 35, 24, 1, _cream);
      // Yan folluk (kırmızı + beyaz kapak + yumurta).
      px.r(31, 28, 7, 7, _barn);
      px.r(31, 27, 8, 2, _cream);
      px.r(31, 27, 6, 1, _creamHi);
      drawStraw(32, 30, 5);
      px.p(33, 29, _white);
      px.p(35, 29, _creamHi);
      // Beyaz çerçeveli kapı + rampa.
      px.r(11, 27, 7, 9, _cream);
      px.r(12, 28, 5, 8, const Color(0xFF24160E));
      drawRamp(11, 36, 7, _woodLt, _woodHi);
      // Pencere (gece yanar).
      _drawWindow(px, 21, 24, 6, 6, frame: _cream);
      // Sedir kiremit çatı + beyaz saçak.
      _gableRoof(px, 18.5, 10, 21, 1.2, 14.5, _shingleHi, _shingle, _shingleDk,
          _shingleEdge, t,
          snowDepthOffset: 3);
      px.r(4, 21, 30, 1, _creamHi);
      if (t.winter) {
        _snowCap(px, 31, 27, 8);
      }
      px.outline(_k);
      _litWindow(px, 21, 24, 6, 6, t, frame: _cream);
      if (t.dark) {
        px.c.glow(24.0, 27.0, 5.5, 5.0, _glowWarm, 0.30, steps: 2);
      }

    case 3:
      // L3: Büyük kırmızı kümes + kiremit çatı + sağda geniş çitli gezinme avlusu.
      px.r(25, 41, 16, 1, _woodDk);
      drawStraw(26, 40, 14);
      // Yemlik teknesi.
      px.r(31, 39, 5, 2, _can);
      px.r(31, 39, 5, 1, _strawHi);
      // Çit çıtaları ve kuşaklar.
      px.r(26, 31, 15, 1, _woodLt);
      px.r(26, 36, 15, 1, _wood);
      for (var fx = 27; fx <= 39; fx += 3) {
        px.r(fx, 30, 1, 12, _woodHi);
      }
      px.r(40, 29, 2, 13, _wood);
      px.r(40, 29, 1, 13, _woodHi);

      // Sol/orta büyük kümes gövdesi (x=3..26, y=19..36).
      for (final lx in const [4, 23]) {
        px.r(lx, 36, 2, 7, _woodDk);
        px.r(lx, 36, 1, 7, _woodLt);
      }
      drawStraw(7, 41, 15);
      _plankWall(px, 3, 19, 24, 17, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(3, 19, 2, 17, _cream);
      px.r(25, 19, 2, 17, _creamMid);
      px.r(3, 35, 24, 1, _cream);
      // Kapı + rampa.
      px.r(7, 26, 7, 10, _cream);
      px.r(8, 27, 5, 9, const Color(0xFF24160E));
      drawRamp(7, 36, 7, _woodLt, _woodHi);
      // Pencere.
      _drawWindow(px, 16, 22, 7, 6, frame: _cream);
      // Kiremit çatı (y=8..19).
      _gableRoof(
          px, 14.5, 8, 19, 1.2, 14.0, _tileHi, _tile, _tileDk, _tileEdge, t,
          snowDepthOffset: 3);
      px.r(1, 19, 28, 1, _creamHi);
      if (t.winter) {
        _snowCap(px, 26, 29, 15);
      }
      px.outline(_k);
      _litWindow(px, 16, 22, 7, 6, t, frame: _cream);
      if (t.dark) {
        px.c.glow(19.5, 25.0, 6.0, 5.0, _glowWarm, 0.32, steps: 2);
      }

    case 4:
      // L4: İki katlı ahşap-krem & kırmızı kümes + çiçeklikli pencere + rüzgar gülü.
      px.r(21, 1, 1, 8, _iron);
      px.p(21, 1, _goldHi);
      px.r(16, 3, 11, 1, _ironHi);
      px.p(26, 2, _ironHi);
      px.p(26, 4, _iron);
      px.p(16, 2, _ironDk);
      px.p(16, 4, _ironDk);

      // Alt kat: taş temel + geniş çitli avlu (x=3..39, y=30..42).
      _stonePlinth(px, 2, 40, 38, 3, t, step: 6);
      px.r(3, 30, 36, 10, _woodDk);
      px.r(5, 31, 32, 9, const Color(0xFF2D1D14));
      drawStraw(7, 38, 28);
      for (var fx = 6; fx <= 36; fx += 4) {
        px.r(fx, 30, 1, 10, _woodLt);
      }
      px.r(4, 34, 34, 1, _wood);
      drawRamp(10, 30, 10, _wood, _woodHi);

      // Üst kat: krem + kırmızı kır evi gövdesi (x=4..38, y=17..30).
      px.r(4, 17, 34, 13, _cream);
      px.r(4, 17, 2, 13, _barn);
      px.r(36, 17, 2, 13, _barnDk);
      px.r(4, 29, 34, 2, _barn);
      px.r(4, 29, 34, 1, _barnHi);
      // Üst kapıcık + çiçeklikli büyük pencere.
      px.r(9, 22, 6, 7, _woodDk);
      px.r(10, 23, 4, 6, const Color(0xFF24160E));
      _drawWindow(px, 22, 19, 8, 6, frame: _barnDk);
      _flowerBox(px, 21, 26, 10, t);
      // Sağ yanda çıkıntılı folluk.
      px.r(38, 23, 4, 7, _barn);
      px.r(38, 22, 4, 1, _slateHi);
      drawStraw(39, 25, 2);

      // Kayrak dik beşik çatı (y=8..17).
      _gableRoof(
          px, 21.0, 8, 17, 1.5, 19.0, _slateHi, _slate, _slateDk, _slateEdge, t,
          snowDepthOffset: 3);
      px.r(2, 17, 38, 1, _creamHi);
      if (t.winter) {
        _snowCap(px, 38, 22, 4);
      }
      px.outline(_k);
      _litWindow(px, 22, 19, 8, 6, t, frame: _barnDk);
      if (t.dark) {
        px.c.glow(26.0, 22.0, 7.0, 5.5, _glowWarm, 0.34, steps: 2);
      }

    default:
      // L5: Masalsı kır evi kümesi — altın horoz rüzgar gülü, kalp pencere,
      // çiçeklik, mermer alt avlu ve peri ışıkları (TAM 44×44).
      drawRoosterVane(22, 8);

      // Alt kat taş kaide & kemerli mermer avlu (x=2..40, y=30..42).
      _stonePlinth(px, 1, 40, 40, 3, t, step: 6);
      px.r(2, 30, 38, 10, _marbleMd);
      px.r(2, 30, 2, 10, _marbleHi);
      px.r(38, 30, 2, 10, _marbleDk);
      px.r(5, 31, 32, 9, const Color(0xFF342218));
      drawStraw(7, 38, 28);
      for (var fx = 7; fx <= 35; fx += 3) {
        px.r(fx, 31, 1, 9, _cream);
      }
      px.r(5, 34, 32, 1, _gold);
      drawRamp(10, 30, 10, _woodLt, _woodHi);

      // Üst kat krem-mermer gövde (x=3..39, y=16..30).
      px.r(3, 16, 36, 14, _cream);
      px.r(3, 16, 2, 14, _creamHi);
      px.r(37, 16, 2, 14, _creamDk);
      px.r(3, 29, 36, 2, _gold);
      px.r(3, 29, 18, 1, _goldHi);
      // Sol altın çerçeveli kapıcık.
      px.r(8, 21, 7, 8, _goldDk);
      px.r(9, 22, 5, 7, const Color(0xFF24160E));
      // Sağ büyük pencere + çiçeklik.
      _drawWindow(px, 26, 19, 8, 6, frame: _goldDk);
      _flowerBox(px, 25, 26, 10, t);
      // Sağ folluk + altın kenar.
      px.r(39, 23, 3, 7, _cream);
      px.r(39, 22, 3, 1, _tileHi);
      drawStraw(40, 25, 2);

      // Gül-kırmızı kır evi çatısı + altın mahya (y=8..17).
      _gableRoof(
          px, 21.0, 8, 17, 1.5, 19.5, _tileHi, _tile, _tileDk, _tileEdge, t,
          snowDepthOffset: 3);
      px.r(2, 17, 38, 1, _goldHi);
      px.r(19, 8, 5, 1, _goldHi);
      // Çatı kalkanı ortasında KALP PENCERE!
      px.r(17, 10, 10, 7, _cream);
      px.r(17, 10, 10, 1, _gold);
      _heart5(px, 22, 12, t, lit: true);

      if (t.winter) {
        _snowCap(px, 39, 22, 3);
        px.p(2, 18, stLt);
      }
      px.outline(_k);
      _litWindow(px, 26, 19, 8, 6, t, frame: _goldDk);
      _heart5(px, 22, 12, t, lit: true);
      // Saçak boyunca peri ışıkları.
      for (var i = 0; i < 9; i++) {
        final lx = 5 + i * 4;
        final ly = 18 + (i.isOdd ? 1 : 0);
        if (!t.dark) {
          px.p(lx, ly, i.isOdd ? _rose : _gold);
        } else {
          _fairyLight(px, lx, ly, t, rose: i.isOdd, halo: true);
        }
      }
      if (t.dark) {
        px.c.glow(22.0, 13.5, 7.0, 6.0, _gemLit, 0.30, steps: 2);
        px.c.glow(30.0, 22.0, 6.5, 5.5, _glowWarm, 0.34, steps: 2);
      }
  }
  return px.c;
}

// ============================================================================
// 3. AMBAR — barn (lookBox 58×60, base 50×48 @ ox=4, oy=12)
//    L1: Küçük eskitilmiş ahşap ambar kulübesi
//    L2: Klasik kırmızı ambar + büyük beyaz X kapılar + samanlık
//    L3: Daha büyük kırmızı ambar + yanda tahıl silosu
//    L4: Taş alt kat, iki yanda iki silo, çatıda kubbe (cupola)
//    L5: Görkemli ambar, altın tepeli kubbe, samanlıkta kalp amblemi, bayrak süsü
// ============================================================================

PixelCanvas _paintBarn(int lv, GardenTime t) {
  final px = GPx.size(58, 60, t.soft);
  final (stHi, stLt, stMd, stDk, stDp) = _stone(t);

  /// İkonik çift kanatlı X-kuşaklı ambar kapısı.
  void drawXDoors(int x, int y, int w, int h,
      {required Color panel,
      required Color panelDk,
      required Color trim,
      required Color trimHi,
      Color hinge = _iron}) {
    px.r(x, y, w, h, trim);
    px.r(x, y, w, 1, trimHi);
    px.r(x, y, 1, h, trimHi);
    final half = (w - 3) ~/ 2;
    final lx0 = x + 1, rx0 = x + 2 + half;
    px.r(lx0, y + 1, half, h - 2, panelDk);
    px.r(rx0, y + 1, half, h - 2, panelDk);
    px.r(lx0 + 1, y + 2, max(1, half - 2), max(1, h - 4), panel);
    px.r(rx0 + 1, y + 2, max(1, half - 2), max(1, h - 4), panel);
    px.r(x + 1 + half, y + 1, 1, h - 2, _barnDp);
    px.line(lx0, y + 1, lx0 + half - 1, y + h - 2, trim);
    px.line(lx0 + half - 1, y + 1, lx0, y + h - 2, trim);
    px.line(rx0, y + 1, rx0 + half - 1, y + h - 2, trim);
    px.line(rx0 + half - 1, y + 1, rx0, y + h - 2, trim);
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
    const domeH = 6;
    final bodyTop = topY + domeH;
    px.r(x0, bodyTop, w, botY - bodyTop + 1, stMd);
    px.r(x0, bodyTop, 2, botY - bodyTop + 1, stLt);
    px.r(x0, bodyTop, 1, botY - bodyTop + 1, stHi);
    px.r(x0 + w - 2, bodyTop, 2, botY - bodyTop + 1, stDk);
    for (var y = bodyTop + 4; y < botY - 1; y += 5) {
      px.r(x0, y, w, 1, goldTrim ? _goldDk : stDp);
      if (goldTrim) px.p(x0 + 1, y, _goldHi);
    }
    final mx = x0 + w ~/ 2;
    for (var y = bodyTop + 7; y < botY - 9; y += 9) {
      px.r(mx - 1, y, 2, 4, _ironDk);
      px.p(mx - 1, y, _glass);
    }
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
    px.r(mx, topY - 2, 1, 2, goldTrim ? _goldHi : _ironHi);
  }

  /// Çatı üstü kubbe (cupola).
  void drawCupola(int cx, int topY, int botY, {bool goldTop = false}) {
    const w = 12;
    final x0 = cx - w ~/ 2;
    px.r(x0 + 1, topY + 5, w - 2, botY - (topY + 5) + 1, _cream);
    px.r(x0 + 1, topY + 5, 1, botY - (topY + 5) + 1, _creamHi);
    px.r(x0 + w - 2, topY + 5, 1, botY - (topY + 5) + 1, _creamDk);
    px.r(cx - 2, topY + 6, 5, 4, _ironDk);
    px.r(cx - 1, topY + 7, 3, 2, _glass);
    px.p(cx - 1, topY + 7, _glassHi);
    _gableRoof(
      px,
      cx.toDouble(),
      topY + 1,
      topY + 5,
      1.0,
      6.2,
      goldTop ? _goldHi : _slateHi,
      goldTop ? _gold : _slate,
      goldTop ? _goldDk : _slateDk,
      goldTop ? _goldDp : _slateEdge,
      t,
      snowDepthOffset: 2,
    );
    px.r(cx, topY - 1, 1, 3, goldTop ? _goldHi : _ironHi);
    if (goldTop) {
      px.p(cx - 1, topY, _gold);
      px.p(cx + 1, topY, _goldDk);
    }
  }

  /// Samanlık kapısı ve içinden taşan saman.
  void drawHayLoft(int cx, int y) {
    px.r(cx - 5, y, 10, 7, _cream);
    px.r(cx - 4, y + 1, 8, 5, const Color(0xFF281810));
    px.r(cx - 4, y + 4, 8, 2, _straw);
    px.r(cx - 3, y + 4, 6, 1, _strawHi);
    px.p(cx + 2, y + 5, _strawDk);
    px.r(cx - 1, y - 2, 2, 2, _woodDk);
    px.p(cx, y - 1, _ironHi);
  }

  switch (lv) {
    case 1:
      // L1: Temel kutu içinde (x=4..53, y=12..59; iç x=5..52, y=13..58)
      // eskitilmiş rustik ahşap ambar.
      _plankWall(px, 11, 31, 35, 25, _agedHi, _aged, _agedDk, _agedDp, step: 4);
      px.r(10, 56, 37, 3, _woodDp);
      px.r(10, 56, 37, 1, _woodDk);
      // Kaba ahşap çift kanatlı X-kapı (x=21..35, y=42..56).
      drawXDoors(21, 42, 15, 14,
          panel: _agedDk, panelDk: _agedDp, trim: _wood, trimHi: _woodLt);
      // Samanlık açıklığı (y=33..39).
      px.r(25, 33, 7, 6, _woodDk);
      px.r(26, 34, 5, 4, const Color(0xFF24160E));
      px.r(26, 36, 5, 2, _straw);
      px.p(27, 36, _strawHi);
      // Yanlarda küçük ahşap panjurlu havalandırma.
      px.r(14, 44, 4, 4, _agedDp);
      px.r(15, 45, 2, 2, const Color(0xFF24160E));
      px.r(39, 44, 4, 4, _agedDp);
      px.r(40, 45, 2, 2, const Color(0xFF24160E));
      // Sağda saman balyası.
      px.r(46, 53, 6, 5, _straw);
      px.r(46, 53, 6, 1, _strawHi);
      px.r(46, 57, 6, 1, _strawDk);
      px.r(48, 53, 1, 5, _woodDk);
      px.r(50, 53, 1, 5, _woodDk);
      // Sedir gambrel çatı (y=16..31).
      _gambrelRoof(px, 28.0, 16, 22, 31, 12.8, 19.2, _shingleHi, _shingle,
          _shingleDk, _shingleEdge, t,
          snowDepthOffset: 3);
      if (t.winter) {
        _snowCap(px, 46, 52, 6);
      }
      px.outline(_k);

    case 2:
      // L2: Klasik canlı kırmızı ambar + büyük beyaz X-kapılar + samanlık.
      _plankWall(px, 8, 28, 42, 28, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(8, 28, 2, 28, _cream);
      px.r(8, 28, 1, 28, _creamHi);
      px.r(48, 28, 2, 28, _creamMid);
      _stonePlinth(px, 7, 56, 44, 3, t, step: 6);
      // Büyük beyaz X-kapılar (x=21..36, y=40..56).
      drawXDoors(21, 40, 16, 16,
          panel: _barn, panelDk: _barnDk, trim: _cream, trimHi: _creamHi);
      // İki yan pencere.
      _drawWindow(px, 12, 42, 6, 6, frame: _cream);
      _drawWindow(px, 40, 42, 6, 6, frame: _cream);
      // Gambrel çatı + kalkan duvarı & samanlık.
      _gambrelRoof(px, 28.5, 11, 18, 28, 15.0, 22.5, _shingleHi, _shingle,
          _shingleDk, _shingleEdge, t,
          snowDepthOffset: 3);
      for (var y = 16; y <= 28; y++) {
        final half = y <= 21 ? 2.5 + (y - 16) * 2.3 : 14.0 + (y - 21) * 0.85;
        final x0 = (28.5 - half).round();
        final x1 = (28.5 + half).round();
        px.r(x0, y, x1 - x0 + 1, 1, _barn);
        px.p(x0, y, _creamHi);
        px.p(x1, y, _creamMid);
      }
      drawHayLoft(29, 25);
      px.r(6, 28, 46, 1, _creamHi);
      px.outline(_k);
      _litWindow(px, 12, 42, 6, 6, t, frame: _cream);
      _litWindow(px, 40, 42, 6, 6, t, frame: _cream);
      if (t.dark) {
        px.c.glow(15.0, 45.0, 5.5, 5.0, _glowWarm, 0.30, steps: 2);
        px.c.glow(43.0, 45.0, 5.5, 5.0, _glowWarm, 0.30, steps: 2);
      }

    case 3:
      // L3: Büyük kırmızı ambar + sağ yanda yüksek tahıl silosu.
      drawSilo(43, 12, 8, 56, domeHi: _tinHi, dome: _tin, domeDk: _tinDk);

      _plankWall(px, 3, 26, 40, 30, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(3, 26, 2, 30, _cream);
      px.r(41, 26, 2, 30, _creamMid);
      _stonePlinth(px, 2, 56, 53, 3, t, step: 6);
      drawXDoors(14, 39, 18, 17,
          panel: _barn, panelDk: _barnDk, trim: _cream, trimHi: _creamHi);
      _drawWindow(px, 6, 42, 6, 6, frame: _cream);
      _drawWindow(px, 34, 42, 6, 6, frame: _cream);
      _gambrelRoof(px, 22.5, 9, 17, 26, 14.8, 21.5, _slateHi, _slate, _slateDk,
          _slateEdge, t,
          snowDepthOffset: 3);
      for (var y = 14; y <= 26; y++) {
        final half = y <= 19 ? 2.5 + (y - 14) * 2.3 : 14.0 + (y - 19) * 0.72;
        final x0 = (22.5 - half).round();
        final x1 = (22.5 + half).round();
        px.r(x0, y, x1 - x0 + 1, 1, _barn);
        px.p(x0, y, _creamHi);
        px.p(x1, y, _creamMid);
      }
      drawHayLoft(23, 23);
      px.r(1, 26, 44, 1, _creamHi);
      // Kapı üstü asılı fener.
      px.r(21, 36, 3, 2, _iron);
      px.p(22, 37, _glass);
      px.outline(_k);
      _litWindow(px, 6, 42, 6, 6, t, frame: _cream);
      _litWindow(px, 34, 42, 6, 6, t, frame: _cream);
      if (t.dark) {
        px.lit(22, 37, 1, 1, _glowCore);
        px.lit(21, 37, 3, 1, _glowHalo);
        px.c.glow(22.5, 37.0, 6.5, 5.5, _glowWarm, 0.34, steps: 2);
        px.c.glow(9.0, 45.0, 5.0, 5.0, _glowWarm, 0.28, steps: 2);
        px.c.glow(37.0, 45.0, 5.0, 5.0, _glowWarm, 0.28, steps: 2);
      }

    case 4:
      // L4: Taş alt kat + İKİ yanda bakır kubbeli silo + çatıda kubbe (cupola).
      drawSilo(1, 11, 10, 56,
          domeHi: _copperHi, dome: _copper, domeDk: _copperDk);
      drawSilo(46, 11, 10, 56,
          domeHi: _copperHi, dome: _copper, domeDk: _copperDk);

      _stoneWall(px, 11, 41, 36, 15, t);
      _plankWall(px, 11, 26, 36, 15, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(11, 26, 2, 15, _cream);
      px.r(45, 26, 2, 15, _creamMid);
      px.r(11, 40, 36, 1, stHi);
      _stonePlinth(px, 1, 56, 56, 3, t, step: 6);
      drawXDoors(21, 40, 16, 16,
          panel: _barn, panelDk: _barnDk, trim: _cream, trimHi: _creamHi);
      _drawWindow(px, 13, 44, 6, 6, frame: _cream);
      _drawWindow(px, 39, 44, 6, 6, frame: _cream);
      _drawWindow(px, 13, 31, 6, 6, frame: _cream);
      _drawWindow(px, 39, 31, 6, 6, frame: _cream);
      _gambrelRoof(px, 28.5, 11, 18, 26, 13.5, 20.0, _slateHi, _slate, _slateDk,
          _slateEdge, t,
          snowDepthOffset: 3);
      for (var y = 15; y <= 26; y++) {
        final half = y <= 20 ? 2.5 + (y - 15) * 2.2 : 13.5 + (y - 20) * 0.65;
        final x0 = (28.5 - half).round();
        final x1 = (28.5 + half).round();
        px.r(x0, y, x1 - x0 + 1, 1, _barn);
        px.p(x0, y, _creamHi);
        px.p(x1, y, _creamMid);
      }
      drawHayLoft(29, 24);
      px.r(9, 26, 40, 1, _creamHi);
      drawCupola(29, 2, 11);
      px.outline(_k);
      for (final (wx, wy) in const [(13, 44), (39, 44), (13, 31), (39, 31)]) {
        _litWindow(px, wx, wy, 6, 6, t, frame: _cream);
      }
      if (t.dark) {
        px.lit(28, 9, 3, 2, _glowHi);
        px.lit(29, 9, 1, 1, _glowCore);
        px.c.glow(29.0, 9.5, 5.5, 4.5, _glowWarm, 0.32, steps: 2);
        px.c.glow(16.0, 41.0, 6.5, 8.0, _glowWarm, 0.28, steps: 2);
        px.c.glow(42.0, 41.0, 6.5, 8.0, _glowWarm, 0.28, steps: 2);
      }

    default:
      // L5: Görkemli Aşk Bahçesi ambarı — altın tepeli kubbe, iki görkemli silo,
      // samanlıkta KALP amblemi, bayrak süsü ve peri ışıkları (TAM 58×60).
      drawSilo(1, 11, 8, 56,
          domeHi: _tileHi, dome: _tile, domeDk: _tileDk, goldTrim: true);
      drawSilo(46, 11, 8, 56,
          domeHi: _tileHi, dome: _tile, domeDk: _tileDk, goldTrim: true);

      // Alt kat beyaz mermer kesme taş, üst kat canlı kırmızı ahşap.
      px.r(11, 41, 36, 15, _marble);
      px.r(11, 41, 2, 15, _marbleHi);
      px.r(45, 41, 2, 15, _marbleDk);
      for (var y = 44; y < 56; y += 3) {
        px.r(12, y, 34, 1, _marbleMd);
      }
      _plankWall(px, 11, 25, 36, 16, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(11, 25, 2, 16, _creamHi);
      px.r(45, 25, 2, 16, _cream);
      px.r(11, 40, 36, 1, _gold);
      px.r(11, 40, 20, 1, _goldHi);
      _stonePlinth(px, 1, 56, 56, 3, t, step: 6);
      drawXDoors(21, 40, 16, 16,
          panel: _barn,
          panelDk: _barnDk,
          trim: _cream,
          trimHi: _creamHi,
          hinge: _gold);
      _drawWindow(px, 13, 44, 6, 6, frame: _goldDk);
      _drawWindow(px, 39, 44, 6, 6, frame: _goldDk);
      _drawWindow(px, 13, 32, 6, 6, frame: _goldDk);
      _drawWindow(px, 39, 32, 6, 6, frame: _goldDk);
      _gambrelRoof(px, 28.5, 10, 17, 25, 14.0, 20.5, _tileHi, _tile, _tileDk,
          _tileEdge, t,
          snowDepthOffset: 3);
      for (var y = 14; y <= 25; y++) {
        final half = y <= 19 ? 2.5 + (y - 14) * 2.3 : 14.0 + (y - 19) * 0.65;
        final x0 = (28.5 - half).round();
        final x1 = (28.5 + half).round();
        px.r(x0, y, x1 - x0 + 1, 1, _barn);
        px.p(x0, y, _goldHi);
        px.p(x1, y, _gold);
      }
      // Samanlıkta altın çerçeveli KALP AMBLEMİ.
      px.r(24, 19, 11, 7, _creamHi);
      px.r(24, 19, 11, 1, _gold);
      px.r(24, 25, 11, 1, _goldDk);
      _heart5(px, 29, 21, t, lit: true);

      // Renkli bayrak süsü (bunting) ön cephede (x=12..45, y=26..29).
      for (var x = 12; x <= 45; x++) {
        final u = (x - 28.5) / 16.5;
        final sag = (2.5 * (1 - u * u)).round();
        px.p(x, 26 + sag, _creamHi);
      }
      var bi = 0;
      for (var x = 13; x <= 43; x += 4, bi++) {
        final u = (x + 1 - 28.5) / 16.5;
        final sy = 27 + (2.5 * (1 - u * u)).round();
        final c = _buntingCols[bi % _buntingCols.length];
        px.r(x, sy, 3, 1, c);
        px.p(x + 1, sy + 1, c);
      }

      // Altın tepeli kubbe (cupola, y=1..10).
      drawCupola(29, 1, 10, goldTop: true);
      px.outline(_k);
      for (final (wx, wy) in const [(13, 44), (39, 44), (13, 32), (39, 32)]) {
        _litWindow(px, wx, wy, 6, 6, t, frame: _goldDk);
      }
      _heart5(px, 29, 21, t, lit: true);
      for (var i = 0; i < 9; i++) {
        _fairyLight(px, 13 + i * 4, 40, t, rose: i.isOdd, halo: false);
      }
      if (t.dark) {
        px.lit(28, 8, 3, 2, _glowHi);
        px.lit(29, 8, 1, 1, _glowCore);
        px.c.glow(29.0, 8.5, 6.5, 5.5, _glowWarm, 0.36, steps: 2);
        px.c.glow(29.0, 22.5, 7.0, 5.5, _gemLit, 0.34, steps: 2);
        px.c.glow(16.0, 41.0, 6.5, 8.0, _glowWarm, 0.30, steps: 2);
        px.c.glow(42.0, 41.0, 6.5, 8.0, _glowWarm, 0.30, steps: 2);
      }
  }
  return px.c;
}

// ============================================================================
// 4. TAŞ FIRIN — stoneOven (lookBox 36×40, base 28×30 @ ox=4, oy=10)
//    Kubbe biçimli kil/taş ekmek fırını, kemerli ağız, baca, içte kor ateş!
//    L1: Kil kubbe
//    L2: Taş kubbe + ahşap fırıncı küreği (peel)
//    L3: Tuğla fırın + küçük kiremit çatı + ekmek rafı
//    L4: Bakır baca davlumbazı + yan tezgah
//    L5: Süslü beyaz-altın fırın + kalp biçimli baca şapkası + sıcak parıltı
// ============================================================================

PixelCanvas _paintStoneOven(int lv, GardenTime t) {
  final px = GPx.size(36, 40, t.soft);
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
    px.ellipse(cx + 0.0, botY - 3.5, 4.8, 4.8, archDk);
    px.r(cx - 5, botY - 3, 11, 4, archDk);
    px.p(cx - 4, botY - 6, archHi);
    px.p(cx - 3, botY - 7, archHi);
    px.p(cx - 1, botY - 8, archHi);
    px.p(cx + 1, botY - 8, archHi);
    px.ellipse(cx + 0.0, botY - 3.0, 3.4, 3.6, _emberDeep);
    px.r(cx - 3, botY - 3, 7, 4, _emberDeep);
    px.r(cx - 5, botY + 1, 11, 1, warmGold ? _goldHi : stHi);
  }

  /// Dış hattan sonra fırın içindeki canlı kor ve alev (gece `px.lit` + `glow`).
  void drawEmbers(int cx, int botY, {double glowR = 9.0}) {
    void f(num x, num y, num w, num h, Color col) =>
        t.dark ? px.lit(x, y, w, h, col) : px.r(x, y, w, h, col);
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
    px.r(x, y, 5, 2, _bread);
    px.r(x, y, 4, 1, _breadHi);
    px.p(x + 4, y + 1, _breadDk);
    px.p(x + 1, y, _strawHi);
  }

  switch (lv) {
    case 1:
      // L1: Temel kutu içinde (x=4..31, y=10..39; iç x=5..30, y=11..38) kil kubbe fırın.
      px.r(16, 13, 4, 8, _clay);
      px.r(16, 13, 1, 8, _clayHi);
      px.r(19, 13, 1, 8, _clayDk);
      px.r(15, 12, 6, 1, _clayDk);
      if (t.winter) _snowCap(px, 15, 12, 6);
      // Alçak taş kaide (x=8..27, y=31..38) + odunluk.
      _stonePlinth(px, 8, 31, 20, 8, t, step: 5);
      drawWoodNook(13, 33, 10, 5);
      // Kil kubbe (cx=17.5, y=19..31).
      drawDome(17.5, 19, 31, 9.2, _clayHi, _clay, _clayDk, _clayDp);
      drawOvenMouth(17, 30, archHi: _clayHi, archDk: _clayDp);
      px.outline(_k);
      drawEmbers(17, 30, glowR: 7.5);

    case 2:
      // L2: Taş kubbe fırın + yanda ahşap fırıncı küreği.
      px.r(13, 10, 5, 9, stMd);
      px.r(13, 10, 1, 9, stHi);
      px.r(17, 10, 1, 9, stDk);
      px.r(12, 9, 7, 2, stLt);
      if (t.winter) _snowCap(px, 12, 9, 7);
      _stoneWall(px, 5, 30, 22, 9, t);
      _stonePlinth(px, 4, 38, 24, 1, t, step: 6);
      drawWoodNook(10, 32, 11, 6);
      drawDome(15.5, 17, 30, 10.2, stHi, stMd, stDk, stDp, stoneJoints: true);
      drawOvenMouth(15, 29, archHi: stHi, archDk: stDp);
      // Sağ yanda yaslanmış ahşap fırıncı küreği (x=28..33, y=15..38).
      px.r(30, 15, 1, 16, _wood);
      px.p(30, 15, _woodHi);
      px.r(28, 30, 5, 7, _woodLt);
      px.r(28, 30, 2, 7, _woodHi);
      px.r(32, 30, 1, 7, _woodDk);
      px.r(29, 37, 3, 1, _woodDk);
      px.outline(_k);
      drawEmbers(15, 29, glowR: 8.5);

    case 3:
      // L3: Tuğla fırın + kiremit sundurma çatısı + yan ekmek rafı.
      _brickRect(px, 12, 5, 5, 9);
      px.r(11, 4, 7, 1, stLt);
      if (t.winter) _snowCap(px, 11, 4, 7);
      _stoneWall(px, 2, 30, 24, 9, t);
      drawWoodNook(8, 32, 12, 6);
      drawDome(14.0, 18, 30, 10.5, _brickHi, _brick, _brickDk, _brickDp,
          brickJoints: true, snow: false);
      drawOvenMouth(14, 29, archHi: stHi, archDk: _brickDp);
      px.r(2, 16, 2, 15, _wood);
      px.r(2, 16, 1, 15, _woodHi);
      px.r(24, 16, 2, 15, _woodDk);
      _gableRoof(
          px, 13.5, 9, 16, 1.5, 12.8, _tileHi, _tile, _tileDk, _tileEdge, t,
          snowDepthOffset: 2);
      // Sağ yanda ahşap ekmek rafı (x=26..34, y=22..38).
      px.r(26, 22, 8, 1, _woodLt);
      px.r(26, 23, 1, 16, _wood);
      px.r(33, 23, 1, 16, _woodDk);
      px.r(26, 27, 8, 1, _woodLt);
      px.r(26, 33, 8, 1, _woodLt);
      drawLoaf(27, 25);
      drawLoaf(27, 31);
      if (t.winter) _snowCap(px, 26, 21, 8);
      px.outline(_k);
      drawEmbers(14, 29, glowR: 9.0);

    case 4:
      // L4: Bakır baca davlumbazı + tuğla-taş fırın + yan hazırlık tezgahı.
      px.r(12, 3, 4, 9, _copper);
      px.r(12, 3, 2, 9, _copperHi);
      px.r(15, 3, 1, 9, _copperDk);
      px.r(11, 2, 6, 2, _copperDk);
      px.r(11, 2, 3, 1, _copperHi);
      if (t.winter) _snowCap(px, 11, 2, 6);
      for (var y = 11; y <= 19; y++) {
        final f = (y - 11) / 8.0;
        final half = 2.2 + 8.0 * f;
        final x0 = (13.5 - half).round();
        final x1 = (13.5 + half).round();
        for (var x = x0; x <= x1; x++) {
          var col = x < 12 ? _copperHi : (x > 16 ? _copperDk : _copper);
          if (y == 19) col = _copperDp;
          if (t.winter && y <= 13) col = x > 15 ? _snowSh : _snow;
          px.p(x, y, col);
        }
      }
      _stoneWall(px, 2, 30, 23, 9, t);
      _brickRect(px, 3, 19, 21, 11);
      drawWoodNook(8, 32, 11, 6);
      drawOvenMouth(13, 29, archHi: _copperHi, archDk: _copperDp);

      // Sağda hazırlık tezgahı + ekmek + un kasesi + çizgili tente.
      px.r(24, 29, 10, 10, _wood);
      px.r(24, 29, 2, 10, _woodLt);
      px.r(32, 29, 2, 10, _woodDk);
      px.r(24, 27, 10, 2, stHi);
      px.r(24, 28, 10, 1, stMd);
      px.r(26, 32, 6, 5, _woodDp);
      drawLoaf(25, 25);
      px.r(31, 25, 3, 2, _cream);
      px.p(32, 24, _white);
      for (var x = 24; x <= 34; x++) {
        px.r(x, 19, 1, 3, x.isEven ? _barn : _cream);
      }
      if (t.winter) _snowCap(px, 24, 18, 11);
      px.outline(_k);
      drawEmbers(13, 29, glowR: 9.5);

    default:
      // L5: Süslü BEYAZ & ALTIN fırın + KALP BİÇİMLİ baca şapkası + sıcak parıltı (TAM 36×40).
      px.r(11, 8, 6, 7, _marble);
      px.r(11, 8, 2, 7, _marbleHi);
      px.r(16, 8, 1, 7, _marbleDk);
      px.r(10, 8, 8, 1, _gold);
      px.r(10, 8, 4, 1, _goldHi);
      // Gerçek kalp siluetli altın çerçeveli baca şapkası (cx=14, y=1..7).
      px.r(11, 1, 3, 1, _goldHi);
      px.r(15, 1, 3, 1, _gold);
      px.r(10, 2, 9, 2, _gold);
      px.r(10, 2, 3, 2, _goldHi);
      px.r(17, 2, 2, 2, _goldDk);
      px.r(11, 4, 7, 1, _gold);
      px.r(12, 5, 5, 1, _goldDk);
      px.r(13, 6, 3, 1, _goldDp);
      _heart5(px, 14, 2, t, lit: true);

      // Alt beyaz-mermer kaide + altın şerit + odunluk (x=1..24, y=29..38).
      px.r(1, 29, 24, 10, _marble);
      px.r(1, 29, 2, 10, _marbleHi);
      px.r(23, 29, 2, 10, _marbleDk);
      px.r(1, 29, 24, 1, _gold);
      px.r(1, 29, 12, 1, _goldHi);
      px.r(1, 38, 24, 1, _marbleDp);
      drawWoodNook(7, 32, 12, 6);

      // Beyaz-mermer kubbe + altın kuşak.
      drawDome(13.0, 14, 29, 11.2, _marbleHi, _marble, _marbleMd, _marbleDk);
      px.r(5, 19, 17, 1, _gold);
      px.r(5, 19, 9, 1, _goldHi);
      drawOvenMouth(13, 28, archHi: _goldHi, archDk: _goldDk, warmGold: true);

      // Sağda mermer & altın pasta/ekmek tezgahı (x=24..34, y=24..38).
      px.r(24, 28, 10, 11, _marble);
      px.r(24, 28, 10, 1, _goldHi);
      px.r(32, 28, 2, 11, _marbleDk);
      px.r(24, 38, 10, 1, _marbleDp);
      drawLoaf(25, 26);
      px.r(30, 25, 3, 3, _creamHi);
      px.r(30, 25, 3, 1, _rose);
      px.p(31, 24, _red);
      // Şık altın direkli küçük tente.
      px.r(32, 20, 1, 8, _gold);
      px.r(24, 18, 10, 2, _tile);
      px.r(24, 18, 6, 1, _tileHi);
      px.r(24, 20, 10, 1, _gold);
      if (t.winter) _snowCap(px, 24, 17, 10);

      px.outline(_k);
      _heart5(px, 14, 2, t, lit: true);
      drawEmbers(13, 28, glowR: 10.0);
      _fairyLight(px, 3, 25, t, halo: true);
      _fairyLight(px, 23, 25, t, halo: true);
      _fairyLight(px, 29, 20, t, rose: true, halo: true);
      if (t.dark) {
        px.c.glow(14.0, 3.5, 6.0, 5.0, _gemLit, 0.34, steps: 2);
      }
  }
  return px.c;
}
