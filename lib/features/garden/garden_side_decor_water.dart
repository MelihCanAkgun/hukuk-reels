// Sulu yapılar (çeşme, kuş banyosu, kuyu): beş seviyenin yan ve arka
// görünümleri. Ön çizimler: garden_look_art_decor.dart, _houses.dart. Su
// yolları garden_anim_art.dart'taki yön tablolarıyla aynı yerdedir.

part of 'garden_side_decor.dart';

void _fountain(GPx px, int dir, int lv, GardenTime t) {
  const cx = 19.0;
  final (stHi, stLt, stMd, stDk, stDp) = _stone(t);
  final (_, lf, _, flA, flB) = _flora(t);
  final side = dir == 1;
  final magic = lv == 5;

  void water(double cy, double rx, double ry) {
    if (magic && t.dark) {
      px.ellipse(cx, cy, rx, ry, _magic, glow: true);
      px.ellipse(cx - 1, cy - .2, rx * .72, ry * .65, _magicHi, glow: true);
      px.ellipse(cx - 1.5, cy - .3, rx * .35, ry * .38, _magicCore, glow: true);
    } else if (t.winter) {
      px.ellipse(cx, cy, rx, ry, magic ? _iceLt : _ice);
      px.ellipse(cx - 1, cy - .3, rx * .7, ry * .65, magic ? _white : _iceLt);
      if (!magic) {
        px.line((cx - 2).round(), cy.round(), (cx + 2).round(), cy.round() + 1,
            _white);
      }
    } else {
      px.ellipse(cx, cy, rx, ry, _waterDp);
      px.ellipse(cx, cy + .2, rx * .94, ry * .8, _water);
      px.ellipse(cx - 1.4, cy, rx * .66, ry * .55, _waterLt);
      px.r((cx - rx * .7).round(), cy.round(), 3, 1, _waterHi);
      px.r((cx + rx * .5).round(), cy.round(), 3, 1, _waterHi);
      if (_is(t, GardenSeason.spring)) {
        px.p((cx - rx * .6).round(), cy.round() + 1, _rose);
        px.p((cx + rx * .6).round(), cy.round(), _roseHi);
      } else if (_is(t, GardenSeason.autumn)) {
        px.r((cx + rx * .45).round(), cy.round() + 1, 2, 1, _aut);
        px.p((cx - rx * .6).round(), cy.round(), _autRed);
      }
    }
  }

  void w(int x, int y, int ww, int h, Color c) =>
      magic && t.dark ? px.lit(x, y, ww, h, c) : px.r(x, y, ww, h, c);

  void jet(int topY, int botY, int spread) {
    final cHi = magic && t.dark ? _magicCore : _white;
    final cMd = magic && t.dark ? _magicHi : _waterHi;
    final cLo = magic && t.dark ? _magic : _waterLt;
    if (t.winter && !magic) {
      px.r(18, topY, 2, 2, _iceLt);
      px.p(18, topY - 1, _white);
      px.r(19 - spread, botY, 1, 3, _icicle);
      px.r(18 + spread, botY, 1, 3, _iceLt);
      return;
    }
    w(18, topY, 2, 1, cHi);
    for (var i = 1; i <= spread; i++) {
      final f = i / spread;
      final y = topY + (f * f * (botY - topY)).round();
      w(18 - i, y, 1, 1, i == 1 ? cHi : (i < spread ? cMd : cLo));
      w(19 + i, y, 1, 1, i == 1 ? cMd : cLo);
    }
  }

  /// Çanaktan inen su: önde iki yanda, yandan bakınca tam ortada.
  void fall(int xL, int xR, int y, int h, {bool splash = false}) {
    if (t.winter && !magic) {
      if (side) {
        px.r(17, y + 1, 1, 3, _icicle);
        px.r(20, y + 1, 1, 2, _iceLt);
      } else {
        px.r(xL + 1, y + 1, 1, 3, _icicle);
        px.r(xR - 1, y + 1, 1, 3, _iceLt);
      }
      return;
    }
    final a = magic && t.dark ? _magicHi : _waterHi;
    final b = magic && t.dark ? _magic : _waterLt;
    if (side) {
      w(18, y, 1, h, a);
      w(19, y, 1, h, b);
      if (splash) w(17, y + h, 4, 1, magic && t.dark ? _magicCore : _white);
    } else {
      w(xL, y, 1, h, a);
      w(xR, y, 1, h, b);
      if (splash) {
        w(xL - 1, y + h, 3, 1, magic && t.dark ? _magicCore : _white);
        w(xR - 1, y + h, 3, 1, a);
      }
    }
  }

  /// Arkadaki su vanası (çark) ve borusu.
  void valve(int x, int y, {bool gold = false}) {
    final hi = gold ? _goldHi : _ironHi, md = gold ? _goldDk : _iron;
    if (side) {
      px.r(x, y, 1, 4, hi);
      px.r(x + 1, y + 1, 2, 2, md);
    } else {
      px.r(x, y, 4, 4, md);
      px.r(x + 1, y, 2, 1, hi);
      px.r(x, y + 1, 1, 2, hi);
      px.r(x + 1, y + 1, 2, 2, gold ? _goldDp : _brass);
    }
  }

  switch (lv) {
    case 1:
      if (side) {
        // Öndeki basamak taşı sağda, vana solda.
        px.r(29, 27, 5, 3, stMd);
        px.r(29, 27, 5, 1, stLt);
        px.r(30, 29, 4, 1, stDp);
        valve(5, 25);
      }
      px.ellipse(cx, 29, 12.2, 2.2, stDk);
      px.r(7, 24, 24, 6, stMd);
      px.r(7, 24, 8, 6, stLt);
      px.r(7, 24, 3, 5, stHi);
      px.r(23, 24, 8, 6, stDk);
      px.r(8, 29, 22, 2, stDk);
      px.r(8, 29, 8, 1, stLt);
      px.r(10, 30, 18, 1, stDp);
      px.r(7, 26, 24, 1, stDp);
      for (final x in side ? const [9, 14, 21, 26] : const [13, 24, 28]) {
        px.r(x, 24, 1, 2, stDp);
        px.r(x + 2, 27, 1, 2, stDp);
      }
      if (!side) {
        // Ahşap bakım kapağı ve vana.
        px.r(15, 25, 8, 5, _woodDk);
        px.r(15, 25, 8, 1, _woodLt);
        px.r(17, 26, 1, 4, _woodDp);
        valve(18, 26);
        if (!t.winter) {
          px.p(9, 29, _leaf);
          px.p(10, 30, _leafDk);
        }
      }
      px.ellipse(cx, 23, 13, 3, stDk);
      px.ellipse(cx - .4, 22.5, 12.6, 2.6, stLt);
      px.ellipse(cx - 2, 21.8, 7, 1.3, stHi);
      water(22.8, 10.4, 1.9);
      px.r(17, 18, 4, 6, stMd);
      px.r(17, 18, 1, 6, stHi);
      px.r(20, 18, 1, 6, stDp);
      px.r(14, 18, 10, 1, stDp);
      px.r(13, 17, 12, 1, stMd);
      px.r(13, 17, 4, 1, stLt);
      px.r(21, 17, 4, 1, stDk);
      px.r(13, 16, 12, 1, stHi);
      px.r(15, 16, 8, 1, t.winter ? _iceLt : _waterLt);
      px.r(18, 13, 2, 4, stLt);
      if (t.winter) {
        _cap(px, 7, 21, 5);
        _cap(px, 26, 21, 5);
        _cap(px, 13, 15, 3);
        _cap(px, 22, 15, 3);
      }
      if (t.christmas) {
        for (var x = 9; x <= 28; x++) {
          px.p(x, 24 + ((x ~/ 5).isEven ? 1 : 0), x.isEven ? _pine : _pineDk);
        }
      }
      px.outline(_k);
      jet(11, 16, 4);
      fall(13, 24, 17, 6, splash: true);
    case 2:
      if (side) {
        px.r(30, 27, 5, 3, stMd);
        px.r(30, 27, 5, 1, stHi);
        px.r(30, 29, 5, 1, stDp);
        valve(3, 24);
      }
      px.r(5, 29, 28, 2, stDk);
      px.r(5, 29, 10, 1, stLt);
      px.r(6, 23, 26, 6, stMd);
      px.r(6, 23, 8, 6, stLt);
      px.r(6, 23, 3, 5, stHi);
      px.r(24, 23, 8, 6, stDk);
      px.r(6, 26, 26, 1, stDp);
      if (side) {
        // Yanda tek büyük pirinç rozet, aralarında taş kabartma.
        px.r(17, 25, 4, 3, _brass);
        px.r(17, 25, 2, 1, _brassHi);
        px.p(20, 27, _brassDk);
        px.r(12, 24, 1, 5, stDp);
        px.r(25, 24, 1, 5, stDp);
      } else {
        // Dövme demir ızgara ve taşma borusu.
        px.r(14, 25, 10, 4, _iron);
        for (var x = 15; x <= 22; x += 2) {
          px.r(x, 26, 1, 2, _ironHi);
        }
        px.r(27, 25, 2, 2, _brass);
        px.p(27, 25, _brassHi);
      }
      px.ellipse(cx, 22.5, 13.8, 3, stDk);
      px.ellipse(cx - .3, 22, 13.4, 2.6, stLt);
      px.ellipse(cx - 2, 21.4, 7.5, 1.3, stHi);
      water(22.2, 11.2, 1.9);
      px.r(16, 17, 6, 6, stMd);
      px.r(16, 17, 2, 6, stHi);
      px.r(20, 17, 2, 6, stDk);
      px.r(11, 16, 16, 2, stMd);
      px.r(11, 16, 6, 1, stHi);
      px.r(12, 18, 14, 1, stDp);
      px.r(13, 16, 12, 1, t.winter ? _iceLt : _waterLt);
      px.r(17, 12, 4, 4, stLt);
      px.r(14, 10, 10, 2, stLt);
      px.r(14, 10, 4, 1, stHi);
      px.r(15, 12, 8, 1, stDk);
      px.r(16, 10, 6, 1, t.winter ? _iceLt : _waterHi);
      px.r(18, 7, 2, 3, _brass);
      px.p(18, 7, _brassHi);
      if (!side) px.r(20, 12, 1, 4, _iron);
      if (t.winter) {
        _cap(px, 6, 20, 6);
        _cap(px, 26, 20, 6);
        _cap(px, 11, 15, 5);
        _cap(px, 22, 15, 5);
        _cap(px, 14, 9, 3);
      }
      px.outline(_k);
      jet(6, 10, 4);
      fall(14, 23, 11, 5);
      fall(11, 26, 17, 6, splash: true);
    case 3:
      px.r(4, 29, 30, 2, _brickDk);
      px.r(5, 23, 28, 6, stLt);
      px.r(5, 23, 9, 6, stHi);
      px.r(25, 23, 8, 6, stDk);
      px.r(5, 27, 28, 2, _brick);
      px.r(5, 27, 10, 1, _brickHi);
      void planter(int x) {
        px.r(x, 27, 4, 3, _brick);
        px.r(x, 27, 4, 1, _brickHi);
        px.r(x, 26, 4, 1, lf);
        px.p(x + 1, 25, side ? flB : flA);
        px.p(x + 2, 25, side ? flA : flB);
        if (t.winter) _cap(px, x, 26, 4);
      }
      if (!side) {
        planter(2);
        planter(32);
        // Tuğla kemerli bakım nişi.
        px.r(15, 24, 8, 5, _brickDk);
        px.r(16, 24, 6, 1, _brickHi);
        px.r(16, 25, 6, 4, _ironDk);
        valve(17, 25);
      }
      px.ellipse(cx, 22.4, 14.2, 3, stDk);
      px.ellipse(cx - .3, 21.8, 13.8, 2.5, _cream);
      px.ellipse(cx - 2, 21.2, 8, 1.3, _creamHi);
      water(22, 11.6, 1.8);
      px.r(16, 18, 6, 5, _creamMid);
      px.r(16, 18, 2, 5, _creamHi);
      px.r(10, 16, 18, 2, _cream);
      px.r(10, 16, 6, 1, _creamHi);
      px.r(11, 18, 16, 1, stDk);
      px.r(12, 16, 14, 1, t.winter ? _iceLt : _waterLt);
      px.r(17, 13, 4, 3, _creamMid);
      px.r(13, 11, 12, 2, _cream);
      px.r(13, 11, 5, 1, _creamHi);
      px.r(14, 13, 10, 1, stDk);
      px.r(15, 11, 8, 1, t.winter ? _iceLt : _waterHi);
      if (side) {
        // Kedi profilden: burun sağda, kuyruk solda kalkık.
        px.r(17, 8, 4, 3, stLt);
        px.r(17, 8, 2, 3, stHi);
        px.r(15, 7, 1, 3, stLt);
        px.p(16, 10, stLt);
        px.r(18, 6, 4, 2, stHi);
        px.p(18, 5, stHi);
        px.p(20, 5, stLt);
        px.p(20, 7, stDp);
        px.p(22, 7, stDk);
      } else {
        // Kedi sırtından: yüz yok, kuyruk ortadan sarkar.
        px.r(17, 8, 4, 3, stLt);
        px.r(17, 6, 4, 2, stHi);
        px.p(17, 5, stHi);
        px.p(20, 5, stLt);
        px.r(19, 8, 1, 3, stDp);
        px.p(20, 10, stDp);
      }
      if (t.winter) {
        _cap(px, 6, 20, 6);
        _cap(px, 26, 20, 6);
        _cap(px, 10, 15, 4);
        _cap(px, 24, 15, 4);
        px.p(side ? 18 : 17, 5, _white);
        px.p(20, 5, _snow);
      }
      px.outline(_k);
      if (side) {
        // Yakın çiçeklik ortada, havuzun önünde.
        _layer(px, (g) {
          g.r(15, 27, 8, 3, _brick);
          g.r(15, 27, 8, 1, _brickHi);
          g.r(15, 29, 8, 1, _brickDk);
          g.r(15, 26, 8, 1, lf);
          for (var x = 15; x < 23; x++) {
            g.p(x, 25, x % 3 == 0 ? lf : (x.isEven ? flA : flB));
          }
          if (t.winter) _cap(g, 15, 26, 8);
        });
      }
      jet(6, 11, 5);
      fall(13, 24, 12, 4);
      fall(10, 27, 17, 5, splash: true);
    case 4:
      px.r(3, 28, 32, 3, _marbDk);
      px.r(3, 28, 12, 2, _marb);
      px.r(4, 23, 30, 6, _marb);
      px.r(4, 23, 10, 6, _marbHi);
      px.r(25, 23, 9, 6, _marbMid);
      if (side) {
        for (final x in const [8, 27]) {
          px.r(x, 25, 3, 2, _rose);
          px.p(x, 25, _roseHi);
        }
      } else {
        // Arka yüzde istiridye kabartması.
        px.r(14, 24, 10, 4, _marbMid);
        px.r(15, 24, 8, 1, _marbHi);
        for (final x in const [15, 17, 20, 22]) {
          px.r(x, 25, 1, 3, _marbDk);
        }
        px.r(18, 25, 2, 3, _marbHi);
        px.r(7, 25, 4, 1, _marbDk);
        px.r(27, 25, 4, 1, _marbDk);
      }
      px.ellipse(cx, 22, 15.2, 3.1, _marbDk);
      px.ellipse(cx - .3, 21.4, 14.8, 2.6, _marbHi);
      water(21.6, 12.6, 1.9);
      px.r(16, 15, 6, 7, _marb);
      px.r(16, 15, 2, 7, _marbHi);
      px.r(20, 15, 2, 7, _marbDk);
      px.r(12, 13, 14, 2, _marbHi);
      px.r(13, 15, 12, 1, _marbDk);
      px.r(14, 13, 10, 1, t.winter ? _iceLt : _waterLt);
      px.r(17, 8, 4, 5, _marbHi);
      px.r(15, 7, 8, 2, _marb);
      px.r(15, 7, 4, 1, _marbHi);
      px.r(18, 4, 2, 3, _rose);
      px.p(18, 4, _roseHi);
      void lamp(GPx g, int x, int y) {
        g.r(x, y + 5, 3, 7, _marbMid);
        g.r(x, y + 5, 1, 7, _marbHi);
        g.r(x, y + 1, 3, 4, _iron);
        g.p(x + 1, y, _brassHi);
      }
      if (!side) {
        // Kuğular sırtını döner: boyunlar dışa, kuyruklar ortaya bakar.
        px.ellipse(8, 19.2, 3, 1.8, _marbHi);
        px.r(8, 19, 4, 1, _marbDk);
        px.p(11, 17, _marbHi);
        px.r(5, 14, 2, 5, _marbHi);
        px.r(4, 13, 2, 2, _marbHi);
        px.p(3, 14, _aut);
        px.ellipse(30, 19.2, 3, 1.8, _marb);
        px.r(26, 19, 4, 1, _marbDk);
        px.p(26, 17, _marb);
        px.r(31, 14, 2, 5, _marb);
        px.r(32, 13, 2, 2, _marbHi);
        px.p(34, 14, _aut);
        lamp(px, 1, 17);
        lamp(px, 34, 17);
      }
      if (t.winter) {
        _cap(px, 12, 12, 4);
        _cap(px, 22, 12, 4);
        if (!side) {
          _cap(px, 7, 18, 4);
          _cap(px, 28, 18, 4);
        } else {
          _cap(px, 4, 21, 5);
          _cap(px, 29, 21, 5);
        }
      }
      px.outline(_k);
      jet(2, 7, 4);
      fall(12, 25, 14, side ? 4 : 6, splash: !side);
      if (side) {
        // Yakın kuğu arkadan, yakın fener havuz duvarının önünde.
        _layer(px, (g) {
          g.ellipse(19, 21, 4, 2.4, _marbHi);
          g.r(16, 21, 2, 1, _marbDk);
          g.r(20, 21, 2, 1, _marbDk);
          g.p(18, 23, _marbMid);
          g.r(20, 16, 2, 4, _marb);
          g.r(20, 15, 2, 2, _marbHi);
          if (t.winter) _cap(g, 16, 19, 4);
        });
        _layer(px, (g) => lamp(g, 24, 18));
        _f(px, t, 25, 20, 1, 2, t.dark ? _glowCore : _glassDay);
        if (t.dark) px.lit(24, 20, 3, 2, _glowHalo);
      } else {
        for (final x in const [2, 35]) {
          _f(px, t, x, 19, 1, 2, t.dark ? _glowCore : _glassDay);
          if (t.dark) px.lit(x - 1, 19, 3, 2, _glowHalo);
        }
      }
    default:
      px.r(2, 29, 34, 2, _goldDk);
      px.r(2, 29, 14, 1, _gold);
      px.r(3, 22, 32, 7, _marb);
      px.r(3, 22, 11, 7, _marbHi);
      px.r(25, 22, 10, 7, _marbMid);
      px.r(3, 23, 32, 1, _gold);
      px.r(3, 23, 14, 1, _goldHi);
      px.r(3, 28, 32, 1, _goldDk);
      for (final x in side ? const [5, 10, 27, 32] : const [5, 11, 26, 32]) {
        px.r(x, 24, 2, 4, _gold);
        px.p(x, 24, _goldHi);
      }
      if (!side) {
        // Yakut yerine altın çelenk arması.
        px.r(16, 24, 6, 4, _goldDk);
        px.r(17, 24, 4, 1, _goldHi);
        px.r(17, 25, 4, 2, _marbHi);
        px.r(18, 27, 2, 1, _gold);
      }
      px.ellipse(cx, 21.8, 16.4, 3.3, _goldDk);
      px.ellipse(cx - .3, 21.2, 16, 2.8, _gold);
      px.ellipse(cx - 2.5, 20.5, 9, 1.4, _goldHi);
      water(21.4, 13.6, 2.1);
      void torch(GPx g, int x, int y) {
        g.r(x, y + 4, 3, 7, _gold);
        g.r(x, y + 4, 1, 7, _goldHi);
        g.r(x, y + 1, 3, 3, _goldLt);
        g.p(x + 1, y, _goldHi);
      }
      if (!side) {
        torch(px, 1, 16);
        torch(px, 34, 16);
        px.ellipse(8.5, 19, 2.5, 1.5, _goldLt);
        px.r(6, 15, 2, 4, _gold);
        px.p(6, 14, _goldHi);
        px.p(5, 14, _gold);
        px.ellipse(29.5, 19, 2.5, 1.5, _gold);
        px.r(30, 15, 2, 4, _goldDk);
        px.p(31, 14, _goldLt);
        px.p(32, 14, _gold);
      }
      px.r(16, 15, 6, 6, _gold);
      px.r(16, 15, 2, 6, _goldHi);
      px.r(20, 15, 2, 6, _goldDk);
      px.r(12, 13, 14, 2, _goldLt);
      px.r(12, 13, 6, 1, _goldHi);
      px.r(13, 15, 12, 1, _goldDk);
      px.r(14, 13, 10, 1, t.dark ? _magicHi : (t.winter ? _iceLt : _waterHi));
      if (side) {
        // Kalp kemeri kenardan: ince altın sütun.
        px.r(17, 2, 4, 10, _gold);
        px.r(17, 2, 1, 10, _goldHi);
        px.r(20, 2, 1, 10, _goldDk);
        px.r(16, 4, 6, 4, _gold);
        px.r(16, 4, 2, 4, _goldHi);
        px.r(21, 4, 1, 4, _goldDk);
      } else {
        for (var y = 2; y <= 11; y++) {
          for (var x = 12; x <= 25; x++) {
            final u = (x + .5 - cx) / 6.2, v = -(y - 6.8) / 4.8;
            final q = u * u + v * v - 1;
            if (q * q * q - u * u * v * v * v > 0) continue;
            // Dolu sırt levhası; kenarı parlak, içi mat altın.
            final ui = u * 6.2 / 4.4, vi = -(y - 6.6) / 3.4;
            final qi = ui * ui + vi * vi - 1;
            final inner = qi * qi * qi - ui * ui * vi * vi * vi <= 0;
            px.p(
                x,
                y,
                inner
                    ? ((x + y).isEven ? _goldDk : _goldDp)
                    : (x < 17 ? _goldHi : _gold));
          }
        }
      }
      px.r(18, 1, 2, 2, _goldHi);
      if (t.winter) {
        _cap(px, 3, 20, 4);
        _cap(px, 31, 20, 4);
      }
      px.outline(_k);
      jet(9, 13, 5);
      fall(12, 25, 14, 7, splash: true);
      if (side) {
        _layer(px, (g) => torch(g, 18, 19));
        _heartEdge(px, 21, 5, 3, t);
        _fairy(px, 19, 20, t);
        _gem(px, 33, 25, t);
      } else {
        _fairy(px, 2, 17, t);
        _fairy(px, 35, 17, t);
        _fairy(px, 13, 3, t, rose: true, halo: false);
        _fairy(px, 24, 3, t, rose: true, halo: false);
      }
      if (t.dark) {
        px.lit(8, 20, 22, 2, _magicHalo);
        px.c.glow(cx, 20.5, 15, 6.5, _magic, .28, steps: 2);
      }
  }
}

// ── Kuş banyosu ──

/// Minik kuş: 'r' sağa, 'l' sola, 'b' sırtı dönük.
void _bird(GPx px, int x, int y, Color body, String face) {
  final hi = _lt(body), dk = _dk(body, .25);
  if (face == 'b') {
    px.r(x, y - 1, 2, 2, body);
    px.p(x, y - 1, hi);
    px.p(x + 1, y, dk);
    return;
  }
  final r = face == 'r';
  px.r(x, y, 2, 1, body);
  px.p(r ? x + 1 : x, y - 1, body);
  px.p(r ? x : x + 1, y, hi);
  px.p(r ? x + 2 : x - 1, y - 1, _gold);
  px.p(r ? x - 1 : x + 2, y, dk);
}

void _birdBath(GPx px, int dir, int lv, GardenTime t) {
  final (stHi, stLt, stMd, stDk, stDp) = _stone(t);
  final (lfDk, lf, _, flA, flB) = _flora(t);
  final side = dir == 1;
  final bird1 = lv == 1 && !_is(t, GardenSeason.summer)
      ? const Color(0xFF8A5A3A)
      : const Color(0xFF3F7FD8);

  /// Üst çanaktan inen su: yandan ortada, arkadan iki yanda.
  void fall(int xL, int xR, int y) {
    if (t.winter) return;
    if (side) {
      px.r(9, y, 1, 4, _waterHi);
      px.r(10, y, 1, 4, _waterLt);
    } else {
      px.r(xL, y, 1, 4, _waterHi);
      px.r(xR, y, 1, 4, _waterLt);
    }
  }

  switch (lv) {
    case 1:
      if (!t.winter && side) _bird(px, 9, 11, bird1, 'b');
      px.r(6, 21, 8, 2, stMd);
      px.r(6, 22, 8, 1, stDk);
      px.r(8, 16, 4, 5, stMd);
      px.r(8, 16, 1, 5, stLt);
      px.r(11, 16, 1, 5, stDk);
      px.r(5, 12, 10, 1, stLt);
      px.r(4, 13, 12, 2, stMd);
      px.r(6, 15, 8, 1, stDk);
      px.r(6, 13, 8, 1, t.winter ? _ice : _water);
      px.p(side ? 11 : 9, 13, t.winter ? _white : _waterLt);
      if (side) {
        // Öne bakan akıtma dudağı sağda.
        px.r(15, 13, 2, 1, stLt);
        px.p(9, 18, stDk);
        px.p(10, 18, stDk);
      } else {
        px.r(9, 14, 2, 2, stDp);
        px.r(8, 19, 4, 1, stDk);
      }
      if (t.winter) {
        _cap(px, side ? 7 : 5, 12, 3);
        _cap(px, 12, 12, 3);
        px.r(side ? 11 : 7, 20, 2, 1, _snow);
      } else {
        if (!side) _bird(px, 6, 11, bird1, 'l');
        if (_is(t, GardenSeason.autumn)) px.p(side ? 7 : 12, 13, _aut);
        px.p(side ? 6 : 13, 20, _leaf);
        if (_is(t, GardenSeason.spring)) px.p(side ? 6 : 13, 19, _rose);
      }
      px.outline(_k);
    case 2:
      px.r(5, 21, 10, 2, stMd);
      px.r(5, 21, 4, 1, stHi);
      px.r(5, 22, 10, 1, stDk);
      px.r(8, 15, 4, 6, stMd);
      px.r(8, 15, 1, 6, stHi);
      px.r(11, 15, 1, 6, stDk);
      px.r(7, side ? 17 : 19, 6, 1, stLt);
      px.r(3, 12, 14, 3, stMd);
      px.r(3, 12, 6, 1, stHi);
      px.r(5, 15, 10, 1, stDp);
      px.r(5, 13, 10, 1, t.winter ? _ice : _water);
      px.r(side ? 10 : 7, 13, 4, 1, t.winter ? _white : _waterLt);
      px.r(8, 10, 4, 3, stMd);
      px.r(8, 10, 1, 3, stHi);
      px.r(11, 10, 1, 3, stDk);
      px.r(7, 8, 6, 2, stLt);
      px.r(7, 8, 3, 1, stHi);
      px.r(8, 8, 4, 1, t.winter ? _iceLt : _waterHi);
      if (!side) {
        // Su borusu gövdenin arkasından çıkar.
        px.r(9, 14, 2, 7, _brass);
        px.r(9, 14, 1, 7, _brassHi);
        px.r(8, 17, 4, 1, _brassDk);
      }
      if (t.winter) {
        _cap(px, 3, 11, 4);
        _cap(px, 13, 11, 4);
        _cap(px, 7, 7, 6);
      } else {
        px.p(side ? 13 : 14, 20, lf);
        px.p(side ? 12 : 13, 20, flA);
        if (side) {
          _bird(px, 14, 11, bird1, 'b');
        } else {
          _bird(px, 14, 11, bird1, 'l');
        }
      }
      px.outline(_k);
      fall(7, 12, 9);
    case 3:
      if (side && !t.winter) {
        _bird(px, 5, 10, const Color(0xFF4F8FD8), 'b');
      }
      px.r(4, 20, 12, 3, _creamMid);
      px.r(4, 20, 5, 1, _creamHi);
      px.r(4, 22, 12, 1, _creamDk);
      px.r(8, 14, 4, 6, _cream);
      px.r(8, 14, 1, 6, _creamHi);
      px.r(11, 14, 1, 6, _creamDk);
      for (final (x, y, c) in side
          ? [(12, 19, lf), (11, 18, lfDk), (8, 16, lf), (9, 17, flA)]
          : [
              (12, 19, lf),
              (10, 18, lfDk),
              (9, 17, lf),
              (8, 16, lfDk),
              (7, 15, lf),
              (11, 19, flB),
            ]) {
        px.p(x, y, c);
      }
      px.r(2, 11, 16, 3, _cream);
      px.r(2, 11, 7, 1, _creamHi);
      px.r(4, 14, 12, 1, _creamDk);
      px.r(4, 12, 12, 1, t.winter ? _ice : _water);
      px.r(side ? 11 : 6, 12, 4, 1, t.winter ? _white : _waterLt);
      if (side) {
        // Kemer kenardan: tek ince demir, tepesinde alem.
        px.r(9, 6, 2, 7, _iron);
        px.r(9, 6, 1, 7, _ironHi);
        px.r(8, 5, 4, 1, _iron);
        px.p(9, 4, _brassHi);
        px.p(10, 4, _brass);
        if (!t.winter) {
          px.p(8, 7, flB);
          px.p(11, 9, lf);
          _bird(px, 14, 10, const Color(0xFFE06834), 'r');
        }
      } else {
        px.r(4, 7, 1, 4, _iron);
        px.r(15, 7, 1, 4, _iron);
        px.r(5, 6, 10, 1, _ironHi);
        px.r(7, 5, 6, 1, _iron);
        // Kemerin arka çaprazları.
        px.p(5, 8, _iron);
        px.p(6, 7, _iron);
        px.p(14, 8, _iron);
        px.p(13, 7, _iron);
        px.p(9, 4, _brass);
        px.p(10, 4, _brassDk);
        if (!t.winter) {
          px.p(6, 6, flB);
          px.p(12, 6, flA);
          _bird(px, 13, 10, const Color(0xFFE06834), 'b');
          _bird(px, 7, 4, const Color(0xFF4F8FD8), 'b');
        }
      }
      if (t.winter) {
        _cap(px, side ? 8 : 6, 5, side ? 4 : 8);
        _cap(px, 2, 10, 4);
        _cap(px, 14, 10, 4);
      }
      px.outline(_k);
    case 4:
      if (side) _bird(px, 12, 10, _rose, 'b');
      px.r(4, 20, 12, 3, _marb);
      px.r(4, 20, 5, 1, _marbHi);
      px.r(4, 22, 12, 1, _marbDk);
      px.r(7, 15, 6, 5, _marb);
      px.r(7, 15, 2, 5, _marbHi);
      px.r(12, 15, 1, 5, _marbDk);
      if (side) {
        // Destek kıvrımı bize bakar.
        px.r(9, 15, 2, 3, _marbMid);
        px.p(9, 17, _marbDk);
      } else {
        px.r(5, 15, 2, 2, _marbMid);
        px.r(13, 15, 2, 2, _marbDk);
        px.r(9, 16, 2, 4, _marbMid);
      }
      px.r(2, 11, 16, 4, _marb);
      px.r(2, 11, 7, 2, _marbHi);
      px.r(4, 15, 12, 1, _marbDk);
      for (var x = side ? 5 : 4; x <= 15; x += side ? 4 : 3) {
        px.r(x, 13, 1, 2, _marbMid);
      }
      px.r(4, 12, 12, 1, t.winter ? _ice : _water);
      px.r(side ? 11 : 5, 12, 4, 1, t.winter ? _white : _waterHi);
      px.r(8, 9, 4, 3, _marb);
      px.r(8, 9, 2, 3, _marbHi);
      px.r(11, 9, 1, 3, _marbDk);
      px.r(6, 7, 8, 2, _marb);
      px.r(6, 7, 4, 1, _marbHi);
      px.r(7, 7, 6, 1, t.winter ? _iceLt : _waterHi);
      if (!side) {
        _bird(px, 3, 10, _rose, 'b');
        _bird(px, 15, 10, const Color(0xFF4FA8E8), 'b');
      }
      if (t.winter) {
        _cap(px, 6, 6, 8);
        px.r(side ? 12 : 4, 19, 3, 1, _snow);
      }
      px.outline(_k);
      fall(6, 13, 8);
      if (side) {
        _layer(px, (g) => _bird(g, 6, 12, const Color(0xFF4FA8E8), 'b'));
        _heartEdge(px, 9, 3, 3, t);
      } else {
        // Kalbin mermer sırtı, ince pembe kenarlı.
        px.r(9, 3, 1, 1, _roseDk);
        px.r(11, 3, 1, 1, _roseDk);
        px.r(9, 4, 3, 1, _roseDk);
        px.p(10, 4, _marbHi);
        px.p(10, 5, _roseDk);
      }
      _fairy(px, 2, 12, t, halo: false);
      _fairy(px, 17, 12, t, halo: false);
    default:
      px.r(3, 20, 14, 3, _marb);
      px.r(3, 20, 6, 1, _marbHi);
      px.r(3, 22, 14, 1, _goldDk);
      px.r(4, 19, 12, 1, _gold);
      px.r(4, 19, 5, 1, _goldHi);
      px.r(8, 15, 4, 4, _gold);
      px.r(8, 15, 1, 4, _goldHi);
      px.r(11, 15, 1, 4, _goldDk);
      if (side) {
        px.r(9, 15, 2, 3, _goldLt);
        px.p(10, 17, _goldDk);
      } else {
        px.r(5, 15, 3, 2, _goldLt);
        px.r(12, 15, 3, 2, _goldDk);
        px.r(7, 20, 6, 2, _goldLt);
        px.r(8, 21, 4, 1, _goldDk);
      }
      px.r(1, 11, 18, 3, _gold);
      px.r(1, 11, 8, 1, _goldHi);
      px.r(3, 14, 14, 1, _goldDk);
      for (final x in side ? const [4, 8, 12, 15] : const [3, 6, 13, 16]) {
        px.p(x, 13, _goldDk);
      }
      _f(px, t, 3, 12, 14, 1, t.dark ? _magic : (t.winter ? _iceLt : _waterLt));
      _f(px, t, side ? 9 : 6, 12, 5, 1, t.dark ? _magicCore : _white);
      if (side) {
        // Altın kemer kenardan tek sütun.
        px.r(9, 4, 2, 7, _gold);
        px.r(9, 4, 1, 7, _goldHi);
        px.r(8, 3, 4, 1, _goldLt);
        _bird(px, 13, 10, _rose, 'b');
      } else {
        px.r(4, 5, 1, 6, _gold);
        px.r(15, 5, 1, 6, _goldDk);
        px.p(5, 4, _gold);
        px.p(14, 4, _goldDk);
        px.r(6, 3, 8, 1, _gold);
        px.r(5, 6, 1, 1, _goldDk);
        px.r(14, 6, 1, 1, _goldDk);
        _bird(px, 2, 10, _rose, 'b');
        _bird(px, 16, 10, const Color(0xFF4FC0F8), 'b');
      }
      if (t.winter) {
        _cap(px, side ? 8 : 6, 2, side ? 4 : 8);
        _cap(px, 3, 19, 4);
      }
      px.outline(_k);
      if (side) {
        _layer(px, (g) => _bird(g, 5, 12, const Color(0xFF4FC0F8), 'b'));
        _heartEdge(px, 9, 1, 4, t);
        _gem(px, 15, 20, t);
        _fairy(px, 9, 8, t);
      } else {
        // Kalbin altın sırtı.
        px.r(9, 1, 1, 1, _goldHi);
        px.r(11, 1, 1, 1, _gold);
        px.r(8, 2, 5, 1, _gold);
        px.r(9, 3, 3, 1, _goldDk);
        px.p(10, 4, _goldDp);
        _fairy(px, 4, 7, t);
        _fairy(px, 15, 7, t);
        _fairy(px, 6, 4, t, rose: true, halo: false);
        _fairy(px, 13, 4, t, rose: true, halo: false);
      }
      if (t.dark) {
        px.lit(2, 11, 16, 2, _magicHalo);
        px.c.glow(10, 12, 8, 5, _magic, .24, steps: 2);
      }
  }
}

// ── Kuyu ──

/// Yuvarlak kuyu gövdesi (rimY..38); [seam] taş dizilişini kaydırır.
void _basin(GPx px, int rimY, int halfW,
    (Color, Color, Color, Color, Color) pal, GardenTime t, int seam,
    {bool brick = false, bool marble = false, bool goldRim = false}) {
  const cx = 15.0;
  final (hi, lt, md, dk, dp) = pal;
  px.ellipse(cx, rimY + 1.0, halfW + .8, 2.2, dk);
  px.ellipse(cx - .3, rimY + .6, halfW + .4, 1.8, goldRim ? _gold : lt);
  if (goldRim) px.ellipse(cx - 1.2, rimY + .3, halfW - 1.5, 1.2, _goldHi);
  px.ellipse(cx, rimY + .8, halfW - 2.4, 1.1, t.winter ? _ice : _waterDp);
  px.r(seam.isOdd ? 14 : 11, rimY, 5, 1, t.winter ? _iceLt : _water);
  if (!t.winter) px.r(seam.isOdd ? 16 : 11, rimY, 2, 1, _waterLt);
  for (var y = rimY + 2; y <= 38; y++) {
    final inset = y == 38 ? 2 : (y == 37 ? 1 : 0);
    final x0 = (cx - halfW + inset).round();
    final x1 = (cx + halfW - inset).round();
    final mortar = brick
        ? (y - rimY) % 2 == 1
        : (!marble && (y == rimY + 5 || y == rimY + 7 + seam % 2));
    for (var x = x0; x <= x1; x++) {
      final course = (y - rimY) ~/ (brick ? 2 : 3);
      final rel = (x - cx) / halfW;
      var col = rel < -.35
          ? ((y - rimY + seam) % 3 == 0 ? hi : lt)
          : (rel > .35 ? dk : md);
      if (mortar || (!marble && (x + seam + course * 3) % 5 == 0)) col = dp;
      if (marble && (x + seam) % 4 == 0) col = dk;
      px.p(x, y, col);
    }
  }
  if (goldRim) {
    px.r(15 - halfW + 1, rimY + 2, halfW * 2 - 1, 1, _gold);
    px.r(15 - halfW + 2, 37, halfW * 2 - 3, 1, _goldDk);
  }
}

void _bucket(GPx px, int x, int y, GardenTime t, {bool gold = false}) {
  final hi = gold ? _goldHi : _woodLt, md = gold ? _gold : _wood;
  final dk = gold ? _goldDk : _woodDk;
  px.r(x + 1, y, 4, 1, gold ? _goldHi : _ironHi);
  px.r(x, y + 1, 6, 2, md);
  px.r(x, y + 1, 2, 2, hi);
  px.r(x + 5, y + 1, 1, 2, dk);
  px.r(x + 1, y + 1, 4, 1, t.winter ? _iceLt : (gold ? _goldHi : _water));
  px.r(x, y + 2, 6, 1, gold ? _goldDp : _iron);
  px.r(x + 1, y + 3, 4, 1, md);
}

void _well(GPx px, int dir, int lv, GardenTime t) {
  final st = _stone(t);
  final (sHi, sLt, _, sDk, _) = st;
  final (lfDk, lf, _, flA, flB) = _flora(t);
  final side = dir == 1;
  final seam = side ? 2 : 1;
  const marble = (_marbHi, _marbHi, _marb, _marbDk, _marbDp);

  void hangLantern(GPx g, int x, int y) {
    g.r(x, y, 3, 1, _goldHi);
    g.r(x, y + 1, 3, 2, _gold);
    g.r(x + 1, y + 1, 1, 2, _glassDay);
    g.r(x, y + 3, 3, 1, _goldDk);
  }

  void litLantern(int x, int y) {
    if (!t.dark) return;
    px.lit(x - 1, y + 1, 5, 2, _gemHalo);
    px.lit(x, y + 1, 3, 2, _gemLit);
    px.lit(x + 1, y + 1, 1, 2, _gemLitCore);
  }

  void icicles(int y) {
    if (!t.winter) return;
    for (final (x, len) in side
        ? const [(7, 1), (12, 2), (20, 1), (24, 2)]
        : const [(6, 1), (9, 2), (18, 1), (24, 1)]) {
      px.r(x, y, 1, len, _icicle);
    }
  }

  switch (lv) {
    case 1:
      if (side) {
        // Kova uzak kenarda, ipi bize sarkar.
        _bucket(px, 12, 25, t);
        px.r(14, 24, 1, 2, _rope);
      }
      _basin(px, 29, 8, st, t, seam);
      if (side) {
        px.r(17, 29, 1, 4, _rope);
        px.r(17, 33, 2, 1, _ropeDk);
        // Sağda (önde) basma taşı.
        px.r(23, 36, 4, 2, sLt);
        px.r(23, 37, 4, 1, sDk);
      } else {
        _bucket(px, 7, 25, t);
        px.r(10, 24, 1, 2, _rope);
        // Kova halkası ve yosunlu çatlak.
        px.r(14, 32, 3, 3, _iron);
        px.p(15, 33, sLt);
      }
      if (!t.winter) {
        px.p(side ? 11 : 18, 37, _leafDk);
        px.p(side ? 12 : 19, 37, _leaf);
        px.p(side ? 20 : 11, 35, _leafDk);
        if (!side) px.p(12, 36, _leaf);
      } else {
        _cap(px, side ? 7 : 14, 28, side ? 4 : 6);
        _cap(px, 20, 28, 3);
      }
      px.outline(_k);
    case 2 || 3:
      final big = lv == 3;
      final rim = big ? 29 : 30, half = big ? 9 : 8;
      final top = big ? 7 : 11, eave = big ? 17 : 19;
      final pHi = big ? _barkLt : _woodLt, pMd = big ? _bark : _wood;
      final pDk = big ? _barkDk : _woodDk;
      final axle = big ? 20 : 22;
      if (side) {
        // Mil derinliğe uzanır; kova tam ortada asılı.
        px.r(12, axle, 6, 2, _rope);
        px.p(12, axle, _ropeDk);
        px.p(17, axle + 1, _ropeDk);
        px.r(14, axle + 2, 1, 3, _rope);
      } else {
        for (final x in big ? const [6, 22] : const [7, 21]) {
          px.r(x, eave, 2, 12, pMd);
          px.r(x, eave, 1, 12, pHi);
          px.r(x + 1, eave, 1, 12, pDk);
        }
        px.r(9, axle, 12, 2, pMd);
        px.r(9, axle, 12, 1, _woodLt);
        px.r(13, axle, 4, 2, _rope);
        px.r(14, axle + 2, 1, 2, _rope);
        // Çevirme kolu arkadan solda görünür.
        if (big) {
          px.ellipse(4.5, 21, 2.4, 2.8, _iron);
          px.ellipse(4.5, 21, 1.3, 1.5, _ironHi);
          px.p(4, 21, _brassHi);
        } else {
          px.r(5, 22, 2, 1, _ironHi);
          px.r(5, 22, 1, 4, _iron);
          px.r(4, 25, 2, 1, _woodLt);
        }
      }
      _bucket(px, 12, big ? 24 : 25, t);
      _basin(px, rim, half,
          big ? (_brickHi, _brickHi, _brick, _brickDk, _brickDp) : st, t, seam,
          brick: big);
      if (big) {
        px.ellipse(15, 29.6, 9.4, 1.7, sLt);
        px.ellipse(15, 29.8, 6.4, 1, t.winter ? _ice : _waterDp);
        if (!t.winter) px.r(side ? 15 : 11, 29, 4, 1, _waterLt);
        px.r(5, 37, 20, 2, sLt);
        px.r(5, 37, 10, 1, sHi);
        px.r(5, 38, 20, 1, sDk);
        for (final x in side ? const [8, 13, 18, 22] : const [7, 15, 21]) {
          px.r(x, 37, 1, 2, sDk);
        }
      }
      if (!side) {
        // Arka yüzde demir taşma ağzı.
        px.r(13, 33, 4, 3, _iron);
        px.r(13, 33, 4, 1, _ironHi);
        px.r(14, 34, 2, 1, t.winter ? _iceLt : _waterLt);
      }
      if (!t.winter) {
        px.p(side ? 20 : 9, 36, _leafDk);
        px.p(side ? 21 : 10, 36, _leaf);
      } else {
        _cap(px, 7, rim - 1, 4);
        _cap(px, 19, rim - 1, 4);
      }
      if (side) {
        // Yakın direk önde: payandaları saçağa açılır, çarkı bize bakar.
        px.r(14, eave, 2, rim - eave + 4, pMd);
        px.r(14, eave, 1, rim - eave + 4, pHi);
        px.r(15, eave, 1, rim - eave + 4, pDk);
        px.line(13, eave + 3, 10, eave, pMd);
        px.line(16, eave + 3, 19, eave, pDk);
        if (big) {
          px.ellipse(15, 21.5, 3.6, 3.6, _iron);
          px.ellipse(15, 21.5, 2.4, 2.4, _ironHi);
          px.r(14, 19, 2, 5, _iron);
          px.r(12, 21, 6, 1, _iron);
          px.p(14, 21, _brassHi);
          px.r(18, 23, 1, 2, _woodHi);
        } else {
          px.r(14, axle, 2, 2, _ironHi);
          px.r(16, axle, 3, 1, _iron);
          px.r(18, axle, 1, 3, _iron);
          px.r(18, axle + 3, 2, 1, _woodLt);
        }
      }
      // Yandan düz mahyalı eğimli çatı, arkadan üçgen.
      final (rHi, rMd, rDk, rEd) = big
          ? (_tileHi, _tile, _tileDk, _tileEdge)
          : (_shingleHi, _shingle, _shingleDk, _shingleEdge);
      _roof(
          px,
          15,
          top,
          eave,
          side ? (big ? 7.6 : 7.4) : 1,
          side ? (big ? 10.4 : 9.6) : (big ? 11.8 : 10.6),
          rHi,
          rMd,
          rDk,
          rEd,
          t,
          snowUp: side ? 3 : 2,
          seam: side ? 0 : 2);
      if (big) {
        px.r(side ? 8 : 14, 6, side ? 14 : 2, 1, _brassHi);
        px.r(side ? 5 : 5, 17, 20, 1, _woodLt);
      } else {
        px.r(7, 19, 16, 1, _woodDp);
      }
      if (!side) {
        // Çatı arkasında küçük havalandırma kapağı.
        px.r(14, eave - 4, 3, 2, rEd);
        px.p(14, eave - 4, rHi);
      }
      if (t.christmas && !big) {
        for (var x = 8; x <= 21; x++) {
          px.p(x, 19 + (side ? x % 3 ~/ 2 : 0), x.isEven ? _pine : _pineDk);
        }
      }
      px.outline(_k);
      icicles(eave + 1);
    case 4:
      if (!side) {
        for (final x in const [5, 22]) {
          px.r(x, 15, 3, 14, _marb);
          px.r(x, 15, 1, 14, _marbHi);
          px.r(x + 2, 15, 1, 14, _marbDk);
          px.r(x - 1, 15, 5, 1, _marbHi);
        }
        px.r(8, 16, 14, 1, _ironHi);
        px.r(8, 19, 14, 2, _iron);
        px.r(13, 19, 4, 2, _rope);
        hangLantern(px, 19, 21);
      } else {
        px.r(8, 16, 14, 1, _iron);
        px.r(12, 19, 6, 2, _rope);
      }
      px.r(14, 21, 1, 3, _rope);
      _bucket(px, 12, 23, t);
      _basin(px, 28, 10, marble, t, seam, marble: true);
      px.r(4, 37, 22, 2, sLt);
      px.r(4, 37, 11, 1, sHi);
      px.r(4, 38, 22, 1, sDk);
      if (side) {
        // Yakın sütun ortada, gülleri sarmal; çiçek şeridi sağ kenarda.
        px.r(13, 15, 4, 18, _marb);
        px.r(13, 15, 1, 18, _marbHi);
        px.r(16, 15, 1, 18, _marbDk);
        px.r(12, 15, 6, 1, _marbHi);
        px.r(12, 32, 6, 2, _marbMid);
        px.r(12, 32, 6, 1, _marbHi);
        px.line(13, 31, 16, 28, lfDk);
        px.line(16, 27, 13, 24, lf);
        px.line(13, 23, 16, 20, lfDk);
        px.line(16, 19, 14, 17, lf);
        for (final (x, y, c) in [
          (15, 29, flA),
          (14, 25, flB),
          (14, 22, flA),
          (16, 18, flB)
        ]) {
          px.p(x, y, c);
        }
        for (var y = 30; y <= 34; y++) {
          px.p(24, y, y.isEven ? lf : lfDk);
          if (y.isEven) px.p(25, y, flA);
        }
      } else {
        // Arkada çiçek yok: mermer arma ve seyrek sarmaşık.
        px.r(12, 31, 7, 5, _marbMid);
        px.r(12, 31, 7, 1, _marbHi);
        px.r(14, 33, 3, 2, _brass);
        px.p(14, 33, _brassHi);
        px.line(5, 28, 7, 22, lfDk);
        px.line(24, 28, 22, 18, lf);
        px.p(6, 25, flB);
        px.p(23, 23, flA);
      }
      // Kavisli mor çatı; yanda kısa mahya.
      for (var y = 5; y <= 15; y++) {
        final f = (y - 5) / 10.0;
        final h =
            side ? 5.5 + f * f * 6.4 + f * .8 : 1.5 + f * f * 11.8 + f * .8;
        final x0 = (15.0 - h).round(), x1 = (15.0 + h).round();
        final lower = (15 - y).isEven;
        for (var x = x0; x <= x1; x++) {
          var col = lower ? _plumDk : _plum;
          if (!lower && x < (side ? 12 : 14)) col = _plumHi;
          if (!side && (x == 15 && y > 7)) col = _plumEdge;
          if (side && (x == 10 || x == 19) && !lower) col = _plumEdge;
          if (x == x0 || x == x1 || y == 15) col = _plumEdge;
          if (t.winter && y <= 12 + (x ~/ 3) % 2) {
            col = x > 18 ? _snowSh : (y <= 7 ? _white : _snow);
          }
          px.p(x, y, col);
        }
      }
      if (side) {
        px.r(10, 4, 10, 1, _gold);
        px.p(10, 3, _goldHi);
        px.p(19, 3, _gold);
      } else {
        px.r(14, 3, 2, 2, _gold);
        px.p(14, 3, _goldHi);
      }
      px.r(side ? 4 : 3, 15, side ? 22 : 24, 1, _marbHi);
      if (side) hangLantern(px, 20, 17);
      px.outline(_k);
      final (lx, ly) = side ? (20, 17) : (19, 21);
      litLantern(lx, ly);
      if (t.dark) {
        px.c.glow(lx + 1.5, ly + 2.0, 5.5, 4.5, const Color(0xFFFFA0C0), .32,
            steps: 2);
      }
    default:
      if (!side) {
        for (final x in const [4, 23]) {
          px.r(x, 14, 3, 14, _marb);
          px.r(x, 14, 1, 14, _marbHi);
          px.r(x + 2, 14, 1, 14, _marbDk);
          px.r(x - 1, 14, 5, 1, _gold);
          px.r(x, 26, 3, 1, _gold);
        }
        px.r(7, 15, 16, 1, _goldHi);
        px.r(7, 18, 16, 2, _gold);
        px.r(13, 18, 4, 2, _goldHi);
      } else {
        px.r(6, 15, 18, 1, _goldHi);
        px.r(12, 18, 6, 2, _goldHi);
      }
      px.r(14, 20, 1, 3, _goldLt);
      _bucket(px, 12, 22, t, gold: true);
      _basin(px, 27, 10, marble, t, seam, marble: true, goldRim: true);
      px.r(3, 36, 24, 2, _marb);
      px.r(3, 36, 12, 1, _marbHi);
      px.r(2, 37, 26, 2, _marbDk);
      px.r(2, 37, 26, 1, _gold);
      if (side) {
        px.r(13, 14, 4, 18, _marb);
        px.r(13, 14, 1, 18, _marbHi);
        px.r(16, 14, 1, 18, _marbDk);
        px.r(12, 14, 6, 2, _gold);
        px.r(12, 31, 6, 2, _gold);
        px.r(12, 31, 3, 1, _goldHi);
        for (final (x, y, c) in [
          (13, 29, lf), (14, 28, flA), (16, 26, lf), (15, 25, flB), //
          (13, 23, lf), (14, 22, flA), (16, 20, lf), (15, 19, flB),
        ]) {
          px.p(x, y, c);
        }
        hangLantern(px, 8, 17);
        hangLantern(px, 19, 17);
      } else {
        for (final sx in const [5, 24]) {
          px.p(sx, 20, lf);
          px.p(sx, 19, flB);
          px.p(sx, 24, lf);
          px.p(sx, 23, flA);
        }
        // Kalp madalyon önde kalır; arkada altın dilek kitabesi.
        px.r(11, 31, 8, 4, _goldDk);
        px.r(11, 31, 8, 1, _goldHi);
        px.r(12, 32, 6, 2, _goldLt);
        px.r(13, 33, 4, 1, _goldDp);
        hangLantern(px, 8, 20);
        hangLantern(px, 19, 20);
      }
      for (var y = 5; y <= 14; y++) {
        final f = (y - 5) / 9.0;
        final h = (side ? 4.5 : 2.0) + sin(f * pi * .55) * (side ? 8.4 : 11.5);
        final x0 = (15.0 - h).round(), x1 = (15.0 + h).round();
        final lower = (14 - y).isEven;
        for (var x = x0; x <= x1; x++) {
          var col = lower ? _goldDk : _gold;
          if (!lower && x < 13) col = _goldLt;
          if (side && (x == 11 || x == 18)) col = _goldHi;
          if (!side && (x == 10 || x == 19)) col = _goldHi;
          if (x == x0 || x == x1 || y == 14) col = _goldDp;
          if (t.winter && y <= 10 + (x ~/ 3) % 2) {
            col = x > 18 ? _snowSh : (y <= 6 ? _white : _snow);
          }
          px.p(x, y, col);
        }
      }
      px.r(side ? 3 : 2, 14, side ? 24 : 26, 1, _goldHi);
      if (side) {
        px.r(14, 1, 3, 4, _gold);
      } else {
        px.r(14, 1, 1, 1, _goldHi);
        px.r(16, 1, 1, 1, _gold);
        px.r(13, 2, 5, 1, _gold);
        px.r(14, 3, 3, 1, _goldDk);
        px.p(15, 4, _goldDp);
      }
      px.outline(_k);
      if (side) _heartEdge(px, 15, 1, 4, t);
      litLantern(8, side ? 17 : 20);
      litLantern(19, side ? 17 : 20);
      for (final (x, y) in side
          ? const [(9, 27), (11, 28), (19, 27), (21, 28), (12, 23), (18, 29)]
          : const [
              (10, 28),
              (12, 27),
              (16, 28),
              (18, 27),
              (20, 28),
              (16, 23)
            ]) {
        _f(px, t, x, y, 1, 1, t.dark ? _glowCore : _goldHi);
        if (t.dark) px.lit(x - 1, y, 3, 1, _glowHalo);
      }
      if (t.dark) {
        px.c.glow(15, 27.5, 9, 4.5, const Color(0xFFFFDE66), .48, steps: 2);
        px.c.glow(15, 16, 10, 6, const Color(0xFFFFB0C8), .28, steps: 2);
      }
      for (final (x, y, r) in side
          ? const [
              (6, 15, true),
              (10, 15, false),
              (19, 15, false),
              (23, 15, true)
            ]
          : const [
              (4, 15, true),
              (9, 15, false),
              (20, 15, false),
              (25, 15, true)
            ]) {
        _fairy(px, x, y, t, rose: r, halo: false);
      }
  }
}
