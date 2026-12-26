// Çardak, tırmalama ağacı ve korkuluk: beş seviyenin yan ve arka
// görünümleri. Ön çizimler: garden_look_art_houses.dart (çardak),
// garden_look_art_decor.dart (ağaç), garden_decor_built.dart (korkuluk).

part of 'garden_side_decor.dart';

// ── Çardak ──

/// Çardağın çatısı, saçağı ve direkleri dört yanda aynıdır (ışık dizisi de);
/// giriş yandan sağda, arkadan görünmez, orta göz korkulukla kapanır.
void _gazebo(GPx px, int dir, int lv, GardenTime t) {
  final front = paintHousesLook('gazebo', 0, 0, lv, t);
  if (front != null) px.c.blit(front, 0, 0);
  final side = dir == 1;
  final wide = lv >= 3;
  final (sHi, sLt, sMd, sDk, sDp) = _stone(t);
  final (lfDk, lf, lfHi, flA, flB) = _flora(t);
  final (hi, lt, md, dk) = switch (lv) {
    1 => (_woodHi, _woodLt, _wood, _woodDk),
    2 => (_creamHi, _cream, _creamMid, _creamDk),
    3 => (sHi, sLt, sMd, sDk),
    _ => (_marbHi, _marb, _marbMid, _marbDk),
  };
  final g = GPx.size(px.c.width, px.c.height, px.tint);

  // Basamakların yeri: kesintisiz döşeme kenarı ve temel.
  g.r(20, 46, 15, 1, md);
  g.r(20, 47, 15, 1, lv == 5 ? _gold : lt);
  g.r(20, 48, 15, 3, md);
  if (lv == 1) {
    g.r(20, 51, 15, 2, _woodDp);
  } else {
    g.r(20, 51, 15, 1, lv == 5 ? _goldDk : sLt);
    g.r(20, 52, 15, 1, sDk);
    g.r(side ? 24 : 27, 51, 1, 2, sDp);
    g.r(side ? 31 : 33, 51, 1, 2, sDp);
  }

  // Kapalı orta göz.
  final a = lv == 1 || lv == 2 ? 22 : (lv == 4 ? 21 : (lv == 5 ? 23 : 22));
  final b = lv == 5 ? 30 : (lv == 4 ? 32 : (lv == 3 ? 31 : 30));
  final w = b - a + 1;
  g.r(a, 38, w, 8, _k);
  g.r(a, 39, w, 1, lv == 4 ? _ironHi : (lv == 5 ? _gold : hi));
  g.r(a, 40, w, 1, lv == 4 ? _iron : dk);
  if (side) {
    // Yanda önünkinden seyrek, çapraz bağlı korkuluk.
    final bar = lv == 4 ? _iron : md, barHi = lv == 4 ? _ironHi : lt;
    for (var x = a; x <= b; x += 3) {
      g.r(x, 41, 1, 5, x < 26 ? barHi : bar);
    }
    g.r(a, 43, w, 1, bar);
    switch (lv) {
      case 1:
        // Tırabzana asılı saksı.
        g.r(24, 39, 5, 3, _brick);
        g.r(24, 39, 5, 1, _brickHi);
        g.r(24, 38, 5, 1, lf);
        g.p(25, 37, flA);
        g.p(27, 37, flB);
      case 2:
        g.r(25, 41, 3, 4, _cream);
        g.r(25, 42, 3, 1, _rose);
        g.p(26, 43, _roseDk);
      case 3:
        g.r(24, 41, 5, 5, sLt);
        g.r(24, 41, 1, 5, sHi);
        g.r(25, 42, 3, 3, sDk);
        g.p(26, 43, sHi);
      case 4:
        for (final (x, c) in [(22, flA), (25, flB), (28, flA), (31, flB)]) {
          g.p(x, 38, c);
          g.p(x, 39, lf);
          g.p(x + 1, 40, lfHi);
        }
      default:
        g.r(25, 41, 4, 5, _marb);
        g.r(25, 41, 4, 1, _goldHi);
        g.r(26, 43, 2, 2, _gold);
    }
  } else {
    // Arkada dolu pano ve seviyesine göre süsü.
    g.r(a, 41, w, 5, lv == 4 ? _ironDk : lt);
    g.r(b, 41, 1, 5, lv == 4 ? _iron : dk);
    switch (lv) {
      case 1:
        // Çapraz ahşap kafes.
        for (var i = 0; i < 5; i++) {
          g.p(23 + i, 41 + i, _woodDp);
          g.p(27 - i + 1, 41 + i, _woodDp);
        }
        g.r(24, 48, 5, 3, _woodDk);
        g.r(24, 48, 5, 1, _woodHi);
        g.p(27, 49, _brassHi);
      case 2:
        g.r(24, 42, 5, 3, _creamHi);
        g.r(25, 42, 3, 2, _rose);
        g.p(25, 42, _roseHi);
        g.p(26, 44, _roseDk);
        g.p(23, 44, _leaf);
        g.p(29, 43, _leaf);
      case 3:
        // Taş çiçek teknesi.
        g.r(23, 46, 8, 4, sMd);
        g.r(23, 46, 8, 1, sHi);
        g.r(23, 49, 8, 1, sDp);
        for (var x = 23; x <= 30; x++) {
          g.p(x, 45, x.isEven ? lf : lfDk);
          if (x % 3 == 0) g.p(x, 44, x.isEven ? flA : flB);
        }
      case 4:
        // Gül çardağı kafesi, döşemeye kadar iner.
        for (var x = 22; x <= 31; x += 3) {
          g.r(x, 41, 1, 6, _ironHi);
        }
        for (final (x, y) in const [
          (22, 45), (23, 44), (24, 42), (26, 43), (27, 45), (29, 42),
          (30, 44), //
        ]) {
          g.r(x, y, 2, 1, lf);
          g.p(x, y - 1, x.isEven ? flA : flB);
          g.p(x + 1, y + 1, lfHi);
        }
      default:
        g.r(24, 42, 6, 3, _red);
        g.r(24, 42, 6, 1, _redHi);
        g.r(25, 45, 4, 3, _redDk);
        g.r(26, 43, 2, 2, _goldHi);
        g.r(24, 48, 1, 1, _gold);
        g.r(29, 48, 1, 1, _gold);
    }
  }

  // Çatıda yön işareti: yanda küçük çatı penceresi, arkada bakım kapağı.
  if (side) {
    final x = 34;
    if (lv == 4) {
      // Havalandırma için aralık duran cam kanat.
      g.r(x - 1, 21, 7, 1, _white);
      g.r(x, 22, 7, 1, _ironHi);
      g.r(x + 1, 23, 6, 2, _ironDk);
    } else {
      g.r(x, 22, 5, 1, lv == 5 ? _goldHi : hi);
      g.r(x - 1, 23, 7, 1, dk);
      g.r(x, 24, 5, 3, lv == 5 ? _goldDk : md);
      g.r(x + 1, 24, 3, 2, _k);
      _f(g, t, x + 1, 24, 2, 2, t.dark ? _glowHi : _glassDay);
      if (t.winter) _cap(g, x - 1, 22, 6);
    }
  } else {
    if (lv == 4) {
      g.r(22, 21, 11, 7, _iron);
      g.r(22, 21, 11, 1, _ironHi);
      g.r(23, 22, 4, 5, _brassDk);
      g.r(28, 22, 4, 5, _brassDk);
      g.r(23, 22, 4, 1, _brassHi);
      g.r(28, 22, 4, 1, _brass);
    } else {
      final e = switch (lv) {
        1 => _shingleEdge,
        2 => _tileEdge,
        3 => _stWinDp,
        _ => _goldDp,
      };
      g.r(24, 22, 7, 5, e);
      g.r(25, 23, 5, 3, lv == 5 ? _tile : (lv == 3 ? _stWin : md));
      g.r(25, 23, 5, 1, lv == 5 ? _tileHi : (lv == 3 ? _stWinLt : lt));
      g.p(29, 24, _brassHi);
      if (t.winter) _cap(g, 24, 22, 7);
    }
  }
  if (t.dark) {
    g.c.glow(27.0, 38.0, 18.0, 12.0, const Color(0xFFFFCF7A), .42, steps: 3);
  }
  px.blit(g, 0, 0);

  if (side) {
    // Merdiven sağ yanda, girişin önünde.
    _layer(px, (s) {
      final x = wide ? 46 : 45;
      s.r(x, 48, 3, 5, lt);
      s.r(x, 48, 3, 1, hi);
      s.r(x + 3, 50, 3, 3, md);
      s.r(x + 3, 50, 3, 1, hi);
      s.r(x, 52, 6, 1, dk);
      if (lv == 5) {
        s.r(x + 1, 48, 2, 2, _red);
        s.r(x + 3, 50, 3, 1, _red);
        s.r(x + 5, 50, 1, 3, _redDk);
      }
      if (t.winter) {
        _cap(s, x, 48, 2);
        _cap(s, x + 4, 50, 2);
      }
    });
  } else if (t.winter) {
    _cap(px, a, 38, w);
  }
}

// ── Tırmalama ağacı ──

void _catTree(GPx px, int dir, int lv, GardenTime t) {
  final cp = switch (t.season) {
    GardenSeason.spring => const Color(0xFF8CC08A),
    GardenSeason.summer => const Color(0xFF6FA8DC),
    GardenSeason.autumn => const Color(0xFFC9783A),
    GardenSeason.winter => const Color(0xFFB84A5A),
  };
  final cHi = _lt(cp), cDk = _dk(cp);
  const rope = Color(0xFFC8A46A), ropeDk = Color(0xFFA07E48);
  const hole = Color(0xFF3A2A3E), holeHi = Color(0xFF5A4A5E);
  final side = dir == 1;

  void post(GPx g, int x, int y, int w, int h) {
    g.r(x, y, w, h, rope);
    for (var yy = y + 1; yy < y + h; yy += 2) {
      g.r(x, yy, w, 1, ropeDk);
    }
    g.r(x + w - 1, y, 1, h, ropeDk);
  }

  void slab(GPx g, int x, int y, int w, {int h = 3}) {
    g.r(x, y, w, h, cp);
    g.r(x, y, w, 1, cHi);
    g.r(x, y + h - 1, w, 1, cDk);
    if (t.winter) _cap(g, x, y - 1, w);
  }

  /// Halı kaplı yuva: yandan deliğin yalnız kenarı, arkadan dikişi görünür.
  void nest(GPx g, int x, int y, int w, int h) {
    g.r(x, y, w, h, cp);
    g.r(x, y, w, 1, cHi);
    g.r(x + w - 1, y + 1, 1, h - 1, cDk);
    if (side) {
      g.r(x + w - 2, y + 2, 2, h - 4, hole);
      g.p(x + w - 2, y + 2, holeHi);
      g.r(x + 2, y + 2, 1, h - 3, cDk);
    } else {
      final cx = x + w ~/ 2;
      for (var yy = y + 1; yy < y + h; yy += 2) {
        g.p(cx, yy, cDk);
        g.p(cx + 1, yy, cHi);
      }
      g.r(x + 1, y + h - 2, w - 2, 1, cDk);
    }
    if (t.winter) _cap(g, x, y - 1, w);
  }

  void toy(GPx g, int x, int y, {bool bell = false}) {
    g.r(x, y, 1, 3, _woodDk);
    if (bell) {
      g.r(x - 1, y + 3, 2, 2, _gold);
      g.p(x - 1, y + 3, _goldHi);
    } else {
      g.ellipse(x + .5, y + 4.0, 1.5, 1.2, _rose);
      g.p(x, y + 3, _roseHi);
    }
  }

  /// Krem duvarlı kulübe: yandan yuvarlak pencere, arkadan ahşap kaplama.
  void wall(GPx g, int x, int y, int w, int h, {bool window = true}) {
    g.r(x, y, w, h, _cream);
    g.r(x, y, 2, h, _creamHi);
    g.r(x + w - 1, y, 1, h, _creamDk);
    final cx = x + w ~/ 2;
    if (side) {
      if (window) {
        g.r(cx - 1, y + 2, 3, 3, _woodDk);
        _f(g, t, cx, y + 3, 1, 1, t.dark ? _glowHi : _glassDay);
      }
      g.r(x + w - 1, y + 3, 1, h - 3, hole);
    } else {
      for (var yy = y + 2; yy < y + h; yy += 3) {
        g.r(x + 1, yy, w - 2, 1, _creamMid);
      }
      g.p(x + 1, y + 1, _woodDk);
      g.p(x + w - 2, y + 1, _woodDk);
    }
  }

  void cone(GPx g, int cx, int y0, int y1, {bool rose = false, int k = 2}) {
    for (var y = y0; y <= y1; y++) {
      final w = 1 + (y - y0) * k;
      g.r(cx - w ~/ 2, y, w, 1,
          y.isEven ? (rose ? _roseDk : _tileDk) : (rose ? _rose : _tile));
      g.p(cx - w ~/ 2, y, rose ? _roseHi : _tileHi);
      if (t.winter && y <= y0 + 3) g.r(cx - w ~/ 2, y, w, 1, _snow);
    }
  }

  switch (lv) {
    case 1:
      px.r(5, 37, 16, 4, cp);
      px.r(5, 37, 16, 1, cHi);
      px.r(5, 40, 16, 1, cDk);
      post(px, 11, 19, 4, 18);
      nest(px, 8, 12, 11, 8);
      if (!side) {
        slab(px, 13, 25, 9);
        toy(px, 19, 28);
      }
      if (t.winter) {
        px.r(side ? 14 : 6, 36, 5, 1, _snow);
        if (t.christmas) {
          px.r(side ? 10 : 12, 13, 3, 1, _red);
          px.p(side ? 11 : 13, 14, _red);
        }
      } else if (_is(t, GardenSeason.autumn)) {
        px.p(side ? 15 : 10, 11, _aut);
        px.p(side ? 16 : 11, 11, _autRed);
      } else if (_is(t, GardenSeason.spring)) {
        px.p(9, 11, _rose);
        px.p(10, 11, _leafLt);
      }
      px.outline(_k);
      if (side) {
        // Raf bize doğru uzanır: gövdenin önünde, oyuncağı ortada.
        _layer(px, (g) {
          g.r(9, 25, 8, 4, cp);
          g.r(9, 25, 8, 2, cHi);
          g.r(9, 28, 8, 1, cDk);
          toy(g, 12, 29);
          if (t.winter) _cap(g, 9, 24, 8);
        });
      }
    case 2:
      px.r(3, 37, 20, 4, _wood);
      px.r(3, 37, 20, 1, _woodLt);
      px.r(4, 37, 18, 2, cp);
      px.r(4, 37, 18, 1, cHi);
      px.r(3, 40, 20, 1, _woodDk);
      if (side) {
        // Uzakta kulaklı yatak direği, solda rampa, önde kedi evi.
        post(px, 13, 14, 3, 23);
        for (var i = 0; i < 8; i++) {
          px.r(9 - i ~/ 2, 29 + i, 3, 1, i.isEven ? rope : ropeDk);
        }
        slab(px, 4, 26, 10);
        px.r(9, 10, 11, 4, cp);
        px.r(9, 13, 11, 1, cDk);
        px.r(10, 10, 9, 1, _creamHi);
        // Kulaklar üst üste biner: yakındaki önde.
        px.r(13, 8, 4, 2, cp);
        px.r(14, 7, 2, 1, cHi);
        px.p(16, 9, cDk);
      } else {
        post(px, 7, 14, 3, 23);
        for (var i = 0; i < 8; i++) {
          px.r(6 - i ~/ 2, 29 + i, 3, 1, i.isEven ? rope : ropeDk);
        }
        post(px, 16, 22, 3, 15);
        slab(px, 3, 26, 9);
        nest(px, 13, 16, 10, 8);
        toy(px, 20, 24, bell: true);
        px.r(3, 9, 12, 5, cp);
        px.r(3, 9, 12, 1, cHi);
        px.r(3, 13, 12, 1, cDk);
        for (final x in const [4, 11]) {
          px.r(x, 8, 3, 1, cp);
          px.p(x + 1, 7, cHi);
        }
        // Yatağın sırtındaki pati işlemesi.
        px.r(8, 11, 2, 1, _creamHi);
        px.p(7, 10, _creamHi);
        px.p(10, 10, _creamHi);
      }
      px.outline(_k);
      if (side) {
        _layer(px, (g) {
          post(g, 10, 25, 3, 13);
          nest(g, 7, 17, 11, 8);
          toy(g, 15, 25, bell: true);
        });
      }
    case 3:
      px.r(2, 37, 22, 4, _wood);
      px.r(2, 37, 22, 1, _woodHi);
      px.r(2, 40, 22, 1, _woodDk);
      if (side) {
        post(px, 13, 18, 3, 19);
        post(px, 19, 28, 3, 9);
        slab(px, 14, 25, 10);
        toy(px, 22, 28);
        wall(px, 8, 10, 11, 8);
        _roof(px, 13.5, 5, 10, 4.5, 7, _tileHi, _tile, _tileDk, _tileEdge, t,
            snowUp: 2);
      } else {
        post(px, 9, 18, 3, 19);
        post(px, 17, 21, 3, 8);
        post(px, 4, 27, 3, 10);
        wall(px, 13, 29, 10, 8);
        px.r(16, 33, 4, 4, _woodDk);
        px.r(16, 33, 4, 1, _woodLt);
        px.p(18, 35, _brassHi);
        slab(px, 2, 25, 9);
        toy(px, 3, 28);
        slab(px, 14, 19, 10);
        px.r(20, 17, 3, 2, _brick);
        px.r(20, 16, 3, 1, t.winter ? _pine : _leaf);
        px.p(21, 15, t.winter ? _red : _leafHi);
        wall(px, 4, 10, 11, 8);
        for (var y = 5; y <= 10; y++) {
          final half = 1 + (y - 5) * 1.2;
          final x0 = (9.5 - half).round(), x1 = (9.5 + half).round();
          px.r(x0, y, x1 - x0 + 1, 1, y.isEven ? _tileDk : _tile);
          px.p(x0, y, _tileHi);
          if (t.winter && y <= 8) px.r(x0, y, x1 - x0 + 1, 1, _snow);
        }
      }
      px.outline(_k);
      if (side) {
        _layer(px, (g) {
          post(g, 8, 22, 3, 8);
          wall(g, 5, 30, 11, 8, window: false);
          g.r(8, 32, 4, 3, _rose);
          g.r(8, 32, 4, 1, _roseHi);
          g.r(4, 20, 10, 3, cp);
          g.r(4, 20, 10, 1, cHi);
          g.r(4, 22, 10, 1, cDk);
          g.r(5, 18, 3, 2, _brick);
          g.r(5, 17, 3, 1, t.winter ? _pine : _leaf);
          g.p(6, 16, t.winter ? _red : _leafHi);
          if (t.winter) _cap(g, 9, 19, 5);
        });
      }
    case 4:
      px.r(2, 37, 22, 4, _marb);
      px.r(2, 37, 22, 1, _marbHi);
      px.r(2, 40, 22, 1, _marbDk);
      px.r(3, 27, 20, 10, _cream);
      px.r(3, 27, 2, 10, _creamHi);
      px.r(21, 27, 2, 10, _creamDk);
      px.r(3, 36, 20, 1, _woodDk);
      if (side) {
        // Yan duvarda cumba; kapı kemerleri sağ kenarda.
        px.r(8, 29, 7, 6, _woodDk);
        _f(px, t, 9, 30, 2, 4, t.dark ? _glowHi : _glassDay);
        _f(px, t, 12, 30, 2, 4, t.dark ? _glow : _glassDayDk);
        px.r(7, 35, 9, 1, _woodLt);
        px.r(20, 30, 3, 6, _woodDk);
        px.r(21, 31, 2, 5, hole);
        px.r(21, 35, 3, 1, _rose);
      } else {
        // Arka duvar: ahşap çatkı ve sisal pano.
        for (final x in const [6, 12, 19]) {
          px.r(x, 27, 1, 9, _wood);
        }
        px.r(4, 31, 18, 1, _wood);
        post(px, 8, 29, 3, 7);
        post(px, 14, 29, 4, 7);
      }
      px.r(1, 25, 24, 2, _wood);
      px.r(1, 25, 24, 1, _woodHi);
      px.r(2, 23, 22, 1, _creamHi);
      for (var x = side ? 3 : 2; x <= 23; x += side ? 4 : 3) {
        px.r(x, 23, 1, 2, _creamMid);
      }
      if (side) {
        post(px, 12, 17, 3, 6);
        post(px, 18, 17, 3, 6);
        wall(px, 10, 10, 11, 8, window: false);
        px.r(20, 16, 3, 1, _rose);
        px.r(20, 17, 3, 1, _roseDk);
        _roof(px, 15.5, 4, 10, 5, 7.4, _tileHi, _tile, _tileDk, _tileEdge, t,
            snowUp: 3);
        px.r(11, 3, 10, 1, _brass);
        px.p(11, 2, _brassHi);
        px.p(20, 2, _brassHi);
      } else {
        post(px, 5, 17, 3, 6);
        post(px, 12, 17, 3, 6);
        wall(px, 4, 10, 12, 8);
        // Kalp kapının yerinde kurdele.
        px.r(8, 13, 4, 2, _roseDk);
        px.p(8, 13, _rose);
        px.p(11, 13, _rose);
        for (var y = 4; y <= 10; y++) {
          final half = 1 + (y - 4) * 1.1;
          final x0 = (9.5 - half).round(), x1 = (9.5 + half).round();
          px.r(x0, y, x1 - x0 + 1, 1, y.isEven ? _tileDk : _tile);
          px.p(x0, y, _tileHi);
          if (t.winter && y <= 8) px.r(x0, y, x1 - x0 + 1, 1, _snow);
        }
        px.p(9, 2, _brassHi);
        px.p(9, 3, _brass);
        post(px, 19, 16, 3, 7);
        wall(px, 17, 13, 7, 5);
        cone(px, 20, 8, 13);
      }
      px.r(side ? 22 : 16, 19, 1, 3, _iron);
      px.outline(_k);
      if (side) {
        // Yakın küçük kule önde.
        _layer(px, (g) {
          post(g, 6, 18, 3, 6);
          wall(g, 4, 14, 7, 5, window: false);
          g.r(6, 15, 2, 2, hole);
          cone(g, 7, 9, 14);
        });
      }
      final fx = side ? 22 : 16;
      if (t.dark) {
        px.lit(fx - 1, 20, 3, 2, _glowHalo);
        px.lit(fx, 20, 1, 2, _glowCore);
      } else {
        px.p(fx, 20, _goldHi);
      }
    default:
      px.r(1, 37, 24, 4, _marb);
      px.r(1, 37, 24, 1, _gold);
      px.r(1, 37, 10, 1, _goldHi);
      px.r(1, 40, 24, 1, _marbDk);
      void tower(GPx g, int tx, int top) {
        g.r(tx, top, 6, 37 - top, _marb);
        g.r(tx, top, 2, 37 - top, _marbHi);
        g.r(tx + 5, top, 1, 37 - top, _marbDk);
        g.r(tx, top - 1, 6, 1, _gold);
        g.p(tx, top - 2, _goldHi);
        g.p(tx + 5, top - 2, _goldDk);
        cone(g, tx + 3, top - 7, top - 2, rose: true, k: 1);
        g.r(tx + 3, top - 9, 1, 2, _goldHi);
        g.p(side ? tx + 2 : tx + 4, top - 9, _gold);
      }

      void window(int x, int y) {
        if (t.dark) {
          px.lit(x, y, 2, 3, _glowHi);
          px.lit(x, y, 1, 2, _glowCore);
        } else {
          px.r(x, y, 2, 3, hole);
        }
      }
      if (side) {
        px.r(4, 24, 18, 13, _marb);
        px.r(4, 24, 4, 13, _marbHi);
        px.r(19, 24, 3, 13, _marbDk);
        px.r(4, 23, 18, 1, _gold);
        px.r(4, 23, 8, 1, _goldHi);
        // Kapının kenarı ve sağa inen halı.
        px.r(21, 30, 1, 7, hole);
        px.r(21, 36, 4, 1, _red);
        px.r(23, 37, 2, 3, _red);
        px.p(24, 38, _rose);
        px.r(8, 11, 11, 12, _marbHi);
        px.r(17, 11, 2, 12, _marbMid);
        // Taht balkonu sağa taşar.
        px.r(18, 19, 4, 1, _goldHi);
        px.r(18, 20, 4, 2, _rose);
        px.r(18, 15, 1, 4, hole);
        _roof(px, 13.5, 4, 10, 3.5, 7, _tileHi, _tile, _tileDk, _tileEdge, t,
            snowUp: 3);
        px.r(12, 1, 3, 3, _gold);
        px.r(12, 1, 1, 3, _goldHi);
        px.r(7, 10, 13, 1, _gold);
      } else {
        px.r(2, 24, 22, 13, _marb);
        px.r(2, 24, 4, 13, _marbHi);
        px.r(21, 24, 3, 13, _marbDk);
        // Kapı yok: büyük sisal pano ve altın çerçevesi.
        px.r(9, 26, 8, 11, _gold);
        px.r(9, 26, 8, 1, _goldHi);
        post(px, 10, 27, 6, 10);
        tower(px, 1, 14);
        tower(px, 19, 14);
        px.r(7, 23, 12, 2, _gold);
        px.r(7, 23, 6, 1, _goldHi);
        px.r(8, 11, 10, 12, _marbHi);
        px.r(16, 11, 2, 12, _marbMid);
        // Kraliyet sancağı.
        px.r(10, 13, 6, 1, _goldDk);
        px.r(11, 14, 4, 6, _red);
        px.r(11, 14, 1, 6, _redHi);
        px.p(11, 20, _red);
        px.p(14, 20, _redDk);
        px.r(12, 16, 2, 2, _goldHi);
        px.r(7, 10, 12, 2, _gold);
        px.r(7, 10, 5, 1, _goldHi);
        for (var y = 3; y <= 10; y++) {
          final w = 2 + (y - 3) * 2;
          px.r(13 - w ~/ 2, y, w, 1, y.isEven ? _tileDk : _tile);
          px.r(13 - w ~/ 2, y, max(1, w ~/ 3), 1, _tileHi);
          if (t.winter && y <= 7) px.r(13 - w ~/ 2, y, w, 1, _snow);
        }
        px.r(11, 2, 4, 2, _goldDk);
        px.p(11, 1, _gold);
        px.p(14, 1, _gold);
      }
      px.outline(_k);
      if (side) {
        // Yakın kule cephenin önünde.
        _layer(px, (g) {
          tower(g, 9, 22);
          post(g, 11, 30, 2, 7);
        });
        window(11, 25);
        window(5, 28);
        window(10, 12);
        _gem(px, 14, 2, t);
      } else {
        window(2, 20);
        window(20, 20);
      }
      for (final (x, y, r) in side
          ? const [
              (8, 21, false),
              (17, 13, false),
              (5, 25, true),
              (18, 26, true)
            ]
          : const [
              (7, 14, false),
              (18, 14, false),
              (8, 25, true),
              (17, 25, true)
            ]) {
        _fairy(px, x, y, t, rose: r);
      }
      if (t.dark) {
        px.c.glow(13, 19, 9, 9, _glow, side ? .18 : .12, steps: 2);
      }
  }
}

// ── Korkuluk ──

void _scarecrow(GPx px, int dir, int lv, GardenTime t) {
  const shHi = Color(0xFF82ACE0),
      sh = Color(0xFF5A82B8),
      shDk = Color(0xFF3E5E8A);
  const skHi = Color(0xFFF5E6C4),
      sk = Color(0xFFE6CFA0),
      skDk = Color(0xFFBE9E6E);
  final side = dir == 1;

  px.r(6, 19, 1, 9, _bark);
  for (var y = side ? 20 : 19; y <= 26; y += 2) {
    px.p(6, y, _barkLt);
  }
  px.r(5, 26, 3, 2, _barkDk);
  px.p(side ? 7 : 5, 26, _barkLt);
  if (lv >= 5) {
    px.r(5, 23, 3, 2, _gold);
    px.p(side ? 5 : 7, 23, _creamHi);
  }

  if (side) {
    // Gövde profilden: dar, göğsü sağda.
    px.r(4, 11, 5, 9, sh);
    px.r(4, 11, 1, 9, shHi);
    px.r(8, 11, 1, 9, shDk);
    px.p(5, 20, _strawLt);
    px.p(6, 21, _straw);
    px.p(7, 20, _strawDk);
    px.p(6, 19, shDk);
    px.r(4, 17, 5, 1, _ropeDk);
    px.p(8, 17, _rope);
    px.p(9, 18, _ropeDk);
    if (lv >= 5) {
      px.r(5, 12, 4, 5, _pine);
      px.p(8, 13, _pineDk);
    }
    if (lv >= 2) {
      px.r(4, 17, 5, 2, _barkDk);
      px.p(8, 17, _gold);
      px.p(8, 18, _goldDk);
    }
    if (lv >= 3) {
      // Pelerin sırttan (soldan) savrulur.
      px.r(3, 11, 2, 9, _red);
      px.r(2, 14, 1, 6, _red);
      px.r(1, 17, 1, 3, _redDk);
      px.r(4, 13, 1, 7, _redDk);
      px.r(1, 20, 3, 1, _gold);
    }
    // Bize uzanan yakın kol: yuvarlak yen, ucunda saman.
    px.r(5, 11, 3, 5, shHi);
    px.r(5, 15, 3, 1, shDk);
    px.p(7, 11, sh);
    px.r(5, 12, 3, 3, _strawLt);
    px.p(6, 13, _strawDp);
    px.p(5, 12, _strawHi);
    px.p(7, 14, _strawDk);
    // Fular, düğümü önde.
    px.r(4, 10, 5, 1, _red);
    px.p(4, 10, _redHi);
    px.p(9, 11, _red);
    px.p(9, 12, _redDk);
    // Baş profilden: tek göz, havuç burun sağda.
    px.r(4, 6, 5, 4, sk);
    px.r(4, 6, 1, 4, skHi);
    px.r(4, 9, 2, 1, skDk);
    px.p(7, 7, _k);
    px.p(9, 8, const Color(0xFFE87822));
    px.p(10, 8, const Color(0xFFF8A050));
    px.r(7, 9, 2, 1, _barkDk);
    px.p(3, 7, _strawDk);
    px.p(3, 8, _straw);
    // Şapka: kenarı öne (sağa) uzar.
    px.r(2, 5, 9, 1, _straw);
    px.r(2, 5, 3, 1, _strawHi);
    px.r(10, 5, 1, 1, _strawDk);
    px.r(4, 4, 5, 1, t.christmas ? _red : _barkDk);
    px.r(4, 2, 5, 2, _straw);
    px.r(4, 2, 2, 2, _strawHi);
    px.r(8, 3, 1, 1, _strawDk);
    px.r(4, 1, 3, 1, _strawHi);
  } else {
    px.r(2, 13, 9, 1, _barkDk);
    for (final x in const [1, 11]) {
      px.r(x, 12, 1, 2, _strawHi);
      px.p(x, 14, _strawDk);
    }
    for (final x in const [4, 5, 7, 8]) {
      px.p(x, 20, x < 6 ? _strawLt : _strawDk);
    }
    px.p(6, 21, _straw);
    px.r(2, 12, 9, 3, sh);
    px.r(2, 12, 4, 1, shHi);
    px.r(9, 13, 2, 2, shDk);
    px.r(4, 11, 5, 9, sh);
    px.r(4, 11, 1, 9, shHi);
    px.r(8, 11, 1, 9, shDk);
    // Sırt dikişi, askılar ve kocaman yama.
    px.r(6, 11, 1, 8, shDk);
    px.r(7, 14, 2, 2, _leaf);
    px.p(7, 14, _leafHi);
    px.r(4, 17, 5, 1, _ropeDk);
    if (lv >= 5) {
      px.r(4, 13, 5, 4, _pine);
      px.r(6, 13, 1, 4, _pineDk);
      px.p(2, 13, _gold);
      px.p(10, 13, _gold);
    }
    if (lv >= 2) {
      px.r(4, 17, 5, 2, _barkDk);
      px.p(5, 17, _bark);
      px.p(7, 17, _bark);
    }
    if (lv >= 3) {
      // Pelerin sırtı baştan başa örter.
      px.r(4, 11, 5, 9, _red);
      px.r(3, 14, 7, 6, _red);
      px.r(3, 14, 1, 6, _redHi);
      px.r(6, 13, 1, 7, _redDk);
      px.r(9, 14, 1, 6, _redDk);
      px.r(3, 20, 7, 1, lv >= 5 ? _goldHi : _gold);
      if (lv >= 4) {
        px.r(5, 15, 3, 2, _gold);
        px.p(5, 15, _goldHi);
      }
      if (lv >= 5) {
        px.r(4, 12, 5, 1, _pine);
        px.p(6, 17, _goldHi);
        px.p(4, 18, _goldHi);
        px.p(8, 18, _goldHi);
      }
    }
    // Fuların sırta inen üçgeni.
    px.r(4, 10, 5, 1, _red);
    px.p(4, 10, _redHi);
    px.r(5, 11, 3, 1, _redDk);
    px.p(6, 12, _redDk);
    // Baş arkadan: yüz yok, çuval dikişi.
    px.r(4, 6, 5, 4, sk);
    px.r(4, 6, 1, 4, skHi);
    px.r(8, 6, 1, 4, skDk);
    px.r(6, 6, 1, 4, skDk);
    px.p(5, 8, skDk);
    px.p(7, 7, skDk);
    px.p(3, 8, _strawLt);
    px.p(9, 8, _strawDk);
    px.p(5, 9, _straw);
    px.p(7, 9, _straw);
    px.r(2, 5, 9, 1, _straw);
    px.r(2, 5, 4, 1, _strawHi);
    px.r(9, 5, 2, 1, _strawDk);
    px.r(4, 4, 5, 1, t.christmas ? _red : _barkDk);
    px.r(4, 2, 5, 2, _straw);
    px.r(4, 2, 1, 2, _strawHi);
    px.r(7, 2, 2, 2, _strawDk);
    px.r(5, 1, 3, 1, _strawHi);
    // Şapka bandının fiyongu.
    px.p(6, 5, t.christmas ? _redHi : _bark);
    px.p(7, 5, t.christmas ? _redHi : _bark);
  }
  if (lv >= 4) {
    px.r(4, 3, 5, 2, _gold);
    px.r(4, 3, 2, 1, _goldHi);
    px.r(4, 4, 5, 1, _goldDk);
    px.p(side ? 8 : 6, 3, side ? _redHi : _goldDk);
  }
  final (leaf, bloom) = switch (t.season) {
    GardenSeason.spring => (_leafLt, _rose),
    GardenSeason.summer => (_leaf, _gold),
    GardenSeason.autumn => (_autLt, _autRed),
    GardenSeason.winter => (_pine, _redHi),
  };
  if (!t.winter || t.christmas) {
    // Bandın çiçeği ön-soldadır: yandan yakında, arkadan solda kalır.
    px.p(side ? 6 : 4, 4, bloom);
    px.p(side ? 5 : 3, 4, leaf);
  }
  if (t.winter) {
    px.r(side ? 4 : 5, 1, 3, 1, _white);
    px.r(4, 2, 4, 1, _snow);
    px.r(2, 5, 2, 1, _white);
    px.r(9, 5, 2, 1, _snowSh);
    if (!side) {
      px.r(2, 12, 2, 1, _white);
      px.r(9, 12, 2, 1, _snow);
    }
  }
  px.outline(_k);
  if (lv >= 5) {
    for (final (x, y)
        in side ? const [(8, 12), (8, 15)] : const [(2, 13), (10, 13)]) {
      _f(px, t, x, y, 1, 1, _glowHi);
    }
  }
  if (t.christmas && t.dark) px.lit(side ? 6 : 4, 4, 1, 1, _glowHi);
}
