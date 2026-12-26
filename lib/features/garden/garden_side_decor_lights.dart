// Işıklı süsler (sokak lambası, taş fener, ateş çukuru): beş seviyenin yan ve
// arka görünümleri. Ön çizimler: garden_look_art_decor.dart.

part of 'garden_side_decor.dart';

/// Yanan camlar, paylı lamba resmi (15×36) içinde: yön → seviye → kutular.
/// Ön yüzünki garden_look.dart `lampGlass`'tadır; yön 3 aynalı tuvalde 1'dir.
const lampSideGlass = <int, Map<int, List<Rect>>>{
  1: {
    1: [Rect.fromLTWH(7, 12, 2, 4)],
    2: [Rect.fromLTWH(7, 11, 2, 3)],
    3: [
      Rect.fromLTWH(6, 15, 3, 3),
      Rect.fromLTWH(5, 10, 1, 2),
      Rect.fromLTWH(9, 10, 1, 2)
    ],
    4: [Rect.fromLTWH(7, 6, 2, 4), Rect.fromLTWH(6, 15, 3, 3)],
    5: [Rect.fromLTWH(8, 5, 2, 3), Rect.fromLTWH(6, 17, 3, 3)],
  },
  2: {
    1: [Rect.fromLTWH(6, 12, 1, 4), Rect.fromLTWH(8, 12, 1, 4)],
    2: [Rect.fromLTWH(6, 11, 1, 3), Rect.fromLTWH(8, 11, 1, 3)],
    3: [
      Rect.fromLTWH(2, 12, 1, 3),
      Rect.fromLTWH(4, 12, 1, 3),
      Rect.fromLTWH(10, 12, 1, 3),
      Rect.fromLTWH(12, 12, 1, 3)
    ],
    4: [
      Rect.fromLTWH(6, 6, 1, 4),
      Rect.fromLTWH(8, 6, 1, 4),
      Rect.fromLTWH(1, 11, 1, 3),
      Rect.fromLTWH(13, 11, 1, 3)
    ],
    5: [
      Rect.fromLTWH(7, 6, 1, 2),
      Rect.fromLTWH(2, 15, 1, 3),
      Rect.fromLTWH(12, 15, 1, 3)
    ],
  },
};

void _lamp(GPx px, int dir, int lv, GardenTime t) {
  final (stHi, stLt, stMd, stDk, stDp) = _stone(t);
  final (_, lf, _, flA, flB) = _flora(t);
  final side = dir == 1;

  void lights() {
    for (final g in lampSideGlass[dir]![lv]!) {
      final x = g.left, y = g.top, w = g.width, h = g.height;
      if (t.dark) {
        if (lv > 1) px.lit(x - 1, y - 1, w + 2, h + 2, _glowHalo);
        px.lit(x, y, w, h, _glowHi);
        px.lit(x, y + (h > 2 ? 1 : 0), w > 2 ? w - 1 : w, 1, _glowCore);
      } else {
        px.r(x, y, w, h, _glassDay);
        px.p(x, y, _white);
        if (h > 2) px.p(x + w - 1, y + h - 1, _glassDayDk);
      }
    }
  }

  void garland(int y) {
    if (!t.christmas) return;
    px.r(6, y, 3, 2, _pine);
    px.p(side ? 8 : 6, y, _pineLt);
    px.r(6, y + 2, 3, 1, side ? _red : _redDk);
  }

  void stoneFoot(int y, int h) {
    px.r(4, y, 7, h, stMd);
    px.r(4, y, 7, 1, stLt);
    px.r(4, y, 3, 1, stHi);
    px.r(4, y + h - 1, 7, 1, stDk);
    px.r(side ? 5 : 9, y, 1, h, stDp);
  }

  switch (lv) {
    case 1:
      px.r(5, 33, 5, 2, _woodDk);
      px.r(5, 33, 5, 1, _wood);
      px.r(5, 33, 2, 1, _woodLt);
      px.r(6, 30, 3, 3, _wood);
      px.r(6, 30, 1, 3, _woodLt);
      px.r(8, 30, 1, 3, _woodDk);
      px.r(7, 17, 1, 13, _wood);
      px.r(6, 25, 3, 1, _iron);
      px.r(6, 17, 3, 1, _iron);
      if (side) {
        // Öne (sağa) uzanan merdiven demiri.
        px.r(7, 20, 5, 1, _iron);
        px.p(12, 20, _ironHi);
        px.p(9, 21, _iron);
      } else {
        // Arkada fitil kolu ve kancası.
        px.r(6, 21, 1, 4, _ironHi);
        px.p(5, 24, _iron);
      }
      px.p(7, 8, _iron);
      px.r(6, 9, 3, 1, _iron);
      px.r(5, 10, 5, 1, _ironHi);
      px.r(4, 11, 7, 1, _iron);
      px.r(5, 12, 5, 4, _iron);
      px.r(5, 16, 5, 1, _iron);
      if (!side) px.r(7, 12, 1, 4, _ironHi);
      if (t.winter) {
        px.r(5, 10, 5, 1, _snow);
        px.r(4, 11, 7, 1, _snowSh);
        px.r(side ? 5 : 7, 33, 3, 1, _snow);
        if (side) px.r(8, 19, 3, 1, _snow);
      }
      garland(22);
    case 2:
      stoneFoot(32, 3);
      px.r(5, 29, 5, 3, _iron);
      px.r(5, 29, 2, 3, _ironHi);
      px.r(9, 29, 1, 3, _ironDk);
      px.r(6, 24, 3, 5, _iron);
      px.r(6, 24, 1, 5, _ironHi);
      px.r(7, 15, 1, 9, _iron);
      px.r(6, 23, 3, 1, _brass);
      if (side) {
        // Kıvrık konsol ve asılı pirinç plaka.
        px.r(8, 17, 4, 1, _iron);
        px.r(9, 18, 3, 3, _brass);
        px.r(9, 18, 3, 1, _brassHi);
        px.p(8, 16, _brass);
      } else {
        // Gövdedeki bakım kapağı.
        px.r(7, 25, 2, 3, _ironDk);
        px.p(8, 26, _brassHi);
        px.p(6, 16, _brassDk);
        px.p(8, 16, _brassDk);
      }
      px.p(7, 5, _brassHi);
      px.p(7, 6, _brass);
      px.r(6, 7, 3, 1, _ironHi);
      px.r(5, 8, 5, 1, _iron);
      px.r(4, 9, 7, 1, _ironHi);
      px.r(3, 10, 9, 1, _iron);
      px.r(4, 11, 7, 3, _iron);
      px.r(4, 11, 2, 3, _ironHi);
      px.r(9, 11, 2, 3, _ironDk);
      if (!side) px.r(7, 11, 1, 3, _brass);
      px.r(5, 14, 5, 1, _brass);
      if (t.winter) {
        _cap(px, 5, 8, 5);
        _cap(px, 4, 9, 7);
        _cap(px, 4, 32, 7);
      }
      garland(20);
    case 3:
      stoneFoot(31, 4);
      px.r(5, 28, 5, 3, _iron);
      px.r(5, 28, 2, 3, _ironHi);
      px.r(6, 22, 3, 6, _iron);
      px.r(6, 22, 1, 6, _ironHi);
      px.r(6, 22, 3, 1, _brass);
      px.r(7, 8, 1, 14, _iron);
      if (side) {
        // Kollar derinliğe uzanır: uzak fener direğin arkasında, yakını önde.
        px.r(4, 9, 7, 1, _ironHi);
        px.r(5, 10, 5, 3, _iron);
        px.r(6, 8, 3, 1, _brass);
        px.p(7, 5, _brassHi);
        px.r(6, 6, 3, 2, _iron);
        px.p(6, 6, _ironHi);
        px.r(6, 13, 3, 1, _ironHi);
        px.r(5, 14, 5, 1, _iron);
        px.r(5, 15, 5, 4, _iron);
        px.r(6, 19, 3, 1, _brass);
        px.p(7, 20, _brassDk);
      } else {
        px.p(7, 5, _brassHi);
        px.r(6, 6, 3, 2, _iron);
        px.p(6, 6, _ironHi);
        px.r(3, 9, 9, 1, _iron);
        px.r(3, 9, 4, 1, _ironHi);
        px.p(2, 10, _iron);
        px.p(12, 10, _iron);
        // Kolları tutan arka plaka ve payanda.
        px.r(5, 10, 5, 3, _ironHi);
        px.r(6, 11, 3, 3, _ironDk);
        px.p(6, 11, _brassHi);
        px.p(8, 11, _brass);
        for (final fx in const [1, 9]) {
          px.r(fx + 1, 10, 3, 1, _ironHi);
          px.r(fx, 11, 5, 1, _iron);
          px.r(fx + 1, 12, 3, 4, _iron);
          px.r(fx + 1, 16, 3, 1, _brassDk);
        }
      }
      if (t.winter) {
        if (side) {
          _cap(px, 6, 13, 3);
        } else {
          _cap(px, 2, 10, 3);
          _cap(px, 10, 10, 3);
        }
        _cap(px, 6, 6, 3);
        _cap(px, 4, 31, 7);
      }
      garland(side ? 23 : 18);
    case 4:
      px.r(3, 31, 9, 4, _marb);
      px.r(3, 31, 9, 1, _marbHi);
      px.r(3, 34, 9, 1, _marbDk);
      px.r(4, 29, 7, 2, _iron);
      px.r(4, 29, 3, 1, _ironHi);
      px.r(5, 29, 5, 1, _brass);
      if (!side) px.r(6, 32, 3, 2, _marbMid);
      px.r(6, 12, 3, 17, _iron);
      px.r(6, 12, 1, 17, _ironHi);
      px.r(8, 12, 1, 17, _ironDk);
      px.r(6, 24, 3, 1, _brass);
      px.p(7, 2, _gemDay);
      px.r(6, 3, 3, 1, _brassHi);
      px.r(5, 4, 5, 1, _ironHi);
      px.r(4, 5, 7, 1, _iron);
      px.r(5, 6, 5, 4, _iron);
      px.r(5, 10, 5, 1, _brass);
      void basket(int bx, int y) {
        px.r(bx, y + 2, 3, 2, _wood);
        px.p(bx, y + 2, _woodLt);
        px.p(bx + 2, y + 3, _woodDk);
        px.r(bx, y + 1, 3, 1, lf);
        px.p(bx, y, side ? flB : flA);
        px.p(bx + 2, y, side ? flA : flB);
        if (t.winter) {
          _cap(px, bx, y + 1, 3);
          px.p(bx + 1, y + 1, _red);
        }
      }
      if (side) {
        // Yakın yan fener ve altındaki sepet direğin tam önünde.
        px.r(5, 11, 5, 1, _ironHi);
        px.r(6, 12, 3, 1, _brass);
        px.r(6, 13, 3, 1, _brassHi);
        px.r(5, 14, 5, 1, _iron);
        px.r(5, 15, 5, 3, _iron);
        px.r(6, 18, 3, 1, _brass);
        px.p(7, 19, _ironHi);
        basket(6, 20);
        px.p(5, 22, lf);
        px.p(9, 23, lf);
      } else {
        px.r(1, 10, 13, 1, _iron);
        px.r(1, 10, 6, 1, _ironHi);
        px.r(5, 11, 5, 2, _ironDk);
        px.p(7, 11, _brass);
        for (final fx in const [0, 11]) {
          px.r(fx + 1, 9, 2, 1, _brassDk);
          px.r(fx, 10, 4, 1, _iron);
          px.r(fx + 1, 11, 2, 4, _iron);
          px.r(fx + 1, 15, 2, 1, _brassDk);
        }
        px.r(4, 18, 7, 1, _iron);
        basket(2, 19);
        basket(10, 19);
        px.p(2, 23, lf);
        px.p(2, 24, lf);
        px.p(12, 23, lf);
      }
      if (t.winter) {
        _cap(px, 5, 4, 5);
        _cap(px, 3, 31, 9);
        if (!side) {
          _cap(px, 1, 9, 2);
          _cap(px, 12, 9, 2);
        }
      }
    default:
      px.r(2, 31, 11, 4, _marb);
      px.r(2, 31, 11, 1, _gold);
      px.r(2, 31, 5, 1, _goldHi);
      px.r(2, 34, 11, 1, _marbDk);
      px.r(3, 28, 9, 3, _gold);
      px.r(3, 28, 4, 3, _goldLt);
      px.r(10, 28, 2, 3, _goldDk);
      if (side) {
        px.r(11, 31, 2, 3, _gold);
        px.r(5, 32, 3, 1, _marbMid);
      } else {
        px.r(5, 32, 5, 2, _marbMid);
        px.r(6, 32, 3, 1, _goldDk);
      }
      px.r(6, 13, 3, 15, _gold);
      px.r(6, 13, 1, 15, _goldHi);
      px.r(8, 13, 1, 15, _goldDk);
      for (final (vx, vy) in side
          ? const [(9, 26), (5, 24), (9, 22)]
          : const [(9, 26), (5, 24), (9, 22), (5, 20)]) {
        px.p(vx, vy, t.winter ? _pine : _rose);
        px.p(vx == 5 ? 6 : 8, vy, t.winter ? _red : _roseHi);
      }
      if (side) {
        // Kalp taç kenardan: ince altın kasa, yakut yüzü sağda.
        px.r(6, 2, 3, 1, _goldHi);
        px.r(5, 3, 5, 7, _gold);
        px.r(5, 3, 2, 7, _goldHi);
        px.r(6, 10, 3, 2, _gold);
        px.r(9, 9, 1, 1, _goldDk);
        px.r(6, 12, 3, 1, _goldDk);
        // Yakın fener.
        px.r(5, 14, 5, 1, _goldHi);
        px.r(6, 15, 3, 1, _gold);
        px.r(5, 16, 5, 4, _gold);
        px.r(9, 16, 1, 4, _goldDk);
        px.r(6, 20, 3, 1, _goldDk);
        px.p(7, 21, _gold);
      } else {
        px.r(1, 13, 13, 1, _gold);
        px.r(1, 13, 6, 1, _goldHi);
        px.r(2, 12, 3, 1, _goldLt);
        px.r(10, 12, 3, 1, _gold);
        for (final fx in const [1, 10]) {
          px.r(fx, 14, 4, 1, _gold);
          px.r(fx + 1, 15, 2, 4, _goldDk);
          px.r(fx + 1, 19, 2, 1, _goldDp);
          px.p(fx + 1, 20, _gold);
        }
        // Kalbin sırtı: yakut yok, oymalı altın kapak.
        px.r(4, 2, 2, 1, _goldHi);
        px.r(9, 2, 2, 1, _gold);
        px.r(3, 3, 4, 1, _goldHi);
        px.r(8, 3, 4, 1, _gold);
        px.r(2, 4, 11, 4, _gold);
        px.r(2, 4, 2, 4, _goldHi);
        px.r(11, 4, 2, 4, _goldDk);
        px.r(3, 8, 9, 2, _gold);
        px.r(4, 10, 7, 1, _gold);
        px.r(5, 11, 5, 1, _goldDk);
        px.r(6, 12, 3, 1, _gold);
        px.r(5, 5, 5, 4, _goldDk);
        px.r(6, 9, 3, 1, _goldDk);
        px.r(6, 5, 3, 4, _goldLt);
      }
      if (t.winter) {
        if (side) {
          px.r(6, 2, 3, 1, _white);
        } else {
          px.r(4, 2, 2, 1, _white);
          px.r(9, 2, 2, 1, _snow);
        }
        _cap(px, 2, 31, 4);
        _cap(px, 8, 31, 5);
      }
  }
  px.outline(lv == 5 ? _k : _kIron);
  lights();
  if (lv == 4) {
    _gem(px, 7, 2, t);
    if (!side) {
      _fairy(px, 4, 12, t, rose: true, halo: false);
      _fairy(px, 10, 12, t, rose: true, halo: false);
    }
  }
  if (lv == 5) {
    if (side) {
      _heartEdge(px, 8, 5, 3, t);
    } else {
      for (final (x, y, r) in const [
        (4, 18, false),
        (6, 17, true),
        (8, 17, true),
        (10, 18, false),
      ]) {
        _fairy(px, x, y, t, rose: r);
      }
    }
  }
  if (t.dark && lv > 1) {
    px.c.glow(7.5, 12, 6.5, 6.5, _glow, side ? .26 : .18, steps: 2);
  }
}

// ── Taş fener ──

void _stoneLantern(GPx px, int dir, int lv, GardenTime t) {
  final (stHi, stLt, stMd, stDk, stDp) = _stone(t);
  final side = dir == 1;

  void shoji(int x, int y, int w, int h, {bool dim = false}) {
    if (t.dark) {
      px.lit(x, y, w, h, dim ? _glow : _glowHi);
      if (h >= 2) px.lit(x, y + 1, w, 1, _glowCore);
    } else {
      px.r(x, y, w, h, dim ? const Color(0xFF4A3E36) : _cream);
      px.p(x, y, dim ? const Color(0xFF6A5A4A) : _creamHi);
    }
  }

  void roof(int yBot, int halfW, Color main, Color hi, Color dk) {
    final x0 = 7 - halfW, w = halfW * 2;
    px.r(x0, yBot, w, 1, dk);
    px.r(x0 + 1, yBot - 1, w - 2, 1, main);
    px.r(x0 + 1, yBot - 1, w ~/ 3, 1, hi);
    px.p(x0, yBot - 1, hi);
    px.p(x0 + w - 1, yBot - 1, dk);
    if (w >= 8) {
      px.r(x0 + 2, yBot - 2, w - 4, 1, main);
      px.p(x0 + 2, yBot - 2, hi);
    }
    // Yanda çatının mahyası, arkada tek kiremit derzi görünür.
    if (side) {
      px.r(6, yBot - 1, 2, 1, dk);
    } else {
      px.p(4, yBot - 1, dk);
      px.p(9, yBot - 1, dk);
    }
    if (t.winter) _cap(px, x0 + 1, yBot - (w >= 8 ? 2 : 1), w - 2);
  }

  switch (lv) {
    case 1:
      px.r(3, 25, 8, 2, stMd);
      px.r(3, 26, 8, 1, stDk);
      px.r(4, 24, 6, 1, stLt);
      px.r(6, 19, 2, 5, stMd);
      px.p(6, 19, stLt);
      px.r(4, 18, 6, 1, stLt);
      px.r(4, 15, 6, 3, stMd);
      px.r(4, 15, 1, 3, stLt);
      px.r(9, 15, 1, 3, stDk);
      px.r(3, 14, 8, 1, stDk);
      px.r(4, 13, 6, 1, stMd);
      px.p(3, 13, stDk);
      px.p(10, 13, stDk);
      px.r(5, 12, 4, 1, stMd);
      px.r(6, 11, 2, 1, stLt);
      px.r(6, 10, 2, 1, stMd);
      if (side) {
        // Önde (sağda) adak rafı.
        px.r(10, 18, 2, 1, stLt);
        px.p(10, 19, stDk);
      } else {
        px.p(6, 21, stDp);
        px.p(7, 22, stDp);
      }
      if (t.winter) {
        px.r(5, 11, 4, 1, _snow);
        px.r(6, 10, 2, 1, _white);
        px.p(4, 12, _snow);
        px.p(9, 12, _snow);
        px.p(side ? 11 : 4, 17, _snow);
      } else {
        px.p(side ? 9 : 3, 24, _pineDk);
        px.p(side ? 4 : 5, 25, _leaf);
        if (!side) {
          px.p(5, 19, _leaf);
          px.p(5, 18, _leafDk);
        }
        if (_is(t, GardenSeason.autumn)) px.p(side ? 5 : 8, 24, _autRed);
      }
      px.outline(_k);
      if (side) {
        // Hilal pencere.
        shoji(6, 15, 2, 1, dim: true);
        shoji(5, 16, 1, 1, dim: true);
        shoji(6, 17, 2, 1, dim: true);
      } else {
        shoji(6, 16, 2, 1, dim: true);
      }
    case 2:
      px.r(2, 25, 10, 2, stDk);
      px.r(3, 23, 8, 2, stMd);
      px.r(3, 23, 4, 1, stHi);
      px.r(5, 17, 4, 6, stMd);
      px.r(5, 17, 1, 6, stHi);
      px.r(8, 17, 1, 6, stDk);
      px.r(4, side ? 19 : 21, 6, 1, stLt);
      px.r(3, 16, 8, 1, stHi);
      px.r(4, 12, 6, 4, stMd);
      px.r(4, 12, 1, 4, stHi);
      px.r(9, 12, 1, 4, stDk);
      roof(11, 5, stMd, stHi, stDk);
      px.r(5, 8, 4, 1, stLt);
      px.r(6, 6, 2, 2, stHi);
      if (!t.winter) {
        px.r(side ? 8 : 6, 24, 2, 1, _leafDk);
        px.p(side ? 3 : 2, 25, _leaf);
        if (!side) {
          for (final (x, y) in const [(8, 22), (7, 20), (8, 18), (9, 15)]) {
            px.p(x, y, y.isEven ? _leaf : _leafDk);
          }
        }
        if (_is(t, GardenSeason.spring)) px.p(side ? 10 : 8, 23, _rose);
      }
      px.outline(_k);
      if (side) {
        // Yuvarlak ay penceresi.
        shoji(6, 12, 2, 4);
        shoji(5, 13, 4, 2);
      } else {
        // Oymalı taş panel, altında ince ışık aralığı.
        px.r(5, 12, 4, 3, stLt);
        px.p(6, 13, stDk);
        px.p(7, 12, stDk);
        px.p(8, 13, stDk);
        shoji(5, 15, 4, 1);
      }
    case 3:
      px.r(2, 25, 10, 2, stDk);
      px.r(3, 23, 8, 2, stLt);
      px.r(5, 21, 4, 2, stMd);
      px.r(3, 20, 8, 1, _redDk);
      px.r(4, 17, 6, 3, stMd);
      roof(16, 6, stMd, stHi, stDp);
      px.r(4, 11, 6, 3, stLt);
      roof(10, 5, stMd, stHi, stDp);
      px.r(6, 5, 2, 3, _brass);
      px.r(6, 4, 1, 3, _brassHi);
      if (side) {
        px.r(10, 24, 3, 1, stHi);
        px.r(10, 25, 3, 2, stMd);
      } else {
        px.r(6, 23, 2, 2, stDk);
      }
      px.outline(_k);
      if (side) {
        shoji(4, 17, 2, 3);
        shoji(8, 17, 2, 3);
        shoji(5, 11, 1, 3);
        shoji(8, 11, 1, 3);
      } else {
        // Arka kapak: kızıl ahşap, pirinç kulp.
        px.r(5, 17, 4, 3, _redDk);
        px.r(7, 17, 1, 3, _redDp);
        px.p(8, 18, _brassHi);
        shoji(5, 12, 4, 1);
      }
    case 4:
      const jade = Color(0xFF3E6E68);
      const jadeHi = Color(0xFF669E94), jadeDk = Color(0xFF244642);
      px.r(1, 25, 12, 2, stMd);
      px.r(1, 25, 5, 1, stHi);
      px.r(side ? 5 : 4, 26, 1, 1, stDp);
      px.r(9, 26, 1, 1, stDp);
      px.r(2, 24, 10, 1, _redDk);
      if (side) {
        // Merdiven sağda, ön kapının önünde.
        px.r(10, 24, 2, 1, stLt);
        px.r(10, 25, 3, 2, stLt);
        px.r(10, 26, 3, 1, stDk);
      }
      px.r(3, 21, 8, 3, _red);
      px.r(3, 21, 1, 3, _redHi);
      px.r(10, 21, 1, 3, _redDk);
      roof(20, 6, jade, jadeHi, jadeDk);
      px.r(4, 15, 6, 3, _red);
      roof(14, 5, jade, jadeHi, jadeDk);
      px.r(5, 10, 4, 2, _red);
      roof(9, 4, jade, jadeHi, jadeDk);
      px.r(6, 3, 2, 4, _brass);
      px.p(side ? 7 : 6, 2, _brassHi);
      px.r(5, 5, 4, 1, _brassHi);
      px.p(1, 21, _brassHi);
      px.p(12, 21, _brass);
      px.outline(_k);
      if (side) {
        shoji(6, 21, 2, 2);
        shoji(4, 15, 2, 2);
        shoji(8, 15, 2, 2);
        shoji(7, 10, 1, 2);
      } else {
        // Kapısız sırt: dikey kızıl tahtalar ve tunç rozet.
        for (final x in const [5, 8]) {
          px.r(x, 21, 1, 3, _redDp);
        }
        px.r(6, 21, 2, 2, _brass);
        px.p(6, 21, _brassHi);
        shoji(5, 16, 4, 1);
        px.r(6, 10, 2, 2, _redDk);
      }
    default:
      px.r(1, 24, 12, 3, _marb);
      px.r(1, 24, 5, 1, _marbHi);
      px.r(1, 26, 12, 1, _marbDk);
      if (side) {
        px.r(10, 24, 3, 3, _gold);
        px.r(10, 24, 3, 1, _goldHi);
        px.r(10, 26, 3, 1, _goldDk);
        px.r(4, 25, 3, 1, _marbMid);
      } else {
        px.r(3, 25, 8, 1, _gold);
      }
      px.r(2, 20, 10, 4, _red);
      px.r(2, 20, 1, 4, _goldHi);
      px.r(11, 20, 1, 4, _goldDk);
      roof(19, 6, _gold, _goldHi, _goldDk);
      px.p(0, 18, _goldHi);
      px.p(13, 18, _gold);
      px.r(3, 14, 8, 3, _red);
      px.r(3, 14, 1, 3, _goldHi);
      px.r(10, 14, 1, 3, _goldDk);
      roof(13, 5, _gold, _goldHi, _goldDk);
      px.r(4, 8, 6, 3, _red);
      px.r(4, 8, 1, 3, _goldHi);
      px.r(9, 8, 1, 3, _goldDk);
      roof(7, 4, _gold, _goldHi, _goldDk);
      px.r(6, 1, 2, 4, _gold);
      px.p(6, 1, _goldHi);
      px.r(5, 3, 4, 1, _goldHi);
      px.outline(_k);
      if (side) {
        for (final x in const [3, 6, 9]) {
          shoji(x, 21, 2, 2);
        }
        shoji(4, 14, 2, 3);
        shoji(8, 14, 2, 3);
        shoji(6, 8, 2, 3);
      } else {
        // Yaldızlı ejder madalyonu; yalnız dar üst pencereler.
        px.r(5, 21, 4, 3, _gold);
        px.r(5, 21, 2, 1, _goldHi);
        px.p(6, 22, _redDk);
        px.p(7, 22, _redDk);
        px.p(8, 23, _goldDk);
        shoji(4, 15, 2, 1);
        shoji(8, 15, 2, 1);
        shoji(5, 9, 4, 1);
      }
      _gem(px, 6, 1, t, w: 2);
      _fairy(px, 1, 20, t);
      _fairy(px, 12, 20, t);
      _fairy(px, side ? 7 : 2, 14, t, rose: true);
      if (!side) _fairy(px, 11, 14, t, rose: true);
  }
  if (t.dark && lv > 1) {
    px.c.glow(7, 15, 6.5, 5.0 + lv, _glow, side ? .3 : .16, steps: 2);
  }
}

// ── Ateş çukuru ──

void _flame(GPx px, GardenTime t, int fx, int baseY, int height, int halfW) {
  const o = Color(0xFFE07222), y = Color(0xFFF6C840);
  for (var dy = 0; dy < height; dy++) {
    final f = dy / max(1, height - 1);
    final w = max(1, ((1 - f * .82) * halfW * 2 + 1).round());
    final sway = (dy < height - 1 && dy % 3 == 1) ? -1 : 0;
    _f(px, t, fx - w ~/ 2 + sway, baseY - dy, w, 1, o);
    if (w >= 3 && dy < height - 1) {
      final iw = max(1, w - 2);
      _f(px, t, fx - iw ~/ 2, baseY - dy, iw, 1, y);
    }
    if (dy >= 1 && dy <= height ~/ 2) {
      _f(px, t, fx, baseY - dy, 1, 1, _glowCore);
    }
  }
}

void _firePit(GPx px, int dir, int lv, GardenTime t) {
  const cx = 13.0;
  const ash = Color(0xFF3A3030), soot = Color(0xFF281C1C);
  final (stHi, stLt, stMd, stDk, stDp) = _stone(t);
  final side = dir == 1;
  switch (lv) {
    case 1:
      px.ellipse(cx, 18, 8.5, 2.5, stMd);
      for (var x = side ? 6 : 5; x <= 21; x += side ? 4 : 5) {
        px.p(x, 18, stDk);
        px.r(x + 1, 17, side ? 2 : 3, 1, stLt);
        px.p(x + 2, 19, stDk);
      }
      px.ellipse(cx, 17.5, 6.5, 1.5, ash);
      if (side) {
        // Odunlar bize doğru dizili; bir ucu halkadan sağa taşar.
        px.line(9, 18, 14, 16, _woodDk);
        px.r(14, 17, 8, 2, _bark);
        px.r(14, 17, 8, 1, _wood);
        px.r(22, 17, 1, 2, _woodHi);
      } else {
        // Öndeki yedek çalı çırpı demeti.
        px.r(9, 17, 8, 1, _wood);
        px.line(9, 16, 16, 18, _woodDk);
        px.r(5, 19, 7, 2, _bark);
        px.r(5, 19, 7, 1, _woodLt);
        px.p(4, 19, _woodHi);
        px.r(8, 19, 1, 2, _rope);
      }
      if (t.winter) {
        px.r(side ? 5 : 18, 17, 3, 1, _snow);
        px.r(side ? 8 : 5, 19, 2, 1, _snow);
      } else if (_is(t, GardenSeason.autumn)) {
        px.p(side ? 7 : 18, 19, _aut);
      }
      px.outline(_k);
      _flame(px, t, 13, 16, 6, 2);
      if (t.dark) px.c.glow(cx, 16, 8, 5, _glowWarm, .36, steps: 2);
    case 2:
      if (side) {
        // Uzak kütük bank çukurun arkasında.
        px.r(6, 11, 14, 3, _bark);
        px.r(6, 11, 14, 1, _barkLt);
        px.r(6, 13, 14, 1, _barkDk);
        if (t.winter) _cap(px, 7, 11, 12);
      } else {
        for (final x in const [1, 20]) {
          px.r(x, 15, 5, 4, _barkDk);
          px.r(x, 15, 5, 3, _bark);
          px.r(x, 15, 5, 1, _barkLt);
          px.p(x + 2, 16, _barkDk);
          px.p(x + 3, 17, _barkLt);
          if (t.winter) _cap(px, x, 15, 5);
        }
      }
      px.ellipse(cx, 19, 7, 1.8, _brickDp);
      px.r(6, 15, 14, 5, _brick);
      px.r(6, 15, 5, 5, _brickHi);
      px.r(16, 15, 4, 5, _brickDk);
      px.r(6, 17, 14, 1, _brickDp);
      for (final x in side ? const [10, 14, 18] : const [9, 13, 17]) {
        px.r(x, 15, 1, 2, _brickDp);
      }
      px.ellipse(cx, 15, 7.2, 1.8, stLt);
      px.ellipse(cx, 14.8, 5.4, 1.2, const Color(0xFF342624));
      px.line(9, side ? 16 : 15, 16, 14, _woodDk);
      px.line(11, 14, 17, side ? 15 : 16, _wood);
      px.outline(_k);
      if (side) {
        // Yakın kütük bank boydan boya önde.
        _layer(px, (g) {
          g.r(5, 18, 16, 3, _bark);
          g.r(5, 18, 16, 1, _woodLt);
          g.r(5, 20, 16, 1, _barkDk);
          g.r(5, 18, 2, 3, _woodHi);
          g.p(6, 19, _woodDk);
          g.p(11, 19, _barkLt);
          g.p(16, 19, _barkDk);
          if (t.winter) _cap(g, 8, 18, 12);
        });
      } else {
        // Kül kapağı.
        px.r(11, 17, 4, 3, _iron);
        px.r(11, 17, 4, 1, _ironHi);
        px.p(14, 18, _brassHi);
      }
      _flame(px, t, 13, 15, 7, 3);
      if (t.dark) px.c.glow(cx, 14, 10, 6, _glowWarm, .38, steps: 3);
    case 3:
      px.r(2, 18, 22, 3, stMd);
      px.r(2, 18, 8, 1, stHi);
      px.r(2, 20, 22, 1, stDp);
      if (side) {
        // Ocağın yan duvarı; ağzı ve alevi sağda.
        px.r(5, 9, 9, 9, stMd);
        px.r(5, 9, 3, 9, stLt);
        px.r(5, 7, 12, 3, stLt);
        px.r(6, 6, 9, 1, stHi);
        px.r(14, 9, 3, 1, stDk);
        px.r(13, 10, 6, 6, soot);
        px.r(18, 10, 1, 6, stDk);
        px.r(13, 16, 8, 2, stLt);
        px.r(13, 17, 8, 1, stDk);
        for (final (x, y) in const [(8, 11), (11, 13), (7, 15), (10, 8)]) {
          px.r(x, y, 2, 1, stDp);
        }
        px.outline(_k);
        // Yakın odun istifi.
        _layer(px, (g) {
          for (final (x, y) in const [
            (4, 17),
            (7, 17),
            (10, 17),
            (5, 15),
            (8, 15)
          ]) {
            g.r(x, y, 3, 2, _bark);
            g.p(x + 1, y, _woodHi);
            g.p(x + 1, y + 1, _woodLt);
          }
          if (t.winter) _cap(g, 5, 15, 6);
        });
        if (t.winter) _cap(px, 6, 6, 9);
        _flame(px, t, 16, 15, 5, 2);
        if (t.dark) {
          px.lit(14, 16, 5, 1, _glowWarm);
          px.c.glow(17, 13.5, 8, 6, _glowWarm, .42, steps: 3);
        }
      } else {
        for (final x in const [2, 20]) {
          px.r(x, 15, 4, 3, _bark);
          px.r(x, 16, 4, 1, _barkDk);
          px.r(x, 15, 4, 1, _barkLt);
        }
        // Kapalı sırt duvarı ve tepede baca ağzı.
        px.r(6, 9, 14, 9, stMd);
        px.r(6, 9, 4, 9, stLt);
        px.r(17, 9, 3, 9, stDk);
        px.r(7, 7, 12, 2, stLt);
        px.r(9, 5, 8, 2, stHi);
        px.r(11, 5, 4, 1, soot);
        for (final (x, y, w) in const [
          (6, 11, 14),
          (6, 14, 14),
          (6, 17, 14),
        ]) {
          px.r(x, y, w, 1, stDp);
        }
        for (final (x, y) in const [
          (10, 9),
          (15, 9),
          (8, 12),
          (13, 12),
          (17, 12),
          (11, 15),
          (15, 15)
        ]) {
          px.r(x, y, 1, 2, stDp);
        }
        if (t.winter) {
          _cap(px, 7, 7, 4);
          _cap(px, 15, 7, 4);
          _cap(px, 2, 15, 4);
          _cap(px, 20, 15, 4);
        } else {
          px.p(7, 16, _leaf);
          px.p(7, 15, _leafDk);
          px.p(8, 17, _leaf);
        }
        px.outline(_k);
        _f(px, t, 12, 5, 2, 1, _glowWarm);
        if (t.dark) px.c.glow(cx, 6, 6, 4, _glowWarm, .4, steps: 2);
      }
    case 4:
      px.ellipse(cx, 19.2, 10.5, 2, stDk);
      px.ellipse(cx - .5, 18.8, 10, 1.6, stLt);
      px.r(side ? 8 : 7, 16, 2, 4, _iron);
      px.r(side ? 16 : 17, 16, 2, 4, _ironDk);
      px.r(7, 14, 12, 3, _iron);
      px.r(7, 14, 4, 3, _ironHi);
      px.r(16, 14, 3, 3, _ironDk);
      px.r(6, 12, 14, 2, _iron);
      px.r(6, 12, 6, 1, _ironHi);
      px.r(6, 13, 14, 1, _brass);
      if (side) {
        // Askı kenardan: dik bir A; tek şiş ateşe uzanır, kulp solda.
        px.line(9, 19, 12, 2, _iron);
        px.line(18, 19, 15, 2, _ironDk);
        px.r(12, 2, 4, 1, _brassHi);
        px.r(3, 13, 3, 1, _iron);
        px.p(3, 12, _ironHi);
        px.line(23, 11, 17, 7, _woodLt);
        px.r(15, 6, 2, 2, _white);
        px.p(15, 7, _strawLt);
      } else {
        px.line(4, 18, 7, 3, _iron);
        px.line(21, 18, 18, 3, _ironDk);
        px.r(7, 3, 12, 1, _ironHi);
        px.p(7, 3, _brassHi);
        px.p(18, 3, _brass);
        // Askının ortasında çaydanlık.
        px.r(12, 4, 2, 1, _ironHi);
        px.r(11, 5, 4, 2, _brass);
        px.r(11, 5, 2, 1, _brassHi);
        px.p(15, 5, _brassDk);
        // Kor delikleri yerine arma plakası.
        px.r(11, 14, 4, 3, _brassDk);
        px.r(12, 15, 2, 1, _brassHi);
      }
      if (t.winter) {
        _cap(px, 3, 18, 4);
        _cap(px, 19, 18, 4);
      }
      px.outline(_k);
      if (side) {
        _f(px, t, 10, 15, 2, 1, _glowWarm);
        _f(px, t, 14, 15, 2, 1, _glowWarm);
      }
      _flame(px, t, 13, 12, side ? 6 : 5, 3);
      if (t.dark) px.c.glow(cx, 12, 9.5, 7, _glowWarm, .34, steps: 2);
    default:
      px.ellipse(cx, 19, 11.4, 2.2, _marbDk);
      px.ellipse(cx - .3, 18.4, 11, 1.8, _marbHi);
      px.ellipse(cx, 18.2, 8.6, 1.3, _gold);
      px.r(10, 15, 6, 4, _gold);
      px.r(10, 15, 2, 4, _goldHi);
      px.r(14, 15, 2, 4, _goldDk);
      px.r(5, 11, 16, 2, _goldHi);
      px.r(6, 13, 14, 2, _gold);
      px.r(6, 13, 5, 2, _goldLt);
      px.r(17, 13, 3, 2, _goldDk);
      px.r(8, 15, 10, 1, _goldDk);
      if (!side) {
        px.r(3, 11, 2, 1, _goldHi);
        px.p(2, 12, _gold);
        px.r(3, 13, 3, 1, _goldDk);
        px.r(21, 11, 2, 1, _gold);
        px.p(23, 12, _goldDk);
        px.r(20, 13, 3, 1, _goldDk);
      }
      if (t.winter) {
        _cap(px, 2, 18, 4);
        _cap(px, 20, 18, 4);
      }
      px.outline(_k);
      if (side) {
        // Bize bakan kulp halkası; yakut sağ kenarda.
        px.r(11, 12, 4, 4, _goldDp);
        px.r(12, 13, 2, 2, _goldLt);
        px.r(11, 12, 4, 1, _goldHi);
        _gem(px, 15, 17, t);
      } else {
        // Oyma dal: yakut yok.
        px.r(8, 13, 10, 1, _goldDp);
        for (final x in const [9, 12, 15]) {
          px.p(x, 14, _goldDp);
          px.p(x + 1, 12, _goldDp);
        }
        px.r(12, 16, 2, 2, _goldDp);
      }
      _flame(px, t, 13, 11, 6, side ? 3 : 4);
      if (side) {
        _heartEdge(px, 12, 1, 4, t);
      } else {
        // Kıvılcım kalbin sırtı: soluk ve içi boş.
        final h = t.dark ? _gemLit : _roseDk;
        for (final (x, y) in const [
          (12, 1), (14, 1), (11, 2), (13, 2), (15, 2), (12, 3), (14, 3),
          (13, 4), //
        ]) {
          _f(px, t, x, y, 1, 1, h);
        }
      }
      if (t.dark) {
        px.lit(side ? 8 : 19, 4, 1, 1, _gemLit);
        px.lit(side ? 18 : 7, 5, 1, 1, _glowHi);
        px.c.glow(cx, 11, 11.5, 9, _glowWarm, .42, steps: 3);
        px.c.glow(cx, 4, 7, 5, _gemLit, .28, steps: 2);
      } else {
        px.p(side ? 8 : 19, 4, _rose);
        px.p(side ? 18 : 7, 5, _goldHi);
      }
  }
}
