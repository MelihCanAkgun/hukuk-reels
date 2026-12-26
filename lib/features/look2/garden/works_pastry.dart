// Pasta tezgâhı: tenteli tezgâh, mermer yüz, kek fanusu ve un çuvalı.
// 1 örtülü tahta masa, 2 yamalı bez gölgelik, 3 çizgili tente ve mermer,
// 4 arka raflı, 5 tabelalı, fistolu tenteli usta tezgâhı.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'works_kit.dart';

const int _w = 44, _h = 44, _cx = 22;

/// Çırpıcı kabının ağzı: (x, y), yön 0 ve 1. Arkada görünmez.
const kPastryBowl = [
  [(14, 30), (14, 30), (13, 27), (13, 27), (12, 27)],
  [(17, 30), (17, 30), (16, 27), (16, 27), (16, 27)],
];

Piece pastryPiece(int dir, int level, GardenSeason s) {
  final a = Art(_w, _h);
  final lv = level.clamp(1, 5);
  final winter = winterIn(s);
  switch (dir) {
    case 1:
      _side(a, lv, s);
    case 2:
      _back(a, lv, s);
    default:
      _front(a, lv, s);
  }
  if (winter) {
    snowPile(a, 0, _h - 1, 7);
    snowPile(a, 37, _h - 1, 7);
  } else if (lv < 3) {
    tufts(a, 2, _h - 1, s);
    tufts(a, 37, _h - 1, s);
  }
  return Piece(a, ax: _cx, ay: _h - 1, tall: tallOf(a));
}

/// Tente: [x0]–[x1] arası dikey şeritli bez, altı fistolu; üst satır [y].
void _tent(Art a, int x0, int x1, int y, GardenSeason s,
    {bool scallop = false,
    bool patched = false,
    Tone stripe = Tone.roof2,
    Tone stripeLit = Tone.roof3}) {
  const rows = 8;
  for (var i = 0; i < rows; i++) {
    final inset = (rows - 1 - i) ~/ 2;
    for (var x = x0 + inset; x < x1 - inset; x++) {
      final red = !patched && ((x - x0) ~/ 4).isEven;
      final edge = x >= x1 - inset - 3;
      a.dot(
          x,
          y + i,
          patched
              ? (edge ? Tone.plaster0 : (i < 2 ? Tone.plaster2 : Tone.plaster1))
              : red
                  ? (edge ? Tone.roof1 : (i < 3 ? stripeLit : stripe))
                  : (edge
                      ? Tone.plaster1
                      : (i < 3 ? Tone.cream : Tone.plaster2)));
    }
  }
  // Etek.
  for (var x = x0; x < x1; x++) {
    final k = (x - x0) % 4;
    final red = !patched && ((x - x0) ~/ 4).isEven;
    final t = patched ? Tone.plaster0 : (red ? Tone.roof1 : Tone.plaster1);
    a.dot(x, y + rows, t);
    if (scallop && (k == 1 || k == 2)) a.dot(x, y + rows + 1, t);
  }
  if (patched) {
    a
      ..rect(x0 + 7, y + 3, 6, 4, Tone.roof2)
      ..rect(x0 + 7, y + 6, 6, 1, Tone.roof1)
      ..rect(x1 - 10, y + 7, 3, 2, Tone.none);
  }
  if (winterIn(s)) {
    for (var x = x0 + 3; x < x1 - 3; x++) {
      a
        ..dot(x, y, Tone.cream)
        ..dot(x, y + 1, Tone.cream);
      final d = (x ~/ 3) % 4;
      if (d < 2) a.dot(x, y + 2, Tone.cream);
      a.dot(x, y + (d < 2 ? 3 : 2), Tone.stone4);
    }
    a.rect(x1 - 3, y + rows + 1, 2, 3, Tone.water3);
  }
}

/// Kek fanusu (11 × 11); ([x], [y]) sol alt köşe.
void _dome(Art a, int x, int y) {
  a.sprite(x, y - 10, const [
    '....kk.....',
    '...gggg....',
    '..g.RR.g...',
    '.g.ffff.g..',
    '.g.ffffFg..',
    '.gccccccCg.',
    '.gpppppPPg.',
    '.gcccccCCg.',
    '.ssssssssd.',
    '....sd.....',
    '..sssssd...',
  ], const {
    'k': Tone.stone2,
    'g': Tone.water3,
    'R': Tone.roof3,
    'f': Tone.bloom2,
    'F': Tone.bloom1,
    'c': Tone.plaster3,
    'C': Tone.plaster2,
    'p': Tone.bloom2,
    'P': Tone.bloom1,
    's': Tone.stone4,
    'd': Tone.stone2,
  });
}

/// Üstü kabarık turta (9 × 5).
void _pie(Art a, int x, int y) {
  a.sprite(x, y - 4, const [
    '...hh....',
    '.hhgghh..',
    'hgoggoggm',
    '.mmmmmmm.',
    '.ddddddd.',
  ], const {
    'h': Tone.gold1,
    'g': Tone.gold0,
    'o': Tone.roof2,
    'm': Tone.wood3,
    'd': Tone.wood1,
  });
}

/// Üç katlı pastalık (11 × 15).
void _tiers(Art a, int x, int y) {
  a.sprite(x, y - 14, const [
    '.....R.....',
    '....RRr....',
    '...ffffF...',
    '...ccccC...',
    '..sssssssd.',
    '.....s.....',
    '..fffffFF..',
    '..pppppPP..',
    '.sssssssssd',
    '.....s.....',
    '.ffffffFFF.',
    '.cccccccCC.',
    'sssssssssdd',
    '....ssd....',
    '..ssssssd..',
  ], const {
    'R': Tone.roof3,
    'r': Tone.roof2,
    'f': Tone.bloom2,
    'F': Tone.bloom1,
    'c': Tone.plaster3,
    'C': Tone.plaster2,
    'p': Tone.gold1,
    'P': Tone.gold0,
    's': Tone.stone4,
    'd': Tone.stone2,
  });
}

/// Çırpma kâsesi (9 × 5).
void _bowl(Art a, int x, int y) {
  a.sprite(x, y - 4, const [
    '.cccccc..',
    'WwwwwwwwB',
    'WWwwwwwBB',
    '.Wwwwwwb.',
    '..bbbbb..',
  ], const {
    'c': Tone.cream,
    'W': Tone.water3,
    'w': Tone.water2,
    'B': Tone.water1,
    'b': Tone.water0,
  });
}

/// Merdane.
void _pin(Art a, int x, int y) {
  a
    ..rect(x, y - 1, 2, 1, Tone.wood2)
    ..rect(x + 2, y - 2, 6, 3, Tone.wood4)
    ..rect(x + 2, y, 6, 1, Tone.wood2)
    ..rect(x + 8, y - 1, 2, 1, Tone.wood2);
}

/// Mermer tezgâh yüzü ve altındaki gölge; [y] üst satır.
void _marble(Art a, int x0, int x1, int y, GardenSeason s) {
  a
    ..rect(x0, y, x1 - x0, 1, Tone.cream)
    ..rect(x0, y + 1, x1 - x0, 1, Tone.stone4)
    ..rect(x0, y + 2, x1 - x0, 1, Tone.stone3)
    ..rect(x1 - 4, y + 1, 4, 2, Tone.stone3)
    ..line(x0 + 8, y + 1, x0 + 11, y, Tone.stone3)
    ..line(x1 - 14, y + 1, x1 - 11, y, Tone.stone3)
    ..rect(x0 + 1, y + 3, x1 - x0 - 2, 1, Tone.wood1);
}

/// Tezgâhın ön yüzü: boyalı tahta panolar.
void _panel(Art a, int x0, int x1, int y, int lv) {
  a.rect(x0, y, x1 - x0, _h - y, Tone.plaster2);
  a.rect(x0, y, 2, _h - y, Tone.plaster3);
  a.rect(x1 - 2, y, 2, _h - y, Tone.plaster0);
  final w = (x1 - x0 - 4) ~/ 3;
  for (var i = 0; i < 3; i++) {
    final x = x0 + 2 + i * w;
    a
      ..rect(x + 1, y + 2, w - 2, _h - y - 5, Tone.plaster1)
      ..rect(x + 1, y + 2, w - 2, 1, Tone.plaster0);
    if (lv >= 5) {
      // Vitrin gözü: içinde küçük kurabiyeler.
      a
        ..rect(x + 2, y + 3, w - 4, _h - y - 7, Tone.wood0)
        ..rect(x + 3, _h - 6, 2, 2, Tone.gold1)
        ..rect(x + w - 5, _h - 6, 2, 2, Tone.bloom2)
        ..rect(x + 2, _h - 4, w - 4, 1, Tone.wood3);
    } else {
      a.rect(x + w ~/ 2 - 1, y + 5, 3, 1, Tone.roof2);
    }
  }
  a
    ..rect(x0, y, x1 - x0, 1, lv >= 4 ? Tone.roof3 : Tone.plaster3)
    ..rect(x0, _h - 2, x1 - x0, 2, Tone.wood2)
    ..rect(x0, _h - 1, x1 - x0, 1, Tone.wood1);
}

/// Kareli örtülü tahta masa (1 ve 2).
void _table(Art a, int x0, int x1, int y, GardenSeason s) {
  post(a, x0 + 2, y + 3, _h - y - 3);
  post(a, x1 - 4, y + 3, _h - y - 3, dark: true);
  a
    ..rect(x0, y, x1 - x0, 2, Tone.plaster3)
    ..rect(x0, y + 2, x1 - x0, 5, Tone.plaster2);
  for (var x = x0 + 2; x < x1 - 1; x += 5) {
    a.rect(x, y + 2, 2, 5, Tone.roof3);
  }
  a
    ..rect(x0, y + 4, x1 - x0, 1, Tone.roof3)
    ..rect(x1 - 2, y, 2, 7, Tone.plaster1);
  for (var x = x0; x < x1; x += 4) {
    a.rect(x, y + 7, 2, 1, Tone.plaster2);
  }
}

/// Saçağa asılı pasta tabelası.
void _sign(Art a, int x, int y, GardenSeason s) {
  a
    ..rect(x, y, 14, 9, Tone.wood2)
    ..rect(x, y, 14, 1, Tone.wood4)
    ..rect(x + 1, y + 1, 12, 7, Tone.plaster3)
    ..sprite(x + 3, y + 1, const [
      '...R....',
      '..ffF...',
      '.fffFF..',
      '.cccccC.',
      'pppppppP',
      'cccccccC',
    ], const {
      'R': Tone.roof2,
      'f': Tone.bloom2,
      'F': Tone.bloom1,
      'c': Tone.gold1,
      'C': Tone.gold0,
      'p': Tone.wood3,
      'P': Tone.wood2,
    });
  if (winterIn(s)) a.rect(x, y - 1, 14, 1, Tone.cream);
}

void _front(Art a, int lv, GardenSeason s) {
  final winter = winterIn(s);
  if (lv == 1) {
    _table(a, 8, 36, 30, s);
    _pie(a, 24, 29);
    _bowl(a, 10, 29);
    sack(a, 26, _h - 1, winter: winter);
    return;
  }
  if (lv == 2) {
    a
      ..line(7, _h - 1, 9, 13, Tone.wood2)
      ..line(8, _h - 1, 10, 13, Tone.wood1)
      ..line(36, _h - 1, 35, 14, Tone.wood2)
      ..line(37, _h - 1, 36, 14, Tone.wood1);
    _tent(a, 5, 39, 12, s, patched: true);
    _table(a, 8, 36, 30, s);
    _dome(a, 24, 29);
    _bowl(a, 10, 29);
    sack(a, 0, _h - 1, winter: winter);
    return;
  }
  final y = lv >= 5 ? 9 : (lv == 4 ? 9 : 11);
  post(a, 6, y + 8, _h - y - 8);
  post(a, 36, y + 8, _h - y - 8, dark: true);
  if (lv >= 4) {
    // Arka raf: kavanozlar tentenin altında.
    a
      ..rect(8, 24, 28, 1, Tone.wood4)
      ..rect(8, 25, 28, 1, Tone.wood1);
    for (final (i, x) in const [9, 15, 27, 31].indexed) {
      jar(a, x, 23,
          body: const [Tone.roof2, Tone.gold0, Tone.bloom0, Tone.roof2][i]);
    }
  }
  _tent(a, 3, 41, y, s,
      scallop: lv >= 4,
      stripe: lv >= 5 ? Tone.bloom1 : Tone.roof2,
      stripeLit: lv >= 5 ? Tone.bloom2 : Tone.roof3);
  if (lv >= 5) _sign(a, 15, 1, s);
  _marble(a, 4, 40, 28, s);
  _panel(a, 6, 38, 32, lv);
  if (lv >= 5) {
    _tiers(a, 24, 27);
    _bowl(a, 8, 27);
    _pie(a, 16, 27);
  } else if (lv == 4) {
    _dome(a, 25, 27);
    _bowl(a, 9, 27);
    _pie(a, 17, 27);
  } else {
    _dome(a, 23, 27);
    _bowl(a, 9, 27);
    _pin(a, 13, 27);
  }
  sack(a, 0, _h - 1, winter: winter);
  if (lv >= 4) sack(a, 35, _h - 1, open: true, winter: winter);
  if (winter) a.rect(4, 27, 5, 1, Tone.cream);
}

/// Yandan: tezgâhın dar ucu; tente yana doğru eğimli iner.
void _side(Art a, int lv, GardenSeason s) {
  final winter = winterIn(s);
  const x0 = 12, x1 = 33;
  if (lv >= 2) {
    final y = lv >= 4 ? 9 : 12;
    post(a, x0, y + 8, _h - y - 8);
    post(a, x1 - 2, y + 9, _h - y - 9, dark: true);
    if (lv >= 4) {
      a
        ..rect(x0 + 1, 22, 3, 1, Tone.wood4)
        ..rect(x0 + 1, 23, 3, 1, Tone.wood1);
      jar(a, x0, 21);
    }
    _tent(a, x0 - 5, x1 + 6, y, s,
        patched: lv == 2,
        scallop: lv >= 4,
        stripe: lv >= 5 ? Tone.bloom1 : Tone.roof2,
        stripeLit: lv >= 5 ? Tone.bloom2 : Tone.roof3);
  }
  if (lv >= 5) _sign(a, 16, 1, s);
  if (lv < 3) {
    _table(a, x0, x1, 30, s);
    if (lv == 1) {
      _pie(a, 21, 29);
    } else {
      _dome(a, 21, 29);
    }
    _bowl(a, 13, 29);
  } else {
    _marble(a, x0 - 2, x1 + 2, 28, s);
    _panel(a, x0, x1, 32, lv >= 5 ? 4 : lv);
    if (lv >= 5) {
      _tiers(a, 21, 27);
    } else {
      _dome(a, 21, 27);
    }
    _bowl(a, 12, 27);
  }
  sack(a, x1 + 1, _h - 1, winter: winter);
  if (lv >= 4) sack(a, 1, _h - 1, open: true, winter: winter);
}

void _back(Art a, int lv, GardenSeason s) {
  final winter = winterIn(s);
  if (lv == 1) {
    _table(a, 8, 36, 30, s);
    _pie(a, 12, 29);
    sack(a, 27, _h - 1, winter: winter);
    return;
  }
  final y = lv >= 4 ? 9 : 12;
  post(a, 6, y + 8, _h - y - 8);
  post(a, 36, y + 8, _h - y - 8, dark: true);
  _tent(a, 3, 41, y, s,
      patched: lv == 2,
      scallop: lv >= 4,
      stripe: lv >= 5 ? Tone.bloom1 : Tone.roof2,
      stripeLit: lv >= 5 ? Tone.bloom2 : Tone.roof3);
  if (lv >= 5) _sign(a, 15, 1, s);
  // Tezgâhın arkası: açık tahta, içeride raf.
  final top = lv >= 3 ? 28 : 30;
  if (lv >= 3) {
    _marble(a, 4, 40, 28, s);
    _dome(a, 9, 27);
  }
  boards(a, 6, top + (lv >= 3 ? 4 : 0), 32, _h - top - (lv >= 3 ? 4 : 0),
      old: lv == 2);
  if (lv == 2) {
    a
      ..rect(6, 30, 32, 1, Tone.wood4)
      ..rect(6, 31, 32, 1, Tone.wood1);
    _pie(a, 26, 29);
  } else {
    a
      ..rect(12, 34, 20, 7, Tone.wood0)
      ..rect(12, 37, 20, 1, Tone.wood3);
    jar(a, 14, 36);
    jar(a, 20, 36, body: Tone.gold0);
    if (lv >= 4) jar(a, 26, 36, body: Tone.bloom0);
  }
  sack(a, 0, _h - 1, winter: winter);
  if (lv >= 4) sack(a, 34, _h - 1, open: true, winter: winter);
}
