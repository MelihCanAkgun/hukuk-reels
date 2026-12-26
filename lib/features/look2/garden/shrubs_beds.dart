// Tarhlar: taş çevreli çiçek tarhı, ahşap sandık saksı, lavanta, lale ve kalp
// tarhı. Yan hâlleri derinliğe uzanır: arkadaki yukarıda, öndeki aşağıda.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'shrubs_flowers.dart';
import 'shrubs_kit.dart';

/// Yassı taşlar: büyük, orta ve arkadaki küçük.
const _stone6 = ['.4433.', '433332', '332222', '.2222.'];
const _stone5 = ['.443.', '43332', '33222', '.222.'];
const _stoneBack = ['.33.', '3222', '.22.'];
const _stoneKey = {
  '4': Tone.stone4,
  '3': Tone.stone3,
  '2': Tone.stone2,
};

/// Kışın taş kendi renginde kalır, bir basamak koyu.
const _coldKey = {
  '4': Tone.stone3,
  '3': Tone.stone2,
  '2': Tone.stone1,
};

/// Yandan sıraların ufak taşları.
const _peb2 = ['43', '32'];
const _peb3 = ['443', '432', '.2.'];
const _peb4 = ['443.', '4332', '.322'];

const _whiteDaisy = ['.w.', 'wow', '.w.'];
const _bedDaisy = ['.ww.', 'wwow', '.ww.'];
const _redTulip = ['4.4', '443', '332'];
const _redKey = {'4': Tone.roof4, '3': Tone.roof3, '2': Tone.roof2};

/// Bir taş; kışın yalnız üst kenarında bir sıra kar vardır.
void _stone(Art a, int x, int y, List<String> rows, GardenSeason s,
    {bool cap = true}) {
  final winter = s == GardenSeason.winter;
  a.sprite(x, y, rows, winter ? _coldKey : _stoneKey);
  if (winter && cap) {
    final w = rows.first.length;
    a.rect(x + (w > 3 ? 1 : 0), y, w > 3 ? w - 2 : w - 1, 1, Tone.cream);
  }
}

// ── Kış: tek parça kar, kuru sap ve canlı kalanlar ───────────────────────

/// Tek parça, hafif bombeli kar: [x0]..[x1] sütunları; tepe ortada [top],
/// uçlarda [end] satırı, taban [bottom]. Altı ve sağı gölgeli.
void _snowBed(Art a, int x0, int x1, int top, int end, int bottom) {
  final mid = (x0 + x1) / 2, half = (x1 - x0) / 2 + .5;
  for (var x = x0; x <= x1; x++) {
    final k = (x - mid).abs() / half;
    final y0 = (top + (end - top) * k * k).round();
    for (var y = y0; y <= bottom; y++) {
      final shade = y == bottom || (x >= x1 - 1 && y > y0);
      a.dot(x, y, shade ? Tone.stone4 : Tone.cream);
    }
  }
}

/// Derinliğe uzanan kar: köşeleri yuvarlak, sağı ve önü gölgeli.
void _snowStrip(Art a, int x0, int x1, int y0, int y1) {
  for (var y = y0; y <= y1; y++) {
    final d = y - y0 < y1 - y ? y - y0 : y1 - y;
    final inset = d < 2 ? 2 - d : 0;
    for (var x = x0 + inset; x <= x1 - inset; x++) {
      final shade = x >= x1 - 1 - inset || y == y1;
      a.dot(x, y, shade ? Tone.stone4 : Tone.cream);
    }
  }
}

/// Kardan çıkan kuru sap: tepesi ([x], [y]), dibi ([foot], [bottom]); bir
/// yan dalı, ucunda tohum.
void _dry(Art a, int x, int y, int foot, int bottom) {
  final side = foot > x ? -1 : 1;
  bentLine(a, foot, bottom, x, y + 1, Tone.wood2, -side);
  a
    ..line(x, y + 3, x + side * 2, y + 2, Tone.wood2)
    ..rect(x, y, 1, 2, Tone.wood1);
}

/// Kuşburnu: parlak kırmızı gövde, altında kuru çanağı.
const _hip = ['43', '32', '.1'];
const _hipKey = {
  '4': Tone.roof4,
  '3': Tone.roof3,
  '2': Tone.roof2,
  '1': Tone.wood1,
};

/// Mavi-yeşil kış otu.
const _winterGrass = [
  '....w....',
  '.w..w..1.',
  '.ww.1.11.',
  '1.w.1.1.w',
  '11.w1w.ww',
  '.11w1w1w.',
  '..11111..',
];
const _grassKey = {'w': Tone.water1, '1': Tone.leaf1};

/// Kardelen: koyu yaprak öbeğinin önünde sapından sarkan iki beyaz baş.
const _snowdrop = [
  '..22..22.',
  '.2...2...',
  '.2c1.2c1.',
  '.ccc1ccc1',
  '1c1c1c1c1',
  '111111111',
  '.1111111.',
];
const _dropKey = {
  'c': Tone.cream,
  '1': Tone.leaf1,
  '2': Tone.leaf2,
};

/// Tarhın kışlık işareti: 0 kuşburnu, 1 kış otu, 2 kardelen. [spots] sol üst
/// köşeler; [flip] arkadan görünüş.
void _marker(Art a, int v, List<(int, int)> spots, {bool flip = false}) {
  for (final (x, y) in spots) {
    final (rows, key) = switch (v) {
      0 => (_hip, _hipKey),
      1 => (_winterGrass, _grassKey),
      _ => (_snowdrop, _dropKey),
    };
    a.sprite(flip ? a.w - x - rows.first.length : x, y, rows, key, flip: flip);
  }
}

/// Tarhın iki çiçeği: (arkadaki, öndeki) baş resimleri.
(List<String>, List<String>) _pair(int v) => switch (v) {
      0 => (_bedDaisy, kHeads[3]),
      1 => (kHeads[1], kHeads[2]),
      _ => (_redTulip, _whiteDaisy),
    };

const _colors = {...kBlooms, ..._redKey};

/// Sapı ve başıyla bir çiçek. [keep] değilse (sonbahar) tohum kalır.
void _bloom(Art a, List<String> head, int x, int y, int bottom, bool keep) {
  final cx = x + (head.first.length - 1) ~/ 2;
  a.line(cx, y + head.length, cx, bottom, Tone.leaf1);
  if (keep) {
    a.sprite(x, y, head, _colors);
  } else {
    a.sprite(cx, y + 1, const ['33', '22'],
        const {'3': Tone.wood3, '2': Tone.wood2});
  }
}

Art flowerBedArt(int v, int dir, GardenSeason s) =>
    dir == 1 ? _bedSide(v, s) : _bedFront(v, dir == 2, s);

Art _bedFront(int v, bool back, GardenSeason s) {
  const w = 28, h = 16;
  final a = Art(w, h);
  int fx(int x, int width) => back ? w - x - width : x;
  final winter = s == GardenSeason.winter;
  // Kışın toprak görünmez: taşların arasında koyu boşluk kalmasın.
  if (!winter) a.ellipse(14, 11, 12.5, 4, Tone.earth1);
  for (final (x, y) in const [(3, 7), (7, 6), (12, 5), (17, 6), (21, 7)]) {
    _stone(a, fx(x, 4), y, _stoneBack, s);
  }
  _stone(a, fx(0, 5), 9, _stone5, s);
  _stone(a, fx(23, 5), 9, _stone5, s);
  final (tall, low) = _pair(v);
  if (winter) {
    _snowBed(a, 4, 23, 7, 10, 11);
    // Üç kuru sap (tepe x, tepe y, dip x) ve canlı işaret.
    for (final (x, y, foot) in switch (v) {
      0 => const [(6, 2, 8), (13, 0, 13), (21, 3, 19)],
      1 => const [(11, 1, 12), (14, 3, 13), (24, 3, 22)],
      _ => const [(12, 1, 13), (23, 2, 21), (3, 4, 5)],
    }) {
      _dry(a, fx(x, 1), y, fx(foot, 1), 9);
    }
    _marker(
        a,
        v,
        switch (v) {
          0 => const [(3, 4), (9, 6), (15, 3), (20, 6)],
          1 => const [(3, 3), (15, 4)],
          _ => const [(4, 3), (15, 3)],
        },
        flip: back);
  } else {
    final autumn = s == GardenSeason.autumn;
    for (final (i, (x, y))
        in const [(4, 2), (10, 0), (16, 1), (21, 3)].indexed) {
      _bloom(a, tall, fx(x, tall.first.length), y, 11, !autumn || i.isEven);
    }
    for (final (rows, x, y, lift) in const [
      (kClumpD, 3, 8, 0),
      (kClumpD, 8, 9, 0),
      (kClumpC, 11, 7, 0),
      (kClumpD, 17, 9, 0),
      (kClumpD, 20, 8, 0),
    ]) {
      stampClump(a, fx(x, rows.first.length), y, rows, lift);
    }
    for (final (i, (x, y))
        in const [(6, 6), (14, 8), (19, 5), (2, 8)].indexed) {
      _bloom(a, low, fx(x, low.first.length), y, 11, !autumn || i.isOdd);
    }
    if (autumn) {
      for (final x in const [9, 21]) {
        a.rect(fx(x, 3), 11, 3, 1, Tone.wood3);
      }
    }
  }
  _stone(a, fx(1, 6), 11, _stone6, s);
  _stone(a, fx(7, 5), 12, _stone5, s);
  _stone(a, fx(12, 6), 12, _stone6, s);
  _stone(a, fx(18, 5), 12, _stone5, s);
  _stone(a, fx(22, 6), 11, _stone6, s);
  return a;
}

/// Yandan taş sıraları: boyları 2–5 piksel, iki yanda farklı dizilir.
const _sideStones = [
  (0, 9, _stone5),
  (1, 13, _peb2),
  (0, 15, _peb4),
  (0, 18, _peb3),
  (0, 21, _stone5),
  (1, 25, _peb2),
  (0, 27, _peb4),
  (10, 9, _peb3),
  (9, 12, _stone5),
  (11, 16, _peb2),
  (10, 18, _peb4),
  (11, 21, _peb2),
  (9, 23, _stone5),
  (10, 27, _peb3),
];

Art _bedSide(int v, GardenSeason s) {
  const w = 14, h = 34;
  final a = Art(w, h);
  final winter = s == GardenSeason.winter;
  if (winter) {
    _snowStrip(a, 2, 11, 7, 31);
  } else {
    a.rect(2, 9, 10, 22, Tone.earth1);
  }
  _stone(a, 2, 6, _stone5, s);
  _stone(a, 7, 6, _stone5, s);
  for (final (x, y, rows) in _sideStones) {
    _stone(a, x, y, rows, s, cap: rows.length > 3);
  }
  final (tall, low) = _pair(v);
  if (winter) {
    for (final (x, y, foot) in const [(5, 3, 7), (9, 13, 7), (4, 20, 6)]) {
      _dry(a, x, y, foot, y + 7);
    }
    _marker(
        a,
        v,
        switch (v) {
          0 => const [(7, 9), (3, 14), (8, 21), (4, 26)],
          1 => const [(3, 8), (2, 21)],
          _ => const [(2, 9), (3, 21)],
        });
  } else {
    final autumn = s == GardenSeason.autumn;
    // Arkadan öne üç sıra; aralarında toprak görünür.
    for (final (i, (cx, cy, rows, tx, ty, lx, ly)) in const [
      (3, 9, kClumpC, 3, 2, 8, 5),
      (6, 16, kClumpD, 7, 9, 3, 13),
      (3, 24, kClumpC, 3, 17, 8, 20),
    ].indexed) {
      _bloom(a, tall, tx.clamp(0, w - tall.first.length), ty, cy + 1,
          !autumn || i != 1);
      stampClump(a, cx, cy, rows);
      _bloom(a, low, lx.clamp(0, w - low.first.length), ly, cy + 1,
          !autumn || i == 1);
    }
    // Taşların üstüne taşan ot ve çiçek.
    stampClump(a, 0, 17, kClumpD);
    stampClump(a, 9, 25, kClumpD);
    a
      ..sprite(10, 14, const ['m.m', '.ml'], _spill)
      ..sprite(1, 23, const ['l.m', 'lm.'], _spill);
    if (!autumn) a.sprite(0, 15, _whiteDaisy, _colors);
  }
  _stone(a, 1, 30, _stone6, s);
  _stone(a, 7, 30, _stone6, s);
  return a;
}

const _spill = {'m': Tone.leaf3, 'l': Tone.leaf2};

// ── Sandık saksı ─────────────────────────────────────────────────────────

const _wood = {
  '4': Tone.wood4,
  '3': Tone.wood3,
  '2': Tone.wood2,
  '1': Tone.wood1,
  '0': Tone.wood0,
};

/// Sandığın ön yüzü: üst kenar ışıklı, iki tahta, köşe dikmeleri.
void _crateFace(Art a, int x, int y, int w) {
  a
    ..rect(x, y, w, 1, Tone.wood4)
    ..rect(x, y + 1, w, 2, Tone.wood3)
    ..rect(x, y + 3, w, 1, Tone.wood1)
    ..rect(x, y + 4, w, 1, Tone.wood3)
    ..rect(x, y + 5, w, 1, Tone.wood2);
  a.rect(x + 1, y + 6, w - 2, 1, Tone.wood0);
  for (final px in [x, x + w - 2]) {
    a.sprite(
        px,
        y - 1,
        const [
          '43',
          '32',
          '32',
          '32',
          '32',
          '21',
          '21',
        ],
        _wood);
  }
}

const _plantKeys = [
  {'4': Tone.roof4, '3': Tone.roof3, '2': Tone.roof2},
  {'4': Tone.water3, '3': Tone.water2, '2': Tone.water1},
  {'4': Tone.bloom3, '3': Tone.bloom2, '2': Tone.bloom1},
];

/// Saksının çiçek başları: sardunya, mine, petunya.
const _potHeads = [
  ['.43.', '4332', '.22.'],
  ['4.3', '332', '.2.'],
  ['44.', '433', '.32'],
];

/// Saksının kışlık çam dalı; uçlarında kar.
const _pine = [
  '.....2.....',
  '....c12....',
  '..2.212.2..',
  '..c21112c..',
  '.22.212.22.',
  '.c2211122c.',
  '.2..212..2.',
  '....111....',
];
const _pineKey = {'c': Tone.cream, '1': Tone.leaf0, '2': Tone.leaf2};
const _berry = ['43', '32'];

Art planterArt(int v, int dir, GardenSeason s) =>
    dir == 1 ? _planterSide(v, s) : _planterFront(v, dir == 2, s);

Art _planterFront(int v, bool back, GardenSeason s) {
  const w = 22, h = 16;
  final a = Art(w, h);
  int fx(int x, int width) => back ? w - x - width : x;
  a.rect(3, 8, 16, 1, Tone.earth0);
  _crateFace(a, 1, 9, 20);
  if (s == GardenSeason.winter) {
    // İnce kar, bir çam dalı ve iki kırmızı böğürtlen.
    a
      ..rect(3, 7, 16, 1, Tone.cream)
      ..rect(3, 8, 16, 1, Tone.stone4)
      ..sprite(fx(3, _pine.first.length), 0, _pine, _pineKey, flip: back)
      ..sprite(fx(14, 2), 5, _berry, _hipKey)
      ..sprite(fx(16, 2), 6, _berry, _hipKey);
    snowCap(a, 1, 8, 2);
    snowCap(a, 19, 8, 2);
    return a;
  }
  for (final (rows, x, y, lift) in const [
    (kClumpC, 2, 4, -1),
    (kClumpB, 7, 3, 0),
    (kClumpC, 14, 4, 0),
    (kClumpD, 4, 7, 0),
    (kClumpC, 11, 6, 0),
    (kClumpD, 16, 7, -1),
  ]) {
    stampClump(a, fx(x, rows.first.length), y, rows, lift);
  }
  // Kenardan taşan yapraklar.
  for (final (x, y, rows) in const [
    (5, 9, ['33', '22', '.2']),
    (15, 9, ['32', '2.']),
  ]) {
    a.sprite(fx(x, 2), y, rows, const {'3': Tone.leaf3, '2': Tone.leaf2});
  }
  final head = _potHeads[v], key = _plantKeys[v];
  for (final (i, (x, y)) in const [
    (2, 3),
    (7, 1),
    (13, 2),
    (17, 4),
    (10, 6),
  ].indexed) {
    if (s == GardenSeason.autumn && i.isOdd) continue;
    final xx = fx(x, head.first.length);
    if (v == 0) a.rect(xx + 1, y + 3, 1, 3, Tone.leaf1);
    a.sprite(xx, y, head, key);
  }
  if (v == 2) {
    a.sprite(fx(6, 3), 11, const ['43', '32'], key);
  }
  return a;
}

Art _planterSide(int v, GardenSeason s) {
  const w = 12, h = 28;
  final a = Art(w, h);
  // Üstten: iki yan kenar ve toprak.
  a
    ..rect(1, 7, 10, 15, Tone.earth0)
    ..rect(1, 6, 10, 1, Tone.wood2)
    ..rect(1, 6, 1, 16, Tone.wood4)
    ..rect(2, 7, 1, 15, Tone.wood2)
    ..rect(9, 7, 1, 15, Tone.wood3)
    ..rect(10, 6, 1, 16, Tone.wood1);
  _crateFace(a, 1, 21, 10);
  if (s == GardenSeason.winter) {
    a
      ..rect(3, 7, 6, 14, Tone.cream)
      ..rect(8, 8, 1, 13, Tone.stone4)
      ..rect(3, 20, 6, 1, Tone.stone4)
      ..dot(1, 6, Tone.cream)
      ..dot(10, 6, Tone.cream)
      ..sprite(0, 4, _pine, _pineKey)
      ..sprite(3, 15, _berry, _hipKey)
      ..sprite(6, 17, _berry, _hipKey);
    return a;
  }
  final head = _potHeads[v], key = _plantKeys[v];
  for (final (i, (x, y)) in const [
    (3, 2),
    (6, 6),
    (2, 10),
    (5, 14),
  ].indexed) {
    stampClump(
        a, x - 1, y + 3, i.isEven ? kClumpC : kClumpB, i.isEven ? 0 : -1);
    if (s != GardenSeason.autumn || i.isEven) {
      a.sprite(x + (i.isEven ? 0 : 1), y, head, key);
    }
  }
  a.sprite(3, 20, const ['32', '2.'], const {'3': Tone.leaf3, '2': Tone.leaf2});
  return a;
}

// ── Lavanta ──────────────────────────────────────────────────────────────

/// Bir başak: tepesi ([x], [y]), dibi ([foot], [bottom]).
void _spike(Art a, int x, int y, int foot, int bottom, GardenSeason s) {
  final dry = s == GardenSeason.winter;
  bentLine(a, foot, bottom, x, y + 4, dry ? Tone.wood3 : Tone.leaf2,
      foot > x ? 1 : -1);
  if (dry) {
    a
      ..rect(x, y + 1, 1, 4, Tone.wood2)
      ..rect(x + 1, y + 2, 1, 2, Tone.wood1);
    return;
  }
  a.sprite(x - 1, y, const ['.2.', '.2p', '1pp', '.1p', '1p.', '.p.'],
      const {'2': Tone.water2, '1': Tone.water1, 'p': Tone.bloom0});
}

/// (tepe x, tepe y, dip x) öbek öbek; öbeklerin boyu farklıdır.
const _spikes = [
  (1, 4, 4),
  (6, 3, 6),
  (3, 1, 5),
  (9, 2, 12),
  (15, 1, 13),
  (12, 0, 13),
  (18, 4, 20),
  (23, 3, 21),
  (20, 1, 21),
];

Art lavenderArt(int dir, GardenSeason s) {
  if (dir == 1) return _lavenderSide(s);
  const w = 26, h = 14;
  final a = Art(w, h);
  if (s == GardenSeason.winter) return _lavenderSnow(a, dir == 2);
  for (final (i, (x, y, foot)) in _spikes.indexed) {
    if (s == GardenSeason.autumn && i % 3 == 0) continue;
    final xx = dir == 2 ? w - 2 - x : x;
    _spike(a, xx, y, dir == 2 ? w - 1 - foot : foot, 11, s);
  }
  for (final (rows, x, y, lift) in const [
    (kClumpC, 1, 9, 0),
    (kClumpD, 6, 10, -1),
    (kClumpC, 10, 9, 0),
    (kClumpD, 15, 10, -1),
    (kClumpC, 18, 9, 0),
    (kClumpD, 21, 10, -1),
  ]) {
    stampClump(a, dir == 2 ? w - x - rows.first.length : x, y, rows, lift);
  }
  return a;
}

/// Lavantanın kışın da duran boz-mavi yaprağı.
const _lavLeaf = [
  '.w.w.w.',
  'w.wlw.w',
  '.wlwlw.',
  '..lll..',
];
const _lavKey = {'w': Tone.water2, 'l': Tone.leaf2};

Art _lavenderSnow(Art a, bool back) {
  int fx(int x, int width) => back ? a.w - x - width : x;
  _snowBed(a, 1, 24, 8, 11, 13);
  for (final (x, y, foot) in const [
    (5, 1, 7),
    (10, 3, 11),
    (16, 0, 14),
    (21, 2, 19),
  ]) {
    _spike(a, fx(x, 2), y, fx(foot, 1), 9, GardenSeason.winter);
  }
  for (final (x, y) in const [(2, 7), (10, 6), (18, 7)]) {
    a.sprite(fx(x, 7), y, _lavLeaf, _lavKey, flip: back);
  }
  return a;
}

Art _lavenderSide(GardenSeason s) {
  const w = 12, h = 32;
  final a = Art(w, h);
  if (s == GardenSeason.winter) {
    _snowStrip(a, 1, 10, 7, 31);
    for (final (x, y, foot) in const [
      (3, 2, 5),
      (8, 9, 6),
      (3, 15, 5),
      (7, 21, 5),
    ]) {
      _spike(a, x, y, foot, y + 8, s);
    }
    for (final (x, y) in const [(2, 9), (3, 17), (2, 25)]) {
      a.sprite(x, y, _lavLeaf, _lavKey);
    }
    return a;
  }
  for (final (i, y) in const [1, 8, 14, 20].indexed) {
    final lean = i.isEven ? 0 : 1;
    for (final (j, (x, dy, foot)) in const [
      (1, 3, 4),
      (8, 2, 7),
      (4, 0, 5),
    ].indexed) {
      if (s == GardenSeason.autumn && (i + j) % 3 == 0) continue;
      _spike(a, x + lean, y + dy, foot + lean, y + 9, s);
    }
    stampClump(a, 1 + lean, y + 7, kClumpC, 0);
    stampClump(a, 6 - lean, y + 8, kClumpD, -1);
  }
  return a;
}

// ── Lale tarhı ───────────────────────────────────────────────────────────

const _tulips = [
  (_redTulip, _redKey),
  (['y.y', 'yyg', 'oog'], kBlooms),
  (['h.h', 'hhp', 'ppq'], kBlooms),
];

void _tulip(Art a, int x, int y, int bottom, int color, GardenSeason s,
    {bool keep = true}) {
  if (s == GardenSeason.winter) {
    bentLine(a, x + 1, bottom, x + 1, y + 2, Tone.wood2, color.isEven ? 1 : -1);
    a.rect(x + 1, y + 2, 2, 1, Tone.wood3);
    return;
  }
  a.line(x + 1, y + 3, x + 1, bottom, Tone.leaf1);
  final (rows, key) = _tulips[color];
  if (keep) a.sprite(x, y, rows, key);
  // Lalenin geniş yaprağı sapın yanından çıkar.
  a.sprite(
      x - 1, bottom - 3, const ['m.', 'mm', '.m'], const {'m': Tone.leaf3});
  a.sprite(x + 2, bottom - 2, const ['.l', 'll'], const {'l': Tone.leaf2});
}

/// Tahta kenarlı toprak şeridi.
void _strip(Art a, int x, int y, int w, int h, GardenSeason s) {
  a
    ..rect(x + 1, y, w - 2, h, Tone.earth1)
    ..rect(x, y + h, w, 1, Tone.wood4)
    ..rect(x, y + h + 1, w, 1, Tone.wood2)
    ..rect(x, y, 1, h, Tone.wood3)
    ..rect(x + w - 1, y, 1, h, Tone.wood2);
}

/// Kışın soğandan süren lale filizi.
const _shoot = [
  '...l.',
  'm..l.',
  'ml.lm',
  '.mllm',
  '..lm.',
];
const _shootKey = {'m': Tone.leaf2, 'l': Tone.leaf1};

Art _tulipSnow(int dir) {
  const s = GardenSeason.winter;
  if (dir == 1) {
    final a = Art(12, 30);
    _strip(a, 1, 8, 10, 20, s);
    _snowStrip(a, 2, 9, 6, 27);
    a
      ..dot(1, 8, Tone.cream)
      ..dot(10, 8, Tone.cream);
    for (final (x, y) in const [(4, 1), (6, 10), (3, 17)]) {
      _tulip(a, x, y, y + 8, x, s);
    }
    for (final (x, y) in const [(2, 8), (5, 18), (2, 22)]) {
      a.sprite(x, y, _shoot, _shootKey);
    }
    return a;
  }
  final a = Art(26, 12);
  int fx(int x, int width) => dir == 2 ? 26 - x - width : x;
  _strip(a, 0, 7, 26, 3, s);
  _snowBed(a, 1, 24, 5, 7, 9);
  a
    ..dot(0, 7, Tone.cream)
    ..dot(25, 7, Tone.cream);
  for (final (x, y) in const [(2, 1), (11, 0), (21, 2)]) {
    _tulip(a, fx(x, 3), y, 7, x, s);
  }
  for (final (x, y) in const [(5, 2), (15, 3)]) {
    a.sprite(fx(x, 5), y, _shoot, _shootKey, flip: dir == 2);
  }
  return a;
}

Art tulipBedArt(int dir, GardenSeason s) {
  if (s == GardenSeason.winter) return _tulipSnow(dir);
  if (dir == 1) {
    const w = 12, h = 30;
    final a = Art(w, h);
    _strip(a, 1, 8, 10, 20, s);
    for (final (i, y) in const [0, 5, 10, 15, 19].indexed) {
      _tulip(a, i.isEven ? 2 : 6, y, y + 8, i % 3, s,
          keep: s != GardenSeason.autumn || i.isEven);
      _tulip(a, i.isEven ? 7 : 2, y + 2, y + 9, (i + 1) % 3, s,
          keep: s != GardenSeason.autumn || i.isOdd);
    }
    return a;
  }
  const w = 26, h = 12;
  final a = Art(w, h);
  _strip(a, 0, 7, 26, 3, s);
  for (var i = 0; i < 6; i++) {
    final x = 2 + i * 4;
    final y = const [2, 0, 3, 1, 0, 2][i];
    _tulip(a, dir == 2 ? w - 3 - x : x, y, 9, i % 3, s,
        keep: s != GardenSeason.autumn || i.isEven);
  }
  return a;
}

// ── Kalp tarhı ───────────────────────────────────────────────────────────

/// Kalbin satır satır aralıkları (26 geniş): iki tepe, sivri uç.
const _heart = [
  [(5, 9), (18, 22)],
  [(3, 11), (16, 24)],
  [(2, 12), (15, 25)],
  [(2, 13), (14, 25)],
  [(2, 25)],
  [(3, 24)],
  [(5, 22)],
  [(7, 20)],
  [(9, 18)],
  [(11, 16)],
  [(13, 14)],
];

/// Kalbin içindeki küçük çiçeğin iki rengi.
const _heartRed = {'4': Tone.roof4, '3': Tone.roof3, '2': Tone.roof2};
const _heartPink = {'4': Tone.bloom3, '3': Tone.bloom2, '2': Tone.bloom1};

Art heartBedArt(int dir, GardenSeason s) {
  final side = dir == 1;
  final w = side ? 14 : 28, h = side ? 30 : 16;
  final a = Art(w, h);
  final winter = s == GardenSeason.winter;
  final inside = <(int, int)>{};
  for (final (row, spans) in _heart.indexed) {
    for (final (from, to) in spans) {
      for (var x = from; x <= to; x++) {
        // Yandan: kalp yatar, sivri ucu sağa (öne) bakar.
        if (side) {
          inside.add((1 + row, x + 2));
          if (row == 4) inside.add((6, x + 2));
          if (row > 4) inside.add((2 + row, x + 2));
        } else {
          inside.add((x, 3 + row));
        }
      }
    }
  }
  bool has(int x, int y) => inside.contains((x, y));
  for (final (x, y) in inside) {
    // Kışın içi tek parça kar; altı ve sağı gölgeli.
    final low = !has(x, y + 2) || !has(x + 2, y);
    a.dot(
        x,
        y,
        !winter
            ? Tone.leaf2
            : low
                ? Tone.stone4
                : Tone.cream);
  }
  // İçini dolduran çiçekler: 4x3 ızgarada, satır satır kaydırılmış.
  var n = 0;
  for (var gy = 1; !winter && gy < h - 2; gy += side ? 4 : 3) {
    for (var gx = (gy ~/ 3).isOdd ? 0 : 2; gx < w; gx += side ? 3 : 4) {
      final x = dir == 2 ? w - 3 - gx : gx;
      if (!has(x, gy) || !has(x + 2, gy) || !has(x + 1, gy + 2)) continue;
      n++;
      if (s == GardenSeason.autumn && n % 3 == 1) continue;
      a.sprite(x, gy, side ? const ['44', '33'] : const ['44.', '433', '.22'],
          n % 4 == 0 ? _heartPink : _heartRed);
    }
  }
  // Taş kenar: üstü ve solu açık, sağı koyu; önde yüksekliği var.
  final edge = <(int, int)>[];
  for (final (x, y) in inside) {
    if (!has(x - 1, y) || !has(x + 1, y) || !has(x, y - 1) || !has(x, y + 1)) {
      edge.add((x, y));
    }
  }
  for (final (x, y) in edge) {
    final lit = !has(x, y - 1) || !has(x - 1, y);
    var t = lit ? Tone.stone4 : Tone.stone3;
    if (winter) {
      t = !has(x, y - 1) ? Tone.cream : (lit ? Tone.stone3 : Tone.stone2);
    }
    a.dot(x, y, t);
  }
  for (final (x, y) in edge) {
    if (has(x, y + 1)) continue;
    a
      ..dot(x, y + 1, Tone.stone2)
      ..dot(x, y + 2, Tone.stone1);
  }
  if (winter) {
    // Kardan üç kuru sap; ortada kuşburnundan küçük bir kalp.
    for (final (x, y, foot) in side
        ? const [(5, 4, 6), (4, 19, 5), (9, 12, 8)]
        : const [(6, 1, 8), (21, 1, 19), (7, 7, 9)]) {
      _dry(a, dir == 2 ? w - 1 - x : x, y, dir == 2 ? w - 1 - foot : foot,
          y + 6);
    }
    a.sprite(side ? 4 : 10, side ? 12 : 6, side ? _berrySmall : _berryHeart,
        _hipKey);
  }
  return a;
}

const _berryHeart = [
  '.44..43.',
  '44433333',
  '43333332',
  '.333332.',
  '..3332..',
  '...32...',
];
const _berrySmall = [
  '44.43',
  '43333',
  '.332.',
  '..2..',
];
