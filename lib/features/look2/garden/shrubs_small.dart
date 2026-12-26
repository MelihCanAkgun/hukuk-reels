// Yerdekiler: mantar, balkabağı ve yaprak yığını.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'shrubs_kit.dart';

// ── Mantar ───────────────────────────────────────────────────────────────

const _capKey = {
  '4': Tone.cream,
  '3': Tone.roof3,
  '2': Tone.roof2,
  '1': Tone.roof1,
  'w': Tone.plaster3,
  'v': Tone.plaster1,
};

const _capBig = [
  '..333..',
  '.344322',
  '3344222',
  '3222441',
  '.vvvvv.',
  '..wwv..',
  '..wwv..',
];
const _capMid = ['.333.', '34421', '22211', '.vvv.', '.wv..'];
const _capTiny = ['.32.', '3221', '.wv.'];

Art mushroomsArt(int dir, GardenSeason s) {
  const w = 13, h = 9;
  final a = Art(w, h);
  final spots = switch (dir) {
    1 => const [(1, 1, _capMid), (5, 2, _capBig), (1, 6, _capTiny)],
    2 => const [(0, 4, _capMid), (5, 1, _capBig), (2, 1, _capTiny)],
    _ => const [(8, 3, _capMid), (2, 1, _capBig), (0, 6, _capTiny)],
  };
  for (final (x, y, rows) in spots) {
    a.sprite(x, y, rows, _capKey);
    if (s == GardenSeason.winter) {
      // Şapkanın üst iki sırası karla örtülür.
      for (var yy = y; yy < y + 2; yy++) {
        for (var xx = x; xx < x + rows.first.length; xx++) {
          if (a.at(xx, yy) == Tone.none) continue;
          final edge = a.at(xx + 1, yy) == Tone.none;
          a.dot(xx, yy, edge ? Tone.stone4 : Tone.cream);
        }
      }
    }
  }
  a.sprite(dir == 0 ? 7 : 9, h - 2, const ['.m.', 'mll'],
      const {'m': Tone.leaf3, 'l': Tone.leaf2});
  if (s == GardenSeason.winter) snowMound(a, 8, h - 1, 4, 2);
  return a;
}

// ── Balkabağı ────────────────────────────────────────────────────────────

const _pumpKey = {
  'y': Tone.gold1,
  'g': Tone.gold0,
  'r': Tone.wood3,
  'd': Tone.wood2,
  's': Tone.wood1,
  't': Tone.wood3,
};

/// Dilimli kabaklar: oluklar koyu, dilimlerin sol yüzü açık.
const _pumpBig = [
  '.....ts....',
  '.....ss....',
  '..ggrssgr..',
  '.yygryyrgg.',
  'yygrygggrgg',
  'yggrygggrgd',
  'yggrygggrdd',
  '.ggrggggdd.',
  '..ddrddrd..',
];
const _pumpSmall = [
  '...ts..',
  '..rsr..',
  '.yryyr.',
  'yrygrgg',
  'grggrgd',
  '.rggrd.',
  '..ddd..',
];

Art pumpkinsArt(int dir, GardenSeason s) {
  const w = 18, h = 11;
  final a = Art(w, h);
  final flip = dir != 0;
  final winter = s == GardenSeason.winter;
  int fx(int x, int width) => flip ? w - x - width : x;
  // Arkadaki yapraklar ve kıvrık sap.
  if (!winter) {
    for (final (rows, x, y, lift) in const [
      (kClumpC, 0, 2, 0),
      (kClumpD, 12, 3, 0),
      (kClumpD, 9, 1, -1),
    ]) {
      stampClump(a, fx(x, rows.first.length), y, rows, lift);
    }
  }
  final vine = winter ? Tone.wood1 : Tone.leaf1;
  a
    ..line(fx(8, 1), 3, fx(12, 1), 1, vine)
    ..line(fx(12, 1), 1, fx(14, 1), 3, vine);
  final big = dir == 1 ? 6 : 1, small = dir == 1 ? 0 : 11;
  a
    ..sprite(fx(big, 11), 2, _pumpBig, _pumpKey)
    ..sprite(fx(small, 7), 4, _pumpSmall, _pumpKey);
  if (winter) {
    for (final (x, y, width) in [
      (fx(big, 11) + 2, 5, 7),
      (fx(small, 7) + 1, 6, 5),
    ]) {
      snowCap(a, x, y, width);
    }
    snowMound(a, fx(3, 1) + .0, h - 1, 3.5, 2);
    snowMound(a, fx(15, 1) + .0, h - 1, 3, 2);
  }
  return a;
}

// ── Yaprak yığını ────────────────────────────────────────────────────────

/// Tek yaprağın üç bakışı: sivri ucu ve sapı belli.
const _leafShapes = [
  ['a..', 'aab', '.bb'],
  ['..a', 'aab', 'bb.'],
  ['.a.', 'aab', '.b.'],
  ['aaa.', '.abb'],
];

/// Yaprak renkleri: (açık, koyu).
const _leafTones = [
  (Tone.gold2, Tone.gold1),
  (Tone.gold1, Tone.gold0),
  (Tone.gold0, Tone.wood3),
  (Tone.roof2, Tone.roof1),
  (Tone.wood4, Tone.wood3),
];

/// (x, y, biçim, renk); alttakiler önce.
const _pileLeaves = [
  (2, 6, 3, 3), (6, 6, 1, 2), (10, 6, 0, 3), (13, 6, 3, 2), (4, 5, 0, 4), //
  (8, 5, 2, 3), (12, 5, 1, 4), (1, 5, 1, 1), (14, 4, 2, 1), (3, 3, 2, 2),
  (10, 3, 0, 2), (6, 3, 3, 1), (12, 3, 2, 3), (5, 2, 1, 4), (9, 1, 1, 1),
  (7, 0, 2, 0), (11, 2, 3, 4), (4, 4, 3, 0),
];

Art leafPileArt(int dir, GardenSeason s) {
  const w = 18, h = 9;
  final a = Art(w, h);
  final flip = dir != 0;
  a
    ..ellipse(9, 7, 6.5, 3, Tone.wood2)
    ..rect(4, h - 1, 10, 1, Tone.wood1);
  for (final (i, (x, y, shape, color)) in _pileLeaves.indexed) {
    final rows = _leafShapes[shape];
    // Kışın kar altından yalnız birkaç renk seçilir.
    final at = dir == 1 ? (color + 1) % 5 : color;
    final (lit, dim) = _leafTones[s == GardenSeason.winter ? 2 + at % 2 : at];
    final xx = flip ? w - x - rows.first.length : x;
    // Yandan bakınca yığının tepesi kayar.
    a.sprite(xx, y, rows, {'a': lit, 'b': dim}, flip: dir == 1 && i.isEven);
  }
  // Yığından ayrı düşmüş iki yaprak.
  a
    ..sprite(
        0, h - 2, const ['aa', '.b'], const {'a': Tone.gold1, 'b': Tone.gold0})
    ..sprite(
        w - 2, h - 1, const ['ab'], const {'a': Tone.roof2, 'b': Tone.roof1});
  if (s == GardenSeason.winter) {
    snowMound(a, 9, 4, 5.5, 4);
    snowCap(a, 2, 4, 3);
    snowCap(a, 13, 4, 3);
  }
  return a;
}
