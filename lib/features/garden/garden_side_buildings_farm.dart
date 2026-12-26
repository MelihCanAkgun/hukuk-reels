part of 'garden_look_art_farm.dart';

// Kümes, ambar ve taş fırının yan (1) ve arka (2) görünümleri. Yanda yapının
// önü sağa bakar: öndeki sağ yanda duran ekler (folluk, silo, tezgâh) yapının
// ardında kalır, soldakiler öne geçer. Arkada sağ ve sol yer değiştirir.

/// [dir] 1 ya da 2; bu dosyanın türü değilse null.
PixelCanvas? paintFarmSide(String kind, int dir, int level, GardenTime t) {
  final lv = level.clamp(1, kLookMaxLevel);
  final back = dir == 2;
  return switch (kind) {
    'chickenCoop' => back ? _coopBack(lv, t) : _coopSide(lv, t),
    'barn' => back ? _barnBack(lv, t) : _barnSide(lv, t),
    'stoneOven' => back ? _ovenBack(lv, t) : _ovenSide(lv, t),
    _ => null,
  };
}

/// Taş fırının bacası (x, y) yan ve arkada; duman buradan çıkar.
const kOvenChimneySide = [(15, 11), (14, 8), (13, 3), (13, 1), (14, 0)];
const kOvenChimneyBack = [(18, 11), (20, 8), (21, 3), (22, 1), (21, 0)];

/// Yandan ocak ağzı: alevin göründüğü sağ kenar (x, taban y).
const kOvenMouthSide = [(24, 30), (24, 29), (24, 29), (24, 29), (25, 28)];

typedef _Roof4 = (Color hi, Color md, Color dk, Color edge);

const _Roof4 _rShingle = (_shingleHi, _shingle, _shingleDk, _shingleEdge);
const _Roof4 _rTile = (_tileHi, _tile, _tileDk, _tileEdge);
const _Roof4 _rSlate = (_slateHi, _slate, _slateDk, _slateEdge);
const _pit = Color(0xFF24160E);

/// Yandan çatı: mahya boydan boya, izleyiciye tek yamaç bakar. [mid]
/// verilirse kırık çatının büküm çizgisi oradadır.
void _slopeRoof(
    GPx px, int x0, int x1, int top, int bot, _Roof4 c, GardenTime t,
    {int inset = 1, int? mid}) {
  final (hi, md, dk, edge) = c;
  for (var y = top; y <= bot; y++) {
    final f = (y - top) / max(1, bot - top);
    final a = x0 + ((1 - f) * inset).round();
    final b = x1 - ((1 - f) * inset).round();
    final low = (bot - y).isEven;
    for (var x = a; x <= b; x++) {
      var col = low ? dk : md;
      if (!low && (x + y) % 4 == 0) col = dk;
      if (!low && col == md && (y - top) < (bot - top) * .55) col = hi;
      if (y == mid || x == a || x == b || y == bot || y == top) col = edge;
      if (y == top + 1 && x > a && x < b) col = hi;
      if (t.winter && y <= bot - 3 + (x ~/ 3) % 2) {
        col = x > a + (b - a) * .7 ? _snowSh : (y <= top + 2 ? _white : _snow);
      }
      px.p(x, y, col);
    }
  }
}

/// Yandan görülen tavuk rampası: ([x], [y]) kapı eşiği, sağa iner.
void _rampRight(GPx px, int x, int y, int bot, Color md, Color hi,
    {double slope = 1.1}) {
  for (var yy = y; yy <= bot; yy++) {
    final rx = x + ((yy - y) * slope).round();
    px.r(rx, yy, 3, 1, (yy - y).isEven ? hi : md);
    px.p(rx, yy, _woodDp);
  }
}

/// İstifli odun: kesit yüzleri izleyiciye bakar.
void _logStack(GPx px, GardenTime t, int x, int bot, int w, int rows) {
  for (var r = 0; r < rows; r++) {
    for (var i = 0; i < w - r * 2 - 2; i += 3) {
      final lx = x + r + i, y = bot - 2 - r * 3;
      px.r(lx, y, 3, 3, _bark);
      px.r(lx, y, 2, 2, _woodLt);
      px.p(lx, y, _woodHi);
      px.p(lx + 2, y + 2, _barkDk);
    }
  }
  if (t.winter) _snowCap(px, x + rows - 1, bot - rows * 3, w - rows * 2);
}

void _bale(GPx px, GardenTime t, int x, int bot) {
  px.r(x, bot - 4, 7, 5, _straw);
  px.r(x, bot - 4, 7, 1, _strawHi);
  px.r(x, bot, 7, 1, _strawDk);
  px.r(x + 2, bot - 4, 1, 5, _woodDk);
  px.r(x + 5, bot - 4, 1, 5, _woodDk);
  if (t.winter) _snowCap(px, x, bot - 5, 7);
}

// ── Kümes ──

PixelCanvas _coopSide(int lv, GardenTime t) {
  final px = GPx.size(44, 44, t.soft);
  void legs(int a, int b) {
    for (final x in [a, b]) {
      px.r(x, 36, 2, 7, _woodDk);
      px.r(x, 36, 1, 7, _woodLt);
    }
  }

  switch (lv) {
    case 1:
      legs(10, 25);
      _strawTuft(px, 12, 41, 12);
      _plankWall(px, 8, 22, 21, 14, _woodLt, _wood, _woodDk, _barkDk, step: 3);
      // Yatay takviye kalası, yama ve havalandırma yarığı.
      px.r(9, 33, 19, 1, _woodHi);
      px.r(12, 25, 8, 3, _woodDp);
      px.r(13, 26, 6, 1, _pit);
      px.r(22, 28, 5, 3, _barkLt);
      px.p(22, 28, _tinHi);
      px.p(26, 30, _tinHi);
      // Kapı sağ yüzde: yalnız kasası ve inen rampa görünür.
      px.r(28, 27, 2, 9, _woodDp);
      _rampRight(px, 29, 35, 42, _wood, _woodHi);
      // Oluklu teneke çatı.
      for (var y = 14; y <= 22; y++) {
        for (var x = 5; x <= 32; x++) {
          var c = x.isEven ? _tin : _tinDk;
          if (x.isEven && y < 18) c = _tinHi;
          if (y == 22 || y == 14) c = _tinDp;
          if (t.winter && y <= 18 + (x ~/ 3) % 2) {
            c = x > 24 ? _snowSh : (y <= 15 ? _white : _snow);
          }
          px.p(x, y, c);
        }
      }
      px.outline(_k);
    case 2:
      legs(9, 27);
      _strawTuft(px, 12, 41, 14);
      _plankWall(px, 7, 21, 24, 15, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(7, 21, 2, 15, _cream);
      px.r(7, 21, 1, 15, _creamHi);
      px.r(29, 21, 2, 15, _creamMid);
      px.r(7, 35, 24, 1, _cream);
      _drawWindow(px, 12, 25, 6, 6);
      _drawWindow(px, 20, 25, 6, 6);
      px.r(30, 26, 2, 10, _cream);
      _rampRight(px, 31, 35, 42, _woodLt, _woodHi);
      _slopeRoof(px, 4, 34, 10, 21, _rShingle, t);
      px.r(4, 21, 31, 1, _creamHi);
      px.outline(_k);
      _litWindow(px, 12, 25, 6, 6, t);
      _litWindow(px, 20, 25, 6, 6, t);
      if (t.dark) px.c.glow(19, 28, 8, 5, _glowWarm, .3, steps: 2);
    case 3:
      // Avlu yapının ardında: çiti sağdan taşar.
      px.r(26, 28, 14, 1, _woodLt);
      px.r(26, 33, 14, 1, _wood);
      for (var x = 28; x < 40; x += 3) {
        px.r(x, 27, 1, 11, _woodHi);
      }
      px.r(39, 26, 2, 13, _wood);
      px.r(39, 26, 1, 13, _woodHi);
      legs(5, 24);
      _strawTuft(px, 8, 41, 15);
      _plankWall(px, 3, 19, 25, 17, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(3, 19, 2, 17, _cream);
      px.r(26, 19, 2, 17, _creamMid);
      px.r(3, 35, 25, 1, _cream);
      _drawWindow(px, 12, 22, 7, 6);
      // Yemlik oluğu duvarda asılı.
      px.r(9, 31, 13, 2, _can);
      px.r(9, 31, 13, 1, _strawHi);
      px.r(27, 25, 2, 11, _cream);
      _rampRight(px, 28, 35, 42, _woodLt, _woodHi);
      _slopeRoof(px, 1, 31, 8, 19, _rTile, t);
      px.r(1, 19, 31, 1, _creamHi);
      if (t.winter) _snowCap(px, 32, 27, 7);
      px.outline(_k);
      _litWindow(px, 12, 22, 7, 6, t);
      if (t.dark) px.c.glow(15.5, 25, 6, 5, _glowWarm, .32, steps: 2);
    case 4:
      // Rüzgâr gülü yandan kısalır.
      px.r(17, 1, 1, 8, _iron);
      px.p(17, 1, _goldHi);
      px.r(14, 3, 7, 1, _ironHi);
      px.r(20, 2, 1, 3, _iron);
      _stonePlinth(px, 2, 40, 31, 3, t, step: 6);
      px.r(3, 30, 29, 10, _woodDk);
      px.r(5, 31, 25, 9, const Color(0xFF2D1D14));
      _strawTuft(px, 6, 38, 23);
      for (var x = 5; x <= 30; x += 4) {
        px.r(x, 30, 1, 10, _woodLt);
      }
      px.r(4, 34, 27, 1, _wood);
      px.r(3, 17, 30, 13, _cream);
      px.r(3, 17, 2, 13, _barn);
      px.r(31, 17, 2, 13, _barnDk);
      px.r(3, 29, 30, 2, _barn);
      px.r(3, 29, 30, 1, _barnHi);
      _drawWindow(px, 8, 19, 6, 6, frame: _barnDk);
      _drawWindow(px, 21, 19, 6, 6, frame: _barnDk);
      _flowerBox(px, 7, 26, 8, t);
      _flowerBox(px, 20, 26, 8, t);
      px.r(32, 21, 2, 9, _woodDk);
      _rampRight(px, 33, 30, 42, _wood, _woodHi, slope: .58);
      _slopeRoof(px, 1, 35, 8, 17, _rSlate, t);
      px.r(1, 17, 35, 1, _creamHi);
      px.outline(_k);
      _litWindow(px, 8, 19, 6, 6, t, frame: _barnDk);
      _litWindow(px, 21, 19, 6, 6, t, frame: _barnDk);
      if (t.dark) px.c.glow(17.5, 22, 12, 5.5, _glowWarm, .32, steps: 2);
    default:
      _roosterVane(px, 18, 8);
      _stonePlinth(px, 1, 40, 33, 3, t, step: 6);
      px.r(2, 30, 31, 10, _marbleMd);
      px.r(2, 30, 2, 10, _marbleHi);
      px.r(31, 30, 2, 10, _marbleDk);
      px.r(5, 31, 25, 9, const Color(0xFF342218));
      _strawTuft(px, 6, 38, 23);
      for (var x = 6; x <= 29; x += 3) {
        px.r(x, 31, 1, 9, _cream);
      }
      px.r(5, 34, 25, 1, _gold);
      px.r(2, 16, 31, 14, _cream);
      px.r(2, 16, 2, 14, _creamHi);
      px.r(31, 16, 2, 14, _creamDk);
      px.r(2, 29, 31, 2, _gold);
      px.r(2, 29, 16, 1, _goldHi);
      _drawWindow(px, 12, 19, 11, 6, frame: _goldDk);
      _flowerBox(px, 11, 26, 13, t);
      px.r(32, 20, 2, 10, _goldDk);
      _rampRight(px, 33, 30, 42, _woodLt, _woodHi, slope: .58);
      _slopeRoof(px, 1, 35, 8, 17, _rTile, t);
      px.r(1, 17, 35, 1, _goldHi);
      px.r(3, 8, 31, 1, _gold);
      px.outline(_k);
      _litWindow(px, 12, 19, 11, 6, t, frame: _goldDk);
      for (var i = 0; i < 8; i++) {
        final x = 4 + i * 4, y = 18 + (i.isOdd ? 1 : 0);
        if (t.dark) {
          _fairyLight(px, x, y, t, rose: i.isOdd, halo: true);
        } else {
          px.p(x, y, i.isOdd ? _rose : _gold);
        }
      }
      if (t.dark) px.c.glow(17.5, 22, 9, 5.5, _glowWarm, .34, steps: 2);
  }
  return px.c;
}

PixelCanvas _coopBack(int lv, GardenTime t) {
  final px = GPx.size(44, 44, t.soft);

  /// Ayaklar, tahta duvar ve solda folluk: ilk üç seviye.
  void body(int x, int y, int w, _Roof4 m, {required bool trim}) {
    for (final lx in [x + 2, x + w - 4]) {
      px.r(lx, 36, 2, 7, trim ? _woodDk : _bark);
      px.r(lx, 36, 1, 7, trim ? _woodLt : _wood);
    }
    _strawTuft(px, x + 5, 41, w - 10);
    _plankWall(px, x, y, w, 36 - y, m.$1, m.$2, m.$3, m.$4, step: trim ? 4 : 3);
    if (!trim) return;
    px.r(x, y, 2, 36 - y, _cream);
    px.r(x, y, 1, 36 - y, _creamHi);
    px.r(x + w - 2, y, 2, 36 - y, _creamMid);
    px.r(x, 35, w, 1, _cream);
  }

  const red = (_barnHi, _barn, _barnDk, _barnDp);
  switch (lv) {
    case 1:
      px.r(7, 29, 6, 6, _wood);
      px.r(7, 29, 1, 6, _woodHi);
      px.r(6, 28, 7, 1, _barkLt);
      px.r(8, 32, 4, 1, _woodDk);
      body(13, 22, 22, const (_woodLt, _wood, _woodDk, _barkDk), trim: false);
      // Çapraz takviye ve iki yama.
      px.r(14, 24, 20, 1, _woodHi);
      px.r(14, 33, 20, 1, _woodHi);
      px.line(15, 32, 32, 25, _woodLt);
      px.r(17, 26, 5, 3, _barkLt);
      px.p(17, 26, _tinHi);
      px.p(21, 28, _tinHi);
      for (var y = 15; y <= 22; y++) {
        final f = (y - 15) / 7;
        for (var x = (20 - 9 * f).round(); x <= (27 + 9 * f).round(); x++) {
          var c = x.isEven ? _tin : _tinDk;
          if (x < 21 && x.isEven) c = _tinHi;
          if (y == 22) c = _tinDp;
          if (t.winter && y <= 18 + (x ~/ 3) % 2) {
            c = x > 27 ? _snowSh : (y <= 16 ? _white : _snow);
          }
          px.p(x, y, c);
        }
      }
      if (t.winter) _snowCap(px, 6, 28, 7);
      px.outline(_k);
    case 2:
      px.r(6, 28, 7, 7, _barn);
      px.r(6, 28, 1, 7, _barnHi);
      px.r(5, 27, 8, 2, _cream);
      px.r(5, 27, 6, 1, _creamHi);
      body(13, 21, 24, red, trim: true);
      // Yumurta toplama kapağı.
      px.r(18, 25, 14, 8, _cream);
      px.r(19, 26, 12, 6, _barnDk);
      px.line(19, 26, 30, 31, _creamMid);
      px.r(24, 32, 2, 1, _iron);
      _gableRoof(px, 24.5, 10, 21, 1.2, 14.5, _shingleHi, _shingle, _shingleDk,
          _shingleEdge, t);
      px.r(10, 21, 30, 1, _creamHi);
      if (t.winter) _snowCap(px, 5, 27, 8);
      px.outline(_k);
    case 3:
      px.r(3, 41, 15, 1, _woodDk);
      _strawTuft(px, 4, 40, 13);
      px.r(3, 31, 15, 1, _woodLt);
      px.r(3, 36, 15, 1, _wood);
      for (var x = 5; x < 18; x += 3) {
        px.r(x, 30, 1, 12, _woodHi);
      }
      px.r(2, 29, 2, 13, _wood);
      px.r(2, 29, 1, 13, _woodHi);
      body(17, 19, 24, red, trim: true);
      _drawWindow(px, 26, 22, 7, 6);
      // Duvara dayalı süpürge ve su kovası.
      px.line(37, 24, 35, 36, _woodHi);
      px.r(33, 36, 4, 5, _straw);
      px.r(33, 40, 4, 1, _strawDk);
      px.r(22, 38, 5, 4, _can);
      px.r(22, 38, 5, 1, _glassHi);
      _gableRoof(
          px, 29.5, 8, 19, 1.2, 14.0, _tileHi, _tile, _tileDk, _tileEdge, t);
      px.r(15, 19, 28, 1, _creamHi);
      if (t.winter) _snowCap(px, 2, 29, 14);
      px.outline(_k);
      _litWindow(px, 26, 22, 7, 6, t);
      if (t.dark) px.c.glow(29.5, 25, 6, 5, _glowWarm, .3, steps: 2);
    case 4:
      px.r(22, 1, 1, 8, _iron);
      px.p(22, 1, _goldHi);
      px.r(17, 3, 11, 1, _ironHi);
      px.r(17, 2, 1, 3, _iron);
      px.p(27, 2, _ironDk);
      px.p(27, 4, _ironDk);
      _stonePlinth(px, 4, 40, 38, 3, t, step: 6);
      px.r(5, 30, 36, 10, _woodDk);
      // Avlunun arkası kapalı tahta; önünde istif odun.
      _plankWall(px, 6, 31, 34, 9, _woodLt, _wood, _woodDk, _woodDp, step: 4);
      _logStack(px, t, 9, 41, 17, 2);
      px.r(2, 23, 4, 7, _barn);
      px.r(2, 23, 1, 7, _barnHi);
      px.r(2, 22, 4, 1, _slateHi);
      px.r(6, 17, 34, 13, _cream);
      px.r(6, 17, 2, 13, _barn);
      px.r(38, 17, 2, 13, _barnDk);
      px.r(6, 29, 34, 2, _barn);
      px.r(6, 29, 34, 1, _barnHi);
      for (final y in const [21, 25]) {
        px.r(8, y, 30, 1, _creamMid);
      }
      _drawWindow(px, 19, 20, 8, 6, frame: _barnDk);
      _gableRoof(
          px, 23, 8, 17, 1.5, 19, _slateHi, _slate, _slateDk, _slateEdge, t);
      px.r(4, 17, 38, 1, _creamHi);
      px.outline(_k);
      _litWindow(px, 19, 20, 8, 6, t, frame: _barnDk);
      if (t.dark) px.c.glow(23, 23, 7, 5.5, _glowWarm, .32, steps: 2);
    default:
      _roosterVane(px, 21, 8);
      _stonePlinth(px, 3, 40, 40, 3, t, step: 6);
      px.r(4, 30, 38, 10, _marbleMd);
      px.r(4, 30, 2, 10, _marbleHi);
      px.r(40, 30, 2, 10, _marbleDk);
      // Mermer arka duvarda iki kemerli havalandırma.
      for (final x in const [11, 28]) {
        px.r(x, 33, 7, 7, _goldDk);
        px.r(x + 1, 32, 5, 1, _gold);
        px.r(x + 1, 33, 5, 7, const Color(0xFF342218));
        px.r(x + 3, 33, 1, 7, _gold);
      }
      px.r(2, 23, 3, 7, _cream);
      px.r(2, 22, 3, 1, _tileHi);
      px.r(5, 16, 36, 14, _cream);
      px.r(5, 16, 2, 14, _creamHi);
      px.r(39, 16, 2, 14, _creamDk);
      px.r(5, 29, 36, 2, _gold);
      px.r(5, 29, 18, 1, _goldHi);
      // Sarmaşık gül kafesi.
      final (lfDk, lf, lfHi, flA, flB) = _flora(t);
      for (var x = 12; x <= 33; x += 4) {
        px.r(x, 20, 1, 9, _goldDk);
      }
      px.r(11, 21, 24, 1, _goldDk);
      px.r(11, 25, 24, 1, _goldDk);
      for (final (x, y, w) in const [
        (11, 26, 6), (13, 23, 5), (17, 21, 6), (22, 24, 5), (26, 21, 6), //
        (29, 25, 6)
      ]) {
        px.r(x, y, w, 2, lfDk);
        px.r(x, y, w - 1, 1, lf);
        px.p(x, y, lfHi);
        px.p(x + 2, y, flA);
        px.p(x + 4, y + 1, flB);
      }
      _gableRoof(
          px, 23, 8, 17, 1.5, 19.5, _tileHi, _tile, _tileDk, _tileEdge, t);
      px.r(4, 17, 38, 1, _goldHi);
      px.r(20, 8, 5, 1, _goldHi);
      px.outline(_k);
      for (var i = 0; i < 9; i++) {
        final x = 7 + i * 4, y = 18 + (i.isOdd ? 1 : 0);
        if (t.dark) {
          _fairyLight(px, x, y, t, rose: i.isOdd, halo: true);
        } else {
          px.p(x, y, i.isOdd ? _rose : _gold);
        }
      }
  }
  return px.c;
}

// ── Ambar ──

PixelCanvas _barnSide(int lv, GardenTime t) {
  final px = GPx.size(58, 60, t.soft);

  /// Ön yüz sağda: mahyadan çıkan vinç kirişi, aralık kapı kanadı.
  void frontEdge(int x, int beamY, int doorY, Color trim, Color hinge) {
    px.r(x - 4, beamY, 8, 2, _woodDk);
    px.r(x - 4, beamY, 8, 1, _woodLt);
    px.r(x + 2, beamY + 2, 1, 6, _straw);
    px.r(x + 1, beamY + 8, 3, 1, _ironHi);
    px.p(x + 1, beamY + 9, _ironHi);
    px.r(x, doorY, 3, 56 - doorY, trim);
    px.r(x + 1, doorY + 1, 1, 54 - doorY, lv == 1 ? _agedDk : _barnDk);
    px.p(x, doorY + 3, hinge);
    px.p(x, 53, hinge);
  }

  final wins = <(int, int)>[];
  final frame = lv == 5 ? _goldDk : _cream;
  switch (lv) {
    case 1:
      _plankWall(px, 8, 31, 38, 25, _agedHi, _aged, _agedDk, _agedDp, step: 4);
      px.r(7, 56, 40, 3, _woodDp);
      px.r(7, 56, 40, 1, _woodDk);
      px.r(10, 43, 35, 1, _agedHi);
      for (final x in const [14, 25, 36]) {
        px.r(x, 36, 5, 4, _agedDp);
        px.r(x + 1, 37, 3, 2, _pit);
      }
      frontEdge(46, 25, 42, _wood, _iron);
      _bale(px, t, 14, 58);
      _bale(px, t, 21, 58);
      _bale(px, t, 17, 53);
      _slopeRoof(px, 6, 47, 16, 31, _rShingle, t, mid: 22);
      px.outline(_k);
    case 2:
      _plankWall(px, 6, 28, 43, 28, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(6, 28, 2, 28, _cream);
      px.r(6, 28, 1, 28, _creamHi);
      px.r(47, 28, 2, 28, _creamMid);
      _stonePlinth(px, 5, 56, 45, 3, t, step: 6);
      wins.addAll(const [(12, 40), (25, 40), (38, 40)]);
      frontEdge(49, 22, 40, _cream, _iron);
      _slopeRoof(px, 4, 51, 11, 28, _rShingle, t, mid: 18);
      px.r(4, 28, 48, 1, _creamHi);
    case 3:
      // Silo yapının ardında: kubbesi çatıyı aşar.
      _silo(px, t, 9, 12, 3, 30, domeHi: _tinHi, dome: _tin, domeDk: _tinDk);
      _plankWall(px, 4, 27, 45, 29, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(4, 27, 2, 29, _cream);
      px.r(47, 27, 2, 29, _creamMid);
      _stonePlinth(px, 3, 56, 48, 3, t, step: 6);
      wins.addAll(const [(10, 40), (20, 40), (30, 40), (40, 40)]);
      frontEdge(49, 21, 39, _cream, _iron);
      _slopeRoof(px, 2, 51, 12, 27, _rSlate, t, mid: 18);
      px.r(2, 27, 50, 1, _creamHi);
    case 4:
      _silo(px, t, 34, 11, 3, 30,
          domeHi: _copperHi, dome: _copper, domeDk: _copperDk);
      _stoneWall(px, 4, 41, 45, 15, t);
      _plankWall(px, 4, 27, 45, 14, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(4, 27, 2, 14, _cream);
      px.r(47, 27, 2, 14, _creamMid);
      px.r(4, 40, 45, 1, _stone(t).$1);
      _stonePlinth(px, 3, 56, 48, 3, t, step: 6);
      wins.addAll(const [(24, 31), (38, 31), (24, 45), (38, 45)]);
      frontEdge(49, 21, 40, _cream, _iron);
      _slopeRoof(px, 2, 51, 12, 27, _rSlate, t, mid: 18);
      px.r(2, 27, 50, 1, _creamHi);
      _cupola(px, t, 25, 3, 13);
    default:
      _silo(px, t, 38, 9, 3, 30,
          domeHi: _tileHi, dome: _tile, domeDk: _tileDk, goldTrim: true);
      px.r(4, 41, 45, 15, _marble);
      px.r(4, 41, 2, 15, _marbleHi);
      px.r(47, 41, 2, 15, _marbleDk);
      for (var y = 44; y < 56; y += 3) {
        px.r(5, y, 43, 1, _marbleMd);
      }
      _plankWall(px, 4, 26, 45, 15, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(4, 26, 2, 15, _creamHi);
      px.r(47, 26, 2, 15, _cream);
      px.r(4, 40, 45, 1, _gold);
      px.r(4, 40, 22, 1, _goldHi);
      _stonePlinth(px, 3, 56, 48, 3, t, step: 6);
      wins.addAll(const [(22, 32), (31, 32), (40, 32), (26, 45), (38, 45)]);
      frontEdge(49, 20, 40, _creamHi, _gold);
      _slopeRoof(px, 2, 51, 11, 26, _rTile, t, mid: 17);
      px.r(2, 26, 50, 1, _goldHi);
      px.r(4, 11, 46, 1, _gold);
      // Saçakta bayraklar.
      for (var i = 0; i < 11; i++) {
        final c = _buntingCols[i % _buntingCols.length];
        px.r(5 + i * 4, 27 + i % 2, 3, 1, c);
        px.p(6 + i * 4, 28 + i % 2, c);
      }
      _cupola(px, t, 25, 2, 12, goldTop: true);
  }
  for (final (x, y) in wins) {
    _drawWindow(px, x, y, 6, 6, frame: frame);
  }
  if (lv > 1) px.outline(_k);
  for (final (x, y) in wins) {
    _litWindow(px, x, y, 6, 6, t, frame: frame);
    if (t.dark) px.c.glow(x + 3, y + 3, 5.5, 5, _glowWarm, .28, steps: 2);
  }
  // Soldaki silo artık önde durur.
  if (lv >= 4) {
    final front = GPx.size(58, 60, t.soft);
    if (lv == 4) {
      _silo(front, t, 8, 11, 13, 57,
          domeHi: _copperHi, dome: _copper, domeDk: _copperDk);
    } else {
      _silo(front, t, 9, 9, 13, 57,
          domeHi: _tileHi, dome: _tile, domeDk: _tileDk, goldTrim: true);
    }
    front.outline(_k);
    px.blit(front, 0, 0);
    if (t.dark) {
      px.lit(24, lv == 4 ? 10 : 9, 3, 2, _glowHi);
      px.c.glow(25, 10, 6, 5, _glowWarm, .34, steps: 2);
    }
  }
  if (lv == 2) {
    // Yan duvarda alet askısı: tırmık ve dirgen.
    px.line(20, 41, 20, 54, _woodHi);
    px.r(18, 40, 5, 1, _ironHi);
    px.line(33, 41, 33, 54, _woodHi);
    px.r(32, 38, 1, 3, _ironHi);
    px.r(34, 38, 1, 3, _ironHi);
  }
  if (lv == 5) {
    for (var i = 0; i < 8; i++) {
      _fairyLight(px, 21 + i * 4, 40, t, rose: i.isOdd);
    }
  }
  return px.c;
}

PixelCanvas _barnBack(int lv, GardenTime t) {
  final px = GPx.size(58, 60, t.soft);

  /// Ön çizimdeki kalkan duvarının aynısı, samanlık kapısı olmadan.
  void gable(
      double cx, int top, int knee, int bot, double k, Color a, Color b) {
    for (var y = top; y <= bot; y++) {
      final half = y <= knee ? 2.5 + (y - top) * 2.3 : 14 + (y - knee) * k;
      final x0 = (cx - half).round(), x1 = (cx + half).round();
      px.r(x0, y, x1 - x0 + 1, 1, _barn);
      px.p(x0, y, a);
      px.p(x1, y, b);
    }
    // Tepede havalandırma panjuru.
    final x = cx.round() - 3;
    px.r(x, top + 4, 7, 6, a);
    px.r(x + 1, top + 5, 5, 4, _barnDp);
    px.r(x + 1, top + 6, 5, 1, _barnHi);
    px.r(x + 1, top + 8, 5, 1, _barnHi);
  }

  /// Duvarda çapraz kuşaklar.
  void brace(int x, int y, int w, int h, Color c) {
    px.r(x, y, w, 1, c);
    px.r(x, y + h - 1, w, 1, c);
    px.line(x, y, x + w - 1, y + h - 1, c);
    px.line(x + w - 1, y, x, y + h - 1, c);
  }

  final wins = <(int, int)>[];
  final frame = lv == 5 ? _goldDk : _cream;
  switch (lv) {
    case 1:
      _plankWall(px, 12, 31, 35, 25, _agedHi, _aged, _agedDk, _agedDp, step: 4);
      px.r(11, 56, 37, 3, _woodDp);
      px.r(11, 56, 37, 1, _woodDk);
      px.r(13, 42, 33, 1, _agedHi);
      px.r(26, 34, 7, 5, _agedDp);
      px.r(27, 35, 5, 1, _pit);
      px.r(27, 37, 5, 1, _pit);
      // Yamalı tahtalar ve odun istifi.
      px.r(17, 45, 7, 3, _wood);
      px.p(17, 45, _ironHi);
      px.p(23, 47, _ironHi);
      _logStack(px, t, 28, 58, 18, 3);
      _bale(px, t, 6, 57);
      _gambrelRoof(px, 29, 16, 22, 31, 12.8, 19.2, _shingleHi, _shingle,
          _shingleDk, _shingleEdge, t);
    case 2:
      _plankWall(px, 8, 28, 42, 28, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(8, 28, 2, 28, _cream);
      px.r(8, 28, 1, 28, _creamHi);
      px.r(48, 28, 2, 28, _creamMid);
      _stonePlinth(px, 7, 56, 44, 3, t, step: 6);
      wins.add((26, 33));
      _logStack(px, t, 13, 57, 18, 3);
      _bale(px, t, 38, 57);
      _gambrelRoof(px, 28.5, 11, 18, 28, 15, 22.5, _shingleHi, _shingle,
          _shingleDk, _shingleEdge, t);
      gable(28.5, 16, 21, 28, .85, _creamHi, _creamMid);
      px.r(6, 28, 46, 1, _creamHi);
    case 3:
      _silo(px, t, 3, 12, 8, 56, domeHi: _tinHi, dome: _tin, domeDk: _tinDk);
      _plankWall(px, 15, 26, 40, 30, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(15, 26, 2, 30, _cream);
      px.r(53, 26, 2, 30, _creamMid);
      _stonePlinth(px, 3, 56, 53, 3, t, step: 6);
      brace(18, 43, 16, 13, _creamMid);
      brace(36, 43, 16, 13, _creamMid);
      wins.addAll(const [(22, 33), (42, 33)]);
      _gambrelRoof(px, 34.5, 9, 17, 26, 14.8, 21.5, _slateHi, _slate, _slateDk,
          _slateEdge, t);
      gable(34.5, 14, 19, 26, .72, _creamHi, _creamMid);
      px.r(13, 26, 44, 1, _creamHi);
    case 4:
      for (final x in const [1, 46]) {
        _silo(px, t, x, 11, 10, 56,
            domeHi: _copperHi, dome: _copper, domeDk: _copperDk);
      }
      _stoneWall(px, 11, 41, 36, 15, t);
      _plankWall(px, 11, 26, 36, 15, _barnHi, _barn, _barnDk, _barnDp, step: 4);
      px.r(11, 26, 2, 15, _cream);
      px.r(45, 26, 2, 15, _creamMid);
      px.r(11, 40, 36, 1, _stone(t).$1);
      _stonePlinth(px, 1, 56, 56, 3, t, step: 6);
      wins.addAll(const [(17, 31), (35, 31), (26, 31)]);
      _logStack(px, t, 20, 57, 20, 3);
      _gambrelRoof(px, 28.5, 11, 18, 26, 13.5, 20, _slateHi, _slate, _slateDk,
          _slateEdge, t);
      gable(28.5, 15, 20, 26, .65, _creamHi, _creamMid);
      px.r(9, 26, 40, 1, _creamHi);
      _cupola(px, t, 29, 2, 11);
    default:
      for (final x in const [2, 47]) {
        _silo(px, t, x, 11, 8, 56,
            domeHi: _tileHi, dome: _tile, domeDk: _tileDk, goldTrim: true);
      }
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
      wins.addAll(const [(17, 31), (26, 31), (35, 31)]);
      // Mermer duvarda çiçekli gül kafesi.
      final (lfDk, lf, lfHi, flA, flB) = _flora(t);
      for (final x in const [16, 33]) {
        px.r(x, 44, 10, 12, _goldDk);
        px.r(x + 1, 45, 8, 11, _marbleMd);
        for (var i = 0; i < 5; i++) {
          final y = 54 - i * 2, dx = i.isEven ? 1 : 4;
          px.r(x + dx, y, 5, 2, lfDk);
          px.r(x + dx, y, 4, 1, lf);
          px.p(x + dx, y, lfHi);
          px.p(x + dx + 2, y, i.isEven ? flA : flB);
        }
      }
      _gambrelRoof(px, 28.5, 10, 17, 25, 14, 20.5, _tileHi, _tile, _tileDk,
          _tileEdge, t);
      gable(28.5, 14, 19, 25, .65, _goldHi, _gold);
      _cupola(px, t, 29, 1, 10, goldTop: true);
  }
  for (final (x, y) in wins) {
    _drawWindow(px, x, y, 6, 6, frame: frame);
  }
  px.outline(_k);
  for (final (x, y) in wins) {
    _litWindow(px, x, y, 6, 6, t, frame: frame);
    if (t.dark) px.c.glow(x + 3, y + 3, 5.5, 5, _glowWarm, .28, steps: 2);
  }
  if (lv >= 4 && t.dark) {
    px.lit(28, lv == 4 ? 9 : 8, 3, 2, _glowHi);
    px.c.glow(29, 9, 6, 5, _glowWarm, .34, steps: 2);
  }
  if (lv == 5) {
    for (var i = 0; i < 9; i++) {
      _fairyLight(px, 13 + i * 4, 40, t, rose: i.isOdd);
    }
  }
  return px.c;
}

// ── Taş fırın ──

/// Baca, sırayla: kil, taş, tuğla, bakır, mermer.
void _ovenChimney(GPx px, int cx, int lv, GardenTime t) {
  final (stHi, stLt, stMd, stDk, _) = _stone(t);
  switch (lv) {
    case 1:
      px.r(cx - 1, 13, 4, 8, _clay);
      px.r(cx - 1, 13, 1, 8, _clayHi);
      px.r(cx + 2, 13, 1, 8, _clayDk);
      px.r(cx - 2, 12, 6, 1, _clayDk);
      if (t.winter) _snowCap(px, cx - 2, 12, 6);
    case 2:
      px.r(cx - 2, 10, 5, 9, stMd);
      px.r(cx - 2, 10, 1, 9, stHi);
      px.r(cx + 2, 10, 1, 9, stDk);
      px.r(cx - 3, 9, 7, 2, stLt);
      if (t.winter) _snowCap(px, cx - 3, 9, 7);
    case 3:
      _brickRect(px, cx - 2, 5, 5, 9);
      px.r(cx - 3, 4, 7, 1, stLt);
      if (t.winter) _snowCap(px, cx - 3, 4, 7);
    case 4:
      px.r(cx - 1, 3, 4, 9, _copper);
      px.r(cx - 1, 3, 2, 9, _copperHi);
      px.r(cx + 2, 3, 1, 9, _copperDk);
      px.r(cx - 2, 2, 6, 2, _copperDk);
      px.r(cx - 2, 2, 3, 1, _copperHi);
      if (t.winter) _snowCap(px, cx - 2, 2, 6);
    default:
      px.r(cx - 3, 8, 6, 7, _marble);
      px.r(cx - 3, 8, 2, 7, _marbleHi);
      px.r(cx + 2, 8, 1, 7, _marbleDk);
      px.r(cx - 4, 8, 8, 1, _gold);
      px.r(cx - 4, 8, 4, 1, _goldHi);
  }
}

/// Kalpli baca şapkasının kenardan görünüşü: ince altın levha.
void _heartEdge(GPx px, int cx) {
  px.r(cx - 1, 1, 3, 5, _gold);
  px.r(cx - 1, 1, 1, 4, _goldHi);
  px.r(cx + 1, 2, 1, 4, _goldDk);
  px.r(cx, 6, 1, 2, _goldDp);
}

PixelCanvas _ovenSide(int lv, GardenTime t) {
  final px = GPx.size(36, 40, t.soft);
  final (stHi, stLt, stMd, stDk, stDp) = _stone(t);
  final cx = kOvenChimneySide[lv - 1].$1;
  final (mx, my) = kOvenMouthSide[lv - 1];

  /// Sağ yüzden taşan ocak kemeri: kalınlığı ve içinin kızıllığı görünür.
  void lip(Color hi, Color md, Color dk) {
    px.r(mx, my - 8, 3, 10, md);
    px.r(mx, my - 8, 1, 10, hi);
    px.p(mx + 2, my - 8, dk);
    px.r(mx + 2, my - 6, 1, 7, _emberDeep);
    px.r(mx - 1, my + 1, 6, 1, hi);
    px.r(mx - 1, my + 2, 6, 1, dk);
  }

  switch (lv) {
    case 1:
      _ovenChimney(px, cx, lv, t);
      _stonePlinth(px, 6, 31, 20, 8, t, step: 5);
      px.r(6, 35, 20, 1, stDk);
      _ovenDome(px, t, 15.5, 19, 31, 9.2, _clayHi, _clay, _clayDk, _clayDp);
      // Kilde çatlak ve el izi.
      px.line(11, 24, 14, 28, _clayDk);
      px.p(12, 27, _clayDp);
      lip(_clayHi, _clay, _clayDp);
    case 2:
      _ovenChimney(px, cx, lv, t);
      _stoneWall(px, 4, 30, 22, 9, t);
      _stonePlinth(px, 3, 38, 24, 1, t, step: 6);
      _ovenDome(px, t, 14.5, 17, 30, 10.2, stHi, stMd, stDk, stDp,
          stoneJoints: true);
      lip(stHi, stMd, stDp);
      // Kürek yan duvara dayalı.
      px.line(9, 18, 11, 31, _woodHi);
      px.line(10, 18, 12, 31, _woodDk);
      px.r(9, 31, 5, 7, _woodLt);
      px.r(9, 31, 1, 7, _woodHi);
      px.r(13, 31, 1, 7, _woodDk);
    case 3:
      // Ekmek rafının ucu yapının ardından görünür.
      px.r(27, 20, 6, 1, _woodLt);
      px.r(32, 20, 1, 15, _woodDk);
      px.r(27, 25, 6, 1, _woodLt);
      _loaf(px, 28, 23);
      _ovenChimney(px, cx, lv, t);
      _stoneWall(px, 3, 30, 23, 9, t);
      _ovenDome(px, t, 14, 18, 30, 10.2, _brickHi, _brick, _brickDk, _brickDp,
          brickJoints: true, snow: false);
      px.r(3, 15, 2, 16, _wood);
      px.r(3, 15, 1, 16, _woodHi);
      lip(stHi, stLt, _brickDp);
      px.r(27, 15, 2, 24, _woodDk);
      px.r(27, 15, 1, 24, _wood);
      _logStack(px, t, 6, 38, 14, 2);
      _slopeRoof(px, 1, 30, 9, 16, _rTile, t, inset: 2);
    case 4:
      // Arkadaki tezgâhın tentesi.
      for (var x = 27; x <= 33; x++) {
        px.r(x, 16, 1, 3, x.isEven ? _barn : _cream);
      }
      px.r(33, 19, 1, 6, _woodDk);
      px.r(27, 25, 7, 10, _wood);
      px.r(27, 25, 7, 2, stHi);
      px.r(33, 27, 1, 8, _woodDk);
      _ovenChimney(px, cx, lv, t);
      for (var y = 11; y <= 19; y++) {
        // Davlumbaz öne, sağa uzanır.
        final f = (y - 11) / 8;
        final x0 = (12 - 8 * f).round(), x1 = (16 + 11 * f).round();
        for (var x = x0; x <= x1; x++) {
          var c = x < 11 ? _copperHi : (x > 18 ? _copperDk : _copper);
          if (y == 19) c = _copperDp;
          if (t.winter && y <= 13) c = x > 15 ? _snowSh : _snow;
          px.p(x, y, c);
        }
      }
      _stoneWall(px, 2, 30, 23, 9, t);
      _brickRect(px, 3, 20, 21, 10);
      px.r(7, 23, 12, 1, _copperDk);
      // Bakır tava ve kepçe askıda.
      px.ellipse(10, 27, 2.5, 2.5, _copper);
      px.p(9, 26, _copperHi);
      px.r(16, 24, 1, 4, _ironHi);
      px.r(15, 28, 3, 1, _ironHi);
      lip(_copperHi, _copper, _copperDp);
    default:
      px.r(27, 15, 7, 2, _tile);
      px.r(27, 15, 7, 1, _tileHi);
      px.r(33, 17, 1, 8, _gold);
      px.r(27, 25, 7, 9, _marbleMd);
      px.r(27, 25, 7, 1, _goldHi);
      px.r(33, 26, 1, 8, _marbleDk);
      _ovenChimney(px, cx, lv, t);
      _heartEdge(px, cx - 1);
      px.r(1, 29, 25, 10, _marble);
      px.r(1, 29, 2, 10, _marbleHi);
      px.r(24, 29, 2, 10, _marbleDk);
      px.r(1, 29, 25, 1, _gold);
      px.r(1, 29, 12, 1, _goldHi);
      px.r(1, 38, 25, 1, _marbleDp);
      px.r(6, 32, 15, 4, _marbleMd);
      px.r(6, 32, 15, 1, _goldDk);
      _ovenDome(
          px, t, 13, 14, 29, 11.2, _marbleHi, _marble, _marbleMd, _marbleDk);
      px.r(5, 19, 17, 1, _gold);
      px.r(5, 19, 9, 1, _goldHi);
      _heart5(px, 13, 22, t);
      lip(_goldHi, _gold, _goldDk);
  }
  px.outline(_k);
  final f = t.dark ? px.lit : px.r;
  f(mx + 2, my - 3, 1, 4, _emberRed);
  f(mx + 2, my - 1, 1, 2, _emberOrg);
  if (t.dark) {
    px.c.glow(mx + 3, my - 1, 6, 6, _glowWarm, .44, steps: 3);
  }
  if (lv == 5) {
    _heart5(px, 13, 22, t, lit: true);
    _fairyLight(px, 4, 25, t, halo: true);
    _fairyLight(px, 21, 25, t, halo: true);
  }
  return px.c;
}

PixelCanvas _ovenBack(int lv, GardenTime t) {
  final px = GPx.size(36, 40, t.soft);
  final (stHi, _, stMd, stDk, stDp) = _stone(t);
  final cx = kOvenChimneyBack[lv - 1].$1;
  if (lv == 5) {
    px.r(cx - 4, 1, 3, 1, _goldHi);
    px.r(cx, 1, 3, 1, _gold);
    px.r(cx - 5, 2, 9, 2, _gold);
    px.r(cx - 5, 2, 3, 2, _goldHi);
    px.r(cx + 2, 2, 2, 2, _goldDk);
    px.r(cx - 4, 4, 7, 1, _gold);
    px.r(cx - 3, 5, 5, 1, _goldDk);
    px.r(cx - 2, 6, 3, 1, _goldDp);
  }
  switch (lv) {
    case 1:
      _stonePlinth(px, 8, 31, 20, 8, t, step: 5);
      px.r(8, 35, 20, 1, stDk);
      _ovenDome(px, t, 18, 19, 31, 9.2, _clayHi, _clay, _clayDk, _clayDp);
      // Baca kubbenin arkasından iner.
      _ovenChimney(px, cx, lv, t);
      px.r(cx - 1, 21, 4, 3, _clay);
      px.r(cx - 1, 21, 1, 3, _clayHi);
      px.r(cx + 2, 21, 1, 3, _clayDk);
      px.r(cx - 1, 24, 4, 1, _clayDp);
      _logStack(px, t, 10, 38, 14, 2);
    case 2:
      px.r(5, 15, 1, 16, _wood);
      px.p(5, 15, _woodHi);
      px.r(3, 30, 5, 7, _woodLt);
      px.r(3, 30, 2, 7, _woodHi);
      px.r(7, 30, 1, 7, _woodDk);
      _stoneWall(px, 9, 30, 22, 9, t);
      _stonePlinth(px, 8, 38, 24, 1, t, step: 6);
      _ovenDome(px, t, 20, 17, 30, 10.2, stHi, stMd, stDk, stDp,
          stoneJoints: true);
      _ovenChimney(px, cx, lv, t);
      px.r(cx - 2, 19, 5, 11, stMd);
      px.r(cx - 2, 19, 1, 11, stHi);
      px.r(cx + 2, 19, 1, 11, stDk);
      for (var y = 21; y < 30; y += 3) {
        px.r(cx - 2, y, 5, 1, stDp);
      }
    case 3:
      // Rafın arka tahtası solda.
      _plankWall(px, 2, 22, 8, 17, _woodLt, _wood, _woodDk, _woodDp);
      _stoneWall(px, 10, 30, 24, 9, t);
      _ovenDome(px, t, 21.5, 18, 30, 10.5, _brickHi, _brick, _brickDk, _brickDp,
          brickJoints: true, snow: false);
      px.r(10, 16, 2, 15, _wood);
      px.r(10, 16, 1, 15, _woodHi);
      px.r(32, 16, 2, 15, _woodDk);
      _logStack(px, t, 13, 38, 17, 2);
      _ovenChimney(px, cx, lv, t);
      _gableRoof(
          px, 21.5, 9, 16, 1.5, 12.8, _tileHi, _tile, _tileDk, _tileEdge, t,
          snowDepthOffset: 2);
      _brickRect(px, cx - 2, 5, 5, 7);
    case 4:
      for (var x = 1; x <= 11; x++) {
        px.r(x, 19, 1, 3, x.isEven ? _barnDk : _creamMid);
      }
      if (t.winter) _snowCap(px, 1, 18, 11);
      px.r(2, 27, 10, 12, _wood);
      px.r(2, 27, 1, 12, _woodLt);
      px.r(2, 27, 10, 2, stHi);
      px.r(2, 33, 10, 1, _woodDk);
      _ovenChimney(px, cx, lv, t);
      for (var y = 11; y <= 19; y++) {
        final half = 2.2 + (y - 11);
        final x0 = (22.5 - half).round(), x1 = (22.5 + half).round();
        for (var x = x0; x <= x1; x++) {
          var c = x < 21 ? _copperHi : (x > 25 ? _copperDk : _copper);
          if (y == 19) c = _copperDp;
          if (t.winter && y <= 13) c = x > 24 ? _snowSh : _snow;
          px.p(x, y, c);
        }
      }
      _stoneWall(px, 11, 30, 23, 9, t);
      _brickRect(px, 12, 19, 21, 11);
      px.r(16, 22, 13, 6, _copperDk);
      px.r(17, 23, 11, 4, _copper);
      px.r(17, 23, 11, 1, _copperHi);
      _logStack(px, t, 14, 38, 17, 2);
    default:
      px.r(2, 18, 10, 2, _tile);
      px.r(2, 18, 6, 1, _tileHi);
      px.r(2, 20, 10, 1, _gold);
      px.r(3, 20, 1, 8, _gold);
      if (t.winter) _snowCap(px, 2, 17, 10);
      px.r(2, 28, 10, 11, _marble);
      px.r(2, 28, 10, 1, _goldHi);
      px.r(2, 28, 1, 11, _marbleHi);
      px.r(2, 38, 10, 1, _marbleDp);
      px.r(11, 29, 24, 10, _marble);
      px.r(11, 29, 2, 10, _marbleHi);
      px.r(33, 29, 2, 10, _marbleDk);
      _ovenChimney(px, cx, lv, t);
      _ovenDome(
          px, t, 22, 14, 29, 11.2, _marbleHi, _marble, _marbleMd, _marbleDk);
      px.r(14, 19, 17, 1, _gold);
      px.r(14, 19, 9, 1, _goldHi);
      px.r(14, 24, 17, 1, _marbleDk);
      px.r(11, 29, 24, 1, _gold);
      px.r(11, 29, 12, 1, _goldHi);
      px.r(11, 38, 24, 1, _marbleDp);
      _flowerBox(px, 15, 35, 16, t);
  }
  px.outline(_k);
  if (lv == 5) {
    _fairyLight(px, 13, 25, t, halo: true);
    _fairyLight(px, 32, 25, t, halo: true);
    _fairyLight(px, 6, 20, t, rose: true, halo: true);
  }
  return px.c;
}
