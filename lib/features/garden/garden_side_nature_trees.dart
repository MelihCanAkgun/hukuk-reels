// Ağaçların yan ve arka görünümleri: meşe, huş, kiraz, çamlar, meyve ağacı,
// kovanlı ağaç.
//
// Taç ön çizimin kümelerinden döndürülür: her kümeye bir derinlik verilir
// (turnCrown), yanda derinlik ene geçer. Böylece dört yön aynı ağacın dört
// yüzüdür. Gövde, dal düzeni, budak ve çiçek yerleri yöne özeldir.

import 'dart:math';
import 'dart:ui';

import 'garden_decor_nature.dart';
import 'garden_extras.dart';
import 'garden_props.dart' show kBigTreeCx, kPineTiers;
import 'garden_px.dart';
import 'garden_side_nature_kit.dart';
import 'garden_time.dart';

// ── Meşe (44×52) ──

void paintOakTurned(GPx px, int v, int dir, GardenTime t) {
  final side = dir == 1;
  const b = kOakBark;
  // Kökler: yanda öne (sağa) uzanan kalın kök, arkada üç eşit kök.
  for (final (x, y, w, c) in side
      ? [
          (15, 48, 14, b.$3),
          (13, 49, 20, b.$3),
          (13, 49, 3, b.$2),
          (17, 47, 3, b.$1),
          (27, 48, 4, b.$4),
          (30, 49, 4, b.$5),
          (21, 48, 1, b.$5)
        ]
      : [
          (13, 48, 17, b.$3),
          (12, 49, 19, b.$3),
          (12, 49, 5, b.$2),
          (15, 47, 2, b.$1),
          (26, 48, 4, b.$4),
          (28, 49, 3, b.$5),
          (17, 48, 1, b.$5),
          (23, 49, 1, b.$5)
        ]) {
    px.r(x, y, w, 2, c);
  }
  final sway = switch ((side, v)) {
    (true, 0) => 1.6,
    (true, _) => -1.2,
    (false, 0) => -.8,
    _ => 1.8,
  };
  final knots = switch ((side, v)) {
    (true, 0) => const [(23, 37)],
    (true, _) => const [(19, 42), (22, 34)],
    (false, 0) => const [(19, 41)],
    _ => const [(23, 36)],
  };
  trunk(
      px,
      27,
      48,
      (y) => 22 + sin((48 - y) / 21 * pi * .8) * sway,
      (y) => y >= 45 ? 4.2 + (y - 45) * .8 : 3.4 + (y < 32 ? (32 - y) * .4 : 0),
      b,
      knots: knots);

  final boughs = <Limb>[
    ...switch ((side, v)) {
      (true, 0) => const [
          (21, 32, 9, 24), (24, 30, 36, 26), (22, 28, 13, 14), //
          (23, 28, 30, 15), (22, 27, 22, 12),
        ],
      (true, _) => const [
          (21, 31, 8, 27), (23, 32, 35, 23), (22, 28, 15, 12), //
          (23, 28, 33, 13), (22, 27, 24, 10),
        ],
      (false, 0) => const [
          (21, 31, 8, 26), (24, 32, 35, 24), (21, 28, 10, 16), //
          (23, 28, 31, 13), (22, 27, 20, 11),
        ],
      _ => const [
          (21, 30, 10, 22), (24, 33, 37, 27), (22, 28, 13, 11), //
          (23, 28, 34, 17), (22, 27, 21, 10),
        ],
    }
  ];
  limbs(
      px,
      t.winter || t.season == GardenSeason.autumn
          ? boughs
          : boughs.sublist(0, 2),
      b,
      snow: t.winter);

  if (t.winter) {
    px.r(19, 26, 6, 1, kWhite);
    px.r(20, 27, 5, 1, kSnowSh);
    px.r(side ? 14 : 12, 48, 5, 1, kWhite);
    px.r(side ? 28 : 25, 48, 5, 1, kSnowSh);
  } else {
    // Kümelerin derinliği: öndekiler artı.
    const depth = [
      [4.0, 9.0, -9.0, -6.0, 5.0, 12.0, -13.0, -8.0, 8.0, 2.0, 11.0],
      [7.0, -10.0, 3.0, -5.0, 12.0, -13.0, 6.0, 9.0, -7.0, 8.0, -2.0],
    ];
    final ramp = natureTreeRamp('oak', t.season);
    natureCanopy(
        px,
        [
          // Ortadaki aralığı dolduran arka küme.
          const NatureClump(22, 17, 9, 8, tier: 0),
          ...turnCrown(natureCrown('oak', v), depth[v], cx: 22, dir: dir, w: 44)
        ],
        ramp,
        seed: 137 + v * 37 + dir * 53 + t.season.index * 13,
        scallop: .14);
    // Tacın altından görünen çatal.
    px.r(side ? 21 : 20, 29, 4, 4, b.$5);
    px.r(side ? 22 : 21, 30, 2, 3, b.$4);
    final (lx, ly, _, _) = boughs[0];
    px.line(lx.toInt(), ly.toInt(), side ? 16 : 14, 28, b.$5);
    px.line(24, 31, side ? 30 : 29, side ? 27 : 28, b.$5);
    if (t.season == GardenSeason.spring) {
      for (final (x, y) in side
          ? const [(12, 9), (22, 5), (8, 17), (29, 9), (18, 14)]
          : const [(14, 6), (9, 12), (24, 4), (20, 11), (6, 20)]) {
        if (px.c.pixel(x, y).a > 0 && px.c.pixel(x + 1, y).a > 0) {
          px.r(x, y, 2, 1, ramp.hi);
        }
      }
    } else if (t.season == GardenSeason.autumn) {
      for (final (i, (x, y)) in (side
              ? const [(9, 50), (34, 49), (11, 49)]
              : const [(10, 49), (32, 50), (34, 49)])
          .indexed) {
        px.r(x, y, 2, 1, [ramp.mid, ramp.light, ramp.dark][i]);
      }
    }
  }
  px.outline(kInk);
  if (t.winter) limbTwigs(px, boughs, 22, b.$4, len: 8);
}

// ── Huş (26×48) ──

void paintBirchTurned(GPx px, int v, int dir, GardenTime t) {
  final side = dir == 1;
  const mark = Color(0xFF342B28), sh = Color(0xFFB5B0A4);
  const md = Color(0xFFDDD8CC), lt = Color(0xFFF4F1E8);
  const Bark b = (lt, lt, md, sh, sh);
  px.r(side ? 11 : 9, 45, 6, 2, kOakBark.$4);
  px.r(11, 44, 4, 2, sh);
  px.p(side ? 17 : 8, 46, kOakBark.$4);

  void stem(double x0, double x1, int bot, int top, int w, int k) {
    for (var y = top; y <= bot; y++) {
      final f = (bot - y) / max(1, bot - top);
      final ww = y >= 43 ? w + 1 : w;
      final x = (x0 + (x1 - x0) * f + sin(f * pi) * (side ? .9 : -.7) - ww / 2)
          .round();
      px.r(x, y, ww, 1, md);
      px.p(x, y, lt);
      px.p(x + ww - 1, y, sh);
      // Kabuk çizgileri: öbür yüzde başka yerde.
      if ((y * 3 + k) % 7 == 0) px.r(x + (y.isOdd ? 1 : 0), y, 1, 1, mark);
      if ((y + k) % 9 == 0) px.r(x, y, ww - 1, 1, mark);
    }
  }

  if (v == 0) {
    stem(13, side ? 14.2 : 12.4, 45, 24, 3, side ? 2 : 5);
  } else if (side) {
    // Çift gövde yandan üst üste biner, arkadaki incecik görünür.
    stem(14, 15.6, 41, 22, 2, 4);
    stem(13, 11.6, 45, 23, 3, 1);
  } else {
    stem(13, 13, 45, 39, 3, 3);
    stem(12.4, 9.4, 40, 21, 2, 0);
    stem(13.8, 18.0, 40, 24, 2, 5);
  }

  final boughs = switch ((side, v)) {
    (true, 0) => const [
        (13.0, 29.0, 6.0, 21.0),
        (14.0, 26.0, 20.0, 19.0),
        (14.0, 24.0, 10.0, 12.0),
        (14.0, 23.0, 17.0, 10.0)
      ],
    (true, _) => const [
        (12.0, 27.0, 5.0, 20.0),
        (16.0, 24.0, 21.0, 17.0),
        (12.0, 24.0, 9.0, 11.0),
        (15.0, 23.0, 16.0, 9.0)
      ],
    (false, 0) => const [
        (12.0, 27.0, 5.0, 18.0),
        (13.0, 29.0, 20.0, 22.0),
        (12.0, 24.0, 8.0, 10.0),
        (13.0, 23.0, 15.0, 10.0)
      ],
    _ => const [
        (9.0, 24.0, 4.0, 15.0),
        (18.0, 25.0, 22.0, 18.0),
        (9.0, 21.0, 10.0, 9.0),
        (18.0, 24.0, 15.0, 13.0)
      ],
  };
  if (t.winter) {
    limbs(px, boughs, b, snow: true, thick: 0);
    px.r(side ? 14 : 8, 45, 3, 1, kWhite);
    px.r(side ? 9 : 14, 45, 3, 1, kSnowSh);
    px.r(12, 23, 3, 1, kWhite);
  } else {
    const depth = [
      [3.0, -4.0, 5.0, -5.5, 5.0, 1.0, 4.5, -4.0, -1.0],
      [-4.0, 4.0, 5.0, -5.0, -4.5, 5.0, -3.0, 1.5],
    ];
    final ramp = natureTreeRamp('birch', t.season);
    natureCanopy(
        px,
        [
          const NatureClump(12.5, 16, 5.5, 7, tier: 0),
          ...turnCrown(natureCrown('birch', v), depth[v],
              cx: 13, dir: dir, w: 26)
        ],
        ramp,
        seed: 239 + v * 29 + dir * 47 + t.season.index * 17,
        scallop: .16,
        airy: true);
    // Taç aralığından görünen ak gövde.
    final (wx, wy) = switch ((side, v)) {
      (true, 0) => (14, 15),
      (true, _) => (11, 16),
      (false, 0) => (11, 21),
      _ => (9, 20),
    };
    px.r(wx - 1, wy - 1, 4, 1, ramp.deep);
    px.r(wx, wy, 2, 3, md);
    px.p(wx, wy, lt);
    px.p(wx + 1, wy + 1, mark);
    if (t.season == GardenSeason.spring) {
      for (final (x, y) in side
          ? const [(5, 24), (20, 22), (15, 27)]
          : const [(8, 26), (21, 24), (17, 13)]) {
        px.p(x, y, kGoldLt);
        px.p(x, y + 1, ramp.light);
      }
    } else if (t.season == GardenSeason.autumn) {
      px.r(side ? 18 : 5, 45, 2, 1, ramp.light);
      px.p(side ? 7 : 19, 46, ramp.mid);
    }
  }
  px.outline(kInk);
  if (t.winter) limbTwigs(px, boughs, 13, mark, len: 5);
}

// ── Kiraz (38×44) ──

void paintCherryTurned(GPx px, int dir, GardenTime t) {
  final side = dir == 1;
  const b = kCherryBark;
  px.r(side ? 15 : 13, 41, 10, 2, b.$3);
  px.r(side ? 15 : 13, 41, 3, 2, b.$2);
  px.r(side ? 23 : 20, 41, 3, 2, b.$4);
  px.p(side ? 26 : 12, 42, side ? b.$5 : b.$2);
  px.p(side ? 19 : 17, 42, b.$5);
  trunk(
      px,
      24,
      41,
      (y) =>
          19 + sin((41 - y) / 17 * pi) * (side ? 1.4 : -.9) + (side ? .3 : 0),
      (y) => y >= 39 ? 2.4 : 1.8,
      b);
  // Kirazın yatay kabuk halkaları.
  for (final y in side ? const [28, 32, 37] : const [30, 34, 38]) {
    px.r(side ? 19 : 17, y, 2, 1, b.$5);
  }
  final boughs = side
      ? const [
          (18.0, 28.0, 7.0, 24.0), (21.0, 26.0, 31.0, 23.0),
          (19.0, 25.0, 10.0, 14.0), //
          (20.0, 25.0, 27.0, 13.0), (20.0, 24.0, 19.0, 11.0),
        ]
      : const [
          (17.0, 27.0, 6.0, 21.0), (19.0, 28.0, 32.0, 24.0),
          (18.0, 25.0, 12.0, 11.0), //
          (19.0, 25.0, 31.0, 15.0), (18.0, 24.0, 21.0, 11.0),
        ];
  limbs(px, t.winter ? boughs : boughs.sublist(0, 2), b,
      snow: t.winter, thick: 3);
  if (t.winter) {
    px.r(17, 23, 5, 1, kWhite);
    px.r(17, 24, 5, 1, kSnowSh);
    px.r(side ? 14 : 13, 41, 4, 1, kWhite);
    px.r(side ? 22 : 20, 41, 4, 1, kSnowSh);
  } else {
    const depth = [
      5.0,
      -8.0,
      9.0,
      -9.0,
      8.0,
      11.0,
      -10.0,
      7.0,
      -7.0,
      0.0,
      10.0
    ];
    final ramp = natureTreeRamp('cherry', t.season);
    natureCanopy(
        px,
        [
          const NatureClump(19, 16, 8, 8, tier: 1),
          ...turnCrown(natureCrown('cherry', 0), depth, cx: 19, dir: dir, w: 38)
        ],
        ramp,
        seed: 349 + dir * 61 + t.season.index * 23,
        scallop: .14);
    px.r(side ? 19 : 17, 25, 3, 2, b.$5);
    px.line(18, 26, side ? 14 : 12, side ? 25 : 23, b.$5);
    px.line(21, 26, side ? 25 : 26, side ? 24 : 25, b.$5);
    bool on(int x, int y, int w, int h) =>
        px.c.pixel(x, y).a > 0 && px.c.pixel(x + w - 1, y + h - 1).a > 0;
    switch (t.season) {
      case GardenSeason.spring:
        for (final (x, y) in side
            ? const [
                (8, 13),
                (14, 7),
                (21, 5),
                (27, 10),
                (11, 19),
                (19, 14),
                (25, 19),
                (31, 16)
              ]
            : const [
                (6, 14),
                (12, 8),
                (19, 9),
                (28, 8),
                (15, 18),
                (23, 13),
                (32, 15),
                (9, 21)
              ]) {
          if (!on(x, y, 2, 1)) continue;
          px.p(x, y, kWhite);
          px.p(x + 1, y, const Color(0xFFEA72A4));
        }
        px.r(side ? 8 : 26, 42, 2, 1, ramp.mid);
        px.p(side ? 11 : 10, 41, ramp.light);
        px.p(side ? 28 : 29, 41, ramp.light);
      case GardenSeason.summer:
        for (final (x, y) in side
            ? const [(7, 16), (12, 10), (20, 7), (18, 17), (26, 13), (28, 20)]
            : const [
                (6, 18),
                (11, 12),
                (19, 11),
                (26, 8),
                (16, 20),
                (29, 15)
              ]) {
          if (!on(x, y - 1, 4, 3)) continue;
          px.p(x + 2, y - 1, ramp.hi);
          px.r(x, y, 4, 2, ramp.deep);
          natureDots(px, x, y, kRedLt, kRed, kRedDp);
          px.p(x + 2, y, kRed);
          px.p(x + 3, y + 1, kRedDp);
        }
      default:
        px.r(side ? 27 : 8, 41, 2, 1, ramp.mid);
        px.p(side ? 10 : 28, 42, ramp.light);
        px.r(side ? 11 : 26, 41, 2, 1, ramp.dark);
    }
  }
  px.outline(kInk);
  if (t.winter) limbTwigs(px, boughs, 19, b.$4);
}

// ── Küçük çam (20×34) ──

void paintSmallPineTurned(GPx px, int v, int dir, GardenTime t) {
  final side = dir == 1;
  final ramp = natureTreeRamp('pine', t.season);
  final (_, lt, md, _, dp) = kOakBark;
  final top0 = v == 0 ? 27 : 26;
  px.r(8, top0, 4, 33 - top0, md);
  px.r(8, top0, 1, 33 - top0, lt);
  px.r(11, top0, 1, 33 - top0, dp);
  px.p(side ? 9 : 10, 31, dp);
  px.p(side ? 13 : 6, 32, side ? dp : lt);
  px.p(side ? 12 : 7, 32, md);

  // Katlar: üst, alt, sol ve sağ yarı en. Dallar yöne göre uzar kısalır.
  final tiers = switch ((side, v)) {
    (true, 0) => const [
        (2, 8, 3, 4),
        (6, 15, 6, 5),
        (13, 21, 6, 8),
        (18, 28, 9, 8)
      ],
    (true, _) => const [
        (1, 7, 2, 3),
        (6, 12, 4, 3),
        (10, 18, 4, 5),
        (15, 22, 6, 5),
        (20, 27, 6, 7)
      ],
    (false, 0) => const [
        (2, 9, 4, 3),
        (8, 15, 5, 6),
        (12, 21, 8, 7),
        (19, 28, 8, 9)
      ],
    _ => const [
        (1, 7, 3, 2),
        (5, 11, 3, 4),
        (9, 17, 5, 4),
        (15, 21, 5, 6),
        (19, 27, 7, 6)
      ],
  };
  const cx = 10;
  for (var i = tiers.length - 1; i >= 0; i--) {
    final (top, bot, l, r) = tiers[i];
    if (i < tiers.length - 1) {
      px.r(cx - l + 1, bot + 1, l + r - 1, 1, ramp.deep);
    }
    for (var y = top; y <= bot; y++) {
      final f = (y - top) / (bot - top);
      // Yanda sağ etek bir satır yukarıda biter (dal öne kalkar).
      final x0 = cx - (.6 + (l - .6) * f).round();
      final x1 = cx + (.6 + (r - .6) * (side ? min(1, f * 1.15) : f)).round();
      for (var x = x0; x <= x1; x++) {
        final d = x - cx;
        if (y == bot && (d + (side ? 1 : 0)).isEven && x != cx) continue;
        final u = d < 0 ? d / l : d / r;
        final rib = (d * 2 + y + (side ? 0 : 3)) % 5 == 0;
        var c = y == bot
            ? (u < -.25 ? ramp.mid : ramp.deep)
            : u < -.3 * f - .1
                ? (rib ? ramp.mid : ramp.light)
                : u < .2
                    ? (rib ? ramp.dark : ramp.mid)
                    : u < .62
                        ? (rib ? ramp.deep : ramp.dark)
                        : ramp.deep;
        if (t.season == GardenSeason.spring &&
            (x == x0 && y > top + 1 || x == x1 && y == bot - 1)) {
          c = x == x0 ? ramp.hi : ramp.light;
        }
        px.p(x, y, c);
      }
    }
    if (t.season == GardenSeason.spring && i == 0) {
      px.p(cx, top, ramp.hi);
      px.p(cx - 1, top + 1, ramp.hi);
    }
    if (t.winter) {
      if (i == 0) {
        px.p(cx, top, kWhite);
        px.r(cx - 1, top + 1, 2, 1, kWhite);
        px.p(cx + 1, top + 1, kSnow);
      }
      // Kar yastığı yanda sağ omuzda, arkada sol omuzda uzundur.
      for (final (dy, k)
          in v == 0 ? const [(1, 1.0), (2, .7)] : const [(1, .8)]) {
        final y = bot - dy, f = (y - top) / (bot - top);
        final a = cx - (.6 + (l - .6) * f).round();
        final z = cx + (.6 + (r - .6) * f).round();
        for (var x = a; x <= z; x++) {
          final u = (x - cx) / max(l, r);
          if (side ? (u > -.45 * k && u < .05) : (u > .1 && u < .5 * k + .3)) {
            continue;
          }
          px.p(x, y, u < -.1 ? kWhite : (u < .4 ? kSnow : kSnowSh));
        }
      }
    }
  }
  if (t.season == GardenSeason.summer || t.season == GardenSeason.autumn) {
    for (final (x, y) in switch ((side, v)) {
      (true, 0) => const [(12, 12), (6, 18), (13, 24)],
      (true, _) => const [(11, 10), (7, 20)],
      (false, 0) => const [(7, 12), (13, 18), (5, 25)],
      _ => const [(8, 9), (11, 15), (6, 24)],
    }) {
      px.p(x, y, lt);
      px.p(x, y + 1, dp);
    }
  }
  if (t.season == GardenSeason.autumn) {
    px.p(side ? 15 : 8, side ? 25 : 20, const Color(0xFFEA9A2E));
    px.r(side ? 14 : 4, 32, 2, 1, const Color(0xFFC86420));
  }
  if (t.winter) {
    px.r(side ? 5 : 6, 31, 3, 1, kWhite);
    px.r(12, 31, 3, 1, kSnowSh);
  }
  px.outline(kInk);
}

// ── Büyük çam / büyük ağaç (48×72) ──

/// Kışın çam, öteki mevsimlerde yapraklı ağaç (paintBigTree gibi). Çamın
/// katları [kPineTiers]'a uyar ki canlı Noel telleri her yönde dala otursun.
void paintBigTreeTurned(GPx px, int dir, GardenTime t) {
  if (!t.winter) {
    _bigLeafTree(px, dir, t);
    return;
  }
  final side = dir == 1;
  const cx = kBigTreeCx;
  const trunkC = Color(0xFF6B4226), trunkLt = Color(0xFF8A5A36);
  const trunkDk = Color(0xFF4E2E1A);
  const pine = Color(0xFF2E7D4A), pineLt = Color(0xFF3FA05E);
  const pineDk = Color(0xFF1F5A36);
  px.r(cx - 3, 62, 6, 10, trunkC);
  px.r(cx - 3, 62, 2, 10, trunkLt);
  px.r(cx + 2, 62, 1, 10, trunkDk);
  px.r(cx - 5, 70, 10, 2, trunkC);
  px.r(side ? cx + 5 : cx - 7, 71, 2, 1, trunkC);
  for (final (i, (top, bot, half)) in kPineTiers.indexed.toList().reversed) {
    // Kat kat değişen dal boyu.
    final short = (i + (side ? 0 : 1)).isEven;
    final l = half - (short ? 2 : 0), r = half - (short ? 0 : 2);
    for (var y = top; y <= bot; y++) {
      final f = (y - top) / (bot - top);
      final x0 = (cx - 1 - (l - 1) * f).round();
      final x1 = (cx + 1 + (r - 1) * f).round();
      for (var x = x0; x <= x1; x++) {
        if (y == bot && (x - x0).isOdd) continue;
        final d = x - cx,
            u = d < 0 ? d / (1 + (l - 1) * f) : d / (1 + (r - 1) * f);
        var c = u < -.4 ? pineLt : (u > .35 ? pineDk : pine);
        // Dal izleri: yanda öne (sağa), arkada iki yana iner.
        final rib =
            side ? (d * 2 - y * 3) % 9 == 0 : (d.abs() * 2 - y * 3) % 10 == 0;
        if (rib && c != pineDk) c = c == pineLt ? pine : pineDk;
        // Kar etekte kesik kesik yastıklar hâlinde toplanır.
        final pad =
            sin(d * (side ? .62 : .5) + i * 1.9 + (side ? 0 : 2)) > -.35;
        if (y <= top + 1 || (y >= bot - 1 && (pad || y == bot))) {
          c = u < .25 ? kSnow : kSnowSh;
        } else if (y == bot - 2 && pad) {
          c = u < .1 ? kWhite : kSnow;
        }
        px.p(x, y, c);
      }
    }
  }
  if (t.christmas) {
    void gift(int x, int y, int w, int h, Color c, Color rib) {
      px.r(x, y, w, h, c);
      px.r(x, y, w, 1, Color.lerp(c, kWhite, .3)!);
      px.r(x + w - 1, y, 1, h, Color.lerp(c, const Color(0xFF000000), .2)!);
      px.r(x + w ~/ 2, y, 1, h, rib);
      px.r(x, y + h ~/ 2, w, 1, rib);
      px.p(x + w ~/ 2 - 1, y - 1, rib);
      px.p(x + w ~/ 2 + 1, y - 1, rib);
    }

    const red = Color(0xFFD93A4A), blue = Color(0xFF4A7AD9);
    const green = Color(0xFF3FA05E), amber = Color(0xFFE8B23A);
    const gold = Color(0xFFFFD24A), ribbon = Color(0xFFE23A4A);
    if (side) {
      gift(27, 62, 11, 10, red, gold);
      gift(38, 66, 7, 6, amber, ribbon);
      gift(12, 66, 8, 6, blue, kWhite);
    } else {
      gift(5, 65, 8, 7, amber, ribbon);
      gift(14, 67, 6, 5, blue, kWhite);
      gift(30, 63, 8, 9, green, ribbon);
      gift(38, 65, 7, 7, red, gold);
    }
  }
  px.outline(kInkWarm);
  if (!t.christmas) return;
  const balls = [
    Color(0xFFE23A4A),
    Color(0xFFFFD24A),
    Color(0xFF5AB8FF),
    Color(0xFFFF8AD8)
  ];
  for (final (i, (x, y)) in (side
          ? const [
              (26, 13), (19, 20), (30, 25), (22, 29), (14, 32), (34, 36),
              (25, 39), //
              (12, 42), (31, 46), (19, 48), (38, 52), (9, 55), (27, 56),
              (17, 60), (36, 61),
            ]
          : const [
              (21, 13), (29, 21), (17, 23), (25, 30), (33, 33), (12, 36),
              (20, 40), //
              (37, 42), (28, 48), (15, 51), (7, 58), (34, 54), (23, 58),
              (41, 60), (29, 62),
            ])
      .indexed) {
    final c = balls[(i * 3 + dir) % 4];
    natureDots(px, x, y, Color.lerp(c, kWhite, .5)!, c,
        Color.lerp(c, const Color(0xFF000000), .3)!);
  }
  // Yıldız yandan incecik, arkadan sırtı gölgelidir.
  const star = Color(0xFFFFE27A), starHi = Color(0xFFFFF8D0);
  const edge = Color(0xFFD9A030);
  if (side) {
    px.lit(cx, 0, 1, 5, star);
    px.lit(cx - 1, 2, 3, 1, star);
    px.lit(cx + 1, 2, 1, 1, starHi);
    px.lit(cx, 4, 1, 1, edge);
  } else {
    px.lit(cx, 0, 1, 1, star);
    px.lit(cx - 1, 1, 3, 1, star);
    px.lit(cx - 2, 2, 5, 1, star);
    px.lit(cx - 1, 3, 3, 1, star);
    px.lit(cx - 1, 4, 1, 1, edge);
    px.lit(cx + 1, 4, 1, 1, edge);
    px.lit(cx, 1, 1, 3, edge);
  }
}

void _bigLeafTree(GPx px, int dir, GardenTime t) {
  final side = dir == 1;
  const cx = kBigTreeCx;
  const Bark b = (
    Color(0xFF9C6C46),
    Color(0xFF8A5A36),
    Color(0xFF6B4226),
    Color(0xFF5C3820),
    Color(0xFF4E2E1A)
  );
  trunk(px, 36, 71, (y) => cx + sin((71 - y) / 35 * pi) * (side ? 1.6 : -1.2),
      (y) => y > 66 ? 3.2 + (y - 66) * .7 : 2.8, b,
      knots: side ? const [(24, 50)] : const [(22, 56), (24, 44)]);
  px.r(side ? cx + 6 : cx - 9, 70, 3, 2, b.$3);
  px.r(side ? cx - 7 : cx + 6, 71, 2, 1, b.$3);
  // Alt dallar başka boyda ve yükseklikte ayrılır.
  final arms = side
      ? const [(22, 47, 11, 40), (26, 43, 37, 37)]
      : const [(21, 43, 10, 35), (25, 47, 36, 40)];
  for (final (x0, y0, x1, y1) in arms) {
    px.line(x0, y0, x1, y1, b.$2);
    px.line(x0, y0 + 1, x1, y1 + 1, b.$3);
    px.line(x0, y0 + 2, x1, y1 + 2, b.$5);
  }
  final (dk, md, lt, deco) = switch (t.season) {
    GardenSeason.spring => (
        const Color(0xFFE47AA6),
        const Color(0xFFF59AC0),
        const Color(0xFFFFC2DA),
        kWhite
      ),
    GardenSeason.summer => (
        const Color(0xFF3D7F2E),
        const Color(0xFF4F9A3A),
        const Color(0xFF6CBF4A),
        const Color(0xFFE23A4A)
      ),
    _ => (
        const Color(0xFFC9652A),
        const Color(0xFFE08A2E),
        const Color(0xFFF2B33A),
        const Color(0xFFC9452A)
      ),
  };
  final blobs = side
      ? const [
          (24.0, 23.0, 17.0, 14.0), (10.5, 26.0, 8.8, 8.0),
          (36.5, 32.0, 10.0, 7.5), //
          (13.5, 15.0, 9.5, 8.0), (30.0, 10.0, 12.0, 8.0),
          (20.0, 35.5, 12.0, 6.0),
          (20.0, 7.0, 8.0, 5.0),
        ]
      : const [
          (23.0, 21.0, 17.5, 14.5), (11.5, 32.0, 10.0, 7.5),
          (38.0, 27.0, 8.6, 8.5), //
          (14.0, 11.0, 10.5, 8.0), (33.5, 14.0, 11.0, 8.5),
          (28.0, 35.0, 12.5, 6.8),
          (27.0, 6.5, 8.5, 5.0),
        ];
  for (final (x, y, rx, ry) in blobs) {
    px.ellipse(x, y, rx, ry, dk);
  }
  for (final (x, y, rx, ry) in blobs) {
    px.ellipse(x - 1.2, y - 1.5, rx * .8, ry * .78, md);
  }
  for (final (x, y, rx, ry) in blobs) {
    px.ellipse(x - 3, y - 3.6, rx * .42, ry * .4, lt);
  }
  bool on(int x, int y) =>
      px.c.pixel(x, y).a > 0 && px.c.pixel(x + 1, y + 1).a > 0;
  final rng = Random(side ? 23 : 57);
  for (var i = 0; i < 62; i++) {
    final x = 5 + rng.nextInt(37), y = 5 + rng.nextInt(33);
    if (on(x, y)) px.r(x, y, 2, 1, rng.nextBool() ? lt : dk);
  }
  for (var i = 0; i < 17; i++) {
    final x = 6 + rng.nextInt(35), y = 6 + rng.nextInt(30);
    if (!on(x, y)) continue;
    if (t.season == GardenSeason.summer) {
      natureDots(px, x, y, Color.lerp(deco, kWhite, .4)!, deco,
          Color.lerp(deco, const Color(0xFF000000), .3)!);
    } else {
      px.p(x, y, deco);
    }
  }
  px.outline(kInkWarm);
}

// ── Meyve ağacı ve kovanlı ağaç (34×46) ──

const Bark _fruitBark = (
  Color(0xFF9E6C46),
  Color(0xFF8C5B38),
  Color(0xFF6B4226),
  Color(0xFF5C3820),
  Color(0xFF4D2D19)
);

/// [hive]: kovan yanda profilden (girişi sağda) aynı daldan sarkar, arkada
/// gövdenin ardında kalır.
void paintFruitTreeTurned(GPx px, int v, int dir, GardenTime t,
    {bool hive = false}) {
  final side = dir == 1;
  const b = _fruitBark;
  if (hive && !side) _hiveTurned(px, 9, false, t);

  px.r(side ? 14 : 12, 43, 8, 2, b.$3);
  px.r(side ? 14 : 12, 43, 2, 2, b.$2);
  px.r(side ? 20 : 19, 43, 2, 2, b.$5);
  px.p(side ? 22 : 11, 44, side ? b.$5 : b.$2);
  final lean = switch ((side, v)) {
    (true, 0) => -1.0,
    (true, 1) => 1.2,
    (true, _) => 1.4,
    (false, 0) => .8,
    (false, 1) => -1.8,
    _ => 1.8,
  };
  trunk(px, 23, 43, (y) => 17 + (43 - y) / 20 * lean,
      (y) => y >= 41 ? 2.4 : (y <= 26 ? 1.6 : 2.0), b,
      knots: switch ((side, v)) {
        (true, 0) => const [(17, 35)],
        (false, 1) => const [(16, 37)],
        (false, 2) => const [(18, 34)],
        _ => const [],
      });
  final fork = 17 + lean;
  final boughs = <Limb>[
    (fork - 1, 28, hive && !side ? 9 : (side ? 8 : 7) + v * .5, side ? 22 : 20),
    (
      fork + 1,
      27,
      hive && side ? 25 : (side ? 26 : 27) - v * .5,
      side ? 21 : 23
    ),
    ...switch ((side, v)) {
      (true, 0) => const [(16.0, 25.0, 10.0, 13.0), (16.0, 25.0, 24.0, 14.0)],
      (true, 1) => const [(18.0, 25.0, 11.0, 15.0), (18.0, 25.0, 25.0, 12.0)],
      (true, _) => const [(18.0, 24.0, 12.0, 12.0), (18.0, 24.0, 26.0, 15.0)],
      (false, 0) => const [(17.0, 25.0, 9.0, 15.0), (18.0, 25.0, 23.0, 12.0)],
      (false, 1) => const [(15.0, 25.0, 8.0, 12.0), (15.0, 25.0, 22.0, 15.0)],
      _ => const [(19.0, 24.0, 11.0, 16.0), (19.0, 24.0, 26.0, 12.0)],
    },
  ];
  final bare = t.winter || t.season == GardenSeason.autumn;
  for (final (i, (x0, y0, x1, y1)) in boughs.indexed) {
    if (i > 1 && !bare) break;
    paintFruitBranch(
        px, x0, y0, (x0 + x1 * 1.2) / 2.2, y0 + (y1 - y0) * .4, x1, y1,
        thick: true, snowTop: t.winter);
  }

  // Küme derinlikleri: öndekiler artı.
  const crown = [
    [0.0, 5.0, -5.0, 6.5, -6.0, 2.0, 3.0],
    [0.0, -5.5, 6.0, 6.0, -5.0, 2.0],
    [0.0, 6.5, -5.5, -4.5, 5.0, 1.0],
  ];
  const autumn = [
    [6.0, -7.0, 3.0, -4.0, -8.0, 8.0, 1.0],
    [-6.0, 6.0, 4.0, -7.0, 8.0, -1.0],
    [6.0, -6.0, -3.0, 5.0, 1.0, -8.0],
  ];
  if (t.winter) {
    px.r(fork.round() - 1, 23, 3, 1, kWhite);
    px.r(fork.round() - 1, 24, 3, 1, kSnowSh);
    px.r(side ? 13 : 11, 43, 3, 1, kSnow);
    px.r(side ? 20 : 19, 43, 3, 1, kSnowSh);
  } else if (t.season == GardenSeason.autumn) {
    paintFruitAutumn(
        px,
        turnBlobs(fruitAutumnBlobs(v), autumn[v], cx: 17, dir: dir, w: 34),
        71 + v * 19 + dir * 29);
    px.r(fork.round() - 1, 21, 2, 4, b.$5);
    px.p(fork.round() - 1, 22, b.$3);
    px.r(side ? 23 : 9, 43, 2, 1, const Color(0xFFE07F28));
    px.p(side ? 10 : 24, 44, const Color(0xFFC43A22));
  } else {
    paintFruitCrown(
        px,
        turnBlobs(fruitCrownBlobs(v), crown[v], cx: 17, dir: dir, w: 34),
        43 + v * 17 + dir * 37,
        t);
    final spots = [
      for (final (x, y) in switch ((side, v)) {
        (true, 0) => const [
            (8, 15),
            (13, 9),
            (20, 7),
            (25, 13),
            (17, 17),
            (11, 20),
            (23, 20)
          ],
        (true, 1) => const [
            (9, 13),
            (15, 6),
            (22, 12),
            (26, 17),
            (17, 15),
            (12, 20),
            (21, 20)
          ],
        (true, _) => const [
            (10, 10),
            (17, 6),
            (23, 10),
            (13, 17),
            (20, 17),
            (26, 19),
            (8, 19)
          ],
        (false, 0) => const [
            (7, 17),
            (11, 9),
            (18, 11),
            (24, 9),
            (15, 19),
            (21, 18),
            (26, 16)
          ],
        (false, 1) => const [
            (9, 10),
            (16, 13),
            (22, 8),
            (8, 17),
            (14, 20),
            (20, 19),
            (25, 18)
          ],
        _ => const [
            (12, 11),
            (19, 8),
            (24, 15),
            (10, 19),
            (16, 16),
            (21, 20),
            (27, 19)
          ],
      })
        if (px.c.pixel(x - 1, y).a > 0 &&
            px.c.pixel(x + 1, y + 1).a > 0 &&
            px.c.pixel(x + 1, y - 1).a > 0)
          (x, y)
    ];
    if (t.season == GardenSeason.spring) {
      paintFruitBlossoms(px, spots);
      final g = fork.round();
      px.r(g - 4, side ? 25 : 24, 2, 1, const Color(0xFF3C8A36));
      px.p(g - 3, side ? 24 : 23, const Color(0xFF58B14C));
      px.r(g + 2, side ? 23 : 25, 2, 1, const Color(0xFF3C8A36));
    } else {
      paintFruitApples(px, spots);
    }
  }
  if (hive && side) _hiveTurned(px, 22, true, t);
  px.outline(kInkWarm);

  if (t.winter) {
    limbTwigs(px, boughs, 17, b.$3, len: 7);
    if (t.christmas) {
      const cols = [Color(0xFFFFD24A), Color(0xFFE23A4A)];
      for (final (i, (_, _, x, y)) in boughs.indexed) {
        final p = (x.round(), y.round() + 1);
        t.dark
            ? px.lit(p.$1, p.$2, 1, 1, cols[i % 2])
            : px.p(p.$1, p.$2, cols[i % 2]);
      }
      final f = (fork.round(), 21);
      t.dark ? px.lit(f.$1, f.$2, 1, 1, cols[0]) : px.p(f.$1, f.$2, cols[0]);
    }
  } else if (hive && side) {
    // Girişten süzülen bal.
    px.p(28, 30, const Color(0xFFFFEC94));
    px.p(28, 31, const Color(0xFFFFD24A));
  }
}

/// Kovan [x0]'dan başlar, y = 24..29 (öndekiyle aynı yükseklik).
void _hiveTurned(GPx px, int x0, bool side, GardenTime t) {
  const gold = Color(0xFFFFD24A), lt = Color(0xFFFFEC94);
  const dk = Color(0xFFC98E26), rib = Color(0xFFDF9B28);
  px.p(x0 + 3, 23, const Color(0xFF4D2D19));
  for (final (j, (dx, w))
      in const [(2, 3), (1, 5), (0, 7), (0, 7), (0, 7), (1, 5)].indexed) {
    for (var i = dx; i < dx + w; i++) {
      final c = i == dx + w - 1
          ? dk
          : j.isEven
              ? (i == dx ? gold : rib)
              : (i == dx ? lt : gold);
      px.p(x0 + i, 24 + j, c);
    }
  }
  if (side) {
    // Giriş sağ yüzde ince bir yarık, altında konma dudağı.
    px.r(x0 + 6, 27, 1, 2,
        t.winter ? const Color(0xFF8C5C24) : const Color(0xFF24130A));
    px.p(x0 + 5, 27, const Color(0xFF4E2B14));
    px.p(x0 + 6, 29, rib);
  } else {
    // Arka yüz: yalnız petek boğumları.
    px.r(x0 + 2, 27, 3, 1, dk);
  }
  if (t.winter) {
    px.r(x0 + 2, 23, 3, 1, kWhite);
    px.r(x0 + 1, 24, 5, 1, kWhite);
    px.r(x0, 25, 4, 1, kSnow);
    px.r(x0 + 4, 25, 3, 1, kSnowSh);
  }
}
