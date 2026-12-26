part of 'garden_look_art_ranch.dart';

// Ahır ve koyun ağılının yan (1) ve arka (2) görünümleri. Çitin çevirdiği
// otlak ([penArea]) hiçbir yönde değişmez: yalnız yapı ve bahçe kapısı döner.
// Hayvanlar bu yüzden her yönde aynı yerde, görünür kalır.

/// [dir] 1 ya da 2; bu dosyanın türü değilse null.
PixelCanvas? paintRanchSide(String kind, int dir, int level, GardenTime t) {
  if (kind != 'cowShed' && kind != 'sheepPen') return null;
  final lv = level < 1 ? 1 : min(level, kLookMaxLevel);
  final k = kShopOnlyKinds[kind]!;
  final (top, side) = kTierHeadroom[kind]!;
  final b = _B(k.w + 2 * side, k.h + top, k.ax + side, k.ay + top, t);
  final sheep = kind == 'sheepPen';
  final hw = sheep ? 25 : 28, d = sheep ? 23 : 25, base = sheep ? -18 : -20;
  final back = dir == 2;
  // Yanda toprak, kapının açıldığı sağda; arkada yapının solunda.
  _pasture(b, hw, d, lv, doorX: back ? -hw + 12 : 8);
  _fenceBack(b, hw, d, lv, sheep);
  if (!back) _sideGate(b, hw, lv, sheep);
  if (sheep) {
    back ? _sheepBack(b, lv, base) : _sheepSide(b, lv, base);
  } else {
    back ? _cowBack(b, lv, base) : _cowSide(b, lv, base);
  }
  b.layer((l) => _fenceFront(l, hw, lv, sheep, gate: false));
  return b.px.c;
}

/// Sağ çitte, kenardan görülen bahçe kapısı.
void _sideGate(_B b, int hw, int lv, bool sheep) {
  final (post, _) = _fenceMat(lv, sheep);
  final m = switch (lv) {
    1 => _oldWood,
    2 => _wood,
    3 => sheep ? _blue : _barnRed,
    4 => sheep ? _blue : _wood,
    _ => sheep ? _blue : _tile,
  };
  final x = hw - 2;
  b.r(x, -18, 2, 10, m.$2);
  b.r(x, -18, 1, 10, m.$1);
  for (var y = -16; y < -8; y += 3) {
    b.r(x + 1, y, 1, 1, m.$4);
  }
  for (final y in const [-20, -9]) {
    b.r(x - 1, y, 3, 3, post.$2);
    b.r(x - 1, y, 3, 1, post.$1);
    b.r(x + 1, y + 1, 1, 2, post.$4);
  }
}

/// Sağ yüzdeki kapı: kasanın kenarı, sağa açılmış kanat, dökülen saman.
void _openLeaf(_B b, int x, int base, int h, _Mat frame, _Mat leaf) {
  b.r(x, base - h, 2, h + 1, frame.$1);
  b.r(x + 1, base - h, 1, h + 1, frame.$3);
  if (b.t.dark) b.lit(x + 1, base - h + 2, 1, h - 2, _glow);
  b.r(x + 2, base - h + 2, 6, h - 2, leaf.$2);
  b.r(x + 2, base - h + 2, 6, 1, leaf.$1);
  b.r(x + 2, base - h ~/ 2, 6, 1, leaf.$1);
  b.r(x + 7, base - h + 2, 1, h - 2, leaf.$4);
  b.r(x + 2, base - 1, 6, 1, leaf.$4);
  b.r(x + 1, base, 8, 1, _straw);
  for (var i = 0; i < 8; i += 3) {
    b.p(x + 1 + i, base, _strawHi);
    b.p(x + 2 + i, base - 1, _strawDk);
  }
}

/// Boydan boya mahyalı yamaç: [n] satır, altı [bot]. Yarı genişlik sabit.
void _slope(_B b, int cx, int bot, int n, int half, _Mat m) =>
    _roof(b, cx, bot, _lerpHalf(n, [(0, half - 1.6), (1, half + .0)]), m);

/// Duvarda küçük havalandırma yarığı.
void _vent(_B b, int x, int y, _Mat m) {
  b.r(x, y, 6, 4, m.$4);
  b.r(x + 1, y + 1, 4, 1, _dark);
  b.r(x, y, 6, 1, m.$1);
}

/// Duvara dayalı dirgen.
void _fork(_B b, int x, int base) {
  b.r(x, base - 9, 1, 10, _wood.$1);
  b.r(x - 1, base - 10, 3, 1, _slate.$1);
  b.r(x - 1, base - 13, 1, 3, _slate.$1);
  b.r(x + 1, base - 13, 1, 3, _slate.$1);
}

/// Silo: ön çizimdekiyle aynı malzeme, sol kenarı [x].
void _shedSilo(_B b, int lv, int x, int top, int bot) => b.layer((l) {
      const w = 10;
      final m = lv == 5 ? _white : _stoneW;
      _wall(l, x, top, w, bot - top + 1, m, 2);
      l.r(x + 1, top, 2, bot - top + 1, m.$1);
      for (var y = top + 6; y < bot - 2; y += 8) {
        l.r(x, y, w, 1, lv == 5 ? _gold : _slate.$3);
      }
      _roof(l, x + w ~/ 2, top, _lerpHalf(7, const [(0, 1), (.5, 4), (1, 6)]),
          lv == 5 ? _tile : _slate);
      if (lv == 5) {
        l.r(x + 4, top - 9, 2, 3, _gold);
        l.p(x + 4, top - 9, _goldHi);
      }
    });

// ── Ahır ──

void _cowSide(_B b, int lv, int base) {
  if (lv >= 4) _shedSilo(b, lv, -24, -47, -30);
  b.layer((l) {
    switch (lv) {
      case 1:
        // Tek eğimli sundurmanın yanı: önde (sağda) yüksek, arkada alçak.
        const x0 = -25, w = 28;
        for (var i = 0; i < w; i++) {
          final top = base - 11 - i * 6 ~/ w, x = x0 + i;
          l.r(x, top, 1, base - top + 1,
              i % 4 == 3 ? _oldWood.$3 : _oldWood.$2);
          if (i == 0) l.r(x, top, 1, base - top + 1, _oldWood.$1);
        }
        l.r(x0, base - 4, w, 1, _oldWood.$1);
        for (var i = -2; i < w + 3; i++) {
          final y = base - 14 - (i * 6 / w).floor(), x = x0 + i;
          l.r(x, y, 1, 4, i.isEven ? _shingle.$2 : _shingle.$3);
          l.r(x, y, 1, 1, _shingle.$1);
          l.r(x, y + 3, 1, 1, _shingle.$4);
          if (l.t.winter) l.r(x, y, 1, 2, i > 20 ? _snowSh : _snow);
        }
        _vent(l, -19, base - 9, _oldWood);
        l.r(-9, base - 10, 5, 3, _oldWood.$1); // yama
        _openLeaf(l, 2, base, 12, _oldWood, _oldWood);
      case 2:
        _wall(l, -27, base - 13, 30, 14, _wood, 1);
        _slope(l, -12, base - 12, 13, 18, _shingle);
        _vent(l, -22, base - 8, _wood);
        _vent(l, -9, base - 8, _wood);
        _openLeaf(l, 2, base, 11, _wood, _wood);
      case 3:
        _wall(l, -27, base - 14, 32, 15, _barnRed, 0);
        l.r(-27, base - 14, 1, 15, _white.$1);
        l.r(4, base - 14, 1, 15, _white.$3);
        _slope(l, -11, base - 13, 15, 19, _shingle);
        // Kırık çatının büküm çizgisi ve saman vinci.
        l.r(-28, base - 21, 34, 1, _shingle.$4);
        l.r(5, base - 25, 6, 1, _wood.$1);
        l.r(9, base - 24, 1, 5, _strawDk);
        for (final x in const [-24, -14, -4]) {
          _window(l, x, base - 9, _white);
        }
        _openLeaf(l, 4, base, 12, _white, _barnRed);
      case 4:
        _wall(l, -27, base - 15, 33, 16, _stoneW, 2);
        _slope(l, -11, base - 14, 14, 19, _slate);
        l.r(-28, base - 21, 34, 1, _slate.$4);
        for (final x in const [-23, -13, -3]) {
          _window(l, x, base - 10, _wood);
        }
        _openLeaf(l, 5, base, 12, _wood, _wood);
        l.r(9, base - 14, 1, 3, _gold);
      default:
        _wall(l, -28, base - 15, 35, 16, _white, 0);
        l.r(-28, base - 1, 35, 2, _stoneW.$2);
        l.r(-14, base - 32, 6, 6, _white.$2);
        l.r(-12, base - 31, 2, 4, _gold);
        _roof(l, -11, base - 31, const [1, 3, 5], _tile);
        _slope(l, -11, base - 14, 14, 20, _tile);
        l.r(-29, base - 21, 36, 1, _tile.$4);
        l.r(-31, base - 14, 40, 1, _gold);
        l.r(-31, base - 14, 14, 1, _goldHi);
        for (final x in const [-24, -13, -2]) {
          _window(l, x, base - 10, _goldM);
          l.r(x, base - 5, 5, 1, b.t.winter ? _snow : const Color(0xFF58B14C));
          if (!b.t.winter) {
            l.p(x + 1, base - 5, _rose);
            l.p(x + 3, base - 5, _gold);
          }
        }
        _openLeaf(l, 6, base, 12, _goldM, _tile);
    }
  });
  b.layer((l) {
    if (lv == 1) {
      _hayBale(l, 17, base);
    } else if (lv == 2) {
      _hayBale(l, 13, base);
      _milkCan(l, 21, base);
    } else if (lv == 3) {
      _hayBale(l, 17, base);
      _hayBale(l, 17, base - 5);
    } else {
      _milkCan(l, 17, base + 1, gold: lv == 5);
      _milkCan(l, 22, base + 1, gold: lv == 5);
    }
  });
}

void _cowBack(_B b, int lv, int base) {
  if (lv >= 4) _shedSilo(b, lv, -25, lv == 5 ? -46 : -42, base);
  final cx = switch (lv) { 1 => 9, 2 => 8, 3 => 6, _ => 7 };
  b.layer((l) {
    switch (lv) {
      case 1:
        // Çatının alçak yanı: geniş yamaç, altında alçak duvar.
        _wall(l, cx - 14, base - 10, 28, 11, _oldWood, 0);
        for (var i = 0; i < 10; i++) {
          final y = base - 19 + i;
          l.r(cx - 16, y, 32, 1, i % 3 == 2 ? _shingle.$3 : _shingle.$2);
          l.r(cx - 16, y, 13, 1, i % 3 == 2 ? _shingle.$2 : _shingle.$1);
        }
        l.r(cx - 16, base - 10, 32, 1, _shingle.$4);
        l.r(cx - 9, base - 17, 7, 3, _oldWood.$1);
        if (l.t.winter) l.r(cx - 16, base - 19, 32, 5, _snow);
        l.r(cx - 13, base - 4, 26, 1, _oldWood.$1);
        _fork(l, cx + 9, base);
      case 2:
        _wall(l, cx - 15, base - 13, 30, 14, _wood, 1);
        _roof(
            l, cx, base - 12, _lerpHalf(13, const [(0, 3), (1, 18)]), _shingle);
        _vent(l, cx - 3, base - 9, _wood);
        // Duvar dibinde istifli odun.
        for (var i = 0; i < 4; i++) {
          for (var r = 0; r < 2; r++) {
            l.r(cx - 12 + i * 3 + r, base - 2 - r * 3, 3, 3, _wood.$3);
            l.r(cx - 12 + i * 3 + r, base - 2 - r * 3, 2, 2, _wood.$1);
          }
        }
        _fork(l, cx + 9, base);
      case 3:
        _wall(l, cx - 17, base - 14, 34, 15, _barnRed, 0);
        l.r(cx - 17, base - 14, 1, 15, _white.$1);
        l.r(cx + 16, base - 14, 1, 15, _white.$3);
        // Beyaz çapraz kuşak.
        l.px.line(cx - 6 + l.ox, base - 11 + l.oy, cx + 5 + l.ox,
            base - 1 + l.oy, _white.$2);
        l.px.line(cx + 5 + l.ox, base - 11 + l.oy, cx - 6 + l.ox,
            base - 1 + l.oy, _white.$2);
        _roof(l, cx, base - 13,
            _lerpHalf(16, const [(0, 3), (.45, 13), (1, 20)]), _shingle);
        l.r(cx - 3, base - 22, 6, 5, _white.$1);
        l.r(cx - 2, base - 21, 4, 3, _barnRed.$3);
        l.r(cx - 2, base - 20, 4, 1, _barnRed.$1);
        _window(l, cx - 14, base - 9, _white);
        _window(l, cx + 9, base - 9, _white);
      case 4:
        _wall(l, cx - 18, base - 15, 36, 16, _stoneW, 2);
        _roof(l, cx, base - 14,
            _lerpHalf(17, const [(0, 4), (.45, 15), (1, 21)]), _slate);
        l.r(cx - 3, base - 23, 6, 5, _wood.$1);
        l.r(cx - 2, base - 22, 4, 3, _dark);
        l.r(cx, base - 22, 1, 3, _wood.$2);
        _window(l, cx - 13, base - 10, _wood);
        _window(l, cx - 2, base - 10, _wood);
        _window(l, cx + 9, base - 10, _wood);
      default:
        _wall(l, cx - 20, base - 15, 40, 16, _white, 0);
        l.r(cx - 20, base - 1, 40, 2, _stoneW.$2);
        l.r(cx - 3, base - 35, 6, 6, _white.$2);
        l.r(cx - 1, base - 34, 2, 4, _gold);
        _roof(l, cx, base - 34, const [1, 3, 5], _tile);
        _roof(l, cx, base - 14,
            _lerpHalf(17, const [(0, 5), (.45, 17), (1, 22)]), _tile);
        l.r(cx - 22, base - 14, 44, 1, _gold);
        l.r(cx - 22, base - 14, 15, 1, _goldHi);
        // Kalkanda altın çerçeveli yuvarlak cam.
        l.r(cx - 4, base - 24, 8, 8, _gold);
        _window(l, cx - 3, base - 23, _white);
        for (final x in const [-16, -2, 11]) {
          _window(l, cx + x, base - 10, _goldM);
        }
    }
  });
  b.layer((l) {
    if (lv == 1) {
      _hayBale(l, -20, base);
    } else if (lv == 2) {
      _hayBale(l, -19, base);
      _milkCan(l, -25, base);
    } else if (lv == 3) {
      _hayBale(l, -24, base);
      _hayBale(l, -24, base - 5);
    } else {
      _milkCan(l, -24, base + 1, gold: lv == 5);
      _milkCan(l, -19, base + 1, gold: lv == 5);
    }
  });
}

// ── Koyun ağılı ──

/// Çim çatıdaki çiçekler.
void _sodFlowers(_B l, List<(int, int)> at) {
  if (l.t.winter) return;
  for (final (x, y) in at) {
    l.p(x, y, x.isEven ? _rose : _white.$1);
    l.p(x + 1, y, x.isEven ? _roseHi : _gold);
  }
}

void _sheepSide(_B b, int lv, int base) {
  b.layer((l) {
    switch (lv) {
      case 1:
        // Saz çatı burada da yere iner: tek geniş yamaç, bağlı mahya.
        _slope(l, -12, base + 1, 16, 11, _thatch);
        for (var x = -21; x < -2; x += 4) {
          l.r(x, base - 15, 2, 3, _oldWood.$2);
          l.r(x, base - 15, 1, 3, _oldWood.$1);
        }
        l.r(-22, base - 7, 20, 1, _oldWood.$3);
        _openLeaf(l, -2, base, 9, _oldWood, _oldWood);
      case 2:
        _wall(l, -23, base - 10, 22, 11, _wood, 1);
        // Kütük uçları sol köşede.
        for (var y = base - 8; y < base; y += 3) {
          l.r(-24, y, 2, 2, _wood.$1);
        }
        _roof(l, -12, base - 8,
            _lerpHalf(12, const [(0, 11), (.3, 13), (1, 14)]), _thatch);
        _vent(l, -16, base - 6, _wood);
        _openLeaf(l, -2, base, 9, _wood, _wood);
      case 3:
        _wall(l, -23, base - 11, 25, 12, _white, 1);
        _roof(
            l, -10, base - 10, _lerpHalf(12, const [(0, 13), (1, 15)]), _blue);
        _window(l, -20, base - 8, _blue);
        _window(l, -9, base - 8, _blue);
        _openLeaf(l, 1, base, 10, _blue, _blue);
      case 4:
        l.r(-21, base - 28, 4, 7, _stoneW.$2);
        l.r(-21, base - 28, 4, 1, _stoneW.$1);
        l.r(-18, base - 28, 1, 7, _stoneW.$4);
        _wall(l, -23, base - 12, 26, 13, _stoneW, 2);
        _roof(
            l,
            -10,
            base - 11,
            _lerpHalf(13, const [(0, 13), (.3, 15), (1, 16)]),
            l.t.season == GardenSeason.autumn ? _thatch : _sod);
        _sodFlowers(l, [
          (-20, base - 14), (-14, base - 19), (-6, base - 16), (1, base - 20) //
        ]);
        _window(l, -19, base - 9, _blue);
        _window(l, -8, base - 9, _blue);
        _openLeaf(l, 2, base, 10, _blue, _blue);
      default:
        _wall(l, -23, base - 13, 27, 14, _white, 0);
        l.r(-23, base - 1, 27, 2, _gold);
        l.r(-23, base, 27, 1, _goldDk);
        _woolPuffs(l, -9, base - 13, const [
          (-7, -11, 7.0, 6.0), (4, -12, 8.0, 6.0), (-12, -4, 5.0, 5.0), //
          (12, -5, 6.0, 5.0), (-5, -4, 7.0, 6.0), (4, -4, 7.0, 6.0),
        ]);
        l.r(-25, base - 12, 31, 1, _gold);
        l.r(-25, base - 12, 10, 1, _goldHi);
        _window(l, -19, base - 9, _blue);
        _window(l, -8, base - 9, _blue);
        _openLeaf(l, 3, base, 10, _goldM, _blue);
    }
  });
  b.layer((l) {
    if (lv == 1) {
      _hayBale(l, 12, base);
    } else if (lv < 4) {
      _trough(l, 13, base + 1, 9, lv == 2 ? _wood : _blue);
    } else {
      _basket(l, 11, base + 1);
      _trough(l, 18, base + 1, 5, lv == 5 ? _goldM : _stoneW);
    }
  });
}

void _woolPuffs(_B b, int cx, int bot, List<(int, int, double, double)> puffs) {
  for (final (x, y, rx, ry) in puffs) {
    b.el(cx + x, bot + y, rx, ry, _wool.$4);
    b.el(cx + x - .4, bot + y - .6, rx - .7, ry - .7, _wool.$3);
    b.el(cx + x - 1, bot + y - 1.2, rx - 1.8, ry - 1.6, _wool.$2);
    b.el(cx + x - 2, bot + y - 2.2, rx * .4, ry * .35, _wool.$1);
  }
}

void _sheepBack(_B b, int lv, int base) {
  final cx = switch (lv) { 1 => 8, 2 => 7, _ => 6 };
  b.layer((l) {
    switch (lv) {
      case 1:
        _roof(l, cx, base + 1, _lerpHalf(17, const [(0, 2), (.6, 9), (1, 12)]),
            _thatch);
        // Sazı tutan iki çubuk ve küçük yama.
        l.r(cx - 7, base - 7, 14, 1, _oldWood.$3);
        l.r(cx - 10, base - 3, 20, 1, _oldWood.$3);
        l.r(cx + 1, base - 6, 5, 3, _thatch.$1);
        l.r(cx + 1, base - 4, 5, 1, _thatch.$4);
      case 2:
        _wall(l, cx - 11, base - 10, 22, 11, _wood, 1);
        _roof(l, cx, base - 8,
            _lerpHalf(12, const [(0, 4), (.35, 10), (1, 14)]), _thatch);
        _vent(l, cx - 3, base - 6, _wood);
      case 3:
        _wall(l, cx - 13, base - 11, 26, 12, _white, 1);
        _roof(l, cx, base - 10,
            _lerpHalf(13, const [(0, 5), (.3, 10), (1, 16)]), _blue);
        _window(l, cx - 3, base - 8, _blue);
        // Duvarda asılı kırkım makası ve ip.
        l.r(cx + 6, base - 8, 1, 4, _slate.$2);
        l.r(cx + 8, base - 8, 1, 4, _slate.$2);
        l.r(cx + 7, base - 4, 1, 2, _slate.$3);
      case 4:
        _wall(l, cx - 14, base - 12, 28, 13, _stoneW, 2);
        _roof(
            l,
            cx,
            base - 11,
            _lerpHalf(14, const [(0, 6), (.3, 13), (1, 17)]),
            l.t.season == GardenSeason.autumn ? _thatch : _sod);
        _sodFlowers(l, [
          (cx - 11, base - 14), (cx - 4, base - 17), (cx + 3, base - 21), //
          (cx + 10, base - 15)
        ]);
        // Baca arkada yere kadar iner.
        l.r(cx - 11, base - 28, 5, 29, _stoneW.$2);
        l.r(cx - 11, base - 28, 1, 29, _stoneW.$1);
        l.r(cx - 7, base - 28, 1, 29, _stoneW.$4);
        for (var y = base - 25; y < base; y += 3) {
          l.r(cx - 10, y, 3, 1, _stoneW.$3);
        }
        l.r(cx - 12, base - 28, 7, 1, _stoneW.$1);
        _window(l, cx + 3, base - 9, _blue);
      default:
        _wall(l, cx - 15, base - 13, 30, 14, _white, 0);
        l.r(cx - 15, base - 1, 30, 2, _gold);
        l.r(cx - 15, base, 30, 1, _goldDk);
        _woolPuffs(l, cx, base - 13, const [
          (-3, -13, 8.0, 6.0), (8, -10, 7.0, 6.0), (-10, -8, 7.0, 6.0), //
          (13, -4, 6.0, 5.0), (-13, -3, 6.0, 5.0), (3, -4, 7.0, 6.0),
          (-6, -3, 6.0, 5.0),
        ]);
        l.r(cx - 16, base - 12, 32, 1, _gold);
        l.r(cx - 16, base - 12, 11, 1, _goldHi);
        for (final x in const [-12, -3, 7]) {
          _window(l, cx + x, base - 9, _blue);
        }
    }
  });
  b.layer((l) {
    if (lv == 1) {
      _hayBale(l, -17, base);
    } else if (lv < 4) {
      _trough(l, -21, base + 1, 9, lv == 2 ? _wood : _blue);
    } else {
      _trough(l, -23, base + 1, 5, lv == 5 ? _goldM : _stoneW);
      _basket(l, -17, base + 1);
    }
  });
}
