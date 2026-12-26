// Köy eşyalarının (kasa, fıçı, tabela, kemer...) yan ve arka görünümleri.
// Ön çizimler: garden_decor_built.dart, garden_props.dart (kardan adam).

part of 'garden_side_decor.dart';

const _snowLine = Color(0xFF8E9EBE);

void _snowman(GPx px, int dir, GardenTime t) {
  void ball(double cx, double cy, double r) {
    px.ellipse(cx, cy, r, r * .92, _snowSh);
    px.ellipse(cx - .6, cy - .6, r * .82, r * .76, _snow);
    px.ellipse(cx - r * .35, cy - r * .4, r * .3, r * .25, _white);
  }

  const scarf = Color(0xFFE23A4A), scarfDk = Color(0xFFB52A3A);
  const coal = Color(0xFF2A2A35), stick = Color(0xFF6B4226);
  ball(9.5, 18.6, 5.6);
  ball(9.5, 11.4, 4.3);
  ball(9.5, 5.8, 3.3);
  px.r(6, 8, 8, 2, scarf);
  px.r(6, 9, 8, 1, scarfDk);
  px.p(8, 8, const Color(0xFFFF7A86));
  if (dir == 1) {
    // Atkının ucu arkaya (sola) savrulur.
    px.r(4, 9, 2, 2, scarf);
    px.r(3, 11, 2, 2, scarf);
    px.p(4, 12, scarfDk);
    px.p(3, 13, scarfDk);
  } else {
    px.r(8, 10, 2, 4, scarf);
    px.r(9, 10, 1, 4, scarfDk);
    px.r(11, 10, 1, 3, scarfDk);
  }
  if (t.christmas) {
    if (dir == 1) {
      px.r(6, 0, 4, 1, scarf);
      px.r(6, 1, 6, 1, scarf);
      px.r(4, 1, 2, 1, scarfDk);
      px.r(2, 1, 2, 2, _white);
    } else {
      px.r(8, 0, 3, 1, scarf);
      px.r(6, 1, 7, 1, scarf);
      px.r(9, 1, 2, 3, scarfDk);
      px.r(9, 4, 2, 2, _white);
    }
    px.r(6, 2, 8, 1, _white);
    if (dir == 2) px.r(9, 2, 2, 1, scarfDk);
  } else {
    px.r(7, 0, 5, 2, coal);
    px.r(7, 1, 5, 1, scarf);
    px.r(5, 2, 9, 1, coal);
    // Şapka şeridinin düğümü yalnız arkada, tüyü yanda.
    if (dir == 1) {
      px.p(8, 0, scarf);
    } else {
      px.r(9, 1, 1, 2, _white);
    }
  }
  px.outline(_snowLine);
  if (dir == 1) {
    // Profil: havuç, göz, ağız ve düğmeler sağ kenarda.
    px.p(11, 5, coal);
    px.r(13, 6, 2, 1, const Color(0xFFFF8A2A));
    px.p(15, 6, const Color(0xFFE06A1A));
    px.p(12, 7, coal);
    for (final (x, y) in const [(13, 12), (14, 16), (14, 19)]) {
      px.p(x, y, coal);
    }
    // Bize yakın kol öne uzanır.
    px.line(9, 12, 13, 14, stick);
    px.p(14, 13, stick);
    px.p(14, 15, stick);
  } else {
    px.line(5, 11, 1, 9, stick);
    px.p(1, 10, stick);
    px.line(14, 11, 18, 9, stick);
    px.p(18, 10, stick);
  }
}

/// Güllü kemer yandan 14×46: iki dikme arasında kafes, üstünden aşan güller.
void _gardenArch(GPx px, int dir, GardenTime t) {
  final summer = _is(t, GardenSeason.summer), aut = _is(t, GardenSeason.autumn);
  final lfHi = aut ? _autHi : (summer ? _leafLt : _leafHi);
  final lfMd = aut ? _aut : (summer ? const Color(0xFF459A3E) : _leaf);
  final lfDk = aut ? _autDk : (summer ? const Color(0xFF2D6E2A) : _leafDk);
  final rMain = summer ? _rose : const Color(0xFFFF96BC);
  final rHi = summer ? const Color(0xFFFFC8DC) : const Color(0xFFFFE6F0);
  final rDk = summer ? _roseDk : const Color(0xFFD85E8A);

  void rose(int x, int y) {
    if (aut) {
      px.r(x, y, 2, 1, _autRed);
      return;
    }
    px.p(x, y, rHi);
    px.p(x + 1, y, rMain);
    px.p(x, y + 1, rMain);
    px.p(x + 1, y + 1, rDk);
  }

  void leaves(double x, double y, double rx, double ry) {
    px.ellipse(x + .4, y + .5, rx, ry, lfDk);
    px.ellipse(x, y, rx * .85, ry * .82, lfMd);
    px.ellipse(x - .6, y - .7, rx * .48, ry * .45, lfHi);
  }

  if (dir == 1) {
    // İki dikme: yakın ayak altta; kemerin sırtı yukarı, derinliğe kıvrılır.
    for (final (x, lit) in const [(2, true), (10, false)]) {
      px.r(x, 9, 2, 35, _wood);
      px.r(x, 9, 1, 35, lit ? _woodLt : _wood);
      px.r(x + 1, 9, 1, 35, lit ? _woodDk : _woodDp);
    }
    // Tepe tahtaları (kemerin üstü, kısalarak uzaklaşır).
    px.r(3, 3, 8, 2, _woodDk);
    px.r(3, 3, 8, 1, _wood);
    px.r(2, 5, 10, 2, _wood);
    px.r(2, 5, 10, 1, _woodLt);
    px.r(2, 8, 10, 2, _wood);
    px.r(2, 8, 10, 1, _woodHi);
    px.r(2, 7, 10, 1, _woodDp);
    // Kafes basamakları.
    for (var y = 12; y <= 38; y += 5) {
      px.r(4, y, 6, 1, _woodLt);
      px.r(4, y + 1, 6, 1, _woodDk);
    }
    // Taban kirişi.
    px.r(1, 42, 12, 3, _woodDk);
    px.r(1, 42, 12, 1, _woodLt);
    px.r(9, 43, 4, 2, _woodDp);
    if (t.winter) {
      px.line(3, 40, 9, 33, _barkDk);
      px.line(9, 33, 4, 25, _bark);
      px.line(4, 25, 10, 16, _barkDk);
      px.line(10, 16, 6, 10, _bark);
      px.p(11, 30, _barkDk);
      px.p(6, 22, _bark);
      px.r(3, 2, 8, 2, _snow);
      px.r(3, 2, 5, 1, _white);
      px.r(2, 4, 10, 1, _white);
      px.r(2, 5, 9, 1, _snow);
      px.r(9, 5, 3, 1, _snowSh);
      px.r(3, 8, 7, 1, _snow);
      px.r(1, 41, 4, 1, _white);
      px.r(10, 41, 3, 1, _snow);
      if (t.christmas) {
        for (var x = 2; x <= 11; x++) {
          px.p(x, 11 + (x >= 5 && x <= 8 ? 1 : 0), x.isEven ? _pine : _pineDk);
        }
        px.r(5, 12, 4, 2, _red);
        px.p(5, 12, _redHi);
        px.p(8, 13, _redDk);
        px.p(5, 14, _red);
        px.p(8, 14, _red);
      }
    } else {
      for (final (x, y, rx, ry) in [
        (3.0, 41.0, 2.4, 1.8),
        (10.5, 38.0, 2.4, 2.0),
        (4.5, 33.0, 2.8, 2.4),
        (9.8, 27.0, 2.9, 2.6),
        (4.0, 21.0, 2.8, 2.6),
        (10.0, 16.0, 2.8, 2.4),
        (4.6, 10.5, 3.4, 2.4),
        (9.2, 6.0, 3.8, 2.6),
        (5.0, 3.8, 3.2, 1.8),
        if (summer) (6.8, 30.0, 2.2, 1.8),
        if (summer) (7.5, 12.8, 2.4, 1.8),
      ]) {
        leaves(x, y, rx, ry);
      }
      for (final (x, y) in const [
        (4, 32),
        (9, 26),
        (3, 20),
        (10, 15),
        (4, 10),
        (9, 5),
        (5, 3),
        (10, 37),
      ]) {
        rose(x, y);
      }
    }
    px.outline(_k);
    if (t.christmas) {
      for (final (x, y, c) in const [
        (3, 12, 1),
        (10, 12, 0),
        (4, 24, 3),
        (9, 31, 1),
        (3, 38, 0),
      ]) {
        _f(px, t, x, y, 1, 1, _bulbCols[c]);
      }
    }
    return;
  }

  // Arka: aynı kemer, bu yüzde düz kirişler; sarmaşık başka yere dolanır.
  for (final (x0, left) in const [(3, true), (22, false)]) {
    px.r(x0, 14, 5, 18, _woodDp);
    px.r(x0, 14, 1, 18, left ? _woodLt : _wood);
    px.r(x0 + 1, 14, 1, 18, _woodDk);
    px.r(x0 + 3, 14, 1, 18, _wood);
    px.r(x0 + 4, 14, 1, 18, _woodDp);
    // Arka çapraz payandalar.
    for (var y = 15; y <= 28; y += 5) {
      px.line(x0, y, x0 + 4, y + 4, _woodLt);
    }
    px.r(x0 - 1, 31, 7, 2, _woodDk);
    px.r(x0 - 1, 31, 6, 1, left ? _woodLt : _wood);
  }
  for (var y = 2; y <= 14; y++) {
    for (var x = 3; x <= 26; x++) {
      final dx = x + .5 - 15, dy = y + .5 - 14;
      final r = sqrt(dx * dx + dy * dy);
      if (r < 8 || r > 12.2) continue;
      px.p(
          x,
          y,
          r < 9
              ? _woodDp
              : (r > 11.2
                  ? (dx < 2 ? _woodLt : _wood)
                  : ((x + y) % 6 == 0 ? _woodDp : (dx < 0 ? _wood : _woodDk))));
    }
  }
  if (t.winter) {
    px.line(4, 30, 7, 25, _barkDk);
    px.line(7, 25, 3, 20, _bark);
    px.line(3, 20, 6, 13, _barkDk);
    px.line(25, 30, 22, 27, _barkDk);
    px.line(22, 27, 26, 21, _bark);
    px.line(26, 21, 23, 13, _barkDk);
    for (var x = 4; x <= 25; x++) {
      final dx = (x + .5 - 15) / 12.2;
      if (dx.abs() >= 1) continue;
      final top = (14 - sqrt(1 - dx * dx) * 12.3).round();
      px.p(x, top, x < 17 ? _white : _snow);
      px.p(x, top + 1, x < 18 ? _snow : _snowSh);
    }
    px.r(2, 30, 4, 1, _white);
    px.r(24, 30, 4, 1, _snow);
    if (t.christmas) {
      for (var x = 6; x <= 23; x++) {
        final dx = (x + .5 - 15) / 10.2;
        if (dx.abs() >= 1) continue;
        px.p(x, (14 - sqrt(1 - dx * dx) * 9.8).round(),
            x.isEven ? _pine : _pineDk);
      }
      px.r(14, 4, 3, 1, _redDk);
    }
  } else {
    for (final (x, y, rx, ry) in [
      (5.5, 30.0, 2.2, 1.6),
      (4.6, 21.5, 2.8, 2.6),
      (7.5, 9.5, 3.2, 2.6),
      (12.0, 5.0, 3.2, 2.2),
      (19.0, 5.4, 3.6, 2.4),
      (24.0, 10.5, 2.8, 2.6),
      (24.8, 17.0, 2.6, 3.0),
      (24.6, 26.5, 2.8, 2.4),
      if (summer) (5.0, 15.5, 2.4, 2.0),
      if (summer) (15.5, 3.8, 2.6, 1.6),
    ]) {
      leaves(x, y, rx, ry);
    }
    for (final (x, y) in const [
      (4, 21),
      (7, 9),
      (12, 4),
      (19, 5),
      (24, 10),
      (25, 17),
      (24, 26),
    ]) {
      rose(x, y);
    }
    if (aut) {
      px.r(24, 32, 2, 1, _aut);
      px.p(6, 32, _autRed);
    }
  }
  px.outline(_k);
  if (t.winter) {
    for (final (x, y, len) in const [(10, 8, 2), (14, 6, 1), (19, 8, 2)]) {
      px.r(x, y, 1, len, _icicle);
    }
  }
  if (t.christmas) {
    for (final (x, y, c) in const [
      (6, 18, 0),
      (8, 9, 1),
      (12, 6, 3),
      (18, 6, 1),
      (22, 9, 0),
      (24, 18, 1),
    ]) {
      _f(px, t, x, y, 1, 1, _bulbCols[c]);
    }
  }
}

void _signpost(GPx px, int dir, GardenTime t) {
  if (dir == 1) {
    // Tahtalar derinliğe uzanır: kısalan oklar ya karşıya ya bize döner.
    px.r(6, 1, 2, 22, _bark);
    px.r(6, 1, 1, 22, _barkLt);
    px.r(7, 1, 1, 22, _barkDk);
    px.p(6, 1, _woodLt);
    px.r(5, 21, 4, 2, _st);
    px.r(5, 21, 2, 1, _stLt);
    px.r(7, 22, 2, 1, _stDk);
    void board(int y, bool away, Color hi, Color md, Color dk) {
      final s = away ? -1 : 1;
      for (var i = 0; i < 5; i++) {
        final yy = y + s * (i ~/ 2);
        px.r(7 + i, yy, 1, 3, md);
        px.p(7 + i, yy, hi);
        px.p(7 + i, yy + 2, dk);
      }
      px.p(12, y + s * 2 + 1, md);
      px.r(9, y + s + 1, 2, 1, _woodDp);
      px.p(7, y + 1, _ironHi);
    }

    board(4, true, _woodHi, _woodLt, _wood);
    board(9, false, _woodLt, _wood, _woodDk);
    board(17, true, _woodLt, _wood, _woodDk);
  } else {
    // Yazısız sırtlar; direk tahtaların önünden geçer.
    void back(int x, int y, int w, bool left, Color hi, Color md, Color dk) {
      px.r(x, y, w, 3, md);
      px.r(x, y, w, 1, hi);
      px.r(x, y + 2, w, 1, dk);
      if (left) {
        px.p(x - 1, y + 1, hi);
        px.p(x - 2, y + 1, md);
      } else {
        px.p(x + w, y + 1, md);
        px.p(x + w + 1, y + 1, dk);
      }
    }

    back(3, 3, 9, true, _woodLt, _wood, _woodDk);
    back(5, 8, 10, false, _wood, _woodDk, _woodDp);
    back(4, 13, 8, true, _wood, _woodDk, _woodDp);
    px.r(8, 1, 2, 22, _bark);
    px.r(8, 1, 1, 22, _barkLt);
    px.r(9, 1, 1, 22, _barkDk);
    // Bağlama kuşakları.
    for (final y in const [4, 9, 14]) {
      px.r(7, y, 4, 1, _iron);
      px.p(7, y, _ironHi);
    }
    px.r(7, 21, 4, 2, _st);
    px.r(7, 21, 2, 1, _stLt);
    px.r(9, 22, 2, 1, _stDk);
  }
  final base = dir == 1 ? 4 : 11;
  if (t.winter) {
    if (dir == 1) {
      px.r(6, 1, 2, 1, _white);
      px.r(9, 3, 2, 1, _white);
      px.p(8, 9, _snow);
      px.r(9, 10, 2, 1, _snow);
      px.r(9, 16, 2, 1, _snow);
    } else {
      px.r(8, 1, 2, 1, _white);
      px.r(3, 2, 5, 1, _white);
      px.r(10, 2, 2, 1, _snowSh);
      px.r(10, 7, 5, 1, _snow);
      px.r(4, 12, 4, 1, _snow);
    }
  } else if (_is(t, GardenSeason.spring)) {
    px.p(base, 22, _leaf);
    px.p(base, 21, _rose);
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(dir == 1 ? 6 : 9, 1, _aut);
    px.p(dir == 1 ? 7 : 11, dir == 1 ? 1 : 20, _autLt);
  }
  if (t.christmas) {
    final x = dir == 1 ? 5 : 7;
    px.r(x, dir == 1 ? 19 : 17, 4, 2, _pine);
    px.p(x + 1, dir == 1 ? 20 : 18, dir == 1 ? _red : _pineLt);
  }
}

void _barrel(GPx px, int dir, GardenTime t, int v) {
  // Tahta derzleri ve çember perçinleri yöne göre başka yerdedir.
  final seams = dir == 1 ? const [4, 7] : const [2, 5];
  for (var y = 3; y <= 11; y++) {
    final inset = (y == 3 || y == 11) ? 2 : 1;
    final x0 = inset, x1 = 9 - inset;
    final hoop = y == 5 || y == 9;
    for (var x = x0; x <= x1; x++) {
      if (hoop) {
        px.p(x, y, x <= x0 + 1 ? _ironHi : (x >= x1 - 1 ? _ironDk : _iron));
        continue;
      }
      final rel = (x - 4.5) / 3.5;
      var col = rel < -.35 ? _woodLt : (rel > .35 ? _woodDk : _wood);
      if (x == 3 && y >= 6 && y <= 8) col = _woodHi;
      if (seams.contains(x)) col = _woodDk;
      if (x == x1 || y == 11) col = _woodDp;
      px.p(x, y, col);
    }
  }
  px.r(2, 2, 6, 2, _woodLt);
  if (v == 0) {
    if (dir == 1) {
      // Kapak tahtaları yatay; yanda mantar tıpa.
      px.r(2, 2, 6, 1, _woodHi);
      px.r(2, 3, 6, 1, _woodDk);
      px.r(4, 6, 3, 3, _woodDp);
      px.r(4, 6, 2, 2, _strawLt);
      px.p(5, 7, _strawDk);
    } else {
      // Arkada çember ekleri ve dağlanmış usta damgası.
      px.r(2, 2, 4, 1, _woodHi);
      px.r(3, 3, 4, 1, _woodDk);
      px.p(3, 2, _woodDk);
      px.p(5, 2, _wood);
      px.r(6, 4, 1, 3, _ironHi);
      px.r(6, 8, 1, 3, _ironHi);
      px.p(3, 6, _woodDp);
      px.p(4, 7, _woodDp);
      px.p(3, 8, _woodDp);
    }
    if (t.winter) {
      px.r(2, 1, 6, 1, _white);
      px.r(dir == 1 ? 2 : 4, 2, 4, 1, _snow);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(dir == 1 ? 3 : 6, 2, _aut);
    }
    return;
  }
  // Yağmur fıçısı: su yüzeyi, yanda profilden musluk, arkada taşma oluğu.
  px.r(3, 2, 4, 2, t.winter ? _ice : _water);
  if (t.winter) {
    px.r(3, 2, 4, 1, _iceLt);
    px.r(2, 1, 6, 1, _white);
    px.r(dir == 1 ? 2 : 6, 1, 2, 1, _snowSh);
  } else {
    px.r(dir == 1 ? 5 : 4, 2, 2, 1, _waterHi);
    px.p(dir == 1 ? 3 : 6, 3, _waterLt);
    px.p(3, dir == 1 ? 2 : 3, _waterDk);
    if (_is(t, GardenSeason.autumn)) px.p(dir == 1 ? 4 : 6, 2, _aut);
    if (_is(t, GardenSeason.spring)) px.p(dir == 1 ? 4 : 6, 2, _roseHi);
  }
  if (dir == 1) {
    px.r(6, 9, 3, 1, _gold);
    px.p(6, 9, _goldHi);
    px.p(7, 8, _goldHi);
    px.p(8, 10, _goldDk);
  } else {
    px.r(5, 3, 2, 8, _ironHi);
    px.r(6, 3, 1, 8, _iron);
    px.r(4, 3, 3, 1, _ironHi);
    px.p(7, 10, _iron);
    if (!t.winter) px.p(4, 11, _leaf);
  }
}

/// Kasanın bir mevsimlik ürün sırası ([w] geniş, 2 satır).
void _produce(GPx px, int x0, int y0, int w, GardenTime t, bool upper) {
  final (a, aHi, b, bHi, top) = switch (t.season) {
    GardenSeason.spring => upper
        ? (_leaf, _leafHi, _leafDk, _leafLt, _leafHi)
        : (
            const Color(0xFFFF9028),
            const Color(0xFFFFCA68),
            _rose,
            _roseHi,
            _leafLt
          ),
    GardenSeason.summer => upper
        ? (_gold, _strawHi, _gold, _strawHi, _leafLt)
        : (_red, _redHi, _redDk, _redHi, _leafHi),
    GardenSeason.autumn => upper
        ? (
            const Color(0xFF7A3E98),
            const Color(0xFFB474D8),
            _aut,
            _autHi,
            _leafDk
          )
        : (
            const Color(0xFFE87822),
            const Color(0xFFFFB84C),
            _aut,
            _autHi,
            _leafDk
          ),
    GardenSeason.winter => t.christmas
        ? (_pine, _pineLt, _red, _redHi, _redHi)
        : (_cream, const Color(0xFFB478C4), _pine, _pineLt, _white),
  };
  for (var i = 0; i * 2 < w; i++) {
    final x = x0 + i * 2, n = min(2, w - i * 2);
    px.r(x, y0 + 1, n, 2, i.isEven ? a : b);
    px.p(x, y0 + 1, i.isEven ? aHi : bHi);
    if (i.isEven) px.p(x + n - 1, y0, top);
  }
}

void _crates(GPx px, int dir, GardenTime t) {
  void box(int x, int y, int w, int h, {bool shaded = false, bool x2 = false}) {
    final lt = shaded ? _wood : _woodHi;
    final md = shaded ? _woodDk : _wood;
    final dk = shaded ? _woodDp : _woodDk;
    px.r(x, y, w, h, md);
    for (var sy = y + 2; sy < y + h - 1; sy += 2) {
      px.r(x + 1, sy, w - 2, 1, dk);
    }
    if (x2) {
      // Arka yüzde çapraz destek tahtası.
      for (var i = 0; i < w - 2; i++) {
        px.p(x + 1 + i, y + h - 2 - (i * (h - 3)) ~/ (w - 3), lt);
      }
    }
    px.r(x, y, w, 1, lt);
    px.r(x, y + h - 1, w, 1, dk);
    px.r(x, y, 1, h, lt);
    px.r(x + w - 1, y, 1, h, dk);
  }

  if (dir == 1) {
    // Üst üste iki kasa uzakta, tek kasa bize yakın.
    box(3, 9, 9, 6, shaded: true);
    _produce(px, 3, 1, 7, t, true);
    box(2, 3, 9, 6);
    // Tutamak deliği.
    px.r(5, 5, 3, 1, _barkDk);
    if (t.winter) px.r(2, 3, 5, 1, _white);
    px.outline(_k);
    _layer(px, (g) {
      _produce(g, 3, 11, 6, t, false);
      box2(g);
      if (t.winter) g.r(2, 14, 4, 1, _snow);
    });
  } else {
    // Tek kasa sağda, arkada; yığın solda ve sırtı çapraz tahtalı.
    _produce(px, 10, 3, 6, t, false);
    box(9, 6, 8, 6, x2: true);
    if (t.winter) px.r(12, 6, 4, 1, _snow);
    box(1, 8, 9, 5, shaded: true);
    _produce(px, 3, 1, 7, t, true);
    box(2, 3, 9, 5, x2: true);
    if (t.winter) {
      px.r(2, 3, 5, 1, _white);
      px.r(8, 3, 3, 1, _snowSh);
    }
    px.outline(_k);
  }
}

/// Yan görünümde öndeki tek kasa.
void box2(GPx g) {
  g.r(1, 14, 10, 7, _wood);
  for (final y in const [16, 18]) {
    g.r(2, y, 8, 1, _woodDk);
  }
  g.r(1, 14, 10, 1, _woodHi);
  g.r(1, 14, 1, 7, _woodHi);
  g.r(10, 14, 1, 7, _woodDk);
  g.r(1, 20, 10, 1, _woodDk);
  g.r(4, 16, 4, 1, _barkDk);
}

void _haystack(GPx px, int dir, GardenTime t) {
  final aut = _is(t, GardenSeason.autumn);
  final hi = aut ? const Color(0xFFF6D474) : _strawHi;
  final lt = aut ? const Color(0xFFE6B64E) : _strawLt;
  final md = aut ? const Color(0xFFCA9436) : _straw;
  if (dir == 1) {
    // Rulonun sarmal yüzü tam karşıda; gövdesi arkaya, yukarı uzanır.
    px.ellipse(11, 6.6, 7.4, 4.6, md);
    px.ellipse(10.4, 5.8, 6.6, 3.8, hi);
    px.r(6, 3, 10, 1, lt);
    px.r(8, 2, 3, 1, hi);
    px.line(4, 6, 8, 3, _wood);
    px.line(16, 6, 14, 3, _woodDp);
    px.ellipse(11, 9.4, 7.8, 5.4, _strawDk);
    px.ellipse(10.8, 9.2, 7.0, 4.7, md);
    px.ellipse(10.6, 9, 5.4, 3.5, lt);
    px.ellipse(10.4, 8.8, 3.2, 2.0, hi);
    // Sarmal: içten dışa açılan kesintisiz çizgi.
    for (var a = 0.0; a < 15.5; a += .08) {
      final r = a / 15.5;
      px.p((10.8 + cos(a) * r * 6.6).round(), (9.1 + sin(a) * r * 4.5).round(),
          _strawDk);
    }
    px.p(11, 9, _strawDp);
    px.r(2, 14, 3, 1, md);
    px.r(17, 14, 3, 1, _strawDk);
  } else {
    // Düz sırt: sarmal yok, üç sicim ve ortada düğüm.
    for (var y = 3; y <= 14; y++) {
      final u = (y - 8.8) / 6.2;
      final ext = (sqrt(max(0.0, 1 - u * u)) * 3).round();
      for (var x = 5 - ext; x <= 16 + ext; x++) {
        var c = y <= 4
            ? hi
            : (y <= 7 ? lt : (y <= 11 ? md : (y <= 13 ? _strawDk : _strawDp)));
        if ((x * 5 + y * 3) % 8 == 0 && y > 3 && y < 14) {
          c = y < 9 ? hi : _strawDk;
        }
        if (x == 16 + ext && y > 6) c = _strawDp;
        px.p(x, y, c);
      }
    }
    for (final x in const [5, 11, 16]) {
      px.r(x, 3, 1, 6, _wood);
      px.r(x, 9, 1, 6, _woodDp);
    }
    px.r(10, 8, 3, 2, _rope);
    px.p(10, 10, _ropeDk);
    px.p(12, 11, _ropeDk);
    px.r(1, 14, 3, 1, md);
    px.p(19, 14, _strawDk);
    px.p(8, 2, hi);
    px.p(14, 2, lt);
  }
  if (t.winter) {
    if (dir == 1) {
      px.r(7, 2, 8, 1, _white);
      px.r(5, 3, 12, 1, _white);
      px.r(4, 4, 14, 1, _snow);
      px.r(14, 4, 4, 1, _snowSh);
      px.p(5, 5, _snow);
      px.p(9, 5, _snow);
      px.p(16, 5, _snowSh);
    } else {
      px.r(5, 2, 12, 1, _white);
      px.r(3, 3, 16, 2, _snow);
      px.r(3, 3, 9, 1, _white);
      px.r(14, 4, 5, 1, _snowSh);
      px.r(4, 5, 3, 1, _snow);
      px.r(12, 5, 3, 1, _snow);
    }
  } else if (aut) {
    px.r(dir == 1 ? 7 : 13, 4, 2, 1, _autRed);
    px.p(dir == 1 ? 14 : 7, 5, _aut);
  }
}

void _woodpile(GPx px, int dir, GardenTime t) {
  if (dir == 1) {
    // Çatının sırtı derinliğe uzanır (kiremit sıraları boyuna), önde
    // kütüklerin kabuklu yanları.
    px.r(2, 18, 11, 10, _barkDk);
    for (final (x, y, w) in const [
      (3, 19, 9),
      (3, 22, 10),
      (3, 25, 10),
    ]) {
      px.r(x, y, w, 2, _bark);
      px.r(x, y, w, 1, _barkLt);
      px.p(x + w - 1, y, const Color(0xFFFFE6BA));
      px.p(x + w - 1, y + 1, const Color(0xFFEAC896));
      px.p(x + 3, y + 1, _barkDk);
      px.p(x + 6, y, _bark);
    }
    px.r(2, 18, 2, 10, _bark);
    px.r(2, 18, 1, 10, _barkLt);
    px.r(1, 27, 13, 1, _woodDk);
    px.r(1, 27, 6, 1, _wood);
    for (var x = 1; x <= 14; x++) {
      // Sağa (öne) doğru alçalan sundurma.
      final dy = x ~/ 5;
      final c = x <= 4 ? _shingleHi : (x <= 9 ? _shingle : _shingleDk);
      px.r(x, 1 + dy, 1, 16, x % 4 == 0 ? _dk(c, .18) : c);
      for (var y = 4 + ((x ~/ 4).isEven ? 2 : 0); y < 16; y += 5) {
        px.p(x, y + dy, _shingleEdge);
      }
      px.p(x, 16 + dy, _shingleEdge);
      if (t.winter && x <= 12) {
        px.r(x, 1 + dy, 1, x < 9 ? 13 : 10, x < 6 ? _white : _snow);
        if (x > 9) px.r(x, 1 + dy, 1, 9, _snowSh);
      }
    }
    if (_is(t, GardenSeason.autumn)) {
      px.r(4, 6, 2, 1, _aut);
      px.p(9, 10, _autRed);
    }
    if (t.christmas) {
      px.r(10, 18, 3, 1, _pine);
      px.p(11, 18, _redHi);
    }
    return;
  }
  // Arka: yatay tahta duvar; aralıktan kütükler seçilir.
  px.r(2, 3, 20, 9, _woodDk);
  for (final (y, c, h) in const [
    (4, _wood, _woodLt),
    (7, _wood, _woodLt),
    (10, _woodDk, _wood),
  ]) {
    px.r(2, y, 20, 2, c);
    px.r(2, y, 13, 1, h);
  }
  px.r(4, 6, 16, 1, _barkDk);
  px.r(4, 9, 16, 1, _barkDk);
  for (final x in const [6, 11, 16]) {
    px.p(x, 6, const Color(0xFFD8AE76));
    px.p(x + 2, 9, const Color(0xFFD8AE76));
  }
  for (final x in const [2, 11, 20]) {
    px.r(x, 3, 2, 9, _bark);
    px.r(x, 3, 1, 9, _barkLt);
  }
  // Çatının yüksek arka saçağı: yalnız kenarı görünür.
  px.r(1, 1, 22, 2, _shingle);
  px.r(1, 1, 13, 1, _shingleHi);
  px.r(1, 3, 22, 1, _shingleEdge);
  for (var x = 4; x <= 20; x += 4) {
    px.p(x, 2, _shingleEdge);
  }
  if (t.winter) {
    px.r(1, 1, 22, 1, _white);
    px.r(15, 1, 8, 1, _snow);
    px.r(4, 2, 6, 1, _snow);
    px.r(16, 2, 5, 1, _snowSh);
  } else if (_is(t, GardenSeason.autumn)) {
    px.r(15, 1, 2, 1, _aut);
    px.p(5, 11, _autLt);
  } else {
    px.p(3, 11, _leaf);
    px.p(4, 11, _leafDk);
  }
  if (t.christmas) {
    px.r(4, 4, 3, 1, _pine);
    px.p(5, 4, _redHi);
  }
}

/// Bayrak süsü yandan 10×44: ip derinliğe gerilir, bayraklar sağa uçuşur.
void _bunting(GPx px, int dir, GardenTime t) {
  final colors = t.christmas
      ? const [_mRed, Color(0xFF2F8A3A), Color(0xFFE8C23A)]
      : switch (t.season) {
          GardenSeason.spring => const [
              Color(0xFFF28AB0),
              Color(0xFFF2D04A),
              Color(0xFF8CD0A8),
              Color(0xFFB89AE0),
            ],
          GardenSeason.summer => const [
              Color(0xFFD9483B),
              Color(0xFF4F8FD8),
              Color(0xFFF2D04A),
              Color(0xFF4FA040),
            ],
          GardenSeason.autumn => const [
              Color(0xFFD9822B),
              Color(0xFF8A5A2A),
              Color(0xFFE8B83A),
              Color(0xFFB8432A),
            ],
          GardenSeason.winter => const [
              Color(0xFF8FC8F0),
              Color(0xFFFFFFFF),
              Color(0xFF4F8FD8),
            ],
        };
  void post(GPx g, int x, int y) {
    g.r(x, y + 1, 2, 17, _mWood);
    g.r(x, y + 1, 1, 17, _mWoodLt);
    g.r(x, y, 2, 1, t.winter ? _snow : _mLeafY);
  }

  if (dir == 1) {
    _layer(px, (g) {
      // İp ve bayraklar: uzaktan yakına iner, ortada hafifçe bollaşır.
      for (var i = 0; i < 6; i++) {
        final y = 3 + i * 4;
        final c = colors[i % colors.length];
        g.r(5, y, 1, 3, _lt(c));
        g.r(6, y, 1, 3, c);
        g.r(7, y + 1, 1, 2, c);
        g.p(8, y + 2, _dk(c, .15));
      }
      g.r(4, 2, 1, 24, _mCream);
    });
    _layer(px, (g) => post(g, 2, 1));
    px.r(4, 3, 1, 23, _mCream);
    _layer(px, (g) => post(g, 3, 25));
    return;
  }
  // Arka: aynı ip, bayrakların dikişli koyu sırtı ve ters sıra.
  post(px, 2, 1);
  post(px, 36, 1);
  int sagAt(int x) {
    final u = (x - 19.5) / 15.5;
    return 4 + (4 * (1 - u * u)).round();
  }

  var i = 0;
  for (var x = 7; x <= 33; x += 4, i++) {
    final y = sagAt(x + 1);
    final c = _dk(colors[(colors.length * 2 - i) % colors.length], .14);
    px.r(x - 1, y + 1, 3, 2, c);
    px.p(x, y + 3, c);
    px.p(x, y + 4, _dk(c, .15));
    px.r(x - 1, y + 1, 3, 1, _dk(c, .22));
  }
  for (var x = 4; x <= 35; x++) {
    px.p(x, sagAt(x), _mCream);
  }
  // Direğe dolanan ipin düğümleri.
  for (final x in const [2, 36]) {
    px.r(x, 5, 2, 1, _mCream);
    px.p(x + 1, 7, _mCream);
  }
  px.outline(_k);
}
