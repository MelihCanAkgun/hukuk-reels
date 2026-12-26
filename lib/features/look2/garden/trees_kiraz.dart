// Hikâyenin kiraz ağacı (64 × 76). Varyant 0: elli yıldır hiç çiçek açmamış,
// burulmuş yaşlı gövde; tek tük yaprak ve tomurcuk. Varyant 1: aynı gövde ve
// dallar, üstünde soluk pembe çiçek bulutu.
//
// Varyant 1 mevsimle renk değiştirmez: hikâyenin açışı sonbaharda kızarmasın,
// karda da pembe kalsın (kışın yapraksız dalda açar).

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'trees_broad.dart' show Mass;
import 'trees_kit.dart';

const int _w = 64, _h = 76;

/// Ana dallar: (başlangıç, kıvrım, uç), başta ve uçta kalınlık.
const _limbs = <(Curve, double, double)>[
  // Alçaktan sola yayılan yaşlı kol.
  (((30, 48), (17, 46), (10, 36)), 7, 3.4),
  (((10, 36), (3, 32), (3, 23)), 3.2, 1.4),
  // Sol üst.
  (((30, 45), (20, 37), (19, 23)), 6, 2.8),
  (((19, 23), (19, 16), (12, 11)), 2.8, 1.2),
  // Orta, hafif burulup yükselir.
  (((33, 45), (27, 31), (33, 20)), 6.4, 2.8),
  (((33, 20), (37, 13), (31, 4)), 2.8, 1.1),
  // Sağ üst.
  (((35, 45), (46, 39), (45, 24)), 5.6, 2.4),
  (((45, 24), (45, 16), (53, 10)), 2.4, 1.1),
  // Sağa uzanan, dirsekli kol.
  (((36, 50), (50, 50), (54, 36)), 6, 3),
  (((54, 36), (57, 30), (62, 25)), 2.8, 1.2),
];

const _twigs = <(Curve, double, double)>[
  (((17, 43), (10, 44), (4, 42)), 2.4, 1),
  (((10, 36), (14, 29), (10, 22)), 2.4, 1),
  (((21, 33), (11, 29), (8, 17)), 2.6, 1),
  (((19, 23), (26, 18), (23, 7)), 2.4, 1),
  (((31, 29), (41, 25), (40, 13)), 2.6, 1),
  (((33, 20), (40, 12), (44, 4)), 2.2, 1),
  (((45, 28), (53, 27), (58, 17)), 2.4, 1),
  (((53, 40), (58, 43), (62, 40)), 2.2, 1),
  (((54, 36), (48, 30), (52, 21)), 2.2, 1),
  (((33, 45), (38, 38), (39, 33)), 2.4, 1),
];

/// Uçlardaki kısa, budaklı filizler: (x, y, dx, dy).
const _spurs = <(int, int, int, int)>[
  (3, 23, 3, -4), (3, 24, -2, -3), (12, 11, -5, 0), (12, 11, 1, -5), //
  (31, 4, -4, -2), (31, 5, 4, -3), (53, 10, 5, -2), (53, 10, 0, -5),
  (62, 25, 1, -4), (4, 42, -2, -4), (10, 22, -4, -2), (8, 17, -4, -3),
  (8, 17, 2, -4), (23, 7, -3, -4), (23, 7, 4, -2), (40, 13, -3, -4),
  (44, 4, 4, -1), (58, 17, 3, -4), (52, 21, -3, -4), (62, 40, 1, 3),
  (39, 33, 4, -3), (26, 36, -3, -5), (6, 30, -4, 1),
];

Wood _wood() {
  final w = Wood(_w, _h)
    // Gövde: dipte geniş, iki yana burularak çıkar.
    ..limb([
      (34, 74, 15),
      (31.5, 68, 12),
      (29.5, 61, 10.5),
      (31.5, 54, 10.5),
      (33.5, 49, 10.5),
      (32.5, 44, 8.5),
    ])
    // Budaklar.
    ..limb([(27, 56, 5), (26, 55, 4)])
    ..limb([(37, 63, 5), (38.5, 62, 3.5)])
    // Kökler.
    ..bough((30, 68), (25, 73), (16, 75.5), 7, 1.6)
    ..bough((37, 68), (41, 73), (49, 75.5), 6.5, 1.4)
    ..bough((33, 70), (35, 73), (38, 76), 5, 3)
    ..bough((29, 71), (27, 74), (25, 76), 4, 2.5);
  for (final ((a, c, b), w0, w1) in _limbs) {
    w.bough(a, c, b, w0, w1);
  }
  for (final ((a, c, b), w0, w1) in _twigs) {
    w.bough(a, c, b, w0, w1);
  }
  for (final (x, y, dx, dy) in _spurs) {
    w.limb([(x, y, 1), (x + dx, y + dy, 1)]);
  }
  return w;
}

/// Kabuktaki burgu: koyu oluk ve yanında ışık alan sırt.
void _twist(Art a) {
  const grooves = <List<(int, int)>>[
    [(28, 72), (29, 67), (32, 63), (35, 59), (37, 54), (38, 49)],
    [(25, 62), (27, 59), (31, 55), (33, 50), (33, 45), (31, 40)],
    [(30, 49), (26, 47), (21, 45)],
    [(36, 47), (40, 45), (43, 41), (44, 35)],
    [(31, 39), (30, 33), (31, 27)],
  ];
  for (final line in grooves) {
    for (var i = 0; i + 1 < line.length; i++) {
      final (x0, y0) = line[i];
      final (x1, y1) = line[i + 1];
      final n = math.max((x1 - x0).abs(), (y1 - y0).abs());
      for (var k = 0; k <= n; k++) {
        final x = (x0 + (x1 - x0) * k / n).round();
        final y = (y0 + (y1 - y0) * k / n).round();
        if (a.at(x, y) == Tone.none) continue;
        a.dot(x, y, Tone.wood0);
        if (a.at(x - 1, y) != Tone.none && a.at(x - 1, y) != Tone.wood0) {
          a.dot(x - 1, y, Tone.wood3);
        }
      }
    }
  }
}

/// Kiraz kabuğunun yatık halkaları, budak deliği ve kazınmış harf.
void _marks(Art a) {
  const rings = <(int, int, int)>[
    (27, 67, 3), (36, 55, 3), (33, 71, 4), (20, 43, 2), (43, 46, 2), //
    (30, 35, 2),
  ];
  for (final (x, y, n) in rings) {
    for (var i = 0; i < n; i++) {
      if (a.at(x + i, y) == Tone.none || a.at(x + i, y + 1) == Tone.none) {
        continue;
      }
      a
        ..dot(x + i, y, Tone.wood3)
        ..dot(x + i, y + 1, Tone.wood1);
    }
  }
  // Budağın oyuğu.
  a.sprite(35, 65, const [
    '.33.',
    '3003',
    '.004',
    '..4.',
  ], const {
    '3': Tone.wood3,
    '0': Tone.wood0,
    '4': Tone.wood4,
  });
  // Kabuğa kazınmış K: kenarı düzensiz, açık renk kesik.
  a.sprite(26, 56, const [
    '...33...',
    '.344443.',
    '34044044',
    '34040443',
    '.4004444',
    '34040443',
    '.404404.',
    '..3443..',
  ], const {
    '0': Tone.wood0,
    '3': Tone.wood3,
    '4': Tone.wood4,
  });
}

void _moss(Art a) {
  for (final (x, y, rows) in const [
    (22, 71, ['.33.', '2332', '.22.']),
    (27, 68, ['33.', '.22']),
    (44, 73, ['33.', '222']),
    (25, 56, ['3', '3', '2', '2']),
  ]) {
    for (final (dy, row) in rows.indexed) {
      for (var dx = 0; dx < row.length; dx++) {
        if (row[dx] == '.' || a.at(x + dx, y + dy) == Tone.none) continue;
        a.dot(x + dx, y + dy, row[dx] == '3' ? Tone.leaf3 : Tone.leaf2);
      }
    }
  }
}

const _leafTufts = [
  ['.a..', 'aaa.', '.bba', '..b.'],
  ['..a.', '.aaa', 'abb.', '.b..'],
  ['aa..', 'aaaa', '.bbb'],
];

const _bud = ['aa', 'bb'];

Art _bark(GardenSeason s) {
  final wood = _wood();
  final art = wood.paint(seed: 5, bark: false);
  _twist(art);
  _marks(art);
  if (s == GardenSeason.winter) {
    for (final (curve, _, _) in [..._limbs, ..._twigs]) {
      snowLine(art, wood, curve);
    }
    tidy(art);
    snowHeap(art, 33, 43, true);
    snowHeap(art, 27, 54);
    snowHeap(art, 39, 61);
    snowHeap(art, 11, 36);
    snowHeap(art, 53, 36);
    art
      ..sprite(18, 73, const ['.cccc.', 'cccccc', 'ssssss'],
          const {'c': Tone.cream, 's': Tone.stone4})
      ..sprite(40, 74, const ['.ccccc', 'ssssss'],
          const {'c': Tone.cream, 's': Tone.stone4});
  } else {
    _moss(art);
  }
  return art;
}

/// Hiç açmamış hâl.
Art _old(GardenSeason s) {
  final art = _bark(s);
  final winter = s == GardenSeason.winter;
  if (!winter) {
    for (final (i, (x, y)) in const [
      (1, 17), (9, 9), (28, 0), (55, 6), (59, 21), (21, 3), //
      (5, 39), (40, 8), (58, 40), (38, 29),
    ].indexed) {
      if (s == GardenSeason.autumn && i % 3 == 0) continue;
      art.sprite(x, y, _leafTufts[i % 3], const {
        'a': Tone.leaf3,
        'b': Tone.leaf2,
      });
    }
  }
  for (final (i, (x, y)) in const [
    (6, 19), (14, 10), (23, 8), (33, 3), (42, 9), (46, 2), //
    (56, 14), (50, 19), (60, 27), (13, 25), (2, 43), (27, 34),
  ].indexed) {
    if (winter && i.isOdd) continue;
    art.sprite(x, y, _bud, const {'a': Tone.roof2, 'b': Tone.roof1});
  }
  if (s == GardenSeason.autumn) {
    fallen(art, const [(13, 73), (50, 72), (21, 74)], Tone.leaf4, Tone.leaf3);
  }
  return art;
}

const _cloud = <Mass>[
  (30, 10, 12, 9),
  (15, 18, 11, 9),
  (48, 13, 12, 9),
  (8, 33, 8, 7),
  (56, 26, 8, 9),
  (32, 22, 14, 9),
  (19, 29, 11, 8),
  (47, 29, 10, 8),
  (11, 44, 6, 5),
  (55, 41, 8, 6),
  (33, 35, 8, 5),
];

/// Kışta yapraksız dallarda açan küçük tutamlar.
const _tufts = [
  ['..33...', '.3w332.', '33322221', '.32w221.', '..211...'],
  ['.33..', '3w32.', '33221', '.2w1.', '..1..'],
  ['...33.', '.33w32', '33w221', '221.1.'],
  ['.3w.', '3322', '.21.'],
  ['..33..', '.3w33.', '333222', '32w211', '.21.1.'],
];

/// Tutamların yeri (merkez) ve biçimi; dal uçlarında sık, içeride seyrek.
const _winterAt = <(int, int, int)>[
  (31, 5, 4), (36, 9, 3), (23, 8, 0), (29, 13, 3), (12, 12, 0), //
  (17, 19, 2), (9, 17, 1), (44, 5, 1), (40, 14, 4), (53, 10, 0),
  (48, 17, 3), (58, 18, 2), (61, 25, 1), (4, 24, 4), (10, 23, 3),
  (6, 32, 2), (15, 29, 1), (21, 27, 3), (4, 42, 1), (12, 43, 2),
  (52, 22, 0), (55, 33, 3), (62, 40, 1), (54, 41, 4), (45, 30, 2),
  (33, 22, 1), (39, 33, 3), (26, 17, 3), (46, 23, 1), (19, 37, 3),
  (27, 6, 1), (34, 13, 2), (20, 12, 4), (15, 9, 1), (42, 8, 0), //
  (50, 14, 3), (57, 23, 1), (8, 28, 0), (12, 20, 2), (20, 22, 4),
  (29, 21, 0), (38, 18, 4), (44, 23, 2), (49, 28, 4), (58, 37, 3),
  (15, 39, 2), (25, 33, 0), (42, 27, 1), (22, 15, 2), (55, 17, 0),
];

const _flower = ['.w.', 'wpw', '.w.'];

/// Açmış hâl.
Art _blooming(GardenSeason s) {
  final art = _bark(s);
  final winter = s == GardenSeason.winter;
  final crown = Art(_w, _h);
  if (winter) {
    for (final (i, (x, y, k)) in _winterAt.indexed) {
      final rows = _tufts[k];
      crown.sprite(x - rows.first.length ~/ 2, y - rows.length ~/ 2, rows, {
        '1': Tone.bloom1,
        '2': Tone.bloom2,
        '3': Tone.bloom3,
        'w': i.isEven ? Tone.cream : Tone.bloom3,
      });
    }
  } else {
    for (final (i, (cx, cy, rx, ry)) in _cloud.indexed) {
      leafMass(crown, cx, cy, rx, ry, 61 + i * 7, f: kBlossom);
    }
  }
  tidy(crown);
  if (!winter) {
    // Boşluklardan yaşlı dallar görünsün; hiçbiri ötekinin eşi değil.
    for (final (x, y, rows) in const [
      (20, 34, ['...oo..', '.oooooo', 'ooooooo', 'oooooo.', '.ooo...']),
      (41, 33, ['.ooo', 'oooo', 'ooooo', '.oooo', '..oo.']),
      (37, 19, ['.o.', 'ooo', 'oo.']),
      (12, 38, ['oooo.', 'ooooo', '.oo..']),
      (47, 36, ['oo', 'ooo', '.oo']),
    ]) {
      carve(crown, x, y, rows);
    }
  }
  for (final (x, y) in const [
    (26, 4), (10, 12), (44, 9), (4, 26), (27, 17), (14, 27), //
    (52, 25), (39, 27),
  ]) {
    if (winter || crown.at(x + 1, y + 1) == Tone.none) continue;
    crown.sprite(x, y, _flower, const {'w': Tone.cream, 'p': Tone.bloom1});
  }
  // Tacın altındaki dallar loş kalır.
  art.shade((x, y) =>
      art.at(x, y) != Tone.none &&
      crown.at(x, y) == Tone.none &&
      (crown.at(x, y - 1) != Tone.none || crown.at(x, y - 2) != Tone.none));
  art.blit(crown, 0, 0);
  if (winter) {
    for (final (i, (x, y, k)) in _winterAt.indexed) {
      if (i % 3 != 0) continue;
      snowHeap(art, x, y - _tufts[k].length ~/ 2 + 1);
    }
  }
  // Süzülen ve dibe dökülen taç yaprakları.
  for (final (x, y) in const [
    (51, 52),
    (13, 55),
    (55, 63),
    (7, 66),
    (45, 44)
  ]) {
    art.sprite(x, y, const [
      'aa',
      '.b'
    ], const {
      'a': Tone.bloom3,
      'b': Tone.bloom2,
    });
  }
  if (!winter) {
    fallen(art, const [(11, 73), (18, 72), (43, 72), (52, 74), (56, 71)],
        Tone.bloom3, Tone.bloom2);
    fallen(art, const [(24, 74), (39, 74)], Tone.bloom2, Tone.bloom1);
  }
  return art;
}

Piece kirazTree(int variant, GardenSeason s) => variant.isOdd
    ? Piece(_blooming(s), ax: 32)
    : Piece(_old(s), ax: 32, wild: true);
