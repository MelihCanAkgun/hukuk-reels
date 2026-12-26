// Yaprak döken geniş taçlı ağaçlar: ortak iskelet ve meşe.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'trees_kit.dart';

/// Yaprak kütlesi: merkez ve yarıçaplar, tuval koordinatında.
typedef Mass = (double, double, double, double);

/// Taç ve gövdenin mevsime göre birleşimi. [trunk] yalnız gövde ve kökü
/// çizer; her kütleye [fork] noktasından bir dal gider. [mirror] biçimi
/// aynalar, ışık yine sol üstten kalır. [dress] meyve, kovan gibi ekleri
/// yapraktan sonra koyar.
Art broadTree({
  required int w,
  required int h,
  required GardenSeason s,
  required int seed,
  required (num, num) fork,
  required List<Mass> masses,
  required void Function(Wood wood) trunk,
  Foliage foliage = kLeaves,
  bool mirror = false,
  bool bare = false,
  bool thinned = false,
  List<(int, int, List<String>)> holes = const [],
  double boughWidth = 4,
  void Function(Art art)? dress,
  List<(int, int)> heaps = const [],
}) {
  // Yan yönde kayan kütle kutunun kenarında düz kesilmesin.
  masses = [
    for (final (cx, cy, rx, ry) in masses)
      (cx.clamp(rx + 1.0, w - rx - 1.0), cy, rx, ry)
  ];
  final wood = Wood(w, h);
  trunk(wood);
  final winter = s == GardenSeason.winter;
  final curves = <Curve>[];
  for (final (i, (cx, cy, rx, ry)) in masses.indexed) {
    final end = (cx, cy + ry * .3);
    // Tepeye giden dal da kıvrılır; yoksa ağaç direkli şamdana döner.
    final wobble = (cx - fork.$1).abs() < 6 ? (i.isEven ? -5.0 : 4.0) : 0.0;
    final bend =
        (fork.$1 + (cx - fork.$1) * .2 + wobble, (fork.$2 + end.$2) / 2 - 1);
    // Dallar eş kalınlıkta olmaz.
    final thick = boughWidth * const [1.0, .72, .86, .66, .92, .76, .7][i % 7];
    wood.bough(fork, bend, end, math.max(2, thick), winter ? 2.2 : 2);
    curves.add((fork, bend, end));
    if (winter) {
      final turn = ((hash2(i, seed, 8) - .5) * 40).round();
      curves.addAll(twigs(wood, end, cx, cy, rx, ry, seed + i * 7, degrees: [
        for (final d in cx < fork.$1 - 5
            ? (i.isEven ? const [165, 220, 282] : const [190, 265])
            : cx > fork.$1 + 5
                ? (i.isEven ? const [258, 320, 375] : const [285, 355])
                : const [215, 268, 325])
          d + turn
      ]));
    }
  }
  final shaped = mirror ? _flip(wood) : wood;
  final art = shaped.paint(seed: seed);
  double fx(double x) => mirror ? w - x : x;
  if (winter || bare) {
    if (winter) {
      for (final ((ax, ay), (bx, by), (cx, cy)) in curves) {
        snowLine(
            art,
            shaped,
            mirror
                ? ((w - ax, ay), (w - bx, by), (w - cx, cy))
                : ((ax, ay), (bx, by), (cx, cy)));
      }
      for (final (x, y) in heaps) {
        snowHeap(art, mirror ? w - x : x, y);
      }
      // Çataldaki birikinti yalnız büyük ağaçta; incede kuşak gibi durur.
      if (w > 50) {
        snowHeap(art, fx(fork.$1 - 1.0).round(), fork.$2.round() - 2, true);
      }
    }
    tidy(art);
    dress?.call(art);
    return art;
  }
  final crown = Art(w, h);
  for (final (i, (cx, cy, rx, ry)) in masses.indexed) {
    leafMass(crown, fx(cx), cy, rx, ry, seed + i * 13, f: foliage);
  }
  tidy(crown);
  for (final (x, y, rows) in holes) {
    carve(crown, mirror ? w - x - rows.first.length : x, y, rows);
  }
  if (s == GardenSeason.autumn || thinned) {
    thin(crown, [for (final (cx, cy, rx, ry) in masses) (fx(cx), cy, rx, ry)],
        seed);
  }
  // Tacın hemen altı loştur.
  art.shade((x, y) {
    if (art.at(x, y) == Tone.none) return false;
    for (var up = 1; up <= (x.isEven ? 4 : 3); up++) {
      if (crown.at(x, y - up) != Tone.none) return true;
    }
    return false;
  });
  art.blit(crown, 0, 0);
  tidy(art);
  dress?.call(art);
  return art;
}

Wood _flip(Wood a) {
  final b = Wood(a.w, a.h);
  for (var y = 0; y < a.h; y++) {
    b.shape(0, y, [
      String.fromCharCodes(
          [for (var x = 0; x < a.w; x++) a.at(a.w - 1 - x, y) ? 0x23 : 0x2e])
    ]);
  }
  return b;
}

/// Yan yön: kütleleri yerinden oynatır, aynı ağacın başka yüzü olur.
List<Mass> turned(List<Mass> m, int dir) => dir != 1
    ? m
    : [
        for (final (i, (cx, cy, rx, ry)) in m.indexed)
          (
            cx + const [3.0, -2.0, 2.0, -2.0, -3.0, 2.0][i % 6],
            cy + const [1.0, -1.0, 2.0, 0.0, -2.0, -1.0][i % 6],
            rx + const [-1.0, 0.0, -1.0, -1.0, 1.0, 0.0][i % 6],
            ry,
          ),
      ];

// ── Meşe (56 × 62) ──

/// Sola yatık taç, sağda ayrı duran iki küçük kütle.
const _oak0 = <Mass>[
  (21, 11, 11, 9),
  (43, 20, 10, 8),
  (11, 25, 10, 9),
  (25, 23, 11, 9),
  (44, 36, 9, 6),
  (13, 37, 9, 5),
];

/// Geniş ve sağa yatık; gövde alçaktan çatallanır.
const _oak1 = <Mass>[
  (37, 11, 12, 9),
  (15, 19, 11, 9),
  (46, 29, 9, 8),
  (10, 35, 9, 6),
  (29, 26, 10, 8),
];

Piece oak(int variant, int dir, GardenSeason s) {
  final v = variant.isOdd;
  final art = broadTree(
    w: 56,
    h: 62,
    s: s,
    seed: (v ? 41 : 7) + dir * 3,
    fork: v ? (27, 49) : (28, 43),
    masses: turned(v ? _oak1 : _oak0, dir),
    mirror: dir == 2,
    boughWidth: v ? 3.5 : 4,
    holes: v
        ? const [
            (25, 13, ['.oo.', 'ooo.', '.oo.', '.o..']),
            (37, 22, ['.ooo.', 'ooooo', 'oooo.', '..o..']),
          ]
        : const [
            (32, 27, ['..oo.', '.oooo', 'ooooo', 'oooo.', '.oo..']),
            (31, 13, ['oo.', 'ooo', '.o.']),
          ],
    trunk: (w) {
      if (v) {
        w
          ..limb([(27, 62, 11), (27, 56, 8), (27, 50, 8)])
          ..limb([(25, 52, 5), (20, 44, 4.2), (16, 34, 3)])
          ..limb([(29, 52, 5.5), (34, 42, 4.5), (36, 26, 3)]);
      } else {
        w
          ..limb([(30, 62, 11), (29, 56, 8), (27.5, 50, 7.5), (28, 42, 7)])
          ..limb([(30, 49, 3), (35, 45, 2), (37, 42, 1.5)]);
      }
      final x = v ? 27 : 30;
      w
        ..bough((x - 1, 56), (x - 4, 60), (x - 8, 61.5), 4, 1.5)
        ..bough((x + 1, 56), (x + 4, 60), (x + 9, 61.5), 4, 1.5)
        ..limb([(x - 1, 58, 4), (x - 2, 61.5, 3)]);
    },
    dress: (a) {
      if (s == GardenSeason.autumn) {
        fallen(a, const [(14, 59), (37, 58), (20, 60)], Tone.leaf3, Tone.leaf2);
      }
    },
  );
  return Piece(art, ax: 28, wild: true);
}
