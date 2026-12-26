// Görünüş çizimleri: yem değirmeni, yel değirmeni, mandıra, reçel ocağı,
// dokuma tezgâhı, pasta tezgâhı (1-5. seviye). Sözleşme: garden_look.dart.
//
// Yel değirmeninin KANATLARI sprite'ta yoktur: garden_work_anim.dart her
// karede döndürerek çizer (boşta da). Durağan küçük resimde kanatlı görünüm
// gerekiyorsa [paintWindmillPortrait] kullanılır.
//
// Hareketli parçaların yerleri (ocak ağzı, kazan, yayık, mekik) aşağıdaki
// `k…Spots` tablolarındadır; çizim ve canlandırma aynı sayıları okur.

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_look.dart' show kLookMaxLevel, kTierHeadroom;
import 'garden_px.dart';
import 'garden_shop_kinds.dart';
import 'garden_time.dart';

part 'garden_side_buildings_works.dart';

/// Bu dosyanın türü değilse null. Tuval tam `lookBox(kind, ad)` boyutunda.
PixelCanvas? paintWorksLook(
    String kind, int variant, int ad, int level, GardenTime t) {
  final lv = level.clamp(1, kLookMaxLevel);
  return switch (kind) {
    'feedMill' => _feedMill(lv, t),
    'dairy' => _dairy(lv, t),
    'jamPot' => _jamPot(lv, t),
    'loom' => _loom(lv, t),
    'pastryTable' => _pastry(lv, t),
    'windmill' => _windmill(lv, t),
    _ => null,
  };
}

/// [paintWorksLook]'un çizdiği, eski çizimi olmayan yeni türler.
const Set<String> kWorksKinds = {
  'feedMill',
  'dairy',
  'jamPot',
  'loom',
  'pastryTable',
};

/// Paysız temel çizim (market, çanta): türün tam w × h boyutu, 1. seviye ön.
PixelCanvas paintWorksBase(String kind, GardenTime t) {
  final k = kShopOnlyKinds[kind]!;
  final (top, side) = kTierHeadroom[kind]!;
  return PixelCanvas(k.w, k.h)
    ..blit(paintWorksLook(kind, 0, 0, 1, t)!, -side, -top);
}

// ── Hareketli parçaların yerleri (görünüş kutusunda piksel, seviye - 1) ──

/// Yem değirmeni: (huni ağzı x, y, yarım genişlik, oluk x, oluk y, çark x, y, r).
const kFeedMillSpots = [
  (hx: 17, hy: 13, half: 8, sx: 17, sy: 32, wx: 29, wy: 27, wr: 4),
  (hx: 17, hy: 10, half: 10, sx: 17, sy: 30, wx: 31, wy: 27, wr: 4),
  (hx: 17, hy: 13, half: 9, sx: 17, sy: 30, wx: 32, wy: 24, wr: 4),
  (hx: 15, hy: 8, half: 10, sx: 15, sy: 29, wx: 5, wy: 25, wr: 3),
  (hx: 20, hy: 11, half: 10, sx: 20, sy: 31, wx: 20, wy: 24, wr: 3),
];

/// Mandıra: yayık kapağı (orta x, üst y).
const kDairySpots = [
  (cx: 27, y: 34),
  (cx: 29, y: 34),
  (cx: 31, y: 33),
  (cx: 11, y: 33),
  (cx: 9, y: 33),
];

/// Reçel ocağı: kazan ağzı (orta x, y, yarım) ve ateş (orta x, taban y).
const kJamPotSpots = [
  (cx: 18, y: 20, half: 7, fx: 18, fy: 34),
  (cx: 17, y: 17, half: 8, fx: 17, fy: 34),
  (cx: 17, y: 17, half: 8, fx: 17, fy: 34),
  (cx: 16, y: 18, half: 8, fx: 16, fy: 34),
  (cx: 18, y: 18, half: 9, fx: 18, fy: 34),
];

/// Tezgâh: mekik yolu (sol x, sağ x, y).
const kLoomSpots = [
  (x0: 8, x1: 27, y: 21),
  (x0: 7, x1: 27, y: 20),
  (x0: 7, x1: 28, y: 20),
  (x0: 5, x1: 21, y: 20),
  (x0: 7, x1: 28, y: 20),
];

/// Pasta tezgâhı: çırpma kabı (ağız ortası bx, by) ve pastanın kurulduğu
/// ayaklı tabak (orta cx, tabağın üst satırı cy).
const kPastrySpots = [
  (bx: 13, by: 21, cx: 30, cy: 24),
  (bx: 13, by: 20, cx: 30, cy: 23),
  (bx: 13, by: 21, cx: 30, cy: 24),
  (bx: 14, by: 22, cx: 30, cy: 25),
  (bx: 14, by: 23, cx: 30, cy: 26),
];

/// Yel değirmeni: kanat göbeği (x, y) ve kanat boyu.
const kWindmillHubs = [
  (x: 23, y: 23, r: 15),
  (x: 23, y: 22, r: 16),
  (x: 23, y: 21, r: 17),
  (x: 23, y: 20, r: 18),
  (x: 23, y: 20, r: 19),
];

typedef _JamSpot = ({int cx, int y, int half, int fx, int fy});
typedef _BakeSpot = ({int bx, int by, int cx, int cy});

/// Yel değirmeninin kule ekseni.
const _millCx = 23;

// ── Palet: (parlak, ana, koyu, en koyu) ──

typedef _M = (Color hi, Color md, Color dk, Color dp);

const _k = Color(0xFF2E2018);
const _M _oak = (
  Color(0xFFE2B07E),
  Color(0xFFB07A4C),
  Color(0xFF7A4A2E),
  Color(0xFF5A3420)
);
const _M _pale = (
  Color(0xFFF2CE98),
  Color(0xFFD19A68),
  Color(0xFFA8744A),
  Color(0xFF7A4A2E)
);
const _M _bark = (
  Color(0xFF8C5B38),
  Color(0xFF6B4226),
  Color(0xFF4D2D19),
  Color(0xFF38200F)
);
const _M _cream = (
  Color(0xFFFFFCF2),
  Color(0xFFF3EBDC),
  Color(0xFFDCD0BC),
  Color(0xFFB8A994)
);
const _M _marble = (
  Color(0xFFFFFFFF),
  Color(0xFFF4F1EC),
  Color(0xFFD2CCC2),
  Color(0xFF8B857C)
);
const _M _barn = (
  Color(0xFFD9534F),
  Color(0xFFB83232),
  Color(0xFF8C2124),
  Color(0xFF5E1519)
);
const _M _tile = (
  Color(0xFFE0707A),
  Color(0xFFC9505C),
  Color(0xFFA53D4A),
  Color(0xFF7E2A36)
);
const _M _shingle = (
  Color(0xFFC28254),
  Color(0xFF9C5E3A),
  Color(0xFF703E24),
  Color(0xFF502A18)
);
const _M _blue = (
  Color(0xFF9CCBEA),
  Color(0xFF5F9CC9),
  Color(0xFF41759F),
  Color(0xFF2C5274)
);
const _M _green = (
  Color(0xFFA4D0A0),
  Color(0xFF6F9F72),
  Color(0xFF4C7650),
  Color(0xFF34553A)
);
const _M _tin = (
  Color(0xFFE2EAF2),
  Color(0xFFB4C0CE),
  Color(0xFF8290A2),
  Color(0xFF566274)
);
const _M _copper = (
  Color(0xFFF8B27E),
  Color(0xFFD07340),
  Color(0xFF984824),
  Color(0xFF642D14)
);
const _M _brick = (
  Color(0xFFD6785E),
  Color(0xFFB0523D),
  Color(0xFF82392A),
  Color(0xFF5B261C)
);
const _M _gold = (
  Color(0xFFFFF0A0),
  Color(0xFFFFC533),
  Color(0xFFC8881E),
  Color(0xFF8E5A10)
);
const _M _rose = (
  Color(0xFFFFCCE0),
  Color(0xFFFF7EA8),
  Color(0xFFD64478),
  Color(0xFF9C224E)
);
const _M _jam = (
  Color(0xFFFF8A9A),
  Color(0xFFDC2F4C),
  Color(0xFFA31A38),
  Color(0xFF6E1028)
);
const _M _mint = (
  Color(0xFFD2F5E4),
  Color(0xFF93D3BA),
  Color(0xFF5CA48C),
  Color(0xFF3A7464)
);
const _M _sponge = (
  Color(0xFFFFE6A8),
  Color(0xFFF2C06C),
  Color(0xFFC88A3E),
  Color(0xFF96602A)
);
const _M _choco = (
  Color(0xFFB07A58),
  Color(0xFF80503A),
  Color(0xFF5A3426),
  Color(0xFF3E2218)
);
const _M _straw = (
  Color(0xFFFFEC94),
  Color(0xFFE4B84E),
  Color(0xFFB5822E),
  Color(0xFF8A5E1E)
);
const _M _sackM = (
  Color(0xFFF2DEB4),
  Color(0xFFD6B37E),
  Color(0xFFA98350),
  Color(0xFF7D5D3A)
);

const _white = Color(0xFFFFFFFF);
const _snow = Color(0xFFF2F7FD);
const _snowSh = Color(0xFFC3D3EA);
const _glass = Color(0xFFA2D8EE);
const _glassHi = Color(0xFFE6F8FF);
const _glowHi = Color(0xFFFFE9A8);
const _glow = Color(0xFFFFC867);
const _hollow = Color(0xFF38241A);
const _fireDim = Color(0xFFD9541E);

_M _stone(GardenTime t) => t.winter
    ? const (
        Color(0xFFBAC4D4),
        Color(0xFF8D99AC),
        Color(0xFF66728A),
        Color(0xFF465064)
      )
    : const (
        Color(0xFFDFD8C8),
        Color(0xFFB4AB9B),
        Color(0xFF857D6E),
        Color(0xFF5E574B)
      );

// ── Parçalar ──

/// Koyu ayırıcı: yalnız DOLU piksellere işler (öndeki eşya duvara karışmaz,
/// boşlukta dış hat kalınlaşmaz).
void _shadow(GPx px, int x, int y, int w, int h) {
  for (var yy = max(0, y); yy < min(px.c.height, y + h); yy++) {
    for (var xx = max(0, x); xx < min(px.c.width, x + w); xx++) {
      if (px.c.pixel(xx, yy).a > 0) px.p(xx, yy, _k);
    }
  }
}

/// Işığı sol üstten alan düz blok.
void _slab(GPx px, int x, int y, int w, int h, _M m) {
  px.r(x, y, w, h, m.$2);
  px.r(x, y, w, 1, m.$1);
  px.r(x, y, 1, h, m.$1);
  if (w > 2) px.r(x + w - 1, y, 1, h, m.$3);
  if (h > 2) px.r(x, y + h - 1, w, 1, m.$3);
}

void _post(GPx px, int x, int y, int h, _M m) {
  px.r(x, y, 1, h, m.$1);
  px.r(x + 1, y, 1, h, m.$3);
}

/// Dikey tahta duvar, saçak gölgesiyle.
void _planks(GPx px, int x, int y, int w, int h, _M m, {int step = 4}) {
  px.r(x, y, w, h, m.$2);
  px.r(x, y, 1, h, m.$1);
  for (var i = step; i < w - 1; i += step) {
    px.r(x + i, y, 1, h, m.$3);
    px.p(x + i - 1, y + 3 + (i * 5) % max(1, h - 4), m.$1);
  }
  px.r(x + w - 1, y, 1, h, m.$3);
  px.r(x, y, w, 1, m.$4);
}

/// Taş ya da tuğla örgü.
void _bricks(GPx px, int x, int y, int w, int h, _M m,
    {int rowH = 3, int step = 5}) {
  px.r(x, y, w, h, m.$2);
  for (var yy = 0; yy < h; yy++) {
    if (yy % rowH == rowH - 1) {
      px.r(x, y + yy, w, 1, m.$3);
    } else {
      final off = (yy ~/ rowH).isEven ? 1 : 1 + step ~/ 2;
      for (var xx = off; xx < w; xx += step) {
        px.p(x + xx, y + yy, m.$3);
        if (yy % rowH == 0 && xx + 1 < w) px.p(x + xx + 1, y + yy, m.$1);
      }
    }
  }
  px.r(x, y, 1, h, m.$1);
  px.r(x + w - 1, y, 1, h, m.$4);
}

/// Yuvarlak hacim (kazan, küp, kubbe).
void _round(GPx px, double cx, double cy, double rx, double ry, _M m,
    {int? from, int? to}) {
  for (var y = (cy - ry).floor(); y <= (cy + ry).ceil(); y++) {
    if ((from != null && y < from) || (to != null && y > to)) continue;
    final d = (y + .5 - cy) / ry;
    if (d.abs() > 1) continue;
    final half = rx * sqrt(1 - d * d);
    final x0 = (cx - half - .5).ceil(), x1 = (cx + half - .5).floor();
    for (var x = x0; x <= x1; x++) {
      final f = (x + .5 - cx) / rx;
      px.p(
          x,
          y,
          d > .72 || f > .55
              ? m.$3
              : (f < -.4 && f > -.8 && d < .3 ? m.$1 : m.$2));
    }
  }
}

/// Kiremitli beşik çatı; kışın karlı.
void _roof(GPx px, double cx, int top, int bot, double topHalf, double botHalf,
    _M m, GardenTime t) {
  for (var y = top; y <= bot; y++) {
    final half = topHalf + (botHalf - topHalf) * (y - top) / max(1, bot - top);
    final x0 = (cx - half).round(), x1 = (cx + half).round();
    final seam = (bot - y).isOdd;
    for (var x = x0; x <= x1; x++) {
      var c = seam ? m.$3 : m.$2;
      if (!seam && (x + (y ~/ 2) * 2) % 4 == 0) c = m.$3;
      if (!seam && c == m.$2 && x < cx - half * .2) c = m.$1;
      if (x == x0 || x == x1 || y == bot) c = m.$4;
      if (t.winter && y <= bot - 3 + (x ~/ 3) % 2) {
        c = x > cx + half * .4 ? _snowSh : (y < top + 3 ? _white : _snow);
      }
      px.p(x, y, c);
    }
  }
}

void _snowCap(GPx px, GardenTime t, int x, int y, int w) {
  if (!t.winter) return;
  px.r(x, y, w, 1, _snow);
  px.r(x, y, (w * 2) ~/ 3, 1, _white);
}

/// Çizgili tente, altında koyu gölge.
void _awning(GPx px, int x, int y, int w, int h, _M a, _M b, GardenTime t) {
  _shadow(px, x, y + h, w, 1);
  for (var i = 0; i < w; i++) {
    final m = (i ~/ 3).isEven ? a : b;
    px.r(x + i, y, 1, h, m.$2);
    px.p(x + i, y, m.$1);
    px.p(x + i, y + h - 1, m.$3);
  }
  _snowCap(px, t, x, y, w);
}

void _window(GPx px, int x, int y, int w, int h, Color frame) {
  px.r(x, y, w, h, frame);
  px.r(x + 1, y + 1, w - 2, h - 2, _glass);
  px.p(x + 1, y + 1, _glassHi);
  if (w >= 5) px.r(x + w ~/ 2, y + 1, 1, h - 2, frame);
}

/// Gece yanan cam (dış hattan sonra).
void _litWindow(GPx px, GardenTime t, int x, int y, int w, int h, Color frame) {
  if (!t.dark) return;
  px.lit(x + 1, y + 1, w - 2, h - 2, _glowHi);
  if (h > 4) px.lit(x + 1, y + h - 2, w - 2, 1, _glow);
  if (w >= 5) px.r(x + w ~/ 2, y + 1, 1, h - 2, frame);
}

/// Işık noktası: gündüz altın, gece parlak.
void _bulb(GPx px, GardenTime t, int x, int y) =>
    t.dark ? px.lit(x, y, 1, 1, _glowHi) : px.p(x, y, _gold.$1);

void _heart(GPx px, int cx, int y, GardenTime t) {
  final f = t.dark ? px.lit : px.r;
  f(cx - 2, y, 2, 1, _rose.$2);
  f(cx + 1, y, 2, 1, _rose.$3);
  f(cx - 2, y + 1, 5, 1, _rose.$3);
  f(cx - 2, y + 1, 2, 1, _rose.$2);
  f(cx - 1, y + 2, 3, 1, _rose.$3);
  f(cx, y + 3, 1, 1, _rose.$4);
  f(cx - 2, y, 1, 1, _rose.$1);
}

/// Ağzı büzgülü çuval; [open] ise içinde yem görünür.
void _sack(GPx px, int x, int bot, int w, int h, {bool open = false}) {
  final y = bot - h + 1;
  _shadow(px, x - 1, y + 1, w + 2, h - 1);
  _shadow(px, x, y - 1, w, 2);
  px.r(x, y + 2, w, h - 2, _sackM.$2);
  px.r(x + 1, y, w - 2, 2, open ? _straw.$2 : _sackM.$2);
  px.r(x, y + 3, 1, h - 3, _sackM.$1);
  px.r(x + w - 1, y + 2, 1, h - 2, _sackM.$3);
  px.r(x + 1, bot, w - 2, 1, _sackM.$3);
  if (open) {
    px.r(x, y + 1, w, 1, _sackM.$1);
    px.p(x + 2, y, _straw.$1);
  } else {
    px.r(x + 1, y + 1, w - 2, 1, _sackM.$4);
  }
  // Başak damgası.
  if (w >= 7) {
    px.p(x + w ~/ 2, y + 4, _straw.$4);
    px.r(x + w ~/ 2 - 1, y + 5, 3, 1, _straw.$4);
    px.p(x + w ~/ 2, y + 6, _straw.$4);
  }
}

/// Huni: ağzı [half], dibi [end] yarım genişlikte.
void _hopper(GPx px, int cx, int top, int bot, int half, int end, _M m,
    {_M? band}) {
  for (var y = top; y <= bot; y++) {
    final h = (half + (end - half) * (y - top) / (bot - top)).round();
    px.r(cx - h, y, 2 * h + 1, 1, m.$2);
    px.r(cx - h, y, max(1, h ~/ 2), 1, m.$1);
    px.r(cx + h - h ~/ 3, y, h ~/ 3 + 1, 1, m.$3);
    if (band != null && (y - top) == (bot - top) ~/ 2) {
      px.r(cx - h, y, 2 * h + 1, 1, band.$2);
    }
  }
  final rim = band ?? m;
  px.r(cx - half - 1, top, 2 * half + 3, 2, rim.$2);
  px.r(cx - half - 1, top, 2 * half + 3, 1, rim.$1);
  px.r(cx + half, top + 1, 2, 1, rim.$3);
}

/// Huniden taşan tane yığını.
void _grain(GPx px, int cx, int top, int half) {
  px.r(cx - half + 1, top - 1, 2 * half - 1, 1, _straw.$2);
  px.r(cx - half + 3, top - 2, 2 * half - 5, 1, _straw.$1);
  for (var x = cx - half + 2; x < cx + half - 1; x += 3) {
    px.p(x, top - 1, _straw.$3);
  }
}

/// Dişli çark (durağan hâli; çalışırken üstüne dönen kolları çizilir).
void _wheel(GPx px, int cx, int cy, int r, _M m) {
  px.ellipse(cx + .5, cy + .5, r + .5, r + .5, m.$2);
  px.ellipse(cx + .5, cy + .5, r - .5, r - .5, m.$4);
  px.r(cx - r + 1, cy, 2 * r - 1, 1, m.$1);
  px.r(cx, cy - r + 1, 1, 2 * r - 1, m.$1);
  px.p(cx, cy, m.$3);
}

/// Süt güğümü: dar boyun, iki kulp, geniş gövde.
void _can(GPx px, int x, int bot, {int h = 11, _M m = _tin, _M? band}) {
  final y = bot - h + 1;
  _shadow(px, x, y - 1, 7, 4);
  _shadow(px, x - 1, y + 2, 9, h - 2);
  px.r(x + 1, y, 5, 1, m.$1);
  px.r(x + 2, y + 1, 3, 2, m.$2);
  px.p(x + 4, y + 1, m.$3);
  px.p(x + 4, y + 2, m.$3);
  px.p(x, y + 3, m.$3);
  px.p(x + 6, y + 3, m.$3);
  px.r(x + 1, y + 3, 5, 1, m.$1);
  px.r(x, y + 4, 7, h - 4, m.$2);
  px.r(x + 1, y + 4, 1, h - 5, m.$1);
  px.r(x + 5, y + 4, 2, h - 4, m.$3);
  px.r(x, bot, 7, 1, m.$4);
  px.r(x, y + 6, 7, 1, (band ?? _blue).$2);
}

/// Yayık: çemberli tahta fıçı (tokmağı [kDairySpots]'ta oynar).
void _churn(GPx px, int cx, int top, int bot, {_M wood = _pale, _M? hoop}) {
  final m = hoop ?? _tin;
  _shadow(px, cx - 3, top - 7, 6, 3);
  _shadow(px, cx - 2, top - 5, 4, 5);
  _shadow(px, cx - 4, top - 1, 8, bot - top + 2);
  _shadow(
      px, cx - 5, top + (bot - top) ~/ 2 + 1, 10, bot - top - (bot - top) ~/ 2);
  px.r(cx - 1, top - 5, 1, 5, _oak.$1);
  px.r(cx, top - 5, 1, 5, _oak.$3);
  px.r(cx - 2, top - 6, 4, 1, _oak.$2);
  px.r(cx - 3, top, 6, 1, wood.$1);
  for (var y = top + 1; y <= bot; y++) {
    final h = y > top + (bot - top) ~/ 2 ? 4 : 3;
    px.r(cx - h, y, 2 * h, 1, wood.$2);
    px.p(cx - h, y, wood.$1);
    px.p(cx + h - 1, y, wood.$3);
    px.p(cx - 1, y, wood.$3);
  }
  px.r(cx - 3, top + 2, 6, 1, m.$3);
  px.r(cx - 4, bot - 2, 8, 1, m.$3);
}

/// Peynir tekeri (dilimi çıkmış).
void _cheese(GPx px, int x, int y) {
  px.r(x, y, 7, 4, _gold.$2);
  px.r(x, y, 7, 1, _gold.$1);
  px.r(x, y + 3, 7, 1, _gold.$3);
  px.p(x + 1, y + 2, _gold.$3);
  px.p(x + 4, y + 1, _gold.$3);
  px.r(x + 5, y + 2, 1, 1, _gold.$3);
}

/// Bez kapaklı reçel kavanozu (4×5).
void _jar(GPx px, int x, int bot, _M jam, _M lid) {
  px.r(x, bot - 4, 4, 1, lid.$2);
  px.p(x, bot - 4, lid.$1);
  px.r(x, bot - 3, 4, 4, jam.$2);
  px.r(x, bot - 3, 1, 3, _glassHi);
  px.r(x + 3, bot - 3, 1, 4, jam.$3);
}

/// Yün yumağı.
void _yarn(GPx px, double cx, double cy, _M m, {double r = 2.5}) {
  px.ellipse(cx, cy, r, r, m.$2);
  px.p(cx.floor() - 1, cy.floor() - 1, m.$1);
  px.p(cx.floor(), cy.floor(), m.$3);
  px.p(cx.floor() + 1, cy.floor() - 1, m.$3);
}

/// Yapının dibinde mevsim: çiçek, ot, yaprak ya da kar.
void _tuft(GPx px, GardenTime t, int x, int bot, {bool alt = false}) {
  switch (t.season) {
    case GardenSeason.spring:
      px.r(x, bot, 4, 1, const Color(0xFF3C8A36));
      px.p(x + 1, bot - 1, const Color(0xFF58B14C));
      px.p(x, bot - 2, alt ? _rose.$2 : _gold.$2);
      px.p(x + 3, bot - 1, alt ? _white : _rose.$2);
    case GardenSeason.summer:
      px.r(x, bot - 1, 4, 2, const Color(0xFF3C8A36));
      px.p(x, bot - 1, const Color(0xFF94DC68));
      px.p(x + 2, bot - 2, const Color(0xFF58B14C));
      if (alt) px.p(x + 3, bot - 2, _barn.$1);
    case GardenSeason.autumn:
      px.r(x, bot, 4, 1, const Color(0xFFC46A28));
      px.p(x + 1, bot - 1, const Color(0xFFFFB84A));
      px.p(x + 2, bot, const Color(0xFFC43A22));
    case GardenSeason.winter:
      px.r(x, bot, 4, 1, _snowSh);
      px.r(x, bot - 1, 3, 1, _white);
  }
}

// ═══════════════════════ YEM DEĞİRMENİ (40×44) ═══════════════════════

PixelCanvas _feedMill(int lv, GardenTime t) {
  final px = GPx.size(40, 44, t.soft);
  final s = kFeedMillSpots[lv - 1];
  final st = _stone(t);
  void spout(_M m) {
    px.r(s.sx - 3, s.sy - 3, 7, 3, m.$3);
    px.r(s.sx - 2, s.sy - 3, 4, 2, m.$2);
    px.r(s.sx - 1, s.sy, 3, 1, m.$4);
  }

  switch (lv) {
    case 1:
      // Dört ayak üstünde tahta huni, taş öğütücü, kollu çark, tek çuval.
      _post(px, 8, 21, 22, _oak);
      _post(px, 25, 21, 22, _oak);
      px.r(8, 36, 19, 1, _oak.$3);
      _hopper(px, 17, 13, 22, 8, 4, _pale);
      _grain(px, 17, 13, 8);
      _slab(px, 10, 23, 15, 3, st);
      _slab(px, 11, 26, 13, 3, st);
      px.r(24, 27, 6, 1, _bark.$1);
      _wheel(px, s.wx, s.wy, s.wr, _oak);
      spout(_oak);
      _sack(px, 13, 42, 9, 9, open: true);
      _tuft(px, t, 28, 42);
      _snowCap(px, t, 7, 12, 4);
    case 2:
      // Tahta gövde, büyük huni, kapalı çuval.
      _planks(px, 7, 21, 21, 22, _oak);
      _hopper(px, 17, 10, 21, 10, 5, _pale, band: _oak);
      _grain(px, 17, 10, 10);
      px.r(27, 27, 4, 1, _bark.$1);
      _wheel(px, s.wx, s.wy, s.wr, _tin);
      spout(_tin);
      px.r(11, 31, 13, 12, _hollow);
      _sack(px, 13, 42, 9, 10, open: true);
      _sack(px, 28, 42, 7, 8);
      _tuft(px, t, 3, 42);
      _snowCap(px, t, 6, 9, 5);
    case 3:
      // Kırmızı ahşap, kiremit sundurma, pirinç çark, çuval istifi.
      _bricks(px, 5, 38, 25, 5, st);
      _planks(px, 6, 22, 23, 17, _barn);
      px.r(6, 22, 1, 17, _cream.$2);
      px.r(28, 22, 1, 17, _cream.$3);
      _post(px, 5, 8, 15, _oak);
      _post(px, 28, 8, 15, _oak);
      _hopper(px, 17, 13, 22, 9, 5, _pale, band: _tin);
      _grain(px, 17, 13, 9);
      _roof(px, 17, 2, 9, 3, 15, _tile, t);
      px.r(29, 24, 3, 1, _bark.$1);
      _wheel(px, s.wx, s.wy, s.wr, _gold);
      spout(_tin);
      px.r(11, 31, 13, 11, _hollow);
      _sack(px, 13, 42, 9, 10, open: true);
      _sack(px, 28, 42, 8, 7);
      _sack(px, 30, 35, 6, 5);
      _tuft(px, t, 2, 42, alt: true);
    case 4:
      // Taş temel, yeşil gövde, bakır huni ve yanında tahıl silosu.
      _slab(px, 28, 13, 10, 30, _tin);
      for (var y = 18; y < 42; y += 5) {
        px.r(28, y, 10, 1, _tin.$3);
      }
      px.r(30, 15, 2, 26, _tin.$1);
      _round(px, 33, 13, 5.5, 6, _copper, to: 12);
      px.r(32, 5, 2, 2, _gold.$2);
      // Silodan huniye oluk.
      px.line(24, 7, 29, 11, _copper.$3);
      px.line(24, 6, 29, 10, _copper.$1);
      _bricks(px, 3, 35, 25, 8, st);
      _planks(px, 4, 20, 23, 16, _green);
      px.r(4, 20, 1, 16, _cream.$1);
      px.r(26, 20, 1, 16, _cream.$3);
      px.r(4, 34, 23, 1, _cream.$2);
      _hopper(px, 15, 8, 20, 10, 5, _copper, band: _gold);
      _grain(px, 15, 8, 10);
      _wheel(px, s.wx, s.wy, s.wr, _gold);
      spout(_copper);
      px.r(9, 30, 13, 12, _hollow);
      _sack(px, 11, 42, 9, 10, open: true);
      _sack(px, 22, 42, 7, 7);
      _snowCap(px, t, 4, 7, 5);
      _snowCap(px, t, 30, 8, 6);
      _tuft(px, t, 0, 42, alt: true);
    default:
      // Beyaz ve altın: iki kuleli, kalpli büyük huni.
      for (final x in const [1, 31]) {
        _slab(px, x, 16, 8, 27, _marble);
        px.r(x, 21, 8, 1, _gold.$2);
        px.r(x, 34, 8, 1, _gold.$2);
        _roof(px, x + 3.5, 8, 15, 0, 4.2, _tile, t);
        px.p(x + 3, 7, _gold.$2);
        px.r(x + 3, 25, 2, 4, _hollow);
      }
      _slab(px, 8, 22, 24, 21, _marble);
      px.r(8, 22, 24, 1, _gold.$2);
      px.r(8, 40, 24, 3, st.$2);
      px.r(8, 40, 24, 1, st.$1);
      _hopper(px, 20, 11, 22, 10, 6, _rose, band: _gold);
      _grain(px, 20, 11, 10);
      px.r(18, 5, 5, 4, _straw.$2);
      px.r(19, 4, 3, 1, _straw.$1);
      _heart(px, 20, 13, t);
      _wheel(px, s.wx, s.wy, s.wr, _gold);
      px.r(13, 30, 15, 12, _gold.$3);
      px.r(14, 31, 13, 11, _hollow);
      spout(_gold);
      _sack(px, 16, 42, 9, 10, open: true);
      _sack(px, 27, 42, 7, 7);
      _sack(px, 6, 42, 7, 7);
      _snowCap(px, t, 9, 10, 5);
  }
  px.outline(_k);
  if (lv >= 5) {
    _heart(px, 20, 13, t);
    for (final x in const [4, 34]) {
      _bulb(px, t, x, 26);
      _bulb(px, t, x, 27);
    }
  }
  return px.c;
}

// ═══════════════════════ MANDIRA (46×46) ═══════════════════════

PixelCanvas _dairy(int lv, GardenTime t) {
  final px = GPx.size(46, 46, t.soft);
  final s = kDairySpots[lv - 1];
  final st = _stone(t);
  void door(int x, int y, _M m) {
    _slab(px, x, y, 7, 45 - y, m);
    px.r(x + 3, y + 1, 1, 43 - y, m.$3);
    px.p(x + 5, y + 5, _gold.$2);
  }

  final List<(int, int, int, int)> wins;
  switch (lv) {
    case 1:
      // Tahta süthane, kapıda yayık ve kocaman güğüm.
      _planks(px, 8, 24, 23, 21, _pale);
      _roof(px, 19, 12, 24, 3, 14, _shingle, t);
      door(11, 32, _oak);
      wins = [(19, 27, 5, 5)];
      _churn(px, s.cx, s.y, 44);
      _can(px, 33, 44, h: 12);
      _tuft(px, t, 5, 44);
    case 2:
      // Kireç sıva, mavi çatı, iki güğüm.
      _slab(px, 7, 23, 26, 22, _cream);
      px.r(7, 42, 26, 3, st.$2);
      px.r(7, 42, 26, 1, st.$1);
      px.r(7, 23, 1, 19, _oak.$2);
      px.r(32, 23, 1, 19, _oak.$3);
      _roof(px, 19.5, 9, 23, 4, 16, _blue, t);
      door(11, 31, _blue);
      wins = [(19, 26, 7, 6)];
      _churn(px, s.cx, s.y, 44);
      _can(px, 35, 44, h: 12);
      _can(px, 3, 44, h: 9);
      _tuft(px, t, 41, 44, alt: true);
    case 3:
      // Taş alt duvar, peynir tabelası, çizgili tente.
      _bricks(px, 5, 34, 31, 11, st);
      _slab(px, 5, 21, 31, 13, _cream);
      px.r(5, 33, 31, 1, _oak.$2);
      _roof(px, 20, 6, 21, 6, 18, _blue, t);
      px.r(16, 11, 9, 7, _oak.$3);
      px.r(16, 11, 9, 1, _oak.$1);
      _cheese(px, 17, 13);
      door(9, 31, _blue);
      wins = [(18, 25, 9, 6)];
      _awning(px, 17, 22, 11, 3, _blue, _cream, t);
      _churn(px, s.cx, s.y, 44);
      _can(px, 37, 44, h: 13);
      _can(px, 2, 44, h: 10);
      _tuft(px, t, 21, 44, alt: true);
    case 4:
      // İki katlı, yanında çelik süt kulesi ve bakır peynir kazanı.
      _slab(px, 33, 13, 11, 32, _tin);
      px.r(35, 15, 2, 28, _white);
      for (var y = 20; y < 44; y += 7) {
        px.r(33, y, 11, 1, _blue.$2);
      }
      _round(px, 38.5, 13, 6, 6, _blue, to: 12);
      px.r(38, 5, 1, 2, _gold.$2);
      _bricks(px, 3, 36, 30, 9, st);
      _slab(px, 3, 19, 30, 17, _cream);
      px.r(3, 27, 30, 1, _oak.$2);
      px.r(3, 35, 30, 1, _oak.$2);
      _roof(px, 18, 3, 19, 5, 17, _blue, t);
      px.r(14, 8, 9, 7, _oak.$3);
      px.r(14, 8, 9, 1, _gold.$2);
      _cheese(px, 15, 10);
      door(16, 32, _blue);
      wins = [(6, 20, 7, 5), (23, 20, 7, 5)];
      _awning(px, 15, 28, 9, 3, _barn, _cream, t);
      _round(px, 28, 39, 4.5, 5, _copper, from: 36);
      px.r(23, 36, 10, 1, _copper.$1);
      px.r(24, 35, 8, 1, _cream.$1);
      _churn(px, s.cx, s.y, 44, hoop: _gold);
      _can(px, 0, 44, h: 10);
    default:
      // Beyaz mermer ve altın; çatıda dev süt şişesi.
      _slab(px, 4, 20, 38, 25, _marble);
      px.r(4, 42, 38, 3, st.$2);
      px.r(4, 42, 38, 1, _gold.$2);
      for (final x in const [4, 13, 32, 41]) {
        px.r(x, 21, 1, 21, _gold.$2);
      }
      _roof(px, 22.5, 9, 20, 11, 22, _blue, t);
      px.r(1, 20, 44, 1, _gold.$2);
      // Süt şişesi.
      px.r(20, 1, 6, 2, _gold.$2);
      px.r(20, 1, 3, 1, _gold.$1);
      px.r(21, 3, 4, 3, _white);
      px.r(18, 6, 10, 11, _white);
      px.r(19, 5, 8, 1, _white);
      px.r(26, 6, 2, 11, _marble.$3);
      px.r(24, 3, 1, 3, _marble.$3);
      px.r(18, 16, 10, 1, _blue.$1);
      _heart(px, 22, 9, t);
      px.r(18, 27, 10, 18, _gold.$2);
      door(19, 28, _blue);
      px.r(26, 28, 1, 17, _blue.$4);
      px.r(16, 26, 14, 1, _gold.$1);
      wins = [(5, 21, 7, 5), (34, 21, 7, 5)];
      _churn(px, s.cx, s.y, 44, wood: _cream, hoop: _gold);
      _can(px, 32, 44, h: 13, m: _tin, band: _gold);
      _can(px, 38, 44, h: 10, m: _tin, band: _rose);
  }
  final frame = lv == 5 ? _gold.$2 : (lv == 1 ? _oak.$3 : _oak.$2);
  for (final (x, y, w, h) in wins) {
    _window(px, x, y, w, h, frame);
  }
  // Yayık ve güğümün önünde kalan camlar yalnız kendi alanında yanar.
  px.outline(_k);
  for (final (x, y, w, h) in wins) {
    _litWindow(px, t, x, y, w, h, frame);
  }
  if (lv == 5) _heart(px, 22, 9, t);
  return px.c;
}

// ═══════════════════════ REÇEL OCAĞI (36×38) ═══════════════════════

PixelCanvas _jamPot(int lv, GardenTime t) {
  final px = GPx.size(36, 38, t.soft);
  final s = kJamPotSpots[lv - 1];
  final st = _stone(t);

  /// Ocak ağzı: kor hâlinde odun (alevi canlandırma çizer).
  void mouth(int half, int h) {
    px.r(s.fx - half, s.fy - h + 2, 2 * half + 1, h, _hollow);
    px.r(s.fx - half + 1, s.fy - h + 1, 2 * half - 1, 1, _hollow);
    px.r(s.fx - half + 1, s.fy, 2 * half - 1, 1, _bark.$1);
    px.r(s.fx - half + 2, s.fy + 1, 2 * half - 3, 1, _bark.$2);
  }

  switch (lv) {
    case 1:
      // Üçayakta asılı kazan, taş halka.
      px.line(17, 12, 6, 35, _oak.$2);
      px.line(18, 12, 7, 35, _oak.$4);
      px.line(18, 12, 29, 35, _oak.$2);
      px.line(19, 12, 30, 35, _oak.$4);
      px.r(16, 11, 5, 2, _bark.$1);
      px.r(18, 13, 1, 5, _tin.$3);
      px.line(17, 15, 11, 19, _tin.$3);
      px.line(19, 15, 25, 19, _tin.$3);
      _jamKettle(px, s, 9);
      px.r(13, 33, 11, 2, _bark.$1);
      px.r(14, 32, 3, 1, _bark.$2);
      px.r(19, 32, 4, 1, _bark.$2);
      for (final x in const [9, 13, 17, 21, 25]) {
        _slab(px, x, 34, 4, 3, st);
      }
      if (t.winter) px.r(16, 11, 4, 1, _white);
    case 2:
      // Taş ocak üstünde kazan, kepçe, bir kavanoz.
      _bricks(px, 5, 25, 25, 12, st);
      px.r(4, 25, 27, 1, st.$1);
      mouth(5, 8);
      _jamKettle(px, s, 9);
      _jamLadle(px, s, 20, 7);
      _jar(px, 26, 24, _jam, _cream);
      _tuft(px, t, 31, 36);
      _snowCap(px, t, 5, 24, 3);
    case 3:
      // Tuğla ocak, baca ve kavanoz rafı.
      _bricks(px, 3, 5, 6, 21, _brick, rowH: 2, step: 4);
      _slab(px, 2, 3, 8, 2, st);
      _snowCap(px, t, 2, 2, 8);
      _bricks(px, 3, 25, 25, 12, _brick, rowH: 2, step: 4);
      px.r(2, 25, 27, 1, st.$1);
      px.r(2, 26, 27, 1, st.$3);
      mouth(5, 8);
      px.r(11, 27, 13, 1, st.$1);
      _jamKettle(px, s, 9);
      _jamLadle(px, s, 20, 7);
      _post(px, 27, 18, 19, _oak);
      _post(px, 33, 18, 19, _oak);
      px.r(27, 24, 8, 1, _pale.$2);
      px.r(27, 31, 8, 1, _pale.$2);
      px.r(27, 17, 8, 1, _pale.$1);
      _jar(px, 29, 23, _jam, _cream);
      _jar(px, 29, 30, _straw, _rose);
      _snowCap(px, t, 27, 16, 8);
    case 4:
      // Çizgili tenteli reçel tezgâhı.
      _post(px, 2, 8, 20, _oak);
      _post(px, 32, 8, 20, _oak);
      px.r(4, 13, 28, 1, _oak.$3);
      _bricks(px, 2, 26, 32, 11, st);
      px.r(1, 25, 34, 2, _pale.$2);
      px.r(1, 25, 34, 1, _pale.$1);
      mouth(5, 8);
      _bricks(px, 10, 27, 13, 1, _brick, rowH: 2);
      _jamKettle(px, s, 8, rim: _gold);
      _jamLadle(px, s, 19, 10);
      _jar(px, 27, 24, _jam, _cream);
      _jar(px, 31, 24, _straw, _barn);
      _jar(px, 29, 19, _rose, _cream);
      _awning(px, 1, 4, 34, 6, _barn, _cream, t);
      px.r(2, 3, 32, 1, _oak.$2);
      _snowCap(px, t, 2, 3, 32);
      px.r(26, 29, 6, 6, _bark.$3);
      _jar(px, 27, 34, _jam, _gold);
    default:
      // Beyaz mermer ocak, altın kazan ağzı, gül çatı ve kalp.
      _slab(px, 2, 9, 3, 19, _marble);
      _slab(px, 32, 9, 3, 19, _marble);
      px.r(2, 13, 3, 1, _gold.$2);
      px.r(32, 13, 3, 1, _gold.$2);
      _roof(px, 18, 2, 9, 5, 17, _tile, t);
      px.r(1, 9, 35, 1, _gold.$2);
      px.r(1, 9, 18, 1, _gold.$1);
      px.r(14, 1, 9, 6, _gold.$2);
      px.r(15, 1, 7, 5, _cream.$1);
      _slab(px, 1, 26, 34, 11, _marble);
      px.r(1, 26, 34, 1, _gold.$2);
      px.r(1, 36, 34, 1, _gold.$3);
      px.r(11, 27, 15, 1, _gold.$2);
      px.r(12, 28, 1, 8, _gold.$2);
      px.r(24, 28, 1, 8, _gold.$3);
      mouth(5, 8);
      _jamKettle(px, s, 8, rim: _gold);
      px.r(5, 24, 3, 1, _marble.$3);
      _jar(px, 4, 25, _jam, _gold);
      _jar(px, 29, 25, _straw, _rose);
      _slab(px, 4, 29, 6, 6, _gold);
      px.r(5, 30, 4, 4, _bark.$3);
      _jar(px, 5, 34, _rose, _cream);
      _slab(px, 27, 29, 6, 6, _gold);
      px.r(28, 30, 4, 4, _bark.$3);
      _jar(px, 28, 34, _jam, _cream);
  }
  px.outline(_k);
  if (lv == 5) _heart(px, 18, 2, t);
  // Sönmeye yakın kor: boşta da ocağın yeri belli olur.
  final f = t.dark ? px.lit : px.r;
  f(s.fx - 2, s.fy - (lv == 1 ? 2 : 0), 2, 1, const Color(0xFFD9541E));
  f(s.fx + 1, s.fy - (lv == 1 ? 2 : 0), 1, 1, const Color(0xFFFF9A3C));
  if (lv == 4) {
    for (var x = 6; x < 32; x += 5) {
      _bulb(px, t, x, 14);
    }
  }
  return px.c;
}

// ═══════════════════════ DOKUMA TEZGÂHI (36×36) ═══════════════════════

PixelCanvas _loom(int lv, GardenTime t) {
  final px = GPx.size(36, 36, t.soft);
  final s = kLoomSpots[lv - 1];
  final x0 = s.x0, w = s.x1 - s.x0 + 1;

  /// Çözgü ipleri ve dokunmuş kumaş (şeritler ya da kalp deseni).
  void cloth(int top, int bot, List<_M> bands, {bool hearts = false}) {
    px.r(x0, top, w, s.y - top + 1, const Color(0xFF8A6A52));
    for (var x = x0; x <= s.x1; x += 2) {
      px.r(x, top, 1, s.y - top + 1, _cream.$1);
    }
    for (var y = s.y + 1; y <= bot; y++) {
      final m = bands[((y - s.y - 1) ~/ 2) % bands.length];
      for (var x = x0; x <= s.x1; x++) {
        px.p(x, y, (x + y).isEven ? m.$2 : ((y - s.y).isOdd ? m.$1 : m.$3));
      }
    }
    if (hearts) {
      px.r(x0, s.y + 2, w, 6, _cream.$1);
      for (var x = x0 + 3; x + 1 <= s.x1; x += 6) {
        _heart(px, x, s.y + 3,
            const GardenTime(GardenSeason.summer, GardenPhase.day, false, .5));
      }
    }
  }

  /// Çerçeve: iki dikme, üst ve alt merdane, ayaklar.
  void frame(int top, int bot, _M m, {_M? cap}) {
    for (final x in [x0 - 3, s.x1 + 1]) {
      _slab(px, x, top, 3, 35 - top, m);
      px.r(x - 1, 33, 5, 2, m.$3);
      px.r(x - 1, 33, 5, 1, m.$1);
    }
    for (final y in [top + 1, bot]) {
      _slab(px, x0 - 3, y, w + 6, 3, m);
      if (cap != null) {
        px.r(x0 - 3, y, 2, 3, cap.$2);
        px.r(s.x1 + 2, y, 2, 3, cap.$3);
      }
    }
  }

  /// Gücü çubuğu: ipleri ayıran ince tahta.
  void heddle(int y, _M m) {
    px.r(x0 - 1, y, w + 2, 1, m.$1);
    px.r(x0 - 1, y + 1, w + 2, 1, m.$3);
  }

  switch (lv) {
    case 1:
      cloth(13, 29, const [_rose, _straw, _blue]);
      frame(10, 29, _oak);
      heddle(16, _pale);
      if (t.winter) px.r(5, 10, 8, 1, _white);
    case 2:
      cloth(9, 28, const [_barn, _cream, _green, _straw]);
      frame(5, 28, _pale, cap: _bark);
      heddle(12, _oak);
      heddle(15, _oak);
      _yarn(px, 32.5, 30.5, _barn);
      _yarn(px, 32, 27, _straw, r: 2);
      px.r(30, 32, 6, 3, _oak.$2);
      px.r(30, 32, 6, 1, _oak.$1);
      _snowCap(px, t, 4, 5, 24);
    case 3:
      cloth(12, 28, const [_blue, _cream, _rose, _cream]);
      frame(8, 28, _oak, cap: _gold);
      heddle(14, _pale);
      heddle(17, _pale);
      _roof(px, 17.5, 1, 9, 4, 17, _tile, t);
      _yarn(px, 4, 14.5, _straw, r: 2);
      _yarn(px, 32, 14.5, _rose, r: 2);
      _yarn(px, 33, 19.5, _blue, r: 2);
      px.r(1, 29, 5, 6, _pale.$2);
      px.r(1, 29, 5, 1, _pale.$1);
      px.r(1, 31, 5, 1, _pale.$4);
      _yarn(px, 3.5, 28, _green, r: 2);
    case 4:
      // Tezgâh ve çıkrık yan yana, mavi çatı.
      cloth(12, 28, const [_jam, _straw, _blue, _cream]);
      frame(8, 28, _shingle, cap: _gold);
      heddle(14, _pale);
      heddle(17, _pale);
      _post(px, 32, 9, 26, _shingle);
      _roof(px, 17.5, 1, 9, 6, 17, _blue, t);
      px.r(1, 9, 34, 1, _gold.$2);
      // Çıkrık.
      px.ellipse(29.5, 24.5, 5.5, 5.5, _pale.$2);
      px.ellipse(29.5, 24.5, 4.2, 4.2, const Color(0xFF6B4A36));
      px.r(25, 24, 9, 1, _pale.$1);
      px.r(29, 20, 1, 9, _pale.$1);
      px.p(29, 24, _gold.$2);
      px.line(28, 28, 26, 34, _oak.$2);
      px.line(31, 28, 33, 34, _oak.$3);
      _yarn(px, 29, 32.5, _rose, r: 2.2);
      _yarn(px, 29.5, 14.5, _straw, r: 2);
    default:
      // Beyaz ve altın, gül kubbeli, kalp desenli kumaş.
      cloth(12, 29, const [_rose, _cream], hearts: true);
      frame(8, 29, _marble, cap: _gold);
      heddle(14, _gold);
      heddle(17, _gold);
      _roof(px, 17.5, 2, 9, 6, 17, _rose, t);
      px.r(0, 9, 36, 1, _gold.$2);
      px.r(0, 9, 18, 1, _gold.$1);
      px.r(13, 0, 10, 6, _gold.$2);
      px.r(14, 1, 8, 4, _cream.$1);
      // Yanlardan bağlanmış perde.
      for (final x in const [1, 32]) {
        px.r(x, 10, 3, 9, _rose.$2);
        px.r(x, 10, 1, 9, _rose.$1);
        px.r(x + 2, 10, 1, 9, _rose.$3);
        px.r(x, 16, 3, 1, _gold.$2);
      }
      _yarn(px, 3, 31.5, _blue);
      _yarn(px, 32.5, 31.5, _straw);
      _yarn(px, 32, 27.5, _rose, r: 2);
  }
  if (lv < 3) _tuft(px, t, lv == 1 ? 14 : 13, 34);
  px.outline(_k);
  if (lv == 5) {
    _heart(px, 18, 1, t);
    for (var x = 5; x < 34; x += 6) {
      _bulb(px, t, x, 10);
    }
  }
  return px.c;
}

// ═══════════════════════ PASTA TEZGÂHI (44×44) ═══════════════════════

/// Küçük pasta: [m] kek, üstünde krema ve kiraz.
void _cake(GPx px, int x, int bot, int w, _M m, {int h = 4, Color? top}) {
  px.r(x, bot - h + 1, w, h, m.$2);
  px.r(x, bot - h + 1, 1, h, m.$1);
  px.r(x + w - 1, bot - h + 1, 1, h, m.$3);
  px.r(x, bot - h + 1, w, 1, _white);
  for (var i = 0; i < w; i += 2) {
    px.p(x + i, bot - h + 2, _cream.$1);
  }
  px.p(x + w ~/ 2, bot - h, top ?? _barn.$1);
}

/// Ayaklı pasta tabağı: üst satırı [y].
void _stand(GPx px, int cx, int y, _M m, int bot) {
  px.r(cx - 5, y, 11, 1, m.$1);
  px.r(cx - 4, y + 1, 9, 1, m.$3);
  px.r(cx, y + 2, 1, max(0, bot - y - 2), m.$2);
  px.r(cx - 2, bot, 5, 1, m.$3);
  // İlk kat boşta da hazır bekler (canlandırma üstüne kurar).
  _shadow(px, cx - 5, y - 4, 11, 4);
  px.r(cx - 4, y - 3, 9, 3, _sponge.$1);
  px.r(cx + 3, y - 3, 2, 3, _sponge.$3);
  px.r(cx - 4, y - 4, 9, 1, _white);
  px.p(cx - 3, y - 3, _white);
  px.p(cx, y - 3, _white);
  px.p(cx + 3, y - 3, _white);
}

PixelCanvas _pastry(int lv, GardenTime t) {
  final px = GPx.size(44, 44, t.soft);
  final s = kPastrySpots[lv - 1];
  final st = _stone(t);

  switch (lv) {
    case 1:
      // Örtülü tahta masa, askıda çırpıcı ve kepçe, açılmış hamur.
      _post(px, 7, 13, 30, _oak);
      _post(px, 36, 13, 30, _oak);
      px.r(6, 13, 33, 2, _oak.$2);
      px.r(6, 13, 33, 1, _oak.$1);
      px.r(17, 15, 1, 2, _tin.$3);
      px.r(16, 17, 3, 3, _tin.$1);
      px.p(17, 18, _tin.$3);
      px.r(22, 15, 1, 4, _pale.$2);
      px.r(21, 19, 3, 2, _pale.$3);
      px.r(9, 38, 27, 2, _oak.$3);
      px.r(9, 38, 27, 1, _oak.$2);
      _sack(px, 11, 38, 8, 7);
      _jar(px, 23, 37, _jam, _cream);
      _jar(px, 29, 37, _straw, _rose);
      px.r(6, 26, 33, 3, _pale.$2);
      px.r(6, 26, 33, 1, _cream.$1);
      px.r(6, 27, 33, 2, _cream.$2);
      for (var x = 6; x < 38; x += 4) {
        px.r(x, 29, 3, 1, _rose.$2);
        px.p(x + 1, 30, _rose.$3);
        px.p(x + 3, 28, _rose.$1);
      }
      _bakeBowl(px, s, _pale);
      px.r(19, 25, 7, 1, _sponge.$1);
      px.r(20, 24, 5, 1, _oak.$2);
      _stand(px, s.cx, s.cy, _cream, 25);
      _snowCap(px, t, 6, 12, 14);
      _tuft(px, t, 21, 42);
    case 2:
      // Nane yeşili dolaplı tezgâh, arkalıkta kavanoz ve kurabiye rafı.
      _planks(px, 6, 7, 32, 19, _pale, step: 5);
      px.r(5, 6, 34, 2, _oak.$2);
      px.r(5, 6, 34, 1, _oak.$1);
      px.r(8, 13, 28, 1, _oak.$3);
      _jar(px, 10, 12, _jam, _cream);
      _jar(px, 15, 12, _straw, _barn);
      for (final x in const [21, 25, 29]) {
        px.r(x, 11, 3, 2, _sponge.$2);
        px.p(x, 11, _sponge.$1);
        px.p(x + 1, 12, _choco.$2);
      }
      _slab(px, 5, 27, 34, 16, _mint);
      for (final x in const [7, 18, 29]) {
        px.r(x, 30, 9, 11, _mint.$3);
        px.r(x + 1, 31, 8, 10, _mint.$2);
        px.r(x + 1, 31, 8, 1, _mint.$1);
        px.p(x + 4, 33, _gold.$2);
      }
      px.r(4, 25, 36, 2, _cream.$2);
      px.r(4, 25, 36, 1, _cream.$1);
      px.r(4, 27, 36, 1, _mint.$4);
      _bakeBowl(px, s, _blue);
      px.r(19, 24, 7, 1, _sponge.$1);
      px.r(20, 23, 5, 1, _oak.$2);
      _stand(px, s.cx, s.cy, _tin, 24);
      _snowCap(px, t, 5, 5, 34);
      _tuft(px, t, 1, 42, alt: true);
    case 3:
      // Pembe tenteli tezgâh, altta camlı pasta vitrini, mikser.
      _post(px, 4, 10, 17, _oak);
      _post(px, 38, 10, 17, _oak);
      px.r(6, 11, 32, 15, _cream.$3);
      px.r(6, 11, 32, 2, _oak.$4);
      px.r(6, 15, 32, 1, _cream.$2);
      px.r(6, 20, 32, 1, _cream.$2);
      _slab(px, 3, 28, 38, 15, _cream);
      px.r(3, 40, 38, 3, _rose.$3);
      px.r(3, 40, 38, 1, _rose.$2);
      px.r(6, 29, 32, 10, _glass);
      px.r(6, 34, 32, 1, _white);
      px.r(6, 29, 32, 1, _choco.$2);
      _cake(px, 8, 33, 6, _rose, h: 3);
      _cake(px, 19, 33, 6, _choco, h: 3);
      _cake(px, 30, 33, 6, _sponge, h: 3);
      for (final x in const [8, 13, 18, 23, 28, 33]) {
        px.r(x, 36, 3, 3, x % 2 == 0 ? _sponge.$2 : _choco.$2);
        px.r(x, 36, 3, 1, x % 2 == 0 ? _rose.$1 : _cream.$1);
      }
      px.r(21, 29, 1, 10, _cream.$3);
      px.line(8, 38, 12, 30, _glassHi);
      px.r(2, 26, 40, 2, _pale.$2);
      px.r(2, 26, 40, 1, _pale.$1);
      _bakeMixer(px, s, _rose, 26);
      _bakeBowl(px, s, _tin);
      _stand(px, s.cx, s.cy, _cream, 25);
      px.r(20, 25, 5, 1, _sponge.$1);
      _awning(px, 1, 4, 42, 6, _rose, _cream, t);
      px.r(2, 3, 40, 1, _oak.$2);
      _snowCap(px, t, 2, 3, 40);
    case 4:
      // Küçük pastane: nane çatı, kek tabelası, tuğla fırın ve bakır mikser.
      _slab(px, 4, 13, 36, 30, _cream);
      _bricks(px, 4, 36, 36, 7, st);
      px.r(7, 15, 30, 13, _choco.$3);
      px.r(8, 16, 28, 11, _sponge.$3);
      px.r(8, 16, 28, 1, _choco.$4);
      px.r(8, 20, 28, 1, _choco.$2);
      for (final x in const [23, 27, 31]) {
        px.r(x, 18, 3, 2, x == 27 ? _rose.$2 : _cream.$1);
      }
      // Sağ altta fırın kapağı, solda sipariş gözü.
      px.r(24, 32, 13, 10, _brick.$3);
      px.r(25, 31, 11, 1, _brick.$2);
      px.r(26, 34, 9, 7, _hollow);
      px.r(27, 39, 7, 1, _fireDim);
      px.r(7, 32, 13, 9, _choco.$2);
      px.r(8, 33, 11, 7, _glass);
      px.r(8, 33, 3, 2, _glassHi);
      _cake(px, 9, 39, 4, _rose, h: 3);
      _cake(px, 14, 39, 4, _choco, h: 3);
      px.r(2, 28, 40, 3, _copper.$2);
      px.r(2, 28, 40, 1, _copper.$1);
      px.r(2, 30, 40, 1, _copper.$4);
      _bakeMixer(px, s, _copper, 28);
      _bakeBowl(px, s, _tin);
      _stand(px, s.cx, s.cy, _tin, 27);
      _roof(px, 22, 3, 13, 12, 21, _mint, t);
      px.r(1, 13, 42, 1, _gold.$2);
      // Tabela: kapkek.
      _slab(px, 16, 3, 12, 10, _choco);
      px.r(19, 9, 6, 3, _sponge.$2);
      px.p(20, 10, _sponge.$3);
      px.p(23, 10, _sponge.$3);
      px.r(18, 7, 8, 2, _rose.$2);
      px.r(19, 6, 6, 1, _rose.$1);
      px.r(21, 5, 2, 1, _barn.$1);
      _snowCap(px, t, 16, 2, 12);
      // Baca.
      _bricks(px, 34, 1, 5, 7, _brick, rowH: 2, step: 3);
      _snowCap(px, t, 34, 0, 5);
    default:
      // Beyaz mermer ve altın pastane; çatıda üç katlı dev aşk pastası.
      _slab(px, 3, 18, 38, 25, _marble);
      px.r(3, 41, 38, 2, _gold.$2);
      px.r(7, 19, 30, 10, _rose.$4);
      px.r(8, 20, 28, 9, _rose.$3);
      for (var x = 9; x < 36; x += 4) {
        px.r(x, 20, 2, 9, _rose.$2);
      }
      for (final x in const [3, 36]) {
        _slab(px, x, 18, 5, 24, _marble);
        px.r(x, 22, 5, 1, _gold.$2);
        px.r(x, 38, 5, 1, _gold.$2);
      }
      // Kemerli vitrinler.
      for (final x in const [10, 24]) {
        px.r(x, 33, 10, 8, _gold.$2);
        px.r(x + 1, 32, 8, 1, _gold.$1);
        px.r(x + 1, 33, 8, 7, _glass);
        px.r(x + 1, 33, 2, 2, _glassHi);
      }
      _cake(px, 12, 39, 6, _rose, h: 4);
      _cake(px, 26, 39, 6, _sponge, h: 4);
      px.r(1, 29, 42, 2, _marble.$1);
      px.r(1, 31, 42, 1, _gold.$2);
      px.r(1, 28, 42, 1, _gold.$1);
      _bakeMixer(px, s, _gold, 28);
      _bakeBowl(px, s, _marble);
      _stand(px, s.cx, s.cy, _gold, 27);
      // Saçak ve üstünde pasta.
      _awning(px, 1, 14, 42, 4, _rose, _marble, t);
      px.r(1, 13, 42, 1, _gold.$2);
      px.r(1, 13, 20, 1, _gold.$1);
      for (final (x, y, w, h) in const [(11, 9, 22, 4), (15, 5, 14, 4)]) {
        px.r(x, y, w, h, _rose.$1);
        px.r(x, y, 2, h, _white);
        px.r(x + w - 3, y, 3, h, _rose.$2);
        px.r(x, y, w, 1, _white);
        for (var i = 1; i < w; i += 3) {
          px.p(x + i, y + 1, _white);
          px.p(x + i, y + h - 1, _gold.$2);
        }
      }
      _snowCap(px, t, 2, 12, 9);
      _snowCap(px, t, 33, 12, 9);
  }
  px.outline(_k);
  if (lv == 4) {
    final f = t.dark ? px.lit : px.r;
    f(28, 39, 3, 1, const Color(0xFFFF9A3C));
    if (t.dark) {
      px.lit(9, 21, 1, 1, _glowHi);
      px.lit(9, 34, 3, 1, _glowHi);
    }
  }
  if (lv == 3 && t.dark) {
    for (var x = 7; x < 38; x += 5) {
      px.lit(x, 30, 2, 1, _glowHi);
    }
  }
  if (lv == 5) {
    _heart(px, 22, 1, t);
    for (var x = 4; x < 42; x += 5) {
      _bulb(px, t, x, 18);
    }
    if (t.dark) {
      px.lit(11, 33, 8, 1, _glowHi);
      px.lit(25, 33, 8, 1, _glowHi);
    }
  }
  return px.c;
}

// ═══════════════════════ YEL DEĞİRMENİ (46×62) ═══════════════════════

PixelCanvas _windmill(int lv, GardenTime t) {
  final px = GPx.size(46, 62, t.soft);
  final hub = kWindmillHubs[lv - 1];
  final st = _stone(t);
  const cx = _millCx;

  void door(int y, _M m) {
    px.r(cx - 3, y, 6, 61 - y, m.$3);
    px.r(cx - 2, y - 1, 4, 1, m.$3);
    px.r(cx - 2, y, 4, 61 - y, m.$2);
    px.r(cx - 2, y, 1, 61 - y, m.$1);
    px.p(cx + 1, y + 4, _gold.$2);
  }

  final (int, int, int, int) win;
  switch (lv) {
    case 1:
      // Eski kule ile aynı: krem sıva, kiremit kırmızısı başlık.
      _millTower(px, 28, 60, 5, 8, const (
        Color(0xFFFFF6E0),
        Color(0xFFF0E2C4),
        Color(0xFFD8C6A0),
        Color(0xFFB09A74)
      ));
      _slab(px, 15, 56, 16, 5, st);
      door(52, _oak);
      win = (21, 38, 4, 5);
      _roof(px, 22.5, 20, 27, 2, 7, _tile, t);
    case 2:
      // Taş etek, ahşap balkon.
      _millTower(px, 27, 60, 6, 9, _cream);
      _bricks(px, 13, 49, 20, 12, st);
      door(52, _oak);
      win = (21, 34, 4, 5);
      _millBalcony(px, t, 47, 12, _pale);
      _roof(px, 22.5, 17, 27, 2, 8, _shingle, t);
    case 3:
      // Kırmızı tahta kule, beyaz pervazlı, un çuvallı.
      _millTower(px, 26, 60, 7, 11, _barn, band: 5);
      _bricks(px, 11, 54, 24, 7, st);
      door(51, _cream);
      win = (20, 33, 6, 6);
      _millBalcony(px, t, 46, 14, _cream);
      _roof(px, 22.5, 14, 26, 2, 9.5, _tin, t);
      _sack(px, 34, 60, 7, 8);
    case 4:
      // Taş kule, mavi kubbe, altın kuşak, yanında ambar kanadı.
      _millTower(px, 26, 60, 8, 12, _cream, band: 0);
      _bricks(px, 11, 48, 24, 13, st);
      _bricks(px, 32, 49, 11, 12, st);
      _roof(px, 37, 43, 49, 2, 7, _blue, t);
      door(51, _blue);
      win = (20, 32, 6, 7);
      _millBalcony(px, t, 46, 14, _oak);
      _round(px, 23, 25, 10, 13, _blue, to: 25);
      px.r(13, 26, 20, 1, _gold.$2);
      px.r(13, 26, 10, 1, _gold.$1);
      px.r(22, 9, 2, 3, _gold.$2);
      _snowCap(px, t, 19, 13, 8);
      _sack(px, 5, 60, 7, 8);
    default:
      // Beyaz ve altın, gül kubbe, iki yanda küçük ambar.
      for (final (x, c) in const [(2, 6.5), (33, 38.5)]) {
        _slab(px, x, 48, 10, 13, _marble);
        px.r(x, 57, 10, 1, _gold.$2);
        _roof(px, c, 42, 48, 1, 6, _tile, t);
        px.r(x + 3, 51, 4, 4, _gold.$2);
        px.r(x + 4, 52, 2, 2, _glass);
      }
      _millTower(px, 26, 60, 8, 12, _marble, band: 0);
      px.r(11, 58, 24, 3, st.$2);
      px.r(11, 58, 24, 1, _gold.$2);
      px.r(18, 49, 10, 12, _gold.$2);
      door(51, _rose);
      win = (20, 31, 6, 7);
      _millBalcony(px, t, 46, 14, _gold);
      _round(px, 23, 25, 10, 14, _rose, to: 25);
      px.r(13, 26, 20, 1, _gold.$2);
      px.r(13, 26, 10, 1, _gold.$1);
      px.r(22, 7, 2, 4, _gold.$2);
      _snowCap(px, t, 19, 12, 8);
  }
  final (wx, wy, ww, wh) = win;
  final frame = lv == 5 ? _gold.$2 : (lv == 3 ? _cream.$1 : _oak.$3);
  _window(px, wx, wy, ww, wh, frame);
  if (lv <= 3) {
    _tuft(px, t, 7, 60);
    if (lv < 3) _tuft(px, t, 35, 60, alt: true);
  }
  // Mil yatağı: kanatlar bunun önünde döner.
  px.r(hub.x - 2, hub.y - 2, 4, 4, _bark.$2);
  px.outline(_k);
  _litWindow(px, t, wx, wy, ww, wh, frame);
  if (lv == 5) {
    _heart(px, 22, 41 - 1, t);
    if (t.dark) {
      px.lit(6, 52, 2, 2, _glowHi);
      px.lit(37, 52, 2, 2, _glowHi);
    }
  }
  return px.c;
}

/// Bir çeyrek turdaki kanat karesi sayısı (kanatlar dört kollu simetriktir).
const int kSailFrames = 12;

/// Dönen kanatların [frame]. karesi: kare tuval, göbek tam ortada
/// (kenar = 2 × (r + 2) piksel).
PixelCanvas paintWindmillSails(int level, int frame, GardenTime t) {
  final lv = level.clamp(1, kLookMaxLevel);
  final r = kWindmillHubs[lv - 1].r;
  final n = 2 * (r + 2), c = n / 2;
  final px = GPx.size(n, n, t.soft);
  final a = (frame % kSailFrames) / kSailFrames * pi / 2;
  final ca = cos(a), sa = sin(a);
  final (_M cloth, _M arm) = switch (lv) {
    1 || 2 => (_cream, _oak),
    3 => (_cream, _bark),
    4 => (_blue, _pale),
    _ => (_rose, _gold),
  };
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final dx = x + .5 - c, dy = y + .5 - c;
      // Kanat düzlemine geri döndür, sonra dört koldan birine katla.
      var u = dx * ca + dy * sa, v = -dx * sa + dy * ca;
      for (var q = 0; q < 4 && !(u > 0 && u >= v.abs()); q++) {
        (u, v) = (v, -u);
      }
      if (u > r) continue;
      if (v.abs() <= .75) {
        px.p(x, y, u < r - 1 ? arm.$3 : arm.$2);
      } else if (v > 0 && v <= 4.4 && u > 3.5 && u < r - .5) {
        // Yelken bezi, çıtalar ve dış kenar.
        final rib = ((u - 3.5) % 3.6) < .9;
        px.p(
            x,
            y,
            v > 3.5
                ? arm.$2
                : (rib ? cloth.$3 : (v < 2 ? cloth.$2 : cloth.$1)));
      }
    }
  }
  px.outline(_k);
  px.ellipse(c, c, 2.4, 2.4, _k);
  px.ellipse(c, c, 1.6, 1.6, lv >= 4 ? _gold.$2 : _oak.$2);
  px.p(c - 1, c - 1, lv >= 4 ? _gold.$1 : _oak.$1);
  return px.c;
}

/// Yel değirmeninin kanatlı DURAĞAN resmi (yükseltme önizlemesi, çanta):
/// `lookBox('windmill', 0)` boyutunda.
PixelCanvas paintWindmillPortrait(int level, GardenTime t) {
  final lv = level.clamp(1, kLookMaxLevel);
  final hub = kWindmillHubs[lv - 1];
  final sails = paintWindmillSails(lv, 2, t);
  return _windmill(lv, t)
    ..blit(sails, hub.x - sails.width ~/ 2, hub.y - sails.height ~/ 2);
}

/// Bakır kazan: kalın ağız, içinde reçel, iki kulp.
void _jamKettle(GPx px, _JamSpot s, double ry, {_M m = _copper, _M? rim}) {
  final h = s.half;
  _round(px, s.cx + .5, s.y + 1, h + 1.5, ry, m, from: s.y);
  px.r(s.cx - h - 1, s.y - 1, 2 * h + 3, 2, (rim ?? m).$1);
  px.r(s.cx - h + 1, s.y - 1, 2 * h - 1, 1, _jam.$2);
  px.r(s.cx - h + 2, s.y - 1, 4, 1, _jam.$1);
  px.r(s.cx - h - 1, s.y, 2 * h + 3, 1, (rim ?? m).$3);
  px.r(s.cx - h - 3, s.y + 2, 2, 3, m.$4);
  px.r(s.cx + h + 2, s.y + 2, 2, 3, m.$4);
}

/// Kazana dayalı tahta kepçe.
void _jamLadle(GPx px, _JamSpot s, int x, int top) {
  px.line(x, s.y - 2, x + 3, top, _pale.$2);
  px.line(x + 1, s.y - 2, x + 4, top, _pale.$4);
}

/// Kremalı çırpma kabı.
void _bakeBowl(GPx px, _BakeSpot s, _M m) {
  _shadow(px, s.bx - 6, s.by - 1, 13, 3);
  _shadow(px, s.bx - 5, s.by + 2, 11, 2);
  for (final (i, h) in const [5, 5, 4, 3].indexed) {
    px.r(s.bx - h, s.by + 1 + i, 2 * h + 1, 1, m.$2);
    px.r(s.bx - h, s.by + 1 + i, 2, 1, m.$1);
    px.r(s.bx + h - 1, s.by + 1 + i, 2, 1, m.$3);
  }
  px.r(s.bx - 5, s.by, 11, 1, m.$1);
  px.r(s.bx - 4, s.by, 9, 1, _cream.$1);
  px.r(s.bx - 2, s.by - 1, 4, 1, _white);
}

/// Ayaklı mikser: gövdesi kabın solunda, başı üstünde.
void _bakeMixer(GPx px, _BakeSpot s, _M m, int base) {
  _shadow(px, s.bx - 9, s.by - 12, 15, 7);
  _shadow(px, s.bx - 9, s.by - 6, 5, base - s.by + 6);
  px.r(s.bx - 8, s.by - 8, 3, base - s.by + 8, m.$2);
  px.r(s.bx - 8, s.by - 8, 1, base - s.by + 8, m.$1);
  px.r(s.bx - 8, base - 1, 13, 1, m.$3);
  px.r(s.bx - 8, s.by - 10, 13, 4, m.$2);
  px.r(s.bx - 7, s.by - 11, 10, 1, m.$1);
  px.r(s.bx - 8, s.by - 7, 13, 1, m.$3);
  px.r(s.bx + 3, s.by - 9, 2, 2, _tin.$1);
  px.r(s.bx, s.by - 6, 1, 6, _tin.$2);
}

/// Aşağı doğru genişleyen kule.
void _millTower(GPx px, int top, int bot, double h0, double h1, _M m,
    {int band = 6}) {
  const cx = _millCx;
  for (var y = top; y <= bot; y++) {
    final h = (h0 + (h1 - h0) * (y - top) / (bot - top)).round();
    px.r(cx - h, y, 2 * h, 1, m.$2);
    px.r(cx - h, y, 2, 1, m.$1);
    px.r(cx + h - 3, y, 3, 1, m.$3);
    if (band > 0 && (y - top) % band == band - 1) {
      px.r(cx - h + 2, y, 2 * h - 5, 1, m.$3);
    }
  }
}

/// Kuleyi çevreleyen balkon.
void _millBalcony(GPx px, GardenTime t, int y, int half, _M m) {
  const cx = _millCx;
  px.r(cx - half, y, 2 * half, 2, m.$2);
  px.r(cx - half, y, 2 * half, 1, m.$1);
  px.r(cx - half, y + 1, 2 * half, 1, m.$3);
  px.r(cx - half, y - 4, 2 * half, 1, m.$1);
  for (var x = cx - half; x < cx + half; x += 3) {
    px.r(x, y - 3, 1, 3, m.$2);
  }
  px.r(cx + half - 1, y - 3, 1, 3, m.$3);
  _snowCap(px, t, cx - half, y - 4, half);
}
