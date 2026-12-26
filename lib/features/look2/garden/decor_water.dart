// Sulu süsler: taş kuş sulağı (5 seviye) ve yamalı şişme havuz. Suyun yeri
// burada tablodur; canlı katman (`decor_anim.dart`) aynı tablodan okur.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_kit.dart';

// ── Kuş sulağı (20×24) ──

const _bathKey = {
  '4': Tone.stone4,
  '3': Tone.stone3,
  '2': Tone.stone2,
  '1': Tone.stone1,
  'k': Tone.stone0,
  'h': Tone.water3,
  'w': Tone.water2,
  'W': Tone.water1,
  'm': Tone.leaf3,
  'M': Tone.leaf2,
};

/// [water] su yüzeyinin satırı (parçanın tepesinden), [x0]–[x1] genişliği;
/// [drip] üst çanaktan damlayan suyun satır aralığı (yoksa null).
typedef Bath = ({
  List<String> rows,
  int water,
  int x0,
  int x1,
  (int, int)? drip,
});

/// Damlaların indiği sütunlar.
const kBathDrips = [6, 13];

const _l1 = <String>[
  '......44444433......',
  '....44hhwwwwwW33....',
  '...43wwwwwwwwWW32...',
  '...43333333333221...',
  '....322222222211....',
  '.......221111.......',
  '........4321........',
  '.......44321........',
  '......4432221.......',
  '......3222211.......',
];

const _l2 = <String>[
  '.....4444444433.....',
  '...44hhwwwwwwwW33...',
  '..43wwwwwwwwwwWW32..',
  '..4433333333333221..',
  '...33333333333221...',
  '.....2222222111.....',
  '........4321........',
  '........4321........',
  '........4321........',
  '.......443221.......',
  '.....4444333222.....',
  '.....3222222211.....',
];

const _l3 = <String>[
  '.....4444444433.....',
  '...44hhwwwwwwwW33...',
  '..43wwwwwwwwwwWW32..',
  '.444333333333332221.',
  '..4333333333333321..',
  '...21212121212121...',
  '......22222111......',
  '.......443221.......',
  '.......434321.......',
  '.......434321.......',
  '.......434321.......',
  '.......434321.......',
  '......44332221......',
  '.....4443333222.....',
  '....444333322221....',
  '....322222222211....',
];

const _l4 = <String>[
  '.......444433.......',
  '......4hwwwwW3......',
  '......33333221......',
  '........4321........',
  '........4321........',
  '.....4444321433.....',
  '...44hhw4321wwwW33..',
  '..43wwww4321wwWW32..',
  '..4433333333333221..',
  '...33333333333221...',
  '.....2222222111.....',
  '.......443221.......',
  '........4321........',
  '........4321........',
  '.......443221.......',
  '.....4444333222.....',
  '.....3222222211.....',
];

const _l5 = <String>[
  '.......444433.......',
  '......4hwwwwW3......',
  '......33333221......',
  '........4321........',
  '........4321........',
  '.....4444321433.....',
  '...44hhw4321wwwW33..',
  '..43wwww4321wwWW32..',
  '..4433333333333221..',
  '...43343343343321...',
  '....2.32.32.32.1....',
  '.......443221.......',
  '.......434321.......',
  '.......434321.......',
  '......44333221......',
  '....443434343221....',
  '....322222222211....',
];

const _baths = <Bath>[
  (rows: _l1, water: 2, x0: 5, x1: 14, drip: null),
  (rows: _l2, water: 2, x0: 4, x1: 15, drip: null),
  (rows: _l3, water: 2, x0: 4, x1: 15, drip: null),
  (rows: _l4, water: 7, x0: 4, x1: 15, drip: (3, 6)),
  (rows: _l5, water: 7, x0: 4, x1: 15, drip: (3, 6)),
];

const kBathW = 20, kBathH = 24;

Bath bathOf(int level) => _baths[level.clamp(1, 5) - 1];

/// L5'in taş kuşu: önden ve yandan gagalı, arkadan sırtı.
const _birds = <int, List<String>>{
  0: ['.........44.', '.........43k', '......44433.', '.......3332.'],
  1: ['.........44.', '.........43k', '.....4443332', '.......332..'],
  2: ['.........44.', '.........33.', '.......4433.', '........32..'],
};

Piece birdBathPiece(int dir, int level, GardenSeason s) {
  final lv = level.clamp(1, 5);
  final b = bathOf(lv);
  final a = Art(kBathW, kBathH);
  final top = kBathH - b.rows.length;
  a.sprite(0, top, b.rows, _bathKey);
  if (lv == 5) a.sprite(0, top - 4, _birds[dir == 3 ? 1 : dir]!, _bathKey);
  // Yosun eski taşta çok, usta işinde az.
  final moss = switch (lv) {
    1 => const [(3, 3), (8, 8)],
    2 => const [(9, 9), (5, 11)],
    3 => const [(5, 14), (13, 3)],
    4 => const [(5, 16), (15, 8)],
    _ => const [(4, 16)],
  };
  for (final (x, y) in moss) {
    final xx = dir == 2 ? kBathW - 2 - x : x;
    a.sprite(xx, top + y - 1, const ['m.', 'MM'], _bathKey);
  }
  final wy = top + b.water;
  switch (s) {
    case GardenSeason.winter:
      calm(a, {
        Tone.water3: Tone.cream,
        Tone.water2: Tone.stone4,
        Tone.water1: Tone.water3,
      });
      patch(a, b.x0 - 1, wy - 2, const ['.WWW', 'WWw.']);
      patch(a, b.x1 - 3, wy - 2, const ['WWW.', '.WWW']);
      if (lv >= 4) patch(a, 7, top - (lv == 5 ? 4 : 1), const ['.WW', 'WWw']);
      drift(a, 3, kBathH - 1, '1221');
      drift(a, 13, kBathH - 1, '2321');
    case GardenSeason.autumn:
      leaf(a, 11, wy - 1, red: true);
      leaf(a, 2, kBathH - 2);
      leaf(a, 15, kBathH - 2, red: true);
    case GardenSeason.spring:
      a.rect(11, wy, 2, 1, Tone.bloom2);
      bloom(a, 2, kBathH - 3);
      bloom(a, 15, kBathH - 3, pink: true);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 10);
}

// ── Şişme havuz (30×16) ──

const kPoolW = 30, kPoolH = 16;

/// Ördeğin sol üst köşesi, yöne göre.
const kPoolDuck = <int, (int, int)>{0: (17, 6), 1: (12, 6), 2: (8, 6)};

const _duck = {
  'y': Tone.gold1,
  'Y': Tone.gold0,
  'o': Tone.roof3,
  'k': Tone.ink,
  'w': Tone.cream,
};

Piece kiddiePoolPiece(int dir, GardenSeason s) {
  final a = Art(kPoolW, kPoolH)
    // Alt halka, üst halka, ışık alan sırt, iç duvar, su.
    ..ellipse(15, 10, 14, 6, Tone.bloom0)
    ..ellipse(15, 9, 14, 5.6, Tone.bloom1)
    ..ellipse(14.4, 8, 12.8, 4.8, Tone.bloom2)
    ..ellipse(15, 8.2, 11, 3.8, Tone.bloom0)
    ..ellipse(15, 9, 10.4, 3.1, Tone.water2)
    ..ellipse(15, 8, 8, 1.4, Tone.water1)
    ..rect(7, 10, 4, 1, Tone.water3)
    ..rect(9, 11, 2, 1, Tone.water3)
    // Işık sırtın sol üstünde.
    ..rect(5, 5, 4, 1, Tone.bloom3)
    ..rect(3, 6, 2, 1, Tone.bloom3);
  // İki halkanın dikiş çizgisi.
  for (var x = 3; x < 28; x++) {
    final u = (x + .5 - 15) / 14;
    final y = (10 + 4 * (1 - u * u)).floor();
    if (a.at(x, y) == Tone.bloom1) a.dot(x, y, Tone.bloom0);
  }
  // Yamalar: biri bez, biri lastik.
  final px = dir == 2 ? 19 : (dir == 1 ? 6 : 5);
  a.sprite(px, 11, const [
    'wsww.',
    '.sssw',
    'wsssw'
  ], const {
    's': Tone.plaster2,
    'w': Tone.wood2,
  });
  a.sprite(dir == 2 ? 5 : 22, 6, const [
    '.ttt',
    'tttt'
  ], const {
    't': Tone.water3,
  });
  final (dx, dy) = kPoolDuck[dir == 3 ? 1 : dir]!;
  a.sprite(
      dx,
      dy,
      dir == 2
          ? const ['.yy..', 'oyy..', '.yyyy', '.yyyY', '..YY.']
          : const ['..yy.', '..kyo', 'yyyy.', 'yyyyY', '.YYY.'],
      _duck);
  switch (s) {
    case GardenSeason.winter:
      calm(a, {
        Tone.water3: Tone.cream,
        Tone.water2: Tone.stone4,
        Tone.water1: Tone.water3,
      });
      patch(a, 3, 4, const ['..WWWWW', 'WWWWww.', 'ww.....']);
      patch(a, 17, 2, const ['.WWWWW.', 'WWwwWWW']);
      drift(a, 0, 15, '12321');
      drift(a, 23, 15, '1221');
    case GardenSeason.autumn:
      leaf(a, 8, 7, red: true);
      leaf(a, 13, 10);
      leaf(a, 1, 14);
    case GardenSeason.spring:
      a
        ..rect(10, 8, 2, 1, Tone.bloom3)
        ..rect(20, 10, 2, 1, Tone.bloom3);
      bloom(a, 0, 13);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 15, tall: 4);
}
