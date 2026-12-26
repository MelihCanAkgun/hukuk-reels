// Huş (30 × 54): ince, eğri beyaz gövde, seyrek ve dökümlü açık yaprak.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'trees_broad.dart' show Mass;
import 'trees_kit.dart';

const int _w = 30, _h = 54;

typedef _Spine = List<(num, num, num)>;

/// Gövdeler (x, y, kalınlık), dipten tepeye.
const _stems0 = <_Spine>[
  [(16, 54, 4.5), (16, 46, 3.4), (14, 32, 3), (13.5, 20, 2.6), (16, 7, 1.6)],
];
const _stems1 = <_Spine>[
  [(14.5, 54, 4), (12, 40, 3), (9.5, 26, 2.4), (10, 12, 1.5)],
  [(17.5, 54, 3.6), (19, 42, 2.8), (21, 28, 2.2), (20, 16, 1.4)],
];

/// Salkımlar ve her birini gövdeye bağlayan dalın başlangıcı.
const _leaf0 = <(Mass, (int, int))>[
  ((15, 8, 5, 7), (15, 14)),
  ((21, 18, 5, 7), (14, 23)),
  ((8, 17, 5, 7), (14, 24)),
  ((16, 23, 4, 5), (13, 29)),
  ((22, 32, 4, 6), (14, 35)),
  ((8, 30, 5, 5), (14, 36)),
];
const _leaf1 = <(Mass, (int, int))>[
  ((10, 10, 5, 7), (10, 18)),
  ((21, 14, 5, 7), (20, 24)),
  ((6, 24, 4, 6), (10, 30)),
  ((15, 23, 4, 5), (10, 33)),
  ((24, 28, 4, 6), (21, 33)),
  ((20, 37, 4, 4), (19, 43)),
];

/// Kış dalı: gövdeden çıkış, yükseldiği yer, sarkan uç.
typedef _Weep = (int, int, int, int, int, int);

const _bare0 = <_Weep>[
  (16, 10, 14, 3, 11, 5),
  (16, 11, 19, 3, 23, 8),
  (14, 20, 7, 9, 3, 16),
  (14, 23, 22, 13, 26, 18),
  (14, 33, 8, 21, 3, 27),
  (14, 33, 21, 23, 25, 28),
  (14, 42, 10, 35, 7, 37),
];
const _bare1 = <_Weep>[
  (10, 14, 7, 5, 3, 10),
  (10, 14, 13, 7, 14, 11),
  (20, 18, 22, 8, 27, 13),
  (10, 27, 5, 17, 2, 25),
  (20, 30, 25, 21, 27, 29),
  (10, 33, 14, 24, 16, 30),
  (20, 24, 17, 16, 14, 18),
  (12, 41, 7, 34, 5, 38),
];

/// Salkımın altından sarkan ince uçlar.
const _strands = [
  ['ab', '.a', 'ab', 'b.'],
  ['a.', 'ab', '.b', 'ab'],
  ['.a', 'ab', 'b.', 'ab', '.b'],
  ['ab', 'b.', 'ab'],
];

Art _birch(int variant, int dir, GardenSeason s) {
  final v = variant.isOdd, seed = (v ? 57 : 19) + dir * 5;
  final mirror = dir == 2;
  num fx(num x) => mirror ? _w - x : x;
  final stems = v ? _stems1 : _stems0;
  final clumps = [
    for (final (i, ((cx, cy, rx, ry), (bx, by)))
        in (v ? _leaf1 : _leaf0).indexed)
      (
        (
          fx(cx + (dir == 1 ? const [1, -2, 2, -1, -2, 1][i] : 0)).toDouble(),
          cy + (dir == 1 ? const [0, 2, -1, 1, -2, -1][i] : 0),
          rx,
          ry,
        ),
        (fx(bx), by),
      )
  ];
  final winter = s == GardenSeason.winter;

  final branches = Wood(_w, _h);
  final curves = <Curve>[];
  final knees = <(int, int)>[];
  if (winter) {
    final bare = v ? _bare1 : _bare0;
    for (final (i, (x0, y0, x1, y1, x2, y2)) in bare.indexed) {
      final j = dir == 1 ? (i.isEven ? 1 : -1) : 0;
      final from = (fx(x0), y0),
          peak = (fx(x1), y1 + j),
          tip = (fx(x2), y2 - j);
      final side = tip.$1 > from.$1 ? 1 : -1;
      final rise = ((from.$1 + peak.$1) / 2, peak.$2 + 1);
      final hang = (tip.$1 - side, peak.$2 - 1);
      branches
        ..bough(from, rise, peak, 2, 1)
        ..bough(peak, hang, tip, 1, 1);
      curves.addAll([(from, rise, peak), if (i < 5) (peak, hang, tip)]);
      // Dirsekten sarkan kısa bir tutam, uçtan yukarı ince bir filiz.
      final at = ((from.$1 + peak.$1 * 2) / 3, (from.$2 + peak.$2 * 2) / 3);
      if (i.isOdd) {
        branches.bough(
            at, (at.$1 + side * 2, at.$2), (at.$1 + side * 2, at.$2 + 5), 1, 1);
      } else {
        branches.limb([
          (peak.$1, peak.$2, 1),
          (peak.$1 + side * 2, peak.$2 - 3, 1),
        ]);
      }
      if (i % 3 != 2) knees.add((peak.$1.round(), peak.$2.round()));
    }
  } else {
    for (final ((cx, cy, _, ry), from) in clumps) {
      final end = (cx, cy - ry * .25);
      branches.bough(from, ((from.$1 + cx) / 2, end.$2 - 4), end, 2, 1);
    }
  }
  final art = branches.paint(bark: false);
  // Yazın dal tacın içinde loşta kalır; kışın ince ve açık görünsün.
  if (!winter) {
    for (var y = 0; y < _h; y++) {
      for (var x = 0; x < _w; x++) {
        final t = art.at(x, y);
        if (t == Tone.wood3 || t == Tone.wood2) art.dot(x, y, t.darker());
      }
    }
  }

  final trunk = Wood(_w, _h);
  for (final stem in stems) {
    trunk.limb([for (final (x, y, w) in stem) (fx(x), y, w)]);
  }
  final base = v ? 16 : 16;
  trunk
    ..bough(
        (fx(base - 1), 50), (fx(base - 2), 53), (fx(base - 5), 53.5), 2.5, 1)
    ..bough(
        (fx(base + 1), 50), (fx(base + 2), 53), (fx(base + 5), 53.5), 2.5, 1);
  final bark = trunk.paint(bark: false);
  const white = {
    Tone.wood3: Tone.plaster3,
    Tone.wood2: Tone.stone4,
    Tone.wood1: Tone.stone2,
    Tone.wood0: Tone.stone1,
  };
  for (var y = 0; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      final t = white[bark.at(x, y)];
      if (t != null) bark.dot(x, y, t);
    }
  }
  // Kısa koyu çizikler: bir soldan, bir sağdan, düzensiz aralıkla.
  var side = 0;
  for (var y = 13; y < 48; y += 4 + (hash2(y, seed) * 3).floor(), side++) {
    for (var x = 0; x < _w; x++) {
      if (bark.at(x, y) == Tone.none) continue;
      var end = x;
      while (bark.at(end + 1, y) != Tone.none) {
        end++;
      }
      final from = side.isEven ? x : (end - 1).clamp(x, end);
      for (var i = from; i <= from + 1 && i <= end; i++) {
        bark.dot(i, y, Tone.stone0);
      }
      x = end;
    }
  }
  // Dipte kararmış kabuk.
  for (var y = _h - 4; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      final t = bark.at(x, y);
      if (t == Tone.none) continue;
      if (hash2(x ~/ 2, y ~/ 2, seed + 4) > .45) bark.dot(x, y, t.darker());
    }
  }
  art.blit(bark, 0, 0);
  if (winter) {
    for (final curve in curves) {
      snowLine(art, branches, curve);
    }
    // Dirseklerde küçük birikintiler.
    for (final (x, y) in knees) {
      art.sprite(x - 1, y - 2, const ['.c.', 'ccs'],
          const {'c': Tone.cream, 's': Tone.stone4});
    }
    tidy(art);
    return art;
  }

  final crown = Art(_w, _h);
  final autumn = s == GardenSeason.autumn;
  for (final (i, ((cx, cy, rx, ry), _)) in clumps.indexed) {
    final r = autumn ? rx - 1 : rx;
    leafMass(crown, cx, cy - 1, r, ry - 1, seed + i * 9,
        f: kPaleLeaves, cast: false);
    for (final (j, k) in const [-.72, -.2, .3, .74].indexed) {
      if (autumn && j == 2) continue;
      final shape = _strands[(i + j + seed) % _strands.length];
      final x = (cx + k * r - 1).round();
      final y =
          (cy + ry * (.42 - k.abs() * .34) + hash2(i, j, seed) * 2).round();
      final lit = k < .1;
      crown.sprite(x, y, shape, {
        'a': lit ? Tone.leaf3 : Tone.leaf2,
        'b': lit ? Tone.leaf2 : Tone.leaf1,
      });
    }
  }
  tidy(crown);
  art.blit(crown, 0, 0);
  if (autumn) {
    fallen(art, const [(5, 51), (21, 50)], Tone.leaf4, Tone.leaf3);
  }
  tidy(art);
  return art;
}

Piece birch(int variant, int dir, GardenSeason s) =>
    Piece(_birch(variant, dir, s), ax: 15, wild: true);
