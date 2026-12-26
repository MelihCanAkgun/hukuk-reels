// Kır çiçeği öbeği (14x13; yanda 12x19). 0 papatya, 1 mavi, 2 sarı lale,
// 3 pembe.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'shrubs_kit.dart';

/// Ortak renk harfleri.
const kBlooms = {
  'w': Tone.cream,
  'v': Tone.plaster2,
  'o': Tone.gold1,
  'y': Tone.gold2,
  'g': Tone.gold0,
  'h': Tone.bloom3,
  'p': Tone.bloom2,
  'q': Tone.bloom1,
  'c': Tone.water3,
  'b': Tone.water2,
  'd': Tone.water1,
  's': Tone.leaf1,
  'l': Tone.leaf2,
  'm': Tone.leaf3,
  'n': Tone.leaf4,
};

/// Dört çiçek başı; sapın bağlandığı yer alt ortadır.
const kHeads = [
  ['.ww.', 'wwov', '.wv.'],
  ['c.b', 'cbd', '.d.'],
  ['y.y', 'yyg', 'oog'],
  ['.hp.', 'hppq', '.pq.'],
];

/// Küçük hâlleri (tarhta ve uzakta).
const kBuds = [
  ['.w.', 'wov', '.v.'],
  ['cb', 'bd'],
  ['yo', 'og'],
  ['hp', 'pq'],
];

/// Bir çiçek: başın sol üstü ve sapın dibi.
typedef _Stalk = (int, int, int);

const List<List<_Stalk>> _front = [
  [(2, 0, 5), (8, 2, 8), (0, 5, 4), (9, 6, 9)],
  [(4, 0, 6), (0, 3, 4), (9, 3, 8), (6, 6, 7)],
  [(3, 1, 5), (8, 0, 8), (0, 5, 4), (10, 5, 9)],
  [(1, 1, 4), (8, 1, 8), (4, 4, 6), (9, 6, 9)],
];

/// Dipteki yaprak tutamı.
const _tuft = [
  '.m..........m.',
  '.ml..m..l..ml.',
  '..ls.ml.lm.ls.',
  '.llsslsllssll.',
  '..sssssssssss.',
];

Art flowersArt(int v, int dir, GardenSeason s) =>
    dir == 1 ? _side(v, s) : _facing(v, dir == 2, s);

/// Sapı ve başı çizer. [keep] değilse (sonbahar) tohum kalır.
void _stalk(Art a, int head, int x, int y, int foot, int bottom, bool keep,
    List<String> rows) {
  final cx = x + (rows.first.length - 1) ~/ 2;
  bentLine(
      a, foot, bottom, cx, y + rows.length - 1, Tone.leaf1, foot > cx ? 1 : -1);
  if (keep) {
    a.sprite(x, y, rows, kBlooms);
  } else {
    a.sprite(cx, y + 1, const ['33', '22'],
        const {'3': Tone.wood3, '2': Tone.wood2});
  }
}

/// Kışlık kuru sap: ucu bükülmüş, birinde kar.
void _dry(Art a, int x, int y, int foot, int bottom, bool capped) {
  bentLine(a, foot, bottom, x, y + 2, Tone.wood2, foot > x ? 1 : -1);
  final lean = x < foot ? -1 : 1;
  a
    ..dot(x, y + 1, Tone.wood3)
    ..dot(x + lean, y + 1, Tone.wood3)
    ..dot(x + lean, y + 2, Tone.wood1);
  if (capped) snowCap(a, x - 1 + (lean > 0 ? 0 : -1), y, 3);
}

Art _facing(int v, bool back, GardenSeason s) {
  const w = 14, h = 13;
  final a = Art(w, h);
  final list = [
    for (final (x, y, foot) in _front[v])
      back ? (w - x - kHeads[v].first.length, y, w - 1 - foot) : (x, y, foot),
  ];
  if (s == GardenSeason.winter) {
    for (final (i, (x, y, foot)) in list.indexed) {
      _dry(a, x + 1, y + 1, foot, h - 2, i == 0 || i == 3);
    }
    snowMound(a, 5, h - 1, 4, 3);
    snowMound(a, 10, h - 1, 3, 2);
    a
      ..line(4, 11, 2, 8, Tone.wood2)
      ..line(8, 11, 11, 8, Tone.wood2)
      ..line(6, 11, 7, 7, Tone.wood1);
    return a;
  }
  for (final (i, (x, y, foot)) in list.indexed) {
    _stalk(a, v, x, y, foot, h - 2, s != GardenSeason.autumn || i.isEven,
        kHeads[v]);
  }
  a.sprite(0, h - 5, _tuft, kBlooms);
  return a;
}

/// Yandan: öbek derinliğe uzanır; arkadaki yukarıda, öndeki aşağıda.
Art _side(int v, GardenSeason s) {
  const w = 12, h = 19;
  final a = Art(w, h);
  const spots = [(5, 0, 6), (1, 4, 5), (7, 7, 7), (2, 10, 5)];
  for (final (i, (x, y, foot)) in spots.indexed) {
    final bottom = y + 8;
    final hx = x.clamp(0, w - kHeads[v].first.length);
    if (s == GardenSeason.winter) {
      _dry(a, hx + 1, y + 2, foot, bottom, i.isEven);
      snowMound(a, foot + .5, bottom + (i == 3 ? 0 : 1), i.isEven ? 3 : 2.5, 2);
      a.line(foot, bottom, foot + (i.isEven ? 3 : -3), bottom - 3, Tone.wood1);
      continue;
    }
    _stalk(a, v, hx, y, foot, bottom - 1, s != GardenSeason.autumn || i.isOdd,
        kHeads[v]);
    a.sprite(
        foot - 3,
        bottom - 2,
        const [
          'll...ll',
          '.llsll.',
          '.sssss.',
        ],
        kBlooms);
  }
  return a;
}
