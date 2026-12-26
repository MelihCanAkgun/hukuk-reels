// Kulübeler: kedi evi, alet kulübesi ve ustaların kulübesi. Üçünün de önü,
// sağa bakan yanı (kapı sağ kenarda) ve arkası çizilir.

import '../kit.dart';
import 'homes_parts.dart';

/// Tuvaller: (en, boy, ayak x). Ayak satırı en alttakidir.
const catBox = (w: 38, h: 36, ax: 19);
const shedBox = (w: 46, h: 46, ax: 23);
const hutBox = (w: 26, h: 32, ax: 13);

// ── Ortak ──

/// Dik tahta duvar: solda ışık, sağda gölge, oluklar eşit aralıklı değil.
void _planks(Art a, int x, int y, int w, int h, {int seed = 0}) {
  a.rect(x, y, w, h, Tone.wood3);
  a.rect(x, y, 1, h, Tone.wood4);
  a.rect(x + w - 2, y, 2, h, Tone.wood2);
  const gaps = [4, 5, 3, 5, 4, 4];
  for (var i = 0, px = x + gaps[seed % 6];
      px < x + w - 2;
      px += gaps[(++i + seed) % 6]) {
    a.rect(px, y, 1, h, Tone.wood2);
    if (i.isEven) a.rect(px + 1, y + 2, 1, h ~/ 2, Tone.wood4);
  }
}

/// Saçağın ya da üst çatının duvara düşen gölgesi.
void _eaveShade(Art a, int x, int y, int w) {
  for (var xx = x; xx < x + w; xx++) {
    for (var yy = y; yy < y + 2; yy++) {
      final t = a.at(xx, yy);
      if (t != Tone.none) a.dot(xx, yy, t.darker());
    }
  }
}

/// Yana doğru inen tahta çatı: [y0] sol ucun, [y1] sağ ucun üstü.
void _slope(Art a, int x0, int x1, int y0, int y1, S s, {int thick = 6}) {
  int top(int x) => y0 + ((x - x0) * (y1 - y0) / (x1 - x0 - 1)).round();
  for (var x = x0; x < x1; x++) {
    final t = top(x);
    a.dot(x, t, Tone.wood4);
    for (var i = 1; i < thick - 2; i++) {
      a.dot(x, t + i, (x - x0) % 5 == 3 ? Tone.wood1 : Tone.wood2);
    }
    if ((x - x0) % 5 == 4) a.dot(x, t + 1, Tone.wood3);
    a.dot(x, t + thick - 2, Tone.wood1);
    a.dot(x, t + thick - 1, Tone.wood0);
  }
  if (s != S.winter) return;
  for (var x = x0; x < x1; x++) {
    final t = top(x), d = (x ~/ 5).isEven ? 3 : 2;
    a.rect(x, t - 2, 1, d + 1, Tone.cream);
    a.dot(x, t - 2 + d + 1, Tone.stone4);
  }
  icicle(a, x1 - 3, top(x1 - 3) + thick, 3);
}

/// Yuvarlak köşeli açıklık: içi karanlık, altında minder.
void _opening(Art a, int x, int y, int w, int h,
    {Tone pad = Tone.water2, Tone padShade = Tone.water1}) {
  for (var yy = 0; yy < h; yy++) {
    final inset = yy == 0 ? 2 : (yy == 1 ? 1 : 0);
    a.rect(x + inset, y + yy, w - inset * 2, 1, Tone.wood0);
  }
  a.rect(x + 1, y + h - 2, w - 2, 1, pad);
  a.rect(x, y + h - 1, w, 1, padShade);
}

/// Kapının çevresine çakılmış kasa.
void _frame(Art a, int x, int y, int w, int h, Tone light, Tone dark) {
  a.rect(x + 2, y - 1, w - 4, 1, light);
  a.dot(x + 1, y, light);
  a.dot(x + w - 2, y, light);
  a.dot(x, y + 1, light);
  a.dot(x + w - 1, y + 1, dark);
  a.rect(x - 1, y + 2, 1, h - 2, light);
  a.rect(x + w, y + 2, 1, h - 2, dark);
}

/// Mama kabı.
void _bowl(Art a, int x, int y) {
  a.rect(x, y, 6, 1, Tone.water3);
  a.rect(x + 1, y, 3, 1, Tone.gold0);
  a.rect(x, y + 1, 6, 1, Tone.water2);
  a.rect(x + 1, y + 2, 4, 1, Tone.water1);
}

/// Yün yumağı.
void _yarn(Art a, int x, int y) {
  a.sprite(x, y, const [
    ' ppp ',
    'pPppd',
    'ppPpd',
    ' ddd ',
  ], const {
    'p': Tone.bloom2,
    'P': Tone.bloom3,
    'd': Tone.bloom1
  });
  a.line(x + 4, y + 3, x + 7, y + 3, Tone.bloom1);
}

// ── Kedi evi ──
// Kapı her seviyede ax-7..ax+1 (kedi ax-3'e yürür); içerideyken gözleri
// ay-5 satırında, ax-5 ve ax-1'de parlar.

const _doorL = 12, _doorT = 25, _doorW = 9, _doorH = 10;

/// Yandan ve arkadan görünen geniş kedi penceresi (gözler burada görünür).
void _catWindow(Art a, Tone light, Tone dark) {
  _opening(a, 13, 26, 12, 7, pad: Tone.bloom2, padShade: Tone.bloom1);
  _frame(a, 13, 26, 12, 7, light, dark);
  // Gözler 14 ve 18'de; kayıtlar aralarını keser.
  a.rect(16, 26, 1, 5, dark);
  a.rect(21, 26, 1, 5, dark);
  a.rect(11, 33, 16, 1, light);
  a.rect(12, 34, 14, 1, Tone.wood1);
}

Art catHouseArt(int level, int dir, S s) {
  final a = Art(catBox.w, catBox.h);
  switch (dir) {
    case 1:
      _catSide(a, level, s);
    case 2:
      _catBack(a, level, s);
    default:
      _catFront(a, level, s);
  }
  return a;
}

/// Devrilmiş sandık: yatay tahtalar, köşe dikmeleri.
void _crate(Art a, int x, int y, int w, int h) {
  a.rect(x, y, w, h, Tone.wood3);
  for (var yy = y + 4; yy < y + h; yy += 5) {
    a.rect(x, yy, w, 1, Tone.wood1);
    a.rect(x, yy + 1, w, 1, Tone.wood4);
  }
  a.rect(x, y, w, 2, Tone.wood4);
  for (final (px, light, body) in [
    (x, Tone.wood4, Tone.wood3),
    (x + w - 3, Tone.wood3, Tone.wood2),
  ]) {
    a.rect(px, y, 3, h, body);
    a.rect(px, y, 1, h, light);
    a.rect(px + 2, y, 1, h, Tone.wood1);
    a.rect(px + 1, y + 2, 1, 2, Tone.stone1);
  }
  a.rect(x, y + h - 1, w, 1, Tone.wood1);
}

/// Sandığın üstüne atılmış eski örtü: iki yandan, eşit olmayan boyda sarkar.
void _cloth(Art a, int x, int y, int w, int drop, S s) {
  a.rect(x + 1, y - 1, w - 2, 1, Tone.water3);
  a.rect(x, y, w, 3, Tone.water2);
  // Sağ etek uzun, sol etek kısa; ortası dalga dalga.
  for (var i = 0; i < w; i++) {
    final hang = i >= w - 8
        ? drop + (i == w - 8 || i == w - 1 ? -1 : (i % 3 == 0 ? 1 : 0))
        : i < 3
            ? 3 - i ~/ 2
            : (i % 7 < 3 ? 1 : 0);
    if (hang <= 0) continue;
    a.rect(x + i, y + 3, 1, hang, Tone.water2);
    a.dot(x + i, y + 3 + hang - 1, Tone.water1);
  }
  a.rect(x + w - 2, y + 1, 2, drop + 1, Tone.water1);
  a.rect(x + w - 5, y + 2, 1, drop - 1, Tone.water1);
  a.rect(x + 3, y + 2, w - 12, 1, Tone.water1);
  // Yama.
  a.rect(x + 5, y, 4, 2, Tone.plaster2);
  a.rect(x + 5, y + 2, 4, 1, Tone.plaster0);
  if (s == S.winter) snowCap(a, x + 1, y - 2, w - 2);
}

void _straw(Art a, int x, int y) {
  a.sprite(x, y, const [
    '  y y',
    'y yyyOy',
    'yyOyyyy',
  ], const {
    'y': Tone.gold1,
    'O': Tone.gold0
  });
}

/// Üçgen cepheli ev gövdesi ve kiremit çatısı; [top] mahya.
void _catGable(Art a, int top, S s, {bool timber = false}) {
  final rise = 27 - top;
  gable(a, 18, top, 16, rise, band: 5, wall: 34, s: s);
  // Alt köşelerde duvar yanlara tam iner.
  plaster(a, 5, 26, 27, 9, eave: false);
  if (timber) {
    a.rect(5, 26, 2, 9, Tone.wood2);
    a.rect(30, 26, 2, 9, Tone.wood1);
    a.rect(7, 23, 23, 1, Tone.wood2);
  }
  // Saçak uçlarının duvara düşen gölgesi.
  a.rect(5, 26, 3, 1, Tone.plaster0);
  a.rect(29, 26, 3, 1, Tone.plaster0);
}

/// Taş sekili alt sıra.
void _catBase(Art a, int x, int w, S s) {
  foundation(a, x, x + w, 33, 3, seed: 3);
  drift(a, x, x + 5, 35, s);
  drift(a, x + w - 7, x + w, 35, s);
}

void _catFront(Art a, int level, S s) {
  switch (level) {
    case 1:
      _crate(a, 6, 21, 24, 15);
      _opening(a, _doorL, _doorT, _doorW, _doorH);
      _cloth(a, 5, 20, 27, 8, s);
      _straw(a, 2, 33);
      _straw(a, 27, 33);
      drift(a, 6, 11, 35, s);
    case 2:
      _planks(a, 7, 17, 23, 19, seed: 1);
      _opening(a, _doorL, _doorT, _doorW, _doorH);
      _frame(a, _doorL, _doorT, _doorW, _doorH, Tone.wood4, Tone.wood1);
      a.rect(7, 35, 23, 1, Tone.wood1);
      // Yama ve çivi.
      a.rect(23, 26, 5, 4, Tone.wood4);
      a.rect(23, 30, 5, 1, Tone.wood1);
      a.rect(24, 27, 1, 1, Tone.wood1);
      _eaveShade(a, 7, 19, 23);
      _slope(a, 4, 33, 12, 18, s);
      _bowl(a, 31, 33);
      litter(a, 2, 35, s);
    case 3:
      _catGable(a, 11, s);
      _catBase(a, 4, 29, s);
      _opening(a, _doorL, _doorT, _doorW, _doorH);
      _frame(a, _doorL, _doorT, _doorW, _doorH, Tone.wood3, Tone.wood1);
      a.sprite(16, 19, const [
        'hh hh',
        'hhhhh',
        ' hhh',
        '  h',
      ], const {
        'h': Tone.roof2
      });
      _bowl(a, 31, 33);
      litter(a, 24, 35, s);
    case 4:
      _catGable(a, 7, s, timber: true);
      _catBase(a, 4, 29, s);
      _opening(a, _doorL, _doorT, _doorW, _doorH);
      _frame(a, _doorL, _doorT, _doorW, _doorH, Tone.wood3, Tone.wood1);
      window(a, 24, 26,
          w: 5, h: 6, lit: true, s: s, shutters: false, lintel: false);
      flowerBox(a, 23, 30, 7, s);
      // Alınlıkta yuvarlak pencere.
      a.sprite(15, 16, const [
        ' wwww ',
        'wkggkw',
        'wggggw',
        'wkggkw',
        ' wwww ',
      ], const {
        'w': Tone.wood2,
        'k': Tone.wood1,
        'g': Tone.water1
      });
      _bowl(a, 31, 33);
      litter(a, 1, 35, s);
    default:
      _catGable(a, 5, s, timber: true);
      _catBase(a, 4, 29, s);
      _opening(a, _doorL, _doorT, _doorW, _doorH);
      _frame(a, _doorL, _doorT, _doorW, _doorH, Tone.wood3, Tone.wood1);
      // Alınlıktaki pencere.
      window(a, 15, 11,
          w: 7,
          h: 6,
          lit: true,
          s: s,
          shutters: false,
          lintel: false,
          sill: false);
      _catPorch(a, s);
      _cushion(a, 17, 17, s);
      a.rect(18, 21, 8, 1, Tone.roof0);
      litter(a, 31, 35, s);
  }
}

/// Verandalı kedi evinin sundurması, direkleri ve döşemesi.
void _catPorch(Art a, S s) {
  a.poly(const [(7, 20), (26, 20), (29, 23), (4, 23)], Tone.roof2);
  a.rect(7, 20, 19, 1, Tone.roof3);
  for (var x = 9; x < 26; x += 5) {
    a.rect(x, 21, 1, 2, Tone.roof1);
  }
  a.rect(4, 23, 25, 1, Tone.roof3);
  a.rect(4, 24, 25, 1, Tone.roof0);
  for (final x in [7, 24]) {
    a.rect(x, 25, 2, 9, Tone.wood3);
    a.rect(x + 1, 25, 1, 9, Tone.wood1);
  }
  // Döşeme.
  a.rect(3, 34, 33, 1, Tone.wood4);
  a.rect(3, 35, 33, 1, Tone.wood1);
  if (s == S.winter) {
    a.rect(6, 19, 20, 2, Tone.cream);
    a.rect(4, 22, 25, 1, Tone.cream);
    a.rect(19, 23, 10, 1, Tone.stone4);
    icicle(a, 27, 25, 4);
  }
  _bowl(a, 30, 32);
}

/// Çatıda güneşlenen kedinin minderi.
void _cushion(Art a, int x, int y, S s) {
  a.sprite(x, y, const [
    '  pppppp  ',
    ' pPPppppp ',
    'kppppppppk',
    ' ddddddddd',
  ], const {
    'P': Tone.bloom3,
    'p': Tone.bloom2,
    'd': Tone.bloom1,
    'k': Tone.gold1
  });
  if (s == S.winter) a.rect(x + 2, y - 1, 6, 2, Tone.cream);
}

void _catSide(Art a, int level, S s) {
  switch (level) {
    case 1:
      _crate(a, 6, 21, 25, 15);
      _catWindow(a, Tone.wood4, Tone.wood1);
      // Sağ kenarda sandığın ağzı.
      a.rect(31, 23, 3, 13, Tone.wood2);
      a.rect(32, 25, 2, 10, Tone.wood0);
      _cloth(a, 5, 20, 21, 7, s);
      _straw(a, 30, 33);
    case 2:
      _planks(a, 5, 18, 26, 18, seed: 3);
      a.rect(5, 35, 26, 1, Tone.wood1);
      _catWindow(a, Tone.wood4, Tone.wood1);
      _doorEdge(a, Tone.wood4, Tone.wood1);
      _eaveShade(a, 5, 19, 26);
      _slope(a, 2, 36, 13, 16, s);
      litter(a, 2, 35, s);
    default:
      final top = switch (level) { 3 => 14, 4 => 11, _ => 9 };
      plaster(a, 5, 22, 27, 13, eave: false);
      a.rect(5, 23, 27, 2, Tone.plaster0);
      if (level > 3) {
        a.rect(5, 23, 2, 12, Tone.wood2);
        a.rect(30, 23, 2, 12, Tone.wood1);
        a.rect(10, 25, 1, 8, Tone.wood2);
      }
      _catBase(a, 4, 29, s);
      _catWindow(a, Tone.wood3, Tone.wood1);
      _doorEdge(a, Tone.wood3, Tone.wood1);
      final roof = Roof(top, 24, 8, 29, 2, 36, seed: level);
      roof.paint(a, rafters: false);
      if (s == S.winter) roof.snow(a, cover: .45, icicles: const [6]);
      if (level == 3) {
        _yarn(a, 1, 32);
      } else {
        vine(a, const [(1, 33), (2, 29)], s, roses: level == 5);
      }
      if (level == 5) {
        _cushion(a, 13, top - 3, s);
        a.rect(3, 34, 33, 1, Tone.wood4);
        a.rect(3, 35, 33, 1, Tone.wood1);
        a.rect(34, 24, 2, 10, Tone.wood3);
        a.rect(35, 24, 1, 10, Tone.wood1);
      }
      litter(a, 27, 35, s);
  }
}

/// Yandan bakınca sağ kenarda kalan kapı kasası.
void _doorEdge(Art a, Tone light, Tone dark) {
  a.rect(31, 24, 3, 12, dark);
  a.rect(31, 24, 1, 12, light);
  a.rect(32, 26, 2, 9, Tone.wood0);
}

void _catBack(Art a, int level, S s) {
  switch (level) {
    case 1:
      _crate(a, 6, 21, 25, 15);
      a.line(10, 33, 26, 24, Tone.wood2);
      a.line(10, 34, 27, 24, Tone.wood1);
      _catWindow(a, Tone.wood4, Tone.wood1);
      _cloth(a, 6, 20, 26, 10, s);
      _straw(a, 2, 33);
    case 2:
      _planks(a, 7, 17, 23, 19, seed: 4);
      a.rect(7, 35, 23, 1, Tone.wood1);
      a.line(9, 34, 27, 22, Tone.wood1);
      _catWindow(a, Tone.wood4, Tone.wood1);
      _eaveShade(a, 7, 19, 23);
      _slope(a, 4, 33, 18, 12, s);
      _yarn(a, 1, 32);
    default:
      final top = switch (level) { 3 => 11, 4 => 7, _ => 5 };
      _catGable(a, top, s, timber: level > 3);
      _catBase(a, 4, 29, s);
      _catWindow(a, Tone.wood3, Tone.wood1);
      // Alınlıkta havalandırma aralıkları.
      for (var i = 0; i < 3; i++) {
        a.rect(16, top + 9 + i * 2, 5, 1, Tone.wood1);
      }
      if (level == 3) _yarn(a, 28, 32);
      if (level > 3) {
        vine(a, const [(2, 33), (3, 29), (2, 25)], s, roses: level == 5);
      }
      if (level == 5) {
        a.rect(3, 34, 33, 1, Tone.wood4);
        a.rect(3, 35, 33, 1, Tone.wood1);
        _cushion(a, 27, 30, s);
      }
      litter(a, 30, 35, s);
  }
}

// ── Alet kulübesi ──
// Işık veren pencere sağda durur: gece yere düşen ışık oradadır.

Art toolShedArt(int level, int dir, S s) {
  final a = Art(shedBox.w, shedBox.h);
  switch (dir) {
    case 1:
      _shedSide(a, level, s);
    case 2:
      _shedBack(a, level, s);
    default:
      _shedFront(a, level, s);
  }
  return a;
}

/// Sapı dik duran kürek: [y] sapın tepesi, yere kadar iner.
void _shovel(Art a, int x, int y, int bottom) {
  a.rect(x, y, 3, 1, Tone.wood4);
  a.rect(x + 1, y + 1, 1, bottom - y - 7, Tone.wood4);
  a.rect(x + 2, y + 1, 1, bottom - y - 7, Tone.wood1);
  a.sprite(x - 1, bottom - 6, const [
    ' SSS ',
    'SSsss',
    'SSsss',
    'SSsss',
    'Sssdd',
    ' sdd ',
    '  d  ',
  ], const {
    'S': Tone.stone3,
    's': Tone.stone2,
    'd': Tone.stone1
  });
}

/// Tırmık: uzun sap, altta dişler.
void _rake(Art a, int x, int y, int bottom) {
  a.rect(x + 3, y, 1, bottom - y - 3, Tone.wood4);
  a.rect(x + 4, y + 1, 1, bottom - y - 4, Tone.wood1);
  a.rect(x, bottom - 3, 7, 2, Tone.stone2);
  a.rect(x, bottom - 3, 7, 1, Tone.stone3);
  for (var i = 0; i < 7; i += 2) {
    a.rect(x + i, bottom - 1, 1, 2, Tone.stone1);
  }
}

void _saw(Art a, int x, int y) {
  a.sprite(x, y, const [
    'wwSSSSSSS',
    'w wssssss',
    'ww d d d',
  ], const {
    'w': Tone.wood1,
    'S': Tone.stone3,
    's': Tone.stone2,
    'd': Tone.stone2
  });
}

void _hammer(Art a, int x, int y) {
  a.rect(x, y, 6, 3, Tone.stone2);
  a.rect(x, y, 5, 1, Tone.stone3);
  a.rect(x + 1, y + 2, 5, 1, Tone.stone1);
  a.rect(x + 2, y + 3, 2, 7, Tone.wood4);
  a.rect(x + 3, y + 3, 1, 7, Tone.wood1);
}

/// Tahta kova.
void _bucket(Art a, int x, int y, S s) {
  a.rect(x, y, 7, 6, Tone.wood2);
  a.rect(x, y, 7, 1, s == S.winter ? Tone.cream : Tone.water1);
  a.rect(x, y + 1, 2, 5, Tone.wood3);
  a.rect(x + 5, y + 1, 2, 5, Tone.wood1);
  a.rect(x, y + 2, 7, 1, Tone.stone1);
  a.rect(x + 1, y - 2, 5, 1, Tone.stone1);
  a.dot(x, y - 1, Tone.stone1);
  a.dot(x + 6, y - 1, Tone.stone1);
}

/// Kapı: dik tahtalar ve Z kuşağı.
void _shedDoor(Art a, int x, int y, int w, int h) {
  a.rect(x - 1, y - 1, w + 2, h + 1, Tone.wood1);
  _planks(a, x, y, w, h, seed: 2);
  a.rect(x, y + 2, w, 2, Tone.wood2);
  a.rect(x, y + h - 5, w, 2, Tone.wood2);
  a.line(x + 1, y + h - 6, x + w - 2, y + 4, Tone.wood2);
  a.line(x + 2, y + h - 6, x + w - 2, y + 5, Tone.wood2);
  a.rect(x + w - 3, y + h ~/ 2, 2, 2, Tone.stone3);
}

/// Cephesi üçgen olan tahta duvarlı gövde; [top] mahya.
void _shedBody(Art a, int top, S s,
    {bool wood = true, bool plasterWall = false, int eave = 22}) {
  const cx = 21, half = 19;
  final rise = eave - top;
  for (var x = cx - 16; x <= cx + 16; x++) {
    final from = top + ((x - cx).abs() * rise / half).round() + 4;
    for (var y = from; y <= 45; y++) {
      final dx = x - cx;
      if (plasterWall) {
        a.dot(
            x,
            y,
            dx < -11
                ? Tone.plaster3
                : dx > 11
                    ? Tone.plaster1
                    : Tone.plaster2);
      } else {
        final groove = (dx + 40) % 5 == 0;
        a.dot(
            x,
            y,
            dx > 13
                ? Tone.wood2
                : groove
                    ? Tone.wood2
                    : dx < -14
                        ? Tone.wood4
                        : Tone.wood3);
      }
    }
    // Çatının duvara düşen gölgesi.
    for (var y = from; y < from + 3; y++) {
      a.dot(x, y, plasterWall ? Tone.plaster1 : Tone.wood1);
    }
  }
  a.rect(cx - 16, 45, 33, 1, Tone.wood1);
  gable(a, cx, top, half, rise, band: 6, fill: false, wood: wood, s: s);
}

void _shedFront(Art a, int level, S s) {
  switch (level) {
    case 1:
      _shack1(a, s);
    case 2:
      _planks(a, 8, 21, 28, 25, seed: 5);
      a.rect(8, 45, 28, 1, Tone.wood1);
      _shedDoor(a, 13, 26, 13, 20);
      _eaveShade(a, 8, 23, 28);
      _slope(a, 4, 40, 14, 21, s, thick: 7);
      _rake(a, 29, 23, 45);
      _bucket(a, 1, 39, s);
      litter(a, 33, 45, s);
    case 3:
      _shedBody(a, 7, s);
      _shedDoor(a, 12, 25, 15, 21);
      // Kapıya asılı aletler.
      _saw(a, 14, 28);
      _hammer(a, 18, 34);
      lantern(a, 30, 27, s);
      _shovel(a, 34, 30, 45);
      _bucket(a, 1, 39, s);
      drift(a, 28, 40, 45, s);
      litter(a, 8, 45, s);
    case 4:
      _shedBody(a, 4, s, wood: false);
      foundation(a, 4, 39, 42, 4, seed: 6);
      _shedDoor(a, 8, 24, 14, 21);
      _saw(a, 9, 28);
      _hammer(a, 13, 34);
      window(a, 27, 27, w: 8, h: 9, lit: true, s: s, shutters: false);
      // Pencerenin altında tezgâh.
      a.rect(25, 38, 14, 2, Tone.wood4);
      a.rect(25, 40, 14, 1, Tone.wood1);
      a.rect(26, 41, 2, 5, Tone.wood2);
      a.rect(36, 41, 2, 5, Tone.wood1);
      a.rect(29, 35, 3, 3, Tone.roof2);
      a.rect(33, 36, 4, 2, Tone.stone2);
      _rake(a, 38, 24, 45);
      drift(a, 4, 9, 45, s);
      litter(a, 1, 45, s);
    default:
      chimney(a, 30, 3, 7, 12, s);
      _shedBody(a, 4, s, wood: false, plasterWall: true);
      // Ahşap çatkı.
      for (final x in [5, 24, 36]) {
        a.rect(x, 25, 2, 15, Tone.wood2);
        a.rect(x + 1, 25, 1, 15, Tone.wood1);
      }
      a.rect(6, 22, 31, 2, Tone.wood2);
      foundation(a, 4, 39, 39, 7, seed: 8);
      _shedDoor(a, 9, 24, 13, 21);
      _saw(a, 10, 28);
      _hammer(a, 14, 34);
      window(a, 28, 27, w: 7, h: 8, lit: true, s: s);
      flowerBox(a, 27, 37, 9, s);
      // Alınlıkta yuvarlak pencere.
      a.sprite(18, 12, const [
        ' wwwww ',
        'wppkggw',
        'wpgkggw',
        'wkkkkkw',
        'wggkggw',
        ' wwwww ',
      ], const {
        'w': Tone.wood3,
        'k': Tone.wood2,
        'g': Tone.glow0,
        'p': Tone.glow1
      });
      lantern(a, 22, 27, s);
      _bucket(a, 38, 39, s);
      _shovel(a, 2, 29, 45);
      drift(a, 27, 38, 45, s);
      litter(a, 23, 45, s);
  }
}

/// 1: yamuk tahtalar, aralık kalmış kapı, tek eğimli eski çatı.
void _shack1(Art a, S s) {
  // Üstü sağa yatmış duvar.
  for (var y = 21; y <= 45; y++) {
    final lean = (45 - y) ~/ 9;
    for (var x = 9; x < 35; x++) {
      final groove = (x - 9) % 5 == 3;
      a.dot(
          x + lean,
          y,
          groove
              ? Tone.wood1
              : x < 11
                  ? Tone.wood3
                  : (x - 9) ~/ 5 == 2
                      ? Tone.wood3
                      : Tone.wood2);
    }
  }
  // Aralık kapı: içerisi karanlık.
  a.poly(const [(15, 27), (25, 27), (24, 46), (14, 46)], Tone.wood0);
  a.poly(const [(19, 27), (25, 27), (24, 46), (18, 45)], Tone.wood3);
  a.line(19, 29, 24, 30, Tone.wood1);
  a.line(18, 41, 24, 42, Tone.wood1);
  a.line(21, 27, 20, 45, Tone.wood2);
  // Çatlak, kırık tahta ve yama.
  a.rect(27, 33, 6, 4, Tone.wood4);
  a.rect(27, 36, 6, 1, Tone.wood1);
  a.rect(28, 34, 1, 1, Tone.wood1);
  a.rect(10, 38, 3, 3, Tone.wood0);
  a.rect(9, 45, 27, 1, Tone.wood1);
  _eaveShade(a, 9, 24, 28);
  _slope(a, 5, 41, 16, 22, s);
  // Çatıda eksik tahta ve ot.
  a.rect(22, 20, 4, 3, Tone.wood0);
  if (s != S.winter) a.rect(8, 17, 4, 1, Tone.leaf3);
  _shovel(a, 37, 29, 45);
  weeds(a, 3, 45, s);
  weeds(a, 33, 45, s, 2);
  weeds(a, 8, 45, s, 1);
  litter(a, 27, 45, s);
}

/// Yandan bakınca sağ kenarda kalan kulübe kapısı.
void _shedEdge(Art a, int top) {
  a.rect(36, top, 4, 46 - top, Tone.wood1);
  a.rect(36, top, 1, 46 - top, Tone.wood4);
  a.rect(38, top + 2, 2, 44 - top, Tone.wood2);
  a.rect(38, top + 6, 2, 1, Tone.wood1);
  a.rect(38, 41, 2, 1, Tone.wood1);
}

void _shedSide(Art a, int level, S s) {
  switch (level) {
    case 1:
      _planks(a, 7, 24, 29, 22, seed: 1);
      a.rect(16, 33, 5, 4, Tone.wood0);
      a.rect(7, 45, 29, 1, Tone.wood1);
      _shedEdge(a, 26);
      _eaveShade(a, 7, 24, 33);
      _slope(a, 4, 43, 19, 20, s);
      a.line(11, 45, 17, 28, Tone.wood4);
      a.line(12, 45, 18, 28, Tone.wood1);
      weeds(a, 3, 45, s);
      weeds(a, 24, 45, s, 1);
      _bucket(a, 27, 39, s);
    case 2:
      _planks(a, 6, 23, 30, 23, seed: 2);
      a.rect(6, 45, 30, 1, Tone.wood1);
      _shedEdge(a, 25);
      _eaveShade(a, 6, 23, 34);
      _slope(a, 3, 43, 17, 19, s, thick: 7);
      _rake(a, 10, 27, 45);
      _shovel(a, 20, 29, 45);
      litter(a, 28, 45, s);
    default:
      final top = switch (level) { 3 => 11, 4 => 9, _ => 8 };
      if (level == 5) {
        chimney(a, 11, 1, 7, 10, s);
        plaster(a, 5, 25, 31, 21, eave: false);
        a.rect(5, 26, 31, 2, Tone.plaster0);
        for (final x in [5, 21]) {
          a.rect(x, 26, 2, 14, Tone.wood2);
          a.rect(x + 1, 26, 1, 14, Tone.wood1);
        }
        foundation(a, 4, 36, 39, 7, seed: 2);
      } else {
        _planks(a, 5, 25, 31, 21, seed: 3);
        a.rect(5, 45, 31, 1, Tone.wood1);
        if (level == 4) foundation(a, 4, 36, 42, 4, seed: 1);
      }
      _shedEdge(a, 27);
      _eaveShade(a, 5, 26, 35);
      final roof = Roof(top, 25, 9, 35, 2, 44, seed: level * 3);
      if (level == 3) {
        _woodRoof(a, roof, s);
      } else {
        roof.paint(a, rafters: false);
        if (s == S.winter) roof.snow(a, cover: .45, icicles: const [7]);
      }
      window(a, 27, 29, w: 7, h: 8, lit: true, s: s, shutters: false);
      if (level == 3) {
        _rake(a, 8, 27, 45);
        _shovel(a, 18, 29, 45);
      } else if (level == 4) {
        _saw(a, 10, 30);
        _rake(a, 8, 32, 45);
        _bucket(a, 17, 39, s);
      } else {
        _saw(a, 9, 30);
        _hammer(a, 12, 34);
        flowerBox(a, 26, 39, 9, s);
      }
      drift(a, 5, 11, 45, s);
      litter(a, 23, 45, s);
  }
}

/// Yandan görünen tahta padavra çatı (mahyası yatay).
void _woodRoof(Art a, Roof r, S s) {
  for (var y = r.top; y <= r.bottom; y++) {
    final l = r.left(y), w = r.right(y) - l;
    final row = y - r.top;
    final tone = y == r.bottom
        ? Tone.wood0
        : y == r.bottom - 1
            ? Tone.wood1
            : row < 2
                ? Tone.wood3
                : row % 4 == 1
                    ? Tone.wood1
                    : Tone.wood2;
    a.rect(l, y, w, 1, tone);
    if (row > 1 && row % 4 != 1 && y < r.bottom - 1) {
      for (var x = l + 3 + ((row ~/ 4).isOdd ? 3 : 0); x < l + w - 3; x += 7) {
        a.dot(x, y, Tone.wood1);
        a.dot(x + 1, y, Tone.wood3);
      }
    }
    a.rect(l, y, 2, 1, Tone.wood3);
    a.rect(l + w - 2, y, 2, 1, Tone.wood1);
  }
  if (s == S.winter) r.snow(a, cover: .45, icicles: const [7]);
}

void _shedBack(Art a, int level, S s) {
  switch (level) {
    case 1:
      _planks(a, 9, 22, 27, 24, seed: 4);
      a.rect(9, 45, 27, 1, Tone.wood1);
      a.rect(20, 30, 6, 5, Tone.wood0);
      a.line(18, 29, 28, 36, Tone.wood4);
      a.line(18, 30, 28, 37, Tone.wood1);
      _eaveShade(a, 9, 24, 27);
      _slope(a, 5, 41, 22, 16, s);
      a.line(30, 45, 35, 27, Tone.wood4);
      a.line(31, 45, 36, 27, Tone.wood1);
      weeds(a, 4, 45, s);
      weeds(a, 14, 45, s, 2);
      weeds(a, 37, 45, s, 1);
    case 2:
      _planks(a, 8, 21, 28, 25, seed: 1);
      a.rect(8, 45, 28, 1, Tone.wood1);
      a.line(10, 44, 33, 28, Tone.wood1);
      a.line(10, 43, 33, 27, Tone.wood2);
      _eaveShade(a, 8, 23, 28);
      _slope(a, 4, 40, 21, 14, s, thick: 7);
      woodpile(a, 24, 46, s);
      _bucket(a, 2, 39, s);
    default:
      if (level == 5) chimney(a, 5, 3, 7, 12, s);
      _shedBody(a, switch (level) { 3 => 7, _ => 4 }, s,
          wood: level == 3, plasterWall: level == 5);
      if (level == 4) foundation(a, 4, 39, 42, 4, seed: 4);
      if (level == 5) {
        a.rect(6, 22, 31, 2, Tone.wood2);
        for (final x in [5, 36]) {
          a.rect(x, 25, 2, 15, Tone.wood2);
          a.rect(x + 1, 25, 1, 15, Tone.wood1);
        }
        foundation(a, 4, 39, 39, 7, seed: 5);
      }
      window(a, 12, 27, w: 8, h: 8, lit: false, s: s, shutters: level == 5);
      woodpile(a, 25, 46, s);
      if (level == 3) {
        _rake(a, 2, 25, 45);
      } else if (level == 4) {
        // Duvara dayalı kalaslar.
        for (var i = 0; i < 3; i++) {
          a.line(2 + i * 3, 45, 5 + i * 3, 25 + i * 2, Tone.wood4);
          a.line(3 + i * 3, 45, 6 + i * 3, 25 + i * 2, Tone.wood1);
        }
      } else {
        flowerBox(a, 11, 37, 10, s);
        vine(a, const [(2, 42), (3, 38), (2, 34), (4, 30), (3, 26)], s);
      }
      drift(a, 16, 26, 45, s);
      litter(a, 18, 45, s);
  }
}

// ── Ustaların kulübesi ──

Art builderHutArt(int dir, S s) {
  final a = Art(hutBox.w, hutBox.h);
  switch (dir) {
    case 1:
      _hutSide(a, s);
    case 2:
      _hutBack(a, s);
    default:
      _hutFront(a, s);
  }
  return a;
}

/// Üst üste dizilmiş kereste; uçları açık renk.
void _lumber(Art a, int x, int y, int w, int n, S s) {
  for (var i = 0; i < n; i++) {
    final yy = y - i * 3, inset = i.isOdd ? 1 : 0;
    a.rect(x + inset, yy - 2, w - inset, 3, Tone.wood3);
    a.rect(x + inset, yy - 2, w - inset, 1, Tone.wood4);
    a.rect(x + inset, yy, w - inset, 1, Tone.wood1);
    a.rect(x + inset, yy - 2, 2, 2, Tone.plaster1);
  }
  if (s == S.winter) snowCap(a, x, y - n * 3, w, thick: false);
}

void _hutFront(Art a, S s) {
  _planks(a, 2, 8, 21, 24, seed: 2);
  a.rect(2, 31, 21, 1, Tone.wood1);
  // Kapı: bir usta girer; içerisi loş, lamba yanıyor, kanadı aralık.
  a.rect(3, 11, 12, 21, Tone.wood1);
  a.rect(3, 11, 1, 21, Tone.wood4);
  a.rect(4, 12, 10, 20, Tone.wood0);
  a.rect(10, 12, 4, 20, Tone.wood2);
  a.rect(10, 12, 1, 20, Tone.wood4);
  a.rect(12, 13, 1, 19, Tone.wood1);
  a.rect(11, 22, 1, 2, Tone.gold1);
  a.rect(6, 12, 1, 3, Tone.stone1);
  a.rect(5, 15, 3, 3, Tone.glow0);
  a.rect(5, 15, 2, 1, Tone.glow1);
  _eaveShade(a, 2, 10, 21);
  _slope(a, 0, 26, 3, 7, s);
  _saw(a, 15, 13);
  _hammer(a, 17, 19);
  _lumber(a, 14, 31, 12, 2, s);
  drift(a, 0, 4, 31, s);
}

void _hutSide(Art a, S s) {
  _planks(a, 3, 10, 17, 22, seed: 4);
  a.rect(3, 31, 17, 1, Tone.wood1);
  // Sağ kenarda kapı.
  a.rect(20, 10, 3, 22, Tone.wood1);
  a.rect(20, 10, 1, 22, Tone.wood4);
  a.rect(21, 12, 2, 20, Tone.wood0);
  _eaveShade(a, 3, 12, 20);
  _slope(a, 0, 26, 8, 3, s);
  // Duvara asılı testere, dayalı kürek, kereste.
  _saw(a, 6, 17);
  _shovel(a, 16, 15, 31);
  _lumber(a, 2, 31, 12, 2, s);
  drift(a, 19, 24, 31, s);
}

void _hutBack(Art a, S s) {
  _planks(a, 3, 8, 21, 24, seed: 0);
  a.rect(3, 31, 21, 1, Tone.wood1);
  // Küçük pencere.
  a.rect(8, 13, 9, 8, Tone.wood1);
  a.rect(9, 14, 7, 6, Tone.water0);
  a.rect(12, 14, 1, 6, Tone.wood2);
  a.line(10, 17, 11, 15, Tone.water1);
  a.rect(7, 21, 11, 1, Tone.wood4);
  _eaveShade(a, 3, 10, 21);
  _slope(a, 0, 26, 7, 3, s);
  // Dayanmış kalaslar ve istif.
  for (final x in const [1, 4]) {
    a.line(x, 31, x + 4, 14, Tone.wood4);
    a.line(x + 1, 31, x + 5, 14, Tone.wood1);
  }
  _lumber(a, 13, 31, 12, 3, s);
  drift(a, 6, 12, 31, s);
}
