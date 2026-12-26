part of 'garden_look_art_works.dart';

// Atölyelerin ve yel değirmeninin yan (1) ve arka (2) görünümleri. Yanda ön
// yüz sağa bakar: öndeki işler (çuval, yayık, tezgâh) yapının sağında durur.
// Arkada sağ ve sol yer değiştirir; ön yüzdeki işler görünmez.

/// [dir] 1 ya da 2; bu dosyanın türü değilse null.
PixelCanvas? paintWorksSide(String kind, int dir, int level, GardenTime t) {
  final lv = level.clamp(1, kLookMaxLevel);
  final back = dir == 2;
  return switch (kind) {
    'feedMill' => _feedTurned(lv, back, t),
    'dairy' => back ? _dairyBack(lv, t) : _dairySide(lv, t),
    'jamPot' => _jamTurned(lv, back, t),
    'loom' => back ? _loomBack(lv, t) : _loomSide(lv, t),
    'pastryTable' => back ? _pastryBack(lv, t) : _pastrySide(lv, t),
    'windmill' => _millTurned(lv, back, t),
    _ => null,
  };
}

// ── Hareketli parçaların yan ve arka yerleri (seviye - 1). Görünmeyen parça
//    tabloda yoktur: oluk sx < 0, çark wr = 0, ateş half = 0. ──

const kFeedMillSide = [
  (hx: 15, hy: 13, half: 8, sx: 30, sy: 31, wx: 0, wy: 0, wr: 0),
  (hx: 14, hy: 10, half: 10, sx: 30, sy: 30, wx: 0, wy: 0, wr: 0),
  (hx: 14, hy: 13, half: 9, sx: 30, sy: 30, wx: 0, wy: 0, wr: 0),
  (hx: 14, hy: 8, half: 10, sx: 30, sy: 29, wx: 12, wy: 26, wr: 3),
  (hx: 15, hy: 11, half: 10, sx: 31, sy: 30, wx: 0, wy: 0, wr: 0),
];
const kFeedMillBack = [
  (hx: 22, hy: 13, half: 8, sx: -1, sy: 0, wx: 10, wy: 27, wr: 4),
  (hx: 22, hy: 10, half: 10, sx: -1, sy: 0, wx: 8, wy: 27, wr: 4),
  (hx: 22, hy: 13, half: 9, sx: -1, sy: 0, wx: 7, wy: 24, wr: 4),
  (hx: 24, hy: 8, half: 10, sx: -1, sy: 0, wx: 34, wy: 25, wr: 3),
  (hx: 19, hy: 11, half: 10, sx: -1, sy: 0, wx: 0, wy: 0, wr: 0),
];

/// Yandan mandıra: yayık her seviyede kapının önünde, sağdadır.
const kDairySide = (cx: 33, y: 34);

/// Reçel kazanı; ateş yalnız üçayaklı 1. seviyede her yönden görünür.
const kJamPotSide = [
  (cx: 17, y: 20, half: 7, fx: 17, fy: 34),
  (cx: 15, y: 17, half: 8, fx: 28, fy: 34),
  (cx: 16, y: 17, half: 8, fx: 28, fy: 34),
  (cx: 16, y: 18, half: 8, fx: 29, fy: 34),
  (cx: 16, y: 18, half: 9, fx: 30, fy: 34),
];
const kJamPotBack = [
  (cx: 17, y: 20, half: 7, fx: 17, fy: 34),
  (cx: 18, y: 17, half: 8, fx: 0, fy: 0),
  (cx: 18, y: 17, half: 8, fx: 0, fy: 0),
  (cx: 19, y: 18, half: 8, fx: 0, fy: 0),
  (cx: 17, y: 18, half: 9, fx: 0, fy: 0),
];

/// Arkadan mekik yolu.
const kLoomBack = [
  (x0: 8, x1: 27, y: 21),
  (x0: 8, x1: 28, y: 20),
  (x0: 7, x1: 28, y: 20),
  (x0: 14, x1: 30, y: 20),
  (x0: 7, x1: 28, y: 20),
];

/// Yandan gücü çerçevesi (sol x, üst y): dokurken inip kalkar.
const kLoomSide = [
  (x: 17, y: 15), (x: 17, y: 12), (x: 17, y: 14), (x: 17, y: 14), //
  (x: 17, y: 14)
];

/// Pasta tezgâhı yandan; [bx] < 0 ise kap içeride, görünmez.
const kPastrySide = [
  (bx: 13, by: 21, cx: 25, cy: 24),
  (bx: 14, by: 20, cx: 26, cy: 23),
  (bx: 14, by: 21, cx: 26, cy: 24),
  (bx: -1, by: 0, cx: 36, cy: 25),
  (bx: -1, by: 0, cx: 36, cy: 26),
];

/// Arkadan yalnız 1. seviyenin açık masası görünür.
const kPastryBack1 = (bx: 30, by: 21, cx: 13, cy: 24);

/// 4. seviye pastanenin bacası (duman), yandan ve arkadan.
const kPastryChimneySide = (x: 12, y: 1);
const kPastryChimneyBack = (x: 7, y: 1);

/// Yel değirmeni yandan: kanat düzleminin x'i (göbek y'si önle aynı).
const kWindmillSideX = [31, 32, 34, 36, 36];

/// Arkadan göbek x'i; kanatlar başlığın ardında döner.
const kWindmillBackX = 22;

// ── Ortak ──

/// Yandan çatı: mahya boydan boya, tek yamaç.
void _slope(
        GPx px, double cx, int top, int bot, double half, _M m, GardenTime t) =>
    _roof(px, cx, top, bot, half - 1.2, half, m, t);

/// Kesit yüzleri görünen odun istifi.
void _logs(GPx px, GardenTime t, int x, int bot, int n, int rows) {
  for (var r = 0; r < rows; r++) {
    for (var i = 0; i < n - r; i++) {
      final lx = x + r + i * 3 + r ~/ 2, y = bot - 2 - r * 3;
      px.r(lx, y, 3, 3, _bark.$2);
      px.r(lx, y, 2, 2, _pale.$2);
      px.p(lx, y, _pale.$1);
      px.p(lx + 2, y + 2, _bark.$4);
    }
  }
  _snowCap(px, t, x + rows, bot - rows * 3, (n - rows) * 3);
}

void _crate(GPx px, int x, int bot, int w, int h) {
  _shadow(px, x - 1, bot - h, w + 2, h);
  _slab(px, x, bot - h + 1, w, h, _pale);
  px.r(x, bot - h ~/ 2, w, 1, _pale.$4);
}

/// Duvara tırmanan mevsim sarmaşığı.
void _vine(GPx px, GardenTime t, int x, int top, int bot) {
  final (a, b, c) = switch (t.season) {
    GardenSeason.autumn => (
        const Color(0xFFC46A28),
        const Color(0xFFFFB84A),
        const Color(0xFFC43A22)
      ),
    GardenSeason.winter => (_green.$3, _green.$1, _white),
    _ => (const Color(0xFF3C8A36), const Color(0xFF7CC858), _rose.$2),
  };
  for (var y = bot; y >= top; y -= 2) {
    final dx = (y ~/ 2) % 3 - 1;
    px.r(x + dx, y, 3, 2, a);
    px.p(x + dx, y, b);
    if (y % 6 == 0) px.p(x + dx + 2, y, c);
  }
}

// ── Yem değirmeni ──

PixelCanvas _feedTurned(int lv, bool back, GardenTime t) {
  final px = GPx.size(40, 44, t.soft);
  final s = (back ? kFeedMillBack : kFeedMillSide)[lv - 1];
  final st = _stone(t);
  final x0 = s.hx - 10; // gövdenin sol kenarı

  /// Yanda sağa uzanan oluk ve altındaki açık çuval.
  void chute(_M m) {
    if (back) return;
    final y = s.sy;
    for (var i = 0; i < 7; i++) {
      px.r(s.sx - 6 + i, y - 4 + i ~/ 2, 1, 3, i.isEven ? m.$2 : m.$3);
      px.p(s.sx - 6 + i, y - 4 + i ~/ 2, m.$1);
    }
    _sack(px, s.sx - 4, 42, 9, 9, open: true);
  }

  void wheel(_M m) {
    if (s.wr > 0) _wheel(px, s.wx, s.wy, s.wr, m);
  }

  switch (lv) {
    case 1:
      _post(px, x0 + 1, 21, 22, _oak);
      _post(px, x0 + 18, 21, 22, _oak);
      px.r(x0 + 1, 36, 19, 1, _oak.$3);
      // Çapraz destek yalnız yandan ve arkadan görünür.
      px.line(x0 + 3, 41, x0 + 17, 30, _oak.$3);
      if (back) px.line(x0 + 3, 30, x0 + 17, 41, _oak.$2);
      _hopper(px, s.hx, 13, 22, 8, 4, _pale);
      _grain(px, s.hx, 13, 8);
      _slab(px, x0 + 3, 23, 15, 3, st);
      _slab(px, x0 + 4, 26, 13, 3, st);
      if (back) px.r(s.wx + 1, 27, 5, 1, _bark.$1);
      wheel(_oak);
      chute(_oak);
      if (back) _sack(px, 26, 42, 8, 8);
      _tuft(px, t, back ? 17 : 8, 42);
      _snowCap(px, t, s.hx - 9, 12, 4);
    case 2:
      _planks(px, x0, 21, 21, 22, _oak);
      px.r(x0 + 1, 25, 19, 1, _oak.$1);
      px.r(x0 + 1, 38, 19, 1, _oak.$1);
      _hopper(px, s.hx, 10, 21, 10, 5, _pale, band: _oak);
      _grain(px, s.hx, 10, 10);
      if (back) {
        // Bakım kapağı.
        px.r(18, 28, 9, 8, _oak.$4);
        px.r(19, 29, 7, 6, _pale.$2);
        px.p(25, 32, _tin.$1);
        px.r(9, 27, 3, 1, _bark.$1);
        _sack(px, 27, 42, 8, 8);
      } else {
        px.r(8, 29, 9, 5, _oak.$4);
        px.r(9, 30, 7, 1, _hollow);
        px.r(9, 32, 7, 1, _hollow);
      }
      wheel(_tin);
      chute(_tin);
      _tuft(px, t, back ? 13 : 1, 42);
      _snowCap(px, t, s.hx - 11, 9, 5);
    case 3:
      _bricks(px, x0 - 1, 38, 23, 5, st);
      _planks(px, x0, 22, 21, 17, _barn);
      px.r(x0, 22, 1, 17, _cream.$2);
      px.r(x0 + 20, 22, 1, 17, _cream.$3);
      _post(px, x0 - 1, 8, 15, _oak);
      _post(px, x0 + 20, 8, 15, _oak);
      _hopper(px, s.hx, 13, 22, 9, 5, _pale, band: _tin);
      _grain(px, s.hx, 13, 9);
      if (back) {
        _roof(px, 22, 2, 9, 3, 15, _tile, t);
        px.line(x0 + 2, 25, x0 + 18, 36, _cream.$2);
        px.line(x0 + 18, 25, x0 + 2, 36, _cream.$3);
        _sack(px, 26, 42, 8, 8);
        _sack(px, 18, 42, 8, 7);
      } else {
        _slope(px, 14.5, 2, 9, 14, _tile, t);
        px.r(8, 27, 12, 7, _cream.$3);
        px.r(9, 28, 10, 5, _barn.$4);
        px.r(9, 30, 10, 1, _barn.$2);
      }
      wheel(_gold);
      chute(_tin);
      _tuft(px, t, back ? 11 : 1, 42, alt: true);
    case 4:
      // Silo: yanda gövdenin ardında, arkada solda.
      final sx = back ? 2 : 24, sy = back ? 13 : 9;
      _slab(px, sx, sy, 10, back ? 30 : 24, _tin);
      for (var y = sy + 5; y < sy + 28 && y < 42; y += 5) {
        px.r(sx, y, 10, 1, _tin.$3);
      }
      px.r(sx + 2, sy + 2, 2, back ? 26 : 18, _tin.$1);
      _round(px, sx + 5, sy + .0, 5.5, 6, _copper, to: sy - 1);
      px.r(sx + 4, sy - 8, 2, 2, _gold.$2);
      if (back) {
        px.line(10, 11, 15, 7, _copper.$3);
        px.line(10, 10, 15, 6, _copper.$1);
      }
      final gx = back ? 13 : 3;
      _bricks(px, gx - 1, 35, 25, 8, st);
      _planks(px, gx, 20, 23, 16, _green);
      px.r(gx, 20, 1, 16, _cream.$1);
      px.r(gx + 22, 20, 1, 16, _cream.$3);
      px.r(gx, 34, 23, 1, _cream.$2);
      _hopper(px, s.hx, 8, 20, 10, 5, _copper, band: _gold);
      _grain(px, s.hx, 8, 10);
      if (back) {
        _window(px, 18, 24, 6, 6, _cream.$2);
        _logs(px, t, 16, 42, 5, 2);
      }
      wheel(_gold);
      chute(_copper);
      _snowCap(px, t, s.hx - 11, 7, 5);
      _snowCap(px, t, sx + 2, sy - 5, 6);
      _tuft(px, t, back ? 34 : 0, 42, alt: true);
    default:
      void tower(GPx px, int x, int y, int h) {
        _slab(px, x, y, 8, h, _marble);
        px.r(x, y + 5, 8, 1, _gold.$2);
        if (h > 20) px.r(x, y + 18, 8, 1, _gold.$2);
        _roof(px, x + 3.5, y - 8, y - 1, 0, 4.2, _tile, t);
        px.p(x + 3, y - 9, _gold.$2);
        px.r(x + 3, y + 9, 2, 4, _hollow);
      }

      if (back) {
        tower(px, 1, 16, 27);
        tower(px, 31, 16, 27);
      } else {
        tower(px, 23, 12, 18);
      }
      const gw = 24;
      final gx = back ? 8 : 3;
      _slab(px, gx, 22, gw, 21, _marble);
      px.r(gx, 22, gw, 1, _gold.$2);
      px.r(gx, 40, gw, 3, st.$2);
      px.r(gx, 40, gw, 1, st.$1);
      _hopper(px, s.hx, 11, 22, 10, 6, _rose, band: _gold);
      _grain(px, s.hx, 11, 10);
      px.r(s.hx - 2, 5, 5, 4, _straw.$2);
      px.r(s.hx - 1, 4, 3, 1, _straw.$1);
      if (back) {
        // Altın çerçeveli kemerli pencere ve sarmaşık.
        px.r(15, 27, 9, 9, _gold.$2);
        px.r(16, 26, 7, 1, _gold.$1);
        px.r(16, 27, 7, 8, _glass);
        px.r(16, 27, 2, 2, _glassHi);
        px.r(19, 27, 1, 8, _gold.$3);
        _vine(px, t, 11, 26, 41);
        _vine(px, t, 27, 30, 41);
      } else {
        final front = GPx.size(40, 44, t.soft);
        tower(front, 2, 19, 24);
        front.outline(_k);
        px.blit(front, 0, 0);
        px.r(14, 27, 8, 7, _gold.$3);
        px.r(15, 28, 6, 5, _marble.$3);
        _heart(px, 18, 28, t);
      }
      chute(_gold);
      _snowCap(px, t, s.hx - 11, 10, 5);
  }
  px.outline(_k);
  if (lv >= 4 && back) {
    if (lv == 4) _litWindow(px, t, 18, 24, 6, 6, _cream.$2);
    if (lv == 5 && t.dark) {
      px.lit(16, 27, 3, 8, _glowHi);
      px.lit(20, 27, 3, 8, _glow);
    }
  }
  if (lv == 5) {
    if (!back) _heart(px, 18, 28, t);
    for (final (x, y)
        in back ? const [(4, 26), (34, 26)] : const [(5, 29), (26, 22)]) {
      _bulb(px, t, x, y);
      _bulb(px, t, x, y + 1);
    }
  }
  return px.c;
}

// ── Mandıra ──

PixelCanvas _dairySide(int lv, GardenTime t) {
  final px = GPx.size(46, 46, t.soft);
  final st = _stone(t);

  /// Sağ yüzdeki kapının kasası ve basamağı.
  void doorEdge(_M m, int x) {
    px.r(x, 31, 2, 14, m.$2);
    px.r(x + 1, 31, 1, 14, m.$3);
    px.p(x + 1, 37, _gold.$2);
    px.r(x, 43, 4, 2, st.$1);
    px.r(x, 44, 4, 1, st.$3);
  }

  final List<(int, int, int, int)> wins;
  switch (lv) {
    case 1:
      _planks(px, 5, 24, 22, 21, _pale);
      _slope(px, 15.5, 12, 24, 13, _shingle, t);
      px.r(6, 39, 20, 1, _pale.$1);
      wins = [(12, 28, 6, 5)];
      doorEdge(_oak, 26);
    case 2:
      _slab(px, 4, 23, 24, 22, _cream);
      px.r(4, 42, 24, 3, st.$2);
      px.r(4, 42, 24, 1, st.$1);
      px.r(4, 23, 1, 19, _oak.$2);
      px.r(27, 23, 1, 19, _oak.$3);
      _slope(px, 15.5, 9, 23, 14, _blue, t);
      wins = [(7, 27, 6, 6), (18, 27, 6, 6)];
      doorEdge(_blue, 27);
    case 3:
      _bricks(px, 3, 34, 25, 11, st);
      _slab(px, 3, 21, 25, 13, _cream);
      px.r(3, 33, 25, 1, _oak.$2);
      _slope(px, 15, 6, 21, 14, _blue, t);
      // Çatıda baca ve peynir askısı.
      wins = [(8, 25, 14, 6)];
      _awning(px, 7, 22, 16, 3, _blue, _cream, t);
      doorEdge(_blue, 27);
    case 4:
      // Çelik süt kulesi yapının ardında.
      _slab(px, 19, 9, 11, 20, _tin);
      px.r(21, 10, 2, 18, _white);
      _round(px, 24.5, 9, 6, 6, _blue, to: 8);
      px.r(24, 1, 1, 2, _gold.$2);
      _bricks(px, 3, 36, 25, 9, st);
      _slab(px, 3, 20, 25, 16, _cream);
      px.r(3, 27, 25, 1, _oak.$2);
      px.r(3, 35, 25, 1, _oak.$2);
      _slope(px, 15, 8, 20, 14, _blue, t);
      wins = [(6, 21, 7, 5), (17, 21, 7, 5), (6, 29, 7, 5), (17, 29, 7, 5)];
      doorEdge(_blue, 27);
      _awning(px, 28, 28, 5, 2, _barn, _barn, t);
    default:
      _slab(px, 3, 20, 26, 25, _marble);
      px.r(3, 42, 26, 3, st.$2);
      px.r(3, 42, 26, 1, _gold.$2);
      for (final x in const [3, 15, 28]) {
        px.r(x, 21, 1, 21, _gold.$2);
      }
      _slope(px, 15.5, 9, 20, 15, _blue, t);
      px.r(1, 20, 30, 1, _gold.$2);
      // Dev süt şişesi yandan: etiketi görünmez, bandı döner.
      px.r(12, 1, 6, 2, _gold.$2);
      px.r(12, 1, 3, 1, _gold.$1);
      px.r(13, 3, 4, 3, _white);
      px.r(11, 5, 8, 1, _white);
      px.r(10, 6, 10, 11, _white);
      px.r(18, 6, 2, 11, _marble.$3);
      px.r(10, 10, 10, 2, _rose.$1);
      px.r(18, 10, 2, 2, _rose.$2);
      px.r(10, 16, 10, 1, _blue.$1);
      wins = [(6, 24, 7, 7), (18, 24, 7, 7)];
      px.r(5, 33, 9, 2, _rose.$2);
      px.r(17, 33, 9, 2, _rose.$2);
      px.r(5, 33, 9, 1, _green.$1);
      px.r(17, 33, 9, 1, _green.$1);
      doorEdge(_gold, 28);
  }
  final frame = lv == 5 ? _gold.$2 : (lv == 1 ? _oak.$3 : _oak.$2);
  for (final (x, y, w, h) in wins) {
    _window(px, x, y, w, h, frame);
  }
  // Soldaki küçük güğüm öne, duvarın dibine gelir.
  if (lv >= 2) _can(px, 8, 44, h: 9, band: lv == 5 ? _rose : null);
  _can(px, 38, 44, h: 11 + lv ~/ 3, band: lv == 5 ? _gold : null);
  _churn(px, kDairySide.cx, kDairySide.y, 44,
      wood: lv == 5 ? _cream : _pale, hoop: lv >= 4 ? _gold : null);
  if (lv <= 2) _tuft(px, t, lv == 1 ? 6 : 19, 44, alt: lv == 2);
  px.outline(_k);
  for (final (x, y, w, h) in wins) {
    _litWindow(px, t, x, y, w, h, frame);
  }
  return px.c;
}

PixelCanvas _dairyBack(int lv, GardenTime t) {
  final px = GPx.size(46, 46, t.soft);
  final st = _stone(t);
  final List<(int, int, int, int)> wins;
  switch (lv) {
    case 1:
      _planks(px, 15, 24, 23, 21, _pale);
      px.r(16, 38, 21, 1, _pale.$1);
      _roof(px, 26, 12, 24, 3, 14, _shingle, t);
      wins = [(20, 28, 5, 5)];
      _logs(px, t, 24, 44, 5, 2);
      _tuft(px, t, 12, 44);
    case 2:
      _slab(px, 13, 23, 26, 22, _cream);
      px.r(13, 42, 26, 3, st.$2);
      px.r(13, 42, 26, 1, st.$1);
      px.r(13, 23, 1, 19, _oak.$2);
      px.r(38, 23, 1, 19, _oak.$3);
      px.r(14, 32, 24, 1, _oak.$2);
      _roof(px, 25.5, 9, 23, 4, 16, _blue, t);
      wins = [(17, 25, 6, 6), (29, 25, 6, 6)];
      _crate(px, 17, 44, 8, 7);
      _tuft(px, t, 31, 44, alt: true);
    case 3:
      _bricks(px, 10, 34, 31, 11, st);
      _slab(px, 10, 21, 31, 13, _cream);
      px.r(10, 33, 31, 1, _oak.$2);
      _roof(px, 25, 6, 21, 6, 18, _blue, t);
      // Taş baca duvardan yukarı çıkar.
      _bricks(px, 31, 3, 6, 42, st);
      px.r(30, 2, 8, 2, st.$1);
      _snowCap(px, t, 30, 1, 8);
      wins = [(14, 25, 6, 6), (23, 25, 6, 6)];
      _crate(px, 13, 44, 8, 7);
      _tuft(px, t, 23, 44, alt: true);
    case 4:
      _slab(px, 2, 13, 11, 32, _tin);
      px.r(4, 15, 2, 28, _white);
      for (var y = 20; y < 44; y += 7) {
        px.r(2, y, 11, 1, _blue.$2);
      }
      _round(px, 7.5, 13, 6, 6, _blue, to: 12);
      px.r(7, 5, 1, 2, _gold.$2);
      _bricks(px, 13, 36, 30, 9, st);
      _slab(px, 13, 19, 30, 17, _cream);
      px.r(13, 27, 30, 1, _oak.$2);
      px.r(13, 35, 30, 1, _oak.$2);
      _roof(px, 28, 3, 19, 5, 17, _blue, t);
      // Kuleden içeri giren süt borusu.
      px.r(12, 31, 5, 2, _tin.$3);
      px.r(12, 31, 5, 1, _tin.$1);
      wins = [(17, 20, 7, 5), (32, 20, 7, 5), (24, 29, 8, 5)];
      _logs(px, t, 26, 44, 5, 2);
    default:
      _slab(px, 4, 20, 38, 25, _marble);
      px.r(4, 42, 38, 3, st.$2);
      px.r(4, 42, 38, 1, _gold.$2);
      for (final x in const [4, 16, 29, 41]) {
        px.r(x, 21, 1, 21, _gold.$2);
      }
      _roof(px, 22.5, 9, 20, 11, 22, _blue, t);
      px.r(1, 20, 44, 1, _gold.$2);
      px.r(20, 1, 6, 2, _gold.$2);
      px.r(20, 1, 3, 1, _gold.$1);
      px.r(21, 3, 4, 3, _white);
      px.r(18, 6, 10, 11, _white);
      px.r(19, 5, 8, 1, _white);
      px.r(26, 6, 2, 11, _marble.$3);
      px.r(24, 3, 1, 3, _marble.$3);
      px.r(18, 16, 10, 1, _blue.$1);
      // Süt düzeyi çizgileri (ön yüzde kalp vardır).
      for (final y in const [8, 11, 14]) {
        px.r(23, y, 3, 1, _blue.$2);
      }
      wins = [(7, 24, 7, 7), (19, 24, 8, 7), (32, 24, 7, 7)];
      _vine(px, t, 9, 32, 41);
      _vine(px, t, 35, 32, 41);
      _crate(px, 19, 44, 8, 7);
  }
  final frame = lv == 5 ? _gold.$2 : (lv == 1 ? _oak.$3 : _oak.$2);
  for (final (x, y, w, h) in wins) {
    _window(px, x, y, w, h, frame);
  }
  px.outline(_k);
  for (final (x, y, w, h) in wins) {
    _litWindow(px, t, x, y, w, h, frame);
  }
  return px.c;
}

// ── Reçel ocağı ──

PixelCanvas _jamTurned(int lv, bool back, GardenTime t) {
  final px = GPx.size(36, 38, t.soft);
  final s = (back ? kJamPotBack : kJamPotSide)[lv - 1];
  final st = _stone(t);

  /// Yanda ocak ağzının sağ yüzden taşan kemeri.
  void lip(_M m) {
    if (back) return;
    px.r(s.fx - 1, 28, 3, 9, m.$2);
    px.r(s.fx - 1, 28, 3, 1, m.$1);
    px.r(s.fx + 1, 29, 1, 7, _hollow);
    px.r(s.fx - 1, 36, 5, 1, m.$3);
  }

  switch (lv) {
    case 1:
      // Üçayağın öteki yüzleri: üçüncü bacak yana (arkada öne) gelir.
      if (back) {
        px.line(17, 12, 5, 34, _oak.$3);
        px.line(18, 12, 30, 34, _oak.$3);
      } else {
        px.line(17, 12, 24, 32, _oak.$4);
        px.line(17, 12, 8, 35, _oak.$2);
        px.line(18, 12, 9, 35, _oak.$4);
        px.line(18, 12, 28, 35, _oak.$2);
        px.line(19, 12, 29, 35, _oak.$4);
      }
      px.r(15, 11, 5, 2, _bark.$1);
      px.r(17, 13, 1, 5, _tin.$3);
      px.line(16, 15, 10, 19, _tin.$3);
      px.line(18, 15, 24, 19, _tin.$3);
      _jamKettle(px, s, 9);
      px.r(12, 33, 11, 2, _bark.$1);
      px.r(14, 32, 5, 1, _bark.$2);
      for (final x in const [8, 12, 16, 20, 24]) {
        _slab(px, x, 34, 4, 3, st);
      }
      if (back) {
        // Öndeki bacak kazanın önünden iner; yanında odun.
        px.line(17, 12, 21, 36, _oak.$1);
        px.line(18, 12, 22, 36, _oak.$3);
        _logs(px, t, 26, 36, 3, 1);
      }
      if (t.winter) px.r(15, 11, 4, 1, _white);
    case 2:
      _bricks(px, back ? 6 : 4, 25, 24, 12, st);
      px.r(back ? 5 : 3, 25, 26, 1, st.$1);
      lip(st);
      _jamKettle(px, s, 9);
      if (back) {
        px.line(14, 15, 11, 7, _pale.$2);
        px.line(15, 15, 12, 7, _pale.$4);
        _jar(px, 6, 24, _jam, _cream);
        _logs(px, t, 11, 36, 5, 2);
      } else {
        _jamLadle(px, s, 13, 6);
        _logs(px, t, 6, 36, 3, 1);
      }
      _tuft(px, t, back ? 1 : 30, 36);
      _snowCap(px, t, back ? 6 : 4, 24, 3);
    case 3:
      final bx = back ? 27 : 1;
      _bricks(px, bx, 5, 6, back ? 32 : 21, _brick, rowH: 2, step: 4);
      _slab(px, bx - 1, 3, 8, 2, st);
      _snowCap(px, t, bx - 1, 2, 8);
      final gx = back ? 9 : 2;
      _bricks(px, gx, 25, back ? 18 : 26, 12, _brick, rowH: 2, step: 4);
      px.r(gx - 1, 25, back ? 19 : 28, 1, st.$1);
      px.r(gx - 1, 26, back ? 19 : 28, 1, st.$3);
      lip(st);
      _jamKettle(px, s, 9);
      if (back) {
        // Rafın arkası solda: çıtalar arasından kavanozlar.
        px.line(16, 15, 13, 7, _pale.$2);
        px.line(17, 15, 14, 7, _pale.$4);
        _slab(px, 1, 18, 8, 19, _oak);
        _jar(px, 3, 24, _jam, _cream);
        _jar(px, 3, 32, _straw, _rose);
        px.r(1, 22, 8, 1, _oak.$1);
        px.r(1, 29, 8, 1, _oak.$1);
        _snowCap(px, t, 1, 17, 8);
      } else {
        _jamLadle(px, s, 18, 7);
        px.r(7, 29, 13, 6, _brick.$4);
        _logs(px, t, 8, 34, 4, 1);
      }
    case 4:
      if (back) {
        // Arkası tahta kaplı tezgâh.
        _planks(px, 3, 9, 30, 17, _oak);
        px.r(8, 13, 20, 12, _hollow);
        px.r(9, 14, 18, 11, _cream.$3);
        px.r(2, 26, 32, 11, st.$3);
        _bricks(px, 2, 26, 32, 11, st);
        px.r(1, 25, 34, 2, _pale.$2);
        px.r(1, 25, 34, 1, _pale.$1);
        _jamKettle(px, s, 8, rim: _gold);
        px.line(16, 16, 13, 10, _pale.$2);
        px.line(17, 16, 14, 10, _pale.$4);
        _logs(px, t, 6, 36, 7, 2);
        for (var i = 0; i < 34; i++) {
          final m = (i ~/ 3).isEven ? _barn : _cream;
          px.r(1 + i, 4, 1, 5, m.$3);
          px.p(1 + i, 4, m.$2);
        }
        px.r(2, 3, 32, 1, _oak.$2);
        _snowCap(px, t, 2, 3, 32);
      } else {
        _post(px, 4, 6, 20, _oak);
        _post(px, 28, 9, 17, _oak);
        _bricks(px, 3, 26, 26, 11, st);
        px.r(2, 25, 29, 2, _pale.$2);
        px.r(2, 25, 29, 1, _pale.$1);
        lip(st);
        _jamKettle(px, s, 8, rim: _gold);
        _jamLadle(px, s, 13, 9);
        px.r(6, 29, 8, 6, _bark.$3);
        _jar(px, 7, 34, _jam, _gold);
        _jar(px, 11, 34, _straw, _barn);
        // Tente yandan: arkadan öne (sağa) alçalan etek.
        for (var x = 2; x <= 33; x++) {
          final y = 2 + (x - 2) * 6 ~/ 31;
          px.r(x, y, 1, 5, _barn.$2);
          px.p(x, y, t.winter ? _white : _barn.$1);
          px.p(x, y + 2, _cream.$2);
          px.p(x, y + 4, x % 4 < 2 ? _barn.$3 : _cream.$1);
        }
      }
    default:
      final gx = back ? 1 : 2, gw = back ? 34 : 28;
      _slab(px, gx + 1, 9, 3, 19, _marble);
      _slab(px, gx + gw - 4, 9, 3, 19, _marble);
      px.r(gx + 1, 13, 3, 1, _gold.$2);
      px.r(gx + gw - 4, 13, 3, 1, _gold.$2);
      if (back) {
        // İki direk arasında gül kafesi.
        for (var x = 7; x < 29; x += 4) {
          px.r(x, 10, 1, 16, _gold.$3);
        }
        for (final y in const [12, 16]) {
          px.r(5, y, 26, 1, _gold.$3);
        }
        _roof(px, 18, 2, 9, 5, 17, _tile, t);
        px.r(1, 9, 35, 1, _gold.$2);
        px.r(1, 9, 18, 1, _gold.$1);
        px.r(14, 1, 9, 5, _gold.$3);
        px.r(15, 2, 7, 3, _gold.$2);
      } else {
        _slope(px, 16, 2, 9, 15, _tile, t);
        px.r(1, 9, 31, 1, _gold.$2);
        px.r(1, 9, 14, 1, _gold.$1);
        // Kalpli tabela kenardan.
        px.r(30, 1, 2, 7, _gold.$2);
        px.r(30, 1, 1, 6, _gold.$1);
      }
      _slab(px, gx, 26, gw, 11, _marble);
      px.r(gx, 26, gw, 1, _gold.$2);
      px.r(gx, 36, gw, 1, _gold.$3);
      lip(_gold);
      _jamKettle(px, s, 8, rim: _gold);
      if (back) {
        _vine(px, t, 6, 28, 35);
        _vine(px, t, 28, 28, 35);
        px.r(11, 29, 14, 5, _marble.$3);
        px.r(12, 30, 12, 3, _marble.$2);
        _vine(px, t, 3, 14, 24);
        _vine(px, t, 31, 14, 24);
      } else {
        _slab(px, 6, 29, 8, 6, _gold);
        px.r(7, 30, 6, 4, _bark.$3);
        _jar(px, 8, 34, _rose, _cream);
        _slab(px, 17, 29, 8, 6, _gold);
        px.r(18, 30, 6, 4, _bark.$3);
        _jar(px, 19, 34, _straw, _cream);
      }
  }
  px.outline(_k);
  final f = t.dark ? px.lit : px.r;
  if (lv == 1) {
    f(15, 32, 2, 1, _fireDim);
    f(18, 32, 1, 1, const Color(0xFFFF9A3C));
  } else if (!back) {
    f(s.fx + 1, 32, 1, 3, _fireDim);
    f(s.fx + 1, 34, 1, 1, const Color(0xFFFF9A3C));
  }
  if (lv == 4) {
    for (var x = 6; x < 30; x += 5) {
      _bulb(px, t, x, back ? 11 : 8 + x ~/ 6);
    }
  }
  if (lv == 5 && !back) {
    for (var x = 5; x < 30; x += 6) {
      _bulb(px, t, x, 10);
    }
  }
  return px.c;
}

// ── Dokuma tezgâhı ──

/// Seviye malzemesi: çerçeve, uç başlığı, kumaş şeritleri, çatı.
(_M, _M?, List<_M>, _M?) _loomMat(int lv) => switch (lv) {
      1 => (_oak, null, const [_rose, _straw, _blue], null),
      2 => (_pale, _bark, const [_barn, _cream, _green, _straw], null),
      3 => (_oak, _gold, const [_blue, _cream, _rose, _cream], _tile),
      4 => (_shingle, _gold, const [_jam, _straw, _blue, _cream], _blue),
      _ => (_marble, _gold, const [_rose, _cream, _rose, _cream], _rose),
    };

/// Yandan: arkada (solda) çözgü merdanesi, ortada gücü iskelesi, önde (sağda)
/// sarılmış kumaş ve dokumacının taburesi.
PixelCanvas _loomSide(int lv, GardenTime t) {
  final px = GPx.size(36, 36, t.soft);
  final (m, cap, bands, roof) = _loomMat(lv);
  final top = const [10, 5, 9, 9, 9][lv - 1];
  final h = kLoomSide[lv - 1];
  if (lv == 4) {
    // Çıkrık arkadan görünür.
    px.ellipse(7.5, 23.5, 5.5, 5.5, _pale.$2);
    px.ellipse(7.5, 23.5, 4.2, 4.2, const Color(0xFF6B4A36));
    px.r(3, 23, 9, 1, _pale.$1);
    px.r(7, 19, 1, 9, _pale.$1);
  }
  // Tabure.
  px.r(29, 27, 6, 2, m.$2);
  px.r(29, 27, 6, 1, lv == 1 ? m.$1 : bands[0].$2);
  px.r(30, 29, 1, 6, m.$3);
  px.r(33, 29, 1, 6, m.$4);
  // Kızak, arka ayak, ön ayak, orta dikme.
  px.r(4, 33, 23, 2, m.$2);
  px.r(4, 33, 23, 1, m.$1);
  _slab(px, 5, 20, 3, 14, m);
  _slab(px, 24, 22, 3, 12, m);
  _slab(px, 13, top, 3, 35 - top, m);
  _slab(px, 12, top, 11, 3, m);
  if (cap != null) {
    px.r(12, top, 2, 3, cap.$2);
    px.r(21, top, 2, 3, cap.$3);
    px.r(4, 33, 2, 2, cap.$3);
    px.r(25, 33, 2, 2, cap.$3);
  }
  // Pedallar.
  px.line(14, 32, 22, 30, m.$3);
  // Gergin çözgü: arkadan öne, gücüden sonra kumaş.
  for (var x = 7; x <= 26; x++) {
    final y = 19 + (x > 17 ? (x - 17) ~/ 4 : 0);
    if (x < 20) {
      px.p(x, y, _cream.$1);
      px.p(x, y + 1, _cream.$3);
    } else {
      final b = bands[(x ~/ 2) % bands.length];
      px.p(x, y, b.$1);
      px.p(x, y + 1, b.$3);
    }
  }
  // Çözgü merdanesi (ip) ve kumaş rulosu (renkli).
  px.ellipse(6.5, 19.5, 3.5, 3.5, _cream.$3);
  px.ellipse(6, 19, 2.4, 2.4, _cream.$1);
  px.p(6, 19, m.$3);
  for (final (i, r) in const [3.8, 2.8, 1.8].indexed) {
    px.ellipse(26.5, 23.5, r, r, bands[i % bands.length].$2);
  }
  px.p(26, 23, m.$4);
  px.r(25, 20, 2, 1, bands[0].$1);
  // Gücü: üstten asılı, ipleri taşıyan çerçeve.
  px.r(h.x + 1, top + 3, 1, h.y - top - 3, _tin.$3);
  _slab(px, h.x, h.y, 3, 11, lv == 5 ? _gold : _pale);
  px.r(h.x + 1, h.y + 2, 1, 7, _cream.$1);
  if (roof != null) {
    _slope(px, 17.5, 1, top - 1, 13, roof, t);
    if (lv >= 4) px.r(5, top - 1, 26, 1, _gold.$2);
  }
  switch (lv) {
    case 1:
      if (t.winter) px.r(12, 10, 8, 1, _white);
      _tuft(px, t, 17, 34);
    case 2:
      _snowCap(px, t, 12, 5, 11);
      _yarn(px, 10.5, 31, _barn);
      _yarn(px, 10, 27.5, _straw, r: 2);
    case 3:
      _yarn(px, 28, 13, _rose, r: 2);
      _yarn(px, 7, 13, _straw, r: 2);
      px.r(27, 9, 1, 3, _oak.$3);
      px.r(7, 9, 1, 3, _oak.$3);
    case 4:
      _yarn(px, 28, 13.5, _straw, r: 2);
      px.r(27, 9, 1, 3, _gold.$3);
    default:
      // Bağlı perde sağ ve solda.
      for (final x in const [5, 28]) {
        px.r(x, 10, 3, 7, _rose.$2);
        px.r(x, 10, 1, 7, _rose.$1);
        px.r(x + 2, 10, 1, 7, _rose.$3);
        px.r(x, 15, 3, 1, _gold.$2);
      }
      _yarn(px, 10.5, 31.5, _blue);
  }
  px.outline(_k);
  if (lv == 5) {
    for (var x = 5; x < 31; x += 5) {
      _bulb(px, t, x, 9);
    }
  }
  return px.c;
}

/// Arkadan: boydan boya çözgü, altta kalın ip merdanesi; kumaş gücünün
/// ardında, soluk görünür.
PixelCanvas _loomBack(int lv, GardenTime t) {
  final px = GPx.size(36, 36, t.soft);
  final s = kLoomBack[lv - 1];
  final (m, cap, bands, roof) = _loomMat(lv);
  final top = const [10, 5, 8, 8, 8][lv - 1];
  final x0 = s.x0, w = s.x1 - s.x0 + 1;
  px.r(x0, top + 3, w, 28 - top, const Color(0xFF6B4E3C));
  // Önden vuran kumaşın soluk şeritleri.
  for (var y = s.y + 1; y < 29; y++) {
    px.r(x0, y, w, 1, bands[((y - s.y - 1) ~/ 2) % bands.length].$3);
  }
  for (var x = x0; x <= s.x1; x += 2) {
    px.r(x, top + 3, 1, 28 - top, _cream.$2);
  }
  // Çapraz germe çıtası.
  for (final y in [top + 6, top + 9]) {
    px.r(x0 - 1, y, w + 2, 1, m.$3);
  }
  for (final x in [x0 - 3, s.x1 + 1]) {
    _slab(px, x, top, 3, 35 - top, m);
    px.r(x - 1, 33, 5, 2, m.$3);
    px.r(x - 1, 33, 5, 1, m.$1);
  }
  _slab(px, x0 - 3, top + 1, w + 6, 3, m);
  // İp merdanesi ve kolu.
  px.r(x0 - 1, 25, w + 2, 6, _cream.$3);
  px.r(x0 - 1, 25, w + 2, 2, _cream.$1);
  px.r(x0 - 1, 30, w + 2, 1, _cream.$4);
  for (var x = x0 + 2; x < s.x1; x += 4) {
    px.r(x, 26, 1, 4, _cream.$4);
  }
  px.r(x0 - 4, 27, 2, 2, (cap ?? _tin).$2);
  px.r(s.x1 + 3, 27, 2, 2, (cap ?? _tin).$3);
  if (cap != null) {
    px.r(x0 - 3, top + 1, 2, 3, cap.$2);
    px.r(s.x1 + 2, top + 1, 2, 3, cap.$3);
  }
  if (roof != null) {
    _roof(px, 17.5, 1, 9, lv == 3 ? 4 : 6, 17, roof, t);
    if (lv >= 4) px.r(1, 9, 34, 1, _gold.$2);
  }
  switch (lv) {
    case 1:
      if (t.winter) px.r(5, 10, 8, 1, _white);
      _tuft(px, t, 19, 34);
    case 2:
      _snowCap(px, t, 6, 5, 24);
      px.r(0, 32, 6, 3, _oak.$2);
      px.r(0, 32, 6, 1, _oak.$1);
      _yarn(px, 3, 30.5, _straw);
      _tuft(px, t, 18, 34);
    case 3:
      _yarn(px, 3, 14.5, _rose, r: 2);
      _yarn(px, 3, 19.5, _blue, r: 2);
      _yarn(px, 32, 14.5, _straw, r: 2);
    case 4:
      _post(px, 2, 9, 26, _shingle);
      px.ellipse(6.5, 24.5, 5.5, 5.5, _pale.$2);
      px.ellipse(6.5, 24.5, 4.2, 4.2, const Color(0xFF6B4A36));
      px.r(2, 24, 9, 1, _pale.$1);
      px.r(6, 20, 1, 9, _pale.$1);
      px.p(6, 24, _gold.$2);
      px.line(5, 28, 3, 34, _oak.$2);
      px.line(8, 28, 10, 34, _oak.$3);
      _yarn(px, 6.5, 14.5, _straw, r: 2);
    default:
      px.r(13, 1, 10, 5, _gold.$3);
      px.r(14, 2, 8, 3, _gold.$2);
      for (final x in const [1, 32]) {
        px.r(x, 10, 3, 9, _rose.$2);
        px.r(x, 10, 1, 9, _rose.$1);
        px.r(x + 2, 10, 1, 9, _rose.$3);
        px.r(x, 16, 3, 1, _gold.$2);
      }
      _yarn(px, 3, 31.5, _straw);
      _yarn(px, 32.5, 31.5, _blue);
  }
  px.outline(_k);
  if (lv == 5) {
    for (var x = 5; x < 34; x += 6) {
      _bulb(px, t, x, 10);
    }
  }
  return px.c;
}

// ── Pasta tezgâhı ──

PixelCanvas _pastrySide(int lv, GardenTime t) {
  final px = GPx.size(44, 44, t.soft);
  final s = kPastrySide[lv - 1];
  final st = _stone(t);
  switch (lv) {
    case 1:
      _post(px, 7, 13, 30, _oak);
      _post(px, 30, 13, 30, _oak);
      px.r(6, 13, 27, 2, _oak.$2);
      px.r(6, 13, 27, 1, _oak.$1);
      // Askıdaki takımlar kenardan, tek çizgi.
      px.r(19, 15, 1, 5, _tin.$1);
      px.r(22, 15, 1, 6, _pale.$2);
      px.r(9, 38, 21, 2, _oak.$3);
      px.r(9, 38, 21, 1, _oak.$2);
      _sack(px, 19, 38, 8, 7);
      _jar(px, 12, 37, _straw, _rose);
      px.r(6, 26, 27, 3, _cream.$2);
      px.r(6, 26, 27, 1, _cream.$1);
      for (var x = 6; x < 32; x += 4) {
        px.r(x, 29, 3, 1, _rose.$2);
        px.p(x + 1, 30, _rose.$3);
        px.p(x + 3, 28, _rose.$1);
      }
      _bakeBowl(px, s, _pale);
      _stand(px, s.cx, s.cy, _cream, 25);
      _snowCap(px, t, 6, 12, 12);
      _tuft(px, t, 14, 42);
    case 2:
      // Arkalık solda kenardan; rafları sağa uzanır.
      px.r(4, 6, 3, 37, _pale.$2);
      px.r(4, 6, 1, 37, _pale.$1);
      px.r(6, 6, 1, 37, _pale.$4);
      px.r(3, 6, 9, 2, _oak.$2);
      px.r(3, 6, 9, 1, _oak.$1);
      px.r(7, 13, 6, 1, _oak.$3);
      px.line(7, 16, 10, 14, _oak.$3);
      _jar(px, 8, 12, _jam, _cream);
      _slab(px, 7, 27, 25, 16, _mint);
      px.r(10, 30, 19, 10, _mint.$3);
      px.r(11, 31, 18, 9, _mint.$2);
      px.r(11, 31, 18, 1, _mint.$1);
      // Yan duvarda asılı havlu.
      px.r(17, 32, 6, 1, _gold.$2);
      px.r(18, 33, 4, 6, _cream.$1);
      px.r(18, 36, 4, 1, _barn.$1);
      px.r(32, 29, 2, 12, _mint.$3);
      px.p(33, 33, _gold.$2);
      px.r(6, 25, 28, 2, _cream.$2);
      px.r(6, 25, 28, 1, _cream.$1);
      px.r(7, 27, 26, 1, _mint.$4);
      _bakeBowl(px, s, _blue);
      _stand(px, s.cx, s.cy, _tin, 24);
      _snowCap(px, t, 3, 5, 9);
      _tuft(px, t, 35, 42, alt: true);
    case 3:
      _post(px, 5, 8, 19, _oak);
      _post(px, 32, 10, 17, _oak);
      px.r(7, 11, 3, 15, _cream.$3);
      _slab(px, 5, 28, 28, 15, _cream);
      px.r(5, 40, 28, 3, _rose.$3);
      px.r(5, 40, 28, 1, _rose.$2);
      // Yan duvarda pembe çubuklar; vitrinin camı sağ uçta.
      for (var x = 8; x < 24; x += 4) {
        px.r(x, 30, 2, 9, _rose.$1);
      }
      px.r(26, 29, 7, 10, _glass);
      px.r(26, 29, 7, 1, _choco.$2);
      px.r(26, 34, 7, 1, _white);
      _cake(px, 27, 33, 5, _rose, h: 3);
      _cake(px, 27, 38, 5, _choco, h: 3);
      px.r(4, 26, 31, 2, _pale.$2);
      px.r(4, 26, 31, 1, _pale.$1);
      _bakeMixer(px, s, _rose, 26);
      _bakeBowl(px, s, _tin);
      _stand(px, s.cx, s.cy, _cream, 25);
      for (var x = 3; x <= 38; x++) {
        final y = 2 + (x - 3) * 6 ~/ 35;
        px.r(x, y, 1, 5, _rose.$2);
        px.p(x, y, t.winter ? _white : _rose.$1);
        px.p(x, y + 2, _cream.$1);
        px.p(x, y + 4, x % 4 < 2 ? _rose.$3 : _cream.$2);
      }
    case 4:
      // Yan duvar: pencere ve sarmaşık; servis bankosu sağa taşar.
      _bricks(px, 10, 1, 5, 9, _brick, rowH: 2, step: 3);
      _snowCap(px, t, 10, 0, 5);
      _slab(px, 3, 13, 28, 30, _cream);
      _bricks(px, 3, 36, 28, 7, st);
      _slope(px, 17, 4, 13, 16, _mint, t);
      px.r(1, 13, 33, 1, _gold.$2);
      _window(px, 9, 17, 14, 10, _choco.$2);
      _cake(px, 11, 25, 5, _rose);
      _cake(px, 17, 25, 4, _choco);
      _vine(px, t, 5, 18, 34);
      px.r(8, 29, 17, 1, _copper.$2);
      px.r(8, 30, 17, 1, _copper.$4);
      px.r(29, 14, 2, 14, _choco.$2);
      px.r(30, 28, 12, 3, _copper.$2);
      px.r(30, 28, 12, 1, _copper.$1);
      px.r(30, 30, 12, 1, _copper.$4);
      px.line(31, 36, 38, 31, _choco.$2);
      px.line(31, 37, 39, 31, _choco.$4);
      _stand(px, s.cx, s.cy, _tin, 27);
    default:
      _slab(px, 3, 18, 28, 25, _marble);
      px.r(3, 41, 28, 2, _gold.$2);
      px.r(9, 24, 15, 13, _gold.$2);
      px.r(10, 23, 13, 1, _gold.$1);
      px.r(10, 24, 13, 12, _glass);
      px.r(10, 24, 3, 3, _glassHi);
      px.r(16, 24, 1, 12, _gold.$3);
      _cake(px, 11, 35, 5, _rose, h: 4);
      _cake(px, 18, 35, 5, _sponge, h: 4);
      for (final x in const [3, 27]) {
        _slab(px, x, 18, 4, 23, _marble);
        px.r(x, 22, 4, 1, _gold.$2);
        px.r(x, 38, 4, 1, _gold.$2);
      }
      px.r(30, 29, 12, 2, _marble.$1);
      px.r(30, 31, 12, 1, _gold.$2);
      px.r(30, 28, 12, 1, _gold.$1);
      px.line(31, 37, 38, 32, _gold.$2);
      px.line(31, 38, 39, 32, _gold.$3);
      _stand(px, s.cx, s.cy, _gold, 27);
      // Tente öne taşar; dev pasta çatıda yuvarlak, her yönden aynı.
      for (var x = 1; x <= 41; x++) {
        final y = 14 + (x > 31 ? (x - 31) ~/ 4 : 0);
        px.r(x, y, 1, 4, x > 31 ? _rose.$2 : _marble.$2);
        px.p(x, y, _rose.$1);
        px.p(x, y + 3, x % 4 < 2 ? _rose.$2 : _marble.$1);
      }
      px.r(1, 13, 32, 1, _gold.$2);
      px.r(1, 13, 15, 1, _gold.$1);
      _bigCake(px, 17);
      _snowCap(px, t, 1, 12, 5);
  }
  px.outline(_k);
  if (lv == 4) _litWindowAround(px, t, 9, 17, 14, 3);
  if (lv == 5) {
    _heart(px, 17, 1, t);
    if (t.dark) px.lit(10, 24, 6, 6, _glowHi);
    if (t.dark) px.lit(17, 24, 6, 6, _glow);
    for (var x = 4; x < 30; x += 5) {
      _bulb(px, t, x, 19);
    }
  }
  if (lv == 3 && t.dark) px.lit(27, 30, 5, 1, _glowHi);
  return px.c;
}

/// Camın üst bandı yanar (önündeki pastalar koyu kalmasın diye üstte).
void _litWindowAround(GPx px, GardenTime t, int x, int y, int w, int h) {
  if (!t.dark) return;
  px.lit(x + 1, y + 1, w ~/ 2 - 1, h, _glowHi);
  px.lit(x + w ~/ 2 + 1, y + 1, w - w ~/ 2 - 2, h, _glowHi);
}

/// Çatıdaki iki katlı dev pasta, ortası [cx].
void _bigCake(GPx px, int cx) {
  for (final (half, y) in const [(11, 9), (7, 5)]) {
    final x = cx - half, w = half * 2;
    px.r(x, y, w, 4, _rose.$1);
    px.r(x, y, 2, 4, _white);
    px.r(x + w - 3, y, 3, 4, _rose.$2);
    px.r(x, y, w, 1, _white);
    for (var i = 2; i < w; i += 3) {
      px.p(x + i, y + 1, _white);
      px.p(x + i, y + 3, _gold.$2);
    }
  }
}

PixelCanvas _pastryBack(int lv, GardenTime t) {
  final px = GPx.size(44, 44, t.soft);
  final st = _stone(t);
  switch (lv) {
    case 1:
      const s = kPastryBack1;
      _post(px, 6, 13, 30, _oak);
      _post(px, 35, 13, 30, _oak);
      px.r(5, 13, 33, 2, _oak.$2);
      px.r(5, 13, 33, 1, _oak.$1);
      px.r(26, 15, 1, 2, _tin.$3);
      px.r(25, 17, 3, 3, _tin.$1);
      px.r(21, 15, 1, 4, _pale.$2);
      px.r(20, 19, 3, 2, _pale.$3);
      // Alt raf ve arkadan çapraz bağ.
      px.r(8, 38, 27, 2, _oak.$3);
      px.r(8, 38, 27, 1, _oak.$2);
      px.line(8, 37, 34, 30, _oak.$3);
      _sack(px, 25, 38, 8, 7);
      _jar(px, 11, 37, _straw, _rose);
      _jar(px, 17, 37, _jam, _cream);
      // Örtü arkada kısa: tahta kenar görünür.
      px.r(5, 26, 33, 3, _pale.$2);
      px.r(5, 26, 33, 1, _cream.$1);
      px.r(5, 28, 33, 1, _pale.$3);
      _bakeBowl(px, s, _pale);
      _stand(px, s.cx, s.cy, _cream, 25);
      _snowCap(px, t, 5, 12, 14);
      _tuft(px, t, 18, 42);
    case 2:
      // Dolabın düz arkası.
      _planks(px, 6, 7, 32, 36, _pale, step: 5);
      px.r(5, 6, 34, 2, _oak.$2);
      px.r(5, 6, 34, 1, _oak.$1);
      for (final y in const [12, 25, 38]) {
        px.r(7, y, 30, 2, _oak.$2);
        px.r(7, y, 30, 1, _oak.$1);
      }
      px.r(4, 25, 2, 2, _cream.$2);
      px.r(38, 25, 2, 2, _cream.$2);
      px.r(6, 40, 32, 3, _mint.$3);
      px.r(6, 40, 32, 1, _mint.$2);
      // Arkaya asılı oklava ve önlük.
      px.r(27, 15, 1, 9, _oak.$3);
      px.r(26, 16, 3, 6, _pale.$1);
      px.r(13, 15, 7, 1, _barn.$2);
      px.r(12, 16, 9, 7, _cream.$1);
      px.r(14, 19, 5, 1, _rose.$2);
      _snowCap(px, t, 5, 5, 34);
      _tuft(px, t, 38, 42, alt: true);
    case 3:
      _post(px, 4, 10, 17, _oak);
      _post(px, 38, 10, 17, _oak);
      _slab(px, 6, 11, 32, 16, _cream);
      px.r(6, 16, 32, 1, _cream.$3);
      px.r(6, 21, 32, 1, _cream.$3);
      _slab(px, 3, 27, 38, 16, _cream);
      for (var x = 6; x < 38; x += 4) {
        px.r(x, 29, 2, 10, _rose.$1);
      }
      px.r(3, 40, 38, 3, _rose.$3);
      px.r(3, 40, 38, 1, _rose.$2);
      px.r(2, 26, 40, 1, _pale.$2);
      _crate(px, 8, 42, 9, 7);
      _crate(px, 18, 42, 7, 5);
      for (var i = 0; i < 42; i++) {
        final m = (i ~/ 3).isEven ? _rose : _cream;
        px.r(1 + i, 4, 1, 5, m.$3);
        px.p(1 + i, 4, m.$2);
      }
      px.r(2, 3, 40, 1, _oak.$2);
      _snowCap(px, t, 2, 3, 40);
    case 4:
      _slab(px, 4, 13, 36, 30, _cream);
      _bricks(px, 4, 36, 36, 7, st);
      _window(px, 20, 18, 13, 9, _choco.$2);
      px.r(19, 28, 15, 2, _copper.$2);
      px.r(19, 28, 15, 1, _copper.$1);
      _roof(px, 21, 3, 13, 12, 21, _mint, t);
      px.r(1, 13, 41, 1, _gold.$2);
      // Fırının tuğla bacası yerden çatıya.
      _bricks(px, 5, 1, 6, 42, _brick, rowH: 2, step: 3);
      px.r(4, 1, 8, 2, st.$1);
      _snowCap(px, t, 4, 0, 8);
      _logs(px, t, 13, 42, 6, 3);
      _vine(px, t, 36, 17, 41);
    default:
      _slab(px, 3, 18, 38, 25, _marble);
      px.r(3, 41, 38, 2, _gold.$2);
      for (final x in const [3, 13, 26, 36]) {
        _slab(px, x, 18, 5, 23, _marble);
        px.r(x, 22, 5, 1, _gold.$2);
        px.r(x, 38, 5, 1, _gold.$2);
      }
      // Ortada gül kafesi, yanlarda dar camlar.
      px.r(18, 21, 8, 18, _gold.$3);
      px.r(19, 22, 6, 17, _rose.$1);
      _vine(px, t, 20, 24, 37);
      _vine(px, t, 23, 27, 37);
      for (final x in const [8, 31]) {
        px.r(x, 24, 5, 11, _gold.$2);
        px.r(x + 1, 25, 3, 9, _glass);
        px.p(x + 1, 25, _glassHi);
      }
      _awning(px, 1, 14, 42, 4, _marble, _rose, t);
      px.r(1, 13, 42, 1, _gold.$2);
      px.r(1, 13, 20, 1, _gold.$1);
      _bigCake(px, 22);
      _snowCap(px, t, 2, 12, 9);
      _snowCap(px, t, 33, 12, 9);
  }
  px.outline(_k);
  if (lv == 4) _litWindow(px, t, 20, 18, 13, 9, _choco.$2);
  if (lv == 5) {
    _heart(px, 22, 1, t);
    if (t.dark) {
      px.lit(9, 25, 3, 9, _glowHi);
      px.lit(32, 25, 3, 9, _glowHi);
    }
    for (var x = 4; x < 42; x += 5) {
      _bulb(px, t, x, 19);
    }
  }
  return px.c;
}

// ── Yel değirmeni ──

PixelCanvas _millTurned(int lv, bool back, GardenTime t) {
  final px = GPx.size(46, 62, t.soft);
  final hubY = kWindmillHubs[lv - 1].y;
  final st = _stone(t);

  /// Yan ambar (4: taş, 5: mermer), sol kenarı [x].
  void annex(GPx p, int x, int bot) {
    if (lv == 4) {
      _bricks(p, x, bot - 11, 11, 12, st);
      _roof(p, x + 5, bot - 17, bot - 11, 2, 7, _blue, t);
      p.r(x + 4, bot - 8, 3, 4, _hollow);
    } else {
      _slab(p, x, bot - 12, 10, 13, _marble);
      p.r(x, bot - 3, 10, 1, _gold.$2);
      _roof(p, x + 4.5, bot - 18, bot - 12, 1, 6, _tile, t);
      p.r(x + 3, bot - 9, 4, 4, _gold.$2);
      p.r(x + 4, bot - 8, 2, 2, _glass);
    }
  }

  if (!back) {
    // Başlıktan sağa çıkan kanat mili.
    final x = kWindmillSideX[lv - 1];
    px.r(23, hubY - 1, x - 23, 3, _bark.$2);
    px.r(23, hubY - 1, x - 23, 1, _bark.$1);
    px.r(23, hubY + 1, x - 23, 1, _bark.$4);
  } else {
    // Kuyruk kirişi: başlığı rüzgâra çeviren kol, arkada aşağı iner.
    if (lv == 4) annex(px, 3, 60);
    if (lv == 5) {
      annex(px, 3, 60);
      annex(px, 34, 60);
    }
  }

  final (int, int, int, int) win;
  switch (lv) {
    case 1:
      _millTower(px, 28, 60, 5, 8, const (
        Color(0xFFFFF6E0),
        Color(0xFFF0E2C4),
        Color(0xFFD8C6A0),
        Color(0xFFB09A74)
      ));
      _slab(px, 15, 56, 16, 5, st);
      win = (21, 44, 4, 5);
      _slopeOr(px, back, 22.5, 20, 27, 2, 7, _tile, t);
    case 2:
      _millTower(px, 27, 60, 6, 9, _cream);
      _bricks(px, 13, 49, 20, 12, st);
      win = (21, 34, 4, 5);
      _millBalcony(px, t, 47, 12, _pale);
      _slopeOr(px, back, 22.5, 17, 27, 2, 8, _shingle, t);
    case 3:
      _millTower(px, 26, 60, 7, 11, _barn, band: 5);
      _bricks(px, 11, 54, 24, 7, st);
      win = (20, 33, 6, 6);
      _millBalcony(px, t, 46, 14, _cream);
      _slopeOr(px, back, 22.5, 14, 26, 2, 9.5, _tin, t);
      _sack(px, back ? 5 : 37, 60, 7, 8);
    case 4:
      _millTower(px, 26, 60, 8, 12, _cream, band: 0);
      _bricks(px, 11, 48, 24, 13, st);
      win = (20, 32, 6, 7);
      _millBalcony(px, t, 46, 14, _oak);
      _round(px, 23, 25, 10, 13, _blue, to: 25);
      px.r(13, 26, 20, 1, _gold.$2);
      px.r(13, 26, 10, 1, _gold.$1);
      px.r(22, 9, 2, 3, _gold.$2);
      _snowCap(px, t, 19, 13, 8);
      _sack(px, back ? 34 : 37, 60, 7, 8);
    default:
      _millTower(px, 26, 60, 8, 12, _marble, band: 0);
      px.r(11, 58, 24, 3, st.$2);
      px.r(11, 58, 24, 1, _gold.$2);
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
  if (back) {
    // Kuyruk kirişi ve çıkrığı; pencere yanında kalır.
    px.line(27, hubY + 5, 32, 45, _oak.$1);
    px.line(28, hubY + 5, 33, 45, _oak.$4);
    if (lv == 1) px.line(32, 45, 35, 58, _oak.$2);
    // Başlıkta havalandırma kapağı.
    px.r(20, hubY - 1, 5, 4, lv >= 4 ? _gold.$2 : _oak.$2);
    px.r(21, hubY, 3, 2, _hollow);
    _logs(px, t, 16, 60, lv == 1 ? 3 : 4, 2);
  } else {
    // Kapı sağ yüzde: kasası ve basamağı görünür.
    final dx = const [30, 31, 33, 34, 34][lv - 1];
    final m = const [_oak, _oak, _cream, _blue, _rose][lv - 1];
    px.r(dx, 52, 2, 9, m.$2);
    px.r(dx + 1, 52, 1, 9, m.$4);
    px.r(dx, 60, 4, 1, st.$1);
  }
  final x = back ? wx - 3 : wx;
  _window(px, x, wy, ww, wh, frame);
  if (lv <= 3) {
    _tuft(px, t, back ? 35 : 7, 60, alt: back);
  }
  px.outline(_k);
  _litWindow(px, t, x, wy, ww, wh, frame);
  if (!back && lv >= 4) {
    // Soldaki ambar yanda öne gelir (4. seviyede sağdaki arkada kalır).
    final p = GPx.size(46, 62, t.soft);
    if (lv == 5) {
      annex(p, 17, 60);
    } else {
      _logs(p, t, 14, 60, 4, 2);
    }
    p.outline(_k);
    px.blit(p, 0, 0);
    if (lv == 5 && t.dark) px.lit(21, 52, 2, 2, _glowHi);
  }
  if (lv == 5 && back && t.dark) {
    px.lit(7, 52, 2, 2, _glowHi);
    px.lit(38, 52, 2, 2, _glowHi);
  }
  return px.c;
}

/// Değirmen başlığı: arkada önle aynı külah, yanda mahyası uzun yamaç.
void _slopeOr(GPx px, bool back, double cx, int top, int bot, double a,
        double b, _M m, GardenTime t) =>
    _roof(px, cx, top, bot, back ? a : b * .62, b, m, t);

/// Kenardan görülen kanatların [frame]. karesi: 7 × 2(r + 2), göbek ortada.
/// Kollar düzlem içinde döndükçe boyları uzayıp kısalır.
PixelCanvas paintWindmillSailsEdge(int level, int frame, GardenTime t) {
  final lv = level.clamp(1, kLookMaxLevel);
  final r = kWindmillHubs[lv - 1].r;
  final n = 2 * (r + 2), c = n / 2;
  final px = GPx.size(7, n, t.soft);
  final a = (frame % kSailFrames) / kSailFrames * pi / 2;
  final (_M cloth, _M arm) = switch (lv) {
    1 || 2 => (_cream, _oak),
    3 => (_cream, _bark),
    4 => (_blue, _pale),
    _ => (_rose, _gold),
  };
  // Uzaktaki kollar önce, izleyiciye yakın olanlar üste.
  final arms = [for (var q = 0; q < 4; q++) a + q * pi / 2]
    ..sort((p, q) => cos(p).compareTo(cos(q)));
  for (final g in arms) {
    final near = cos(g) > 0;
    for (var u = 0.0; u < r; u += .5) {
      final y = (c + sin(g) * u).floor();
      px.p(2, y, near ? arm.$2 : arm.$4);
      if (u > 3.5) {
        final rib = ((u - 3.5) % 3.6) < .9;
        px.p(3, y, rib ? cloth.$4 : (near ? cloth.$1 : cloth.$3));
        // Bezin düzleme dik düşen eni.
        final e = (c + sin(g) * u + cos(g) * 4).floor();
        for (var v = min(y, e); v <= max(y, e); v++) {
          if (px.c.pixel(3, v).a == 0) px.p(3, v, cloth.$3);
        }
      }
    }
  }
  px.outline(_k);
  px.r(1, c.floor() - 2, 5, 5, _k);
  px.r(2, c.floor() - 1, 3, 3, lv >= 4 ? _gold.$2 : _oak.$2);
  px.p(2, c.floor() - 1, lv >= 4 ? _gold.$1 : _oak.$1);
  return px.c;
}

/// Arkadan kanatlar: [frame]. karenin aynası, yapının ([paintWorksSide])
/// örttüğü yerler boş. Yapının kutusu boyutundadır.
PixelCanvas paintWindmillSailsBehind(int level, int frame, GardenTime t) {
  final lv = level.clamp(1, kLookMaxLevel);
  final body = _millTurned(lv, true, t);
  final sails = paintWindmillSails(lv, frame, t);
  final ox = kWindmillBackX - sails.width ~/ 2;
  final oy = kWindmillHubs[lv - 1].y - sails.height ~/ 2;
  final out = PixelCanvas(body.width, body.height);
  for (var y = 0; y < sails.height; y++) {
    for (var x = 0; x < sails.width; x++) {
      final p = sails.pixel(sails.width - 1 - x, y);
      final bx = x + ox, by = y + oy;
      if (p.a == 0 || bx < 0 || by < 0) continue;
      if (bx >= out.width || by >= out.height) continue;
      if (body.pixel(bx, by).a > 0) continue;
      out.fillRect(Rect.fromLTWH(bx.toDouble(), by.toDouble(), 1, 1), p);
    }
  }
  return out;
}
