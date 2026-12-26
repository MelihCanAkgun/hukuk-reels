// Meyve ağacı, kovanlı ağaç, kiraz ve oyuncunun elma ağacı.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'trees_broad.dart';
import 'trees_kit.dart';

/// Meyve: (harita, tonlar).
typedef _Fruit = (List<String>, Map<String, Tone>);

const _apple = (
  ['.m.', 'hmm', 'mmd', '.d.'],
  {'h': Tone.roof4, 'm': Tone.roof3, 'd': Tone.roof2},
);
const _pear = (
  ['.g.', 'hg.', 'ggd', '.dd'],
  {'h': Tone.gold2, 'g': Tone.gold1, 'd': Tone.gold0},
);
const _plum = (
  ['hp.', 'ppd', '.d.'],
  {'h': Tone.bloom1, 'p': Tone.bloom0, 'd': Tone.roof0},
);

/// Saplı kiraz çifti.
const _cherry = (
  ['..k..', '.k.k.', 'hm.k.', 'md.hm', '...md'],
  {'h': Tone.roof4, 'm': Tone.roof3, 'd': Tone.roof2, 'k': Tone.leaf4},
);

/// İlkbahar çiçek tutamları: açık yüz sol üstte.
const _sprays = [
  ['.ww..', 'wwwp.', '.pwwp', '..pp.'],
  ['..ww', 'wwwp', 'wppp', '.p..'],
  ['.ww.', 'wwpp', '.pp.'],
];

void _blossom(Art a, List<(int, int)> at, Tone light, Tone shade) {
  for (final (i, (x, y)) in at.indexed) {
    final rows = _sprays[i % _sprays.length];
    if (a.at(x + 1, y + 1) == Tone.none) continue;
    a.sprite(x, y, rows, {'w': light, 'p': shade});
  }
}

/// İlkbahar tablosu kiremit 3–4'ü pembeye çevirir; elma o mevsimde
/// değişmeyen koyu kırmızıyla çizilir.
_Fruit _appleIn(GardenSeason s) => s == GardenSeason.spring
    ? (_apple.$1, const {'h': Tone.skin1, 'm': Tone.roof2, 'd': Tone.roof1})
    : _apple;

/// Her meyvenin sağ altı gölgelidir; yapraktan bu ayırır. Sonbaharda yaprak
/// da sıcak renkli olduğundan [ring] gölgeyi dört yana yayar.
void _fruits(Art a, List<(int, int)> at, _Fruit f, {bool ring = false}) {
  final (rows, tones) = f;
  bool full(int dx, int dy) =>
      dy >= 0 &&
      dy < rows.length &&
      dx >= 0 &&
      dx < rows[dy].length &&
      rows[dy][dx] != '.';
  for (final (x, y) in at) {
    for (var dy = -1; dy <= rows.length; dy++) {
      for (var dx = -1; dx <= rows.first.length; dx++) {
        if (full(dx, dy)) continue;
        final under = full(dx - 1, dy) || full(dx, dy - 1);
        final over = full(dx + 1, dy) || full(dx, dy + 1);
        if (!under && !(ring && over)) continue;
        if (a.at(x + dx, y + dy).ramp == 'leaf') {
          a.dot(x + dx, y + dy, Tone.leaf0);
        }
      }
    }
    a.sprite(x, y, rows, tones);
  }
}

/// Kışın dalda kalan meyve: her biri en yakın dalın altına asılır.
void _hang(Art a, List<(int, int)> near, _Fruit f) {
  for (final (x, y) in near) {
    (int, int)? best;
    var far = 99;
    for (var dy = -5; dy <= 5; dy++) {
      for (var dx = -5; dx <= 5; dx++) {
        if (a.at(x + dx, y + dy).ramp != 'wood') continue;
        final d = dx * dx + dy * dy;
        if (d < far) (far, best) = (d, (x + dx, y + dy));
      }
    }
    if (best case (final bx, final by)) a.sprite(bx - 1, by + 1, f.$1, f.$2);
  }
}

/// İnce meyve ağacı gövdesi; [lean] ortasının yana kaykılması.
void _trunk(Wood w, int cx, int foot, int fork, double girth,
    [double lean = 0]) {
  w
    ..limb([
      (cx + .5, foot, girth + 1),
      (cx + lean * .3, foot - 5, girth * .75),
      (cx - .5 + lean, (foot + fork) / 2 - 2, girth * .66),
      (cx - .5, fork, girth * .7),
    ])
    ..bough((cx - 1, foot - 3), (cx - 2, foot - .5), (cx - girth, foot), 2.4, 1)
    ..bough(
        (cx + 1, foot - 3), (cx + 2, foot - .5), (cx + girth, foot), 2.4, 1);
}

// ── Meyve ağacı (40 × 48) ──

const _crowns = <List<Mass>>[
  // Elma: sağında ayrı bir alçak dal, arada gök.
  [
    (16, 10, 10, 8),
    (9, 21, 8, 6),
    (30, 14, 9, 7),
    (20, 21, 9, 7),
    (31, 28, 7, 5)
  ],
  // Armut: dikine.
  [(21, 8, 8, 7), (15, 16, 9, 8), (27, 18, 9, 8), (19, 26, 10, 7)],
  // Erik: yayvan.
  [
    (13, 14, 10, 8),
    (28, 13, 10, 8),
    (8, 25, 7, 6),
    (32, 24, 7, 6),
    (20, 22, 10, 8),
  ],
];

const _fruitAt = <List<(int, int)>>[
  [(13, 6), (27, 12), (5, 19), (12, 22), (21, 20), (30, 27), (32, 14)],
  [(21, 6), (10, 16), (13, 18), (28, 19), (19, 27), (24, 25)],
  [(9, 14), (25, 9), (28, 12), (6, 25), (19, 23), (33, 23), (16, 25)],
];

const _blossomAt = <(int, int)>[
  (15, 4), (5, 16), (24, 11), (32, 16), (13, 21), (22, 20), (9, 11), //
  (18, 14), (29, 23),
];

Piece fruitTree(int variant, int dir, GardenSeason s) {
  final v = variant % 3;
  final mirror = dir == 2;
  int fx(int x, int width) => mirror ? 40 - x - width : x;
  final art = broadTree(
    w: 40,
    h: 48,
    s: s,
    seed: 101 + v * 17 + dir * 5,
    fork: (20, 35),
    masses: turned(_crowns[v], dir),
    mirror: mirror,
    boughWidth: 2.8,
    trunk: (w) => _trunk(w, 20, 47, 35, 4, const [1.6, -1.2, .6][v]),
    dress: (a) {
      if (s == GardenSeason.winter) return;
      if (s == GardenSeason.spring) {
        _blossom(
            a,
            [for (final (x, y) in _blossomAt) (fx(x, 5), y)],
            v == 2 ? Tone.bloom3 : Tone.cream,
            v == 1 ? Tone.plaster2 : Tone.bloom2);
        return;
      }
      _fruits(a, [for (final (x, y) in _fruitAt[v]) (fx(x, 3), y)],
          [_appleIn(s), _pear, _plum][v],
          ring: s == GardenSeason.autumn);
      if (s == GardenSeason.autumn) {
        fallen(a, const [(10, 45), (26, 46)], Tone.leaf4, Tone.leaf3);
      }
    },
  );
  return Piece(art, ax: 20, wild: true);
}

// ── Kovanlı ağaç (40 × 48) ──

const _hiveCrown = <Mass>[
  (17, 9, 10, 8),
  (9, 18, 9, 8),
  (27, 13, 9, 8),
  (17, 20, 11, 8),
  (31, 21, 8, 6),
];

/// Dala asılı doğal kovan: bal rengi kat kat, ağzı altta.
const _hive = [
  '...ww...',
  '..hhmm..',
  '.hhmmmd.',
  'hhmmmmmd',
  '.ddddde.',
  'hmmmmmmd',
  '.mmkkmd.',
  '.dmkkdd.',
  '..dddd..',
];

Piece hiveTree(int dir, GardenSeason s) {
  final mirror = dir == 2;
  int fx(int x, int width) => mirror ? 40 - x - width : x;
  final art = broadTree(
    w: 40,
    h: 48,
    s: s,
    seed: 171 + dir * 5,
    fork: (16, 33),
    masses: turned(_hiveCrown, dir),
    mirror: mirror,
    boughWidth: 2.8,
    trunk: (w) {
      _trunk(w, 17, 47, 33, 4.6, -1.4);
      // Kovanın asıldığı alçak dal, tacın altından uzanır.
      w
        ..bough((17, 36), (23, 29), (31, 30), 3.4, 2)
        ..limb([(31, 30, 2), (36, 27, 1)]);
    },
    dress: (a) {
      a.sprite(fx(26, 8), 30, _hive, const {
        'w': Tone.wood1,
        'h': Tone.gold2,
        'm': Tone.gold1,
        'd': Tone.gold0,
        'e': Tone.wood2,
        'k': Tone.wood0,
      });
      if (s == GardenSeason.winter) {
        a.sprite(fx(27, 6), 29, const ['.cccc.', 'cc..cs'],
            const {'c': Tone.cream, 's': Tone.stone4});
        return;
      }
      for (final (x, y) in const [(35, 36), (23, 40), (34, 43)]) {
        a.sprite(fx(x, 3), y, const [
          '.c.',
          'gkg'
        ], const {
          'c': Tone.cream,
          'g': Tone.gold1,
          'k': Tone.wood0,
        });
      }
      if (s == GardenSeason.autumn) {
        fallen(a, const [(8, 45), (23, 46)], Tone.leaf4, Tone.leaf3);
      }
    },
  );
  return Piece(art, ax: 20, wild: true);
}

// ── Kiraz (44 × 48) ──

/// Yayvan, kat kat taç: şemsiye gibi.
const _cherryCrown = <Mass>[
  (23, 8, 10, 6),
  (12, 15, 11, 6),
  (32, 14, 11, 7),
  (8, 26, 7, 5),
  (21, 22, 13, 6),
  (36, 25, 7, 6),
];

Piece cherry(int dir, GardenSeason s) {
  final mirror = dir == 2;
  int fx(int x, int width) => mirror ? 44 - x - width : x;
  final spring = s == GardenSeason.spring;
  final art = broadTree(
    w: 44,
    h: 48,
    s: s,
    seed: 201 + dir * 5,
    fork: (22, 34),
    masses: turned(_cherryCrown, dir),
    mirror: mirror,
    foliage: spring ? kBlossom : kLeaves,
    boughWidth: 3.4,
    holes: const [
      (13, 25, ['.oo.', 'oooo', '.oo.']),
      (28, 17, ['ooo', 'ooo', '.o.']),
    ],
    trunk: (w) => _trunk(w, 22, 47, 34, 5.6, 1.8),
    dress: (a) {
      // Kiraz kabuğu koyu ve parlaktır; yatık halkalar taşır.
      for (var y = 30; y < 48; y++) {
        for (var x = 0; x < 44; x++) {
          final t = a.at(x, y);
          if (t.ramp == 'wood') a.dot(x, y, t.darker());
        }
      }
      for (final y in const [44, 40, 37]) {
        var n = 0;
        for (var x = 0; x < 44 && n < 3; x++) {
          final t = a.at(x, y);
          if (t.ramp != 'wood' || a.at(x + 1, y).ramp != 'wood') continue;
          a.dot(x, y, Tone.wood3);
          n++;
        }
      }
      if (s == GardenSeason.winter) return;
      if (spring) {
        for (final (x, y) in const [
          (17, 4), (8, 13), (28, 10), (20, 17), (35, 23), (6, 25), //
        ]) {
          a.sprite(fx(x, 3), y, const ['.w.', 'wpw', '.w.'],
              const {'w': Tone.cream, 'p': Tone.bloom1});
        }
        fallen(
            a, const [(11, 45), (27, 46), (31, 44)], Tone.bloom3, Tone.bloom2);
        return;
      }
      _fruits(
          a,
          [
            for (final (x, y) in const [
              (20, 6), (7, 16), (32, 15), (19, 23), (34, 27), //
            ])
              (fx(x, 5), y)
          ],
          _cherry,
          ring: s == GardenSeason.autumn);
      if (s == GardenSeason.autumn) {
        fallen(a, const [(11, 45), (27, 46)], Tone.leaf4, Tone.leaf3);
      }
    },
  );
  return Piece(art, ax: 22, wild: true);
}

// ── Elma ağacı (40 × 50), beş seviye ──

/// 2.–5. seviye: taç, çatal satırı, gövde kalınlığı, elmalar.
const _apples = <(List<Mass>, int, double, List<(int, int)>)>[
  // 2: genç ağaç.
  (
    [(20, 20, 8, 6), (13, 27, 7, 5), (27, 26, 7, 5)],
    34,
    3,
    [(18, 19), (11, 27), (27, 25)],
  ),
  // 3: bereketli genç ağaç.
  (
    [
      (17, 16, 10, 7),
      (10, 25, 8, 6),
      (29, 21, 9, 7),
      (20, 25, 7, 5),
      (29, 32, 7, 4)
    ],
    37,
    4,
    [(15, 13), (7, 23), (30, 18), (20, 24), (28, 31)],
  ),
  // 4: dolgun ağaç.
  (
    [
      (20, 13, 11, 8),
      (11, 22, 8, 8),
      (29, 21, 9, 8),
      (20, 24, 11, 8),
      (30, 29, 7, 5),
    ],
    37,
    5.4,
    [(16, 9), (24, 14), (6, 22), (32, 19), (17, 24), (11, 27), (29, 29)],
  ),
  // 5: köyün ulu elması.
  (
    [
      (18, 10, 11, 8),
      (10, 21, 9, 8),
      (29, 16, 8, 6),
      (8, 32, 7, 5),
      (20, 23, 11, 8),
      (32, 28, 7, 5),
    ],
    37,
    7,
    [
      (14, 5), (22, 8), (5, 20), (29, 13), (17, 17), (25, 22), //
      (10, 25), (5, 30), (20, 26), (32, 27),
    ],
  ),
];

/// Alta dayanan merdiven.
const _ladder = [
  '......lr',
  '.....lsr',
  '.....l.r',
  '....lssr',
  '....l.r.',
  '....lsr.',
  '...l..r.',
  '...lssr.',
  '...l.r..',
  '..lssr..',
  '..l..r..',
  '..l.r...',
  '.lssr...',
  '.l..r...',
  '.lssr...',
  'l..r....',
  'l..r....',
];

const _basket = [
  '.aa.a..',
  'aadaad.',
  'lllllld',
  '.wsswd.',
  '.lwwwd.',
];

const _tuftTop = [
  '...444...',
  '.4443332.',
  '444333322',
  '433332221',
  '.3322221.',
  '..2.111..',
];
const _tuftLeft = [
  '..444..',
  '.44333.',
  '4433322',
  '3332221',
  '.22111.',
  '..1....',
];
const _tuftRight = [
  '..443..',
  '.43332.',
  '4333222',
  '3322211',
  '.22111.',
  '....1..',
];

/// 1. seviye: kazığa bağlı cılız fidan, üç küçük yaprak demeti.
Art _sapling(bool rest, int dir, GardenSeason s) {
  final winter = s == GardenSeason.winter;
  final w = Wood(40, 50)
    ..limb([(20, 49, 3), (19.5, 42, 2), (20.5, 33, 2), (19.5, 24, 1)])
    ..bough((20, 47), (18, 49), (16, 49.5), 2, 1)
    ..bough((20, 47), (22, 49), (24, 49.5), 2, 1)
    ..bough((20, 36), (16, 33), (14, 29), 1, 1)
    ..bough((20, 33), (25, 31), (27, 26), 1, 1)
    ..limb([(20, 28, 1), (16, 24, 1)])
    ..limb([(15, 31, 1), (12, 30, 1)])
    ..limb([(26, 28, 1), (29, 28, 1)]);
  final art = w.paint(bark: false);
  // Kazık ve bağ.
  art
    ..rect(25, 34, 2, 16, Tone.wood3)
    ..rect(26, 34, 1, 16, Tone.wood2)
    ..rect(21, 38, 4, 1, Tone.plaster1);
  if (winter) {
    for (final (x, y) in const [(18, 23), (13, 28), (26, 25)]) {
      art.sprite(x, y, const ['cc.', '.cs'],
          const {'c': Tone.cream, 's': Tone.stone4});
    }
    art.rect(25, 33, 2, 1, Tone.cream);
    tidy(art);
    if (!rest) _hang(art, const [(15, 27), (26, 29)], _appleIn(s));
  } else {
    const key = {
      '1': Tone.leaf1,
      '2': Tone.leaf2,
      '3': Tone.leaf3,
      '4': Tone.leaf4,
    };
    art
      ..sprite(15, 19, _tuftTop, key)
      ..sprite(10, 26, _tuftLeft, key)
      ..sprite(23, 23, _tuftRight, key);
    if (!rest) {
      _fruits(art, const [(16, 23), (25, 27)], _appleIn(s),
          ring: s == GardenSeason.autumn);
    } else if (s == GardenSeason.spring) {
      _blossom(art, const [(17, 21), (24, 25)], Tone.cream, Tone.bloom2);
    }
  }
  if (dir == 0) return art;
  // Yan yön: aynı fidan öbür yandan.
  return dir == 2 ? (Art(40, 50)..blit(art, 0, 0, flip: true)) : art;
}

Piece appleTree(int variant, int dir, int level, GardenSeason s) {
  final rest = variant == 1;
  if (level <= 1) return Piece(_sapling(rest, dir, s), ax: 20, wild: true);
  final mirror = dir == 2;
  int fx(int x, int width) => mirror ? 40 - x - width : x;
  final (masses, fork, girth, apples) = _apples[level.clamp(2, 5) - 2];
  final art = broadTree(
    w: 40,
    h: 50,
    s: s,
    seed: 241 + level * 13 + dir * 5,
    fork: (20, fork),
    masses: turned(masses, dir),
    mirror: mirror,
    thinned: rest,
    boughWidth: girth < 4 ? girth : girth * .65,
    trunk: (w) => _trunk(w, 20, 49, fork, girth, level == 3 ? 1.2 : -.8),
    dress: (a) {
      final winter = s == GardenSeason.winter;
      if (level == 2) {
        // Gövdeyi koruyan alçak taşlar.
        for (final (x, y) in const [(14, 48), (23, 48)]) {
          a.sprite(fx(x, 4), y, const ['.hh.', 'hmmd'],
              const {'h': Tone.stone4, 'm': Tone.stone3, 'd': Tone.stone3});
        }
      }
      if (level == 5) {
        a.sprite(fx(26, 8), 33, _ladder,
            const {'l': Tone.wood4, 'r': Tone.wood3, 's': Tone.wood3},
            flip: mirror);
      }
      if (level >= 4) {
        a.sprite(fx(5, 7), 45, _basket, {
          'a': rest ? Tone.plaster2 : Tone.roof2,
          'd': rest ? Tone.plaster1 : Tone.roof1,
          'l': Tone.wood4,
          'w': Tone.wood3,
          's': Tone.wood2,
        });
        if (winter) {
          a.sprite(fx(5, 7), 44, const ['.cccc..'], const {'c': Tone.cream});
        }
      }
      final at = [for (final (x, y) in apples) (fx(x, 3), y)];
      if (winter) {
        if (!rest) {
          _hang(a, [for (var i = 0; i < at.length; i += 2) at[i]], _appleIn(s));
        }
        return;
      }
      if (rest) {
        // Mevsimi dışında ilkbaharda çiçek açar, öteki zaman boştur.
        if (s == GardenSeason.spring) {
          _blossom(a, at, Tone.cream, Tone.bloom2);
        } else {
          fallen(a, const [(12, 47), (27, 48)], Tone.leaf3, Tone.leaf2);
        }
        return;
      }
      _fruits(a, at, _appleIn(s), ring: s == GardenSeason.autumn);
    },
  );
  return Piece(art, ax: 20, wild: true);
}
