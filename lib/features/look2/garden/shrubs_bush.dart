// Çalı (22x16). Dört silüet: 0 yuvarlak, 1 iki tepeli pembe çiçekli,
// 2 dik ve böğürtlenli, 3 yayvan açık yeşil.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'shrubs_kit.dart';

const _w = 22, _h = 16;

const List<List<Clump>> _shapes = [
  [
    (kClumpB, 11, 2, -1),
    (kClumpA, 3, 1, 0),
    (kClumpC, 0, 6, 0),
    (kClumpB, 13, 6, 0),
    (kClumpA, 5, 6, 0),
    (kClumpC, 1, 10, -1),
    (kClumpB, 12, 9, -1),
    (kClumpC, 7, 11, -1),
  ],
  [
    (kClumpB, 2, 3, 0),
    (kClumpA, 10, 0, 0),
    (kClumpC, 0, 7, 0),
    (kClumpB, 13, 6, -1),
    (kClumpA, 3, 7, 0),
    (kClumpC, 2, 11, -1),
    (kClumpB, 12, 9, 0),
    (kClumpC, 8, 11, -1),
  ],
  [
    (kClumpC, 7, 0, 0),
    (kClumpB, 3, 3, 0),
    (kClumpB, 11, 2, -1),
    (kClumpB, 1, 7, -1),
    (kClumpA, 7, 5, -1),
    (kClumpB, 13, 8, -1),
    (kClumpB, 4, 9, 0),
    (kClumpC, 9, 11, -1),
  ],
  [
    (kClumpC, 12, 5, 0),
    (kClumpB, 4, 6, 1),
    (kClumpC, 0, 9, 1),
    (kClumpB, 13, 8, 0),
    (kClumpA, 6, 8, 1),
    (kClumpC, 1, 11, 0),
    (kClumpC, 14, 11, 0),
    (kClumpD, 11, 12, 0),
  ],
];

/// Dolgu: kümelerin arasında istenmeyen delik kalmasın (cx, cy, rx, ry).
const _cores = [
  (11.0, 10.0, 8.5, 5.0),
  (11.0, 10.5, 9.0, 4.5),
  (11.0, 9.5, 7.5, 5.5),
  (11.0, 12.0, 9.5, 3.5),
];

/// Yaz çiçekleri ve meyveleri: ışık alan yanda toplanır.
const _blooms = [
  <(int, int)>[],
  [(4, 4), (13, 2), (8, 8), (15, 8), (2, 9)],
  [(4, 5), (12, 8), (6, 10)],
  <(int, int)>[],
];

Art bushArt(int v, int dir, GardenSeason s) {
  if (s == GardenSeason.winter) return _winter(v, dir);
  final a = Art(_w, _h);
  final (cx, cy, rx, ry) = _cores[v];
  a.ellipse(cx, cy, rx, ry, Tone.leaf1);
  var clumps = _shapes[v];
  if (dir == 2) clumps = flipClumps(clumps, _w);
  if (dir == 1) {
    clumps = [
      for (final (i, c) in clumps.indexed)
        if (i < 2) flipClumps([c], _w).first else c,
    ];
  }
  stampClumps(a, clumps);
  // Dik çalının tepesinden taşan iki sürgün.
  if (v == 2) {
    a
      ..sprite(3, 1, const ['33..', '.33.', '..22'], _leafKey)
      ..sprite(15, 0, const ['..3', '.33', '22.', '2..'], _leafKey);
  }
  // Dibi yere oturur.
  final (from, to) = const [(4, 17), (4, 17), (6, 15), (2, 19)][v];
  a.rect(from, _h - 1, to - from + 1, 1, Tone.leaf0);
  rimShade(a);

  final blooms = [
    for (final (x, y) in _blooms[v]) (dir == 0 ? x : _w - 3 - x, y),
  ];
  final sparse = s == GardenSeason.autumn;
  for (final (i, (x, y)) in blooms.indexed) {
    if (sparse && i.isOdd) continue;
    if (v == 1) {
      a.sprite(x, y, const [
        '.hh',
        'hop',
        '.pq',
      ], const {
        'h': Tone.bloom3,
        'o': Tone.gold2,
        'p': Tone.bloom2,
        'q': Tone.bloom1,
      });
    } else {
      // Üçlü salkım: iki tane üstte, biri altta.
      a.sprite(x, y, const [
        '43.32',
        '32.22',
        '.43..',
        '.32..',
      ], const {
        '4': Tone.roof4,
        '3': Tone.roof3,
        '2': Tone.roof2,
      });
    }
  }
  if (s == GardenSeason.spring && (v == 0 || v == 3)) {
    for (final (x, y)
        in v == 0 ? const [(5, 4), (12, 8)] : const [(6, 8), (14, 10)]) {
      a.sprite(
          x, y, const ['.w', 'wo'], const {'w': Tone.cream, 'o': Tone.gold1});
    }
  }
  if (s == GardenSeason.autumn) {
    // Taç seyrelir: bir boşluktan dal görünür, dibinde düşmüş yapraklar.
    final x = dir == 0 ? 13 : 7;
    a
      ..line(x, 12, x + 2, 9, Tone.wood2)
      ..line(x + 1, 11, x, 9, Tone.wood2)
      ..sprite(0, _h - 2, const ['33.', '.22'], _leafKey)
      ..sprite(_w - 3, _h - 1, const ['443'], _leafKey);
  }
  return a;
}

const _leafKey = {
  '1': Tone.leaf1,
  '2': Tone.leaf2,
  '3': Tone.leaf3,
  '4': Tone.leaf4,
};

/// Kışlık dal uçları; her çalının silüeti dallarından belli olur.
const _tips = [
  [(2, 8), (4, 4), (8, 2), (12, 3), (16, 4), (19, 8)],
  [(1, 9), (4, 4), (7, 7), (12, 1), (15, 2), (19, 7)],
  [(4, 6), (6, 1), (10, 3), (13, 0), (17, 3), (18, 9)],
  [(0, 11), (3, 7), (8, 7), (13, 6), (18, 8), (21, 11)],
];

/// Dalların arasına takılmış kar topakları.
const _lumps = [
  [(6.0, 13, 3.5, 4), (15.0, 14, 4.0, 3), (11.0, 9, 2.5, 3)],
  [(5.0, 12, 3.5, 4), (15.0, 11, 4.0, 4), (11.0, 14, 3.5, 3)],
  [(8.0, 14, 4.0, 3), (13.0, 9, 3.0, 4), (7.0, 8, 2.0, 2)],
  [(5.0, 13, 4.0, 3), (15.0, 13, 4.5, 3), (10.0, 14, 3.0, 2)],
];

Art _winter(int v, int dir) {
  final a = Art(_w, _h);
  int fx(int x) => dir == 0 ? x : _w - 1 - x;
  final tips = [for (final (x, y) in _tips[v]) (fx(x), y)];
  const foot = 11;
  // Dipte sık ve koyu dal yumağı.
  final (lo, hi) = const [(5, 16), (4, 17), (6, 15), (2, 19)][v];
  for (var x = lo; x <= hi; x += 2) {
    a
      ..line(foot + (x - foot) ~/ 3, 14, x, 11 + (x % 3), Tone.wood0)
      ..line(x, 11 + (x % 3), x + (x < foot ? -1 : 1), 9 + (x % 4), Tone.wood1);
  }
  a.rect(lo + 2, _h - 1, hi - lo - 3, 1, Tone.wood0);
  // Arka dallar ve çatalları.
  for (final (i, (x, y)) in tips.indexed) {
    final bend = x < foot ? -1 : 1;
    bentLine(a, foot + (x < foot ? -1 : 0), 14, x, y, Tone.wood1, bend);
    final side = x < foot ? x + 3 : x - 3;
    a.line(side, y + 5, side + (i.isEven ? -1 : 1), y + 2, Tone.wood1);
  }
  for (final (x, bottom, half, high) in _lumps[v]) {
    snowMound(a, dir == 0 ? x : _w - x, bottom, half, high);
  }
  // Öndeki dallar karın önünden geçer.
  for (final (i, (x, y)) in tips.indexed) {
    if (i != 1 && i != 4) continue;
    bentLine(a, foot, 15, x + (x < foot ? 1 : -1), y + 3, Tone.wood2,
        x < foot ? -1 : 1);
  }
  a
    ..line(fx(8), 15, fx(3), 11, Tone.wood2)
    ..line(fx(13), 15, fx(17), 10, Tone.wood1);
  for (final i in const [0, 2, 3, 5]) {
    final (x, y) = tips[i];
    snowCap(a, x - 1, y, i == 3 ? 3 : 2);
  }
  return a;
}
