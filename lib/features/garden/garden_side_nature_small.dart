// Küçük doğa türlerinin yan ve arka görünümleri: çalı, gül, ayçiçeği, ot, saz,
// kütük, balkabağı, kaya, mantar, yaprak yığını ve temizlenebilir engeller.
//
// Bunlar yuvarlaktır, ölçüleri değişmez; dönünce öbeklerin, çiçeklerin,
// budakların ve taşların yeri değişir.

import 'dart:math';
import 'dart:ui';

import 'garden_decor_nature.dart';
import 'garden_px.dart';
import 'garden_side_nature_kit.dart';
import 'garden_time.dart';

// ── Çalı (18×12) ──

void paintBushTurned(GPx px, int v, int dir, GardenTime t) {
  final ramp = natureBushRamp(t.season);
  final side = dir == 1;
  if (v == 3) {
    _topiary(px, side, ramp, t);
    return;
  }
  final clumps = switch ((side, v)) {
    // Yandan: tepe öne (sağa) yüklenir, arkası alçalır.
    (true, 0) => const [
        NatureClump(4.6, 8.4, 3.2, 2.1, tier: 0),
        NatureClump(13.2, 7.6, 3.6, 2.8, tier: 0),
        NatureClump(9.2, 8.4, 5.0, 2.2, tier: 0),
        NatureClump(7.2, 6.4, 3.6, 2.6, tier: 1),
        NatureClump(12.0, 4.6, 3.9, 3.0, tier: 2),
      ],
    (true, 1) => const [
        NatureClump(4.4, 7.4, 3.0, 2.8, tier: 0),
        NatureClump(13.0, 8.2, 3.8, 2.3, tier: 0),
        NatureClump(9.0, 8.4, 5.0, 2.2, tier: 0),
        NatureClump(11.4, 6.0, 3.8, 2.7, tier: 1),
        NatureClump(6.6, 4.4, 4.0, 2.9, tier: 2),
      ],
    (true, _) => const [
        NatureClump(5.4, 8.0, 3.8, 2.5, tier: 0),
        NatureClump(12.8, 8.2, 3.6, 2.3, tier: 0),
        NatureClump(9.0, 7.6, 4.2, 2.8, tier: 1),
        NatureClump(12.2, 5.8, 3.4, 2.6, tier: 1),
        NatureClump(8.0, 3.9, 3.8, 2.6, tier: 2),
      ],
    // Arkadan: iki omuz, ortası çukur.
    (false, 0) => const [
        NatureClump(4.8, 7.4, 3.6, 2.9, tier: 0),
        NatureClump(13.4, 7.8, 3.4, 2.6, tier: 0),
        NatureClump(9.0, 8.2, 5.0, 2.3, tier: 0),
        NatureClump(5.8, 4.6, 3.9, 2.9, tier: 2),
        NatureClump(12.8, 5.6, 3.6, 2.6, tier: 1),
      ],
    (false, 1) => const [
        NatureClump(4.8, 8.0, 3.6, 2.4, tier: 0),
        NatureClump(13.2, 7.6, 3.6, 2.7, tier: 0),
        NatureClump(9.0, 7.6, 4.8, 2.8, tier: 0),
        NatureClump(5.4, 5.6, 3.4, 2.6, tier: 1),
        NatureClump(12.0, 4.4, 4.0, 2.9, tier: 2),
      ],
    (false, _) => const [
        NatureClump(4.6, 7.8, 3.4, 2.6, tier: 0),
        NatureClump(13.2, 7.4, 3.6, 2.9, tier: 0),
        NatureClump(9.0, 8.2, 5.2, 2.3, tier: 0),
        NatureClump(12.4, 4.8, 3.6, 2.8, tier: 1),
        NatureClump(6.4, 5.0, 4.0, 2.8, tier: 2),
        NatureClump(9.6, 3.6, 3.0, 2.1, tier: 1),
      ],
  };
  natureCanopy(px, clumps, ramp,
      seed: 431 + v * 41 + dir * 67 + t.season.index * 11, scallop: .14);
  if (t.winter) snowOn(px, 2, 15, y1: 7, deep: (x) => (x + v + dir) % 5 != 0);

  final spots = switch ((side, v)) {
    (true, 1) => const [(4, 5), (7, 3), (9, 7), (13, 5), (5, 8), (14, 8)],
    (true, _) => const [(4, 7), (7, 4), (11, 5), (9, 8), (14, 7)],
    (false, 1) => const [(3, 7), (6, 5), (11, 3), (14, 5), (8, 7), (12, 8)],
    (false, _) => const [(3, 6), (6, 4), (10, 6), (13, 4), (7, 8), (13, 8)],
  };
  if (v == 1) {
    final (hi, md, dk) = switch (t.season) {
      GardenSeason.spring => (
          const Color(0xFFFFEAF2),
          const Color(0xFFFF88B4),
          const Color(0xFFD65486)
        ),
      GardenSeason.summer => (
          const Color(0xFFFFF8B8),
          const Color(0xFFFFD848),
          const Color(0xFFD9981E)
        ),
      _ => (
          const Color(0xFFFFC6DA),
          const Color(0xFFD85E90),
          const Color(0xFFA23864)
        ),
    };
    for (final (i, (x, y)) in spots.indexed) {
      if (t.winter) {
        if (i.isEven) continue;
        px.p(x, y + 1, kWhite);
        px.p(x + 1, y + 1, const Color(0xFFFFD0E2));
      } else {
        natureDots(px, x, y, hi, md, dk);
      }
    }
  } else if (v == 2) {
    for (final (x, y) in spots) {
      switch (t.season) {
        case GardenSeason.spring:
          px.p(x, y, kWhite);
          px.p(x + 1, y, const Color(0xFFD8F0C4));
        case GardenSeason.summer:
          natureDots(px, x, y, kRedLt, kRed, kRedDp);
        case GardenSeason.autumn:
          natureDots(px, x, y, const Color(0xFFD8A0FF), const Color(0xFF7B32A8),
              const Color(0xFF4B186E));
        case GardenSeason.winter:
          if (y < 6) continue;
          px.p(x, y, kRedLt);
          px.p(x + 1, y, kRed);
      }
    }
  }
  px.outline(kInk);
}

/// Budanmış küre: yandan gövdesi eğik ve budama izi sağda, arkadan altında
/// taze sürgün ve ortada makas izi vardır.
void _topiary(GPx px, bool side, NatureRamp ramp, GardenTime t) {
  final (_, lt, md, _, dp) = kOakBark;
  if (side) {
    px.r(9, 8, 2, 3, md);
    px.p(9, 8, lt);
    px.p(8, 10, lt);
    px.p(10, 10, dp);
  } else {
    px.r(8, 8, 2, 3, md);
    px.p(9, 8, dp);
    px.p(9, 9, dp);
    px.p(10, 9, ramp.light);
    px.p(11, 8, ramp.hi);
  }
  final base = side ? 7 : 5;
  px.r(base, 10, 6, 1, t.winter ? kSnow : ramp.dark);
  px.r(base + (side ? 3 : 0), 10, 2, 1, t.winter ? kWhite : ramp.mid);
  natureScallop(px, side ? 9.4 : 8.8, 5, 4.9, 3.9,
      phase: side ? 3.0 : 5.1, scallop: .08, colorAt: (x, y, dx, dy) {
    if (sqrt(dx * dx + dy * dy) > .78 && dy > .25) return ramp.deep;
    final tuft = side ? sin(x * .55 - y * .85) * .2 : cos(x * .9 + y * .3) * .2;
    final k = -dx * .58 - dy * .76 + tuft;
    return k > .62
        ? ramp.hi
        : k > .24
            ? ramp.light
            : k > -.18
                ? ramp.mid
                : k > -.55
                    ? ramp.dark
                    : ramp.deep;
  });
  // Budama izi.
  for (final (x, y) in side
      ? const [(12, 3), (13, 5), (12, 6)]
      : const [(7, 5), (8, 6), (10, 5)]) {
    px.p(x, y, ramp.deep);
    px.p(x - 1, y, ramp.light);
  }
  if (t.winter) {
    snowOn(px, side ? 6 : 5, side ? 13 : 12,
        y1: 5, deep: (x) => x % 4 != (side ? 1 : 3));
  }
  px.outline(kInk);
}

// ── Gül çalısı (14×12) ──

void paintRoseTurned(GPx px, int v, int dir, GardenTime t) {
  final side = dir == 1;
  final (hi, md, dk) = v == 0
      ? (kRedLt, kRed, kRedDp)
      : (kWhite, const Color(0xFFEDF0F6), const Color(0xFFB2BCCB));
  if (t.winter) {
    final (_, bLt, bMd, bDk, _) = kOakBark;
    px.ellipse(side ? 7.4 : 6.8, 9.2, 4.8, 1.8, kSnow);
    px.r(side ? 5 : 3, 8, 5, 1, kWhite);
    px.r(side ? 4 : 8, 10, 4, 1, kSnowSh);
    // Yandan dallar öne eğilir; arkadan orta dal kısa, yanlar uzundur.
    final canes = side
        ? const [(6, 8, 4, 5), (7, 8, 8, 2), (8, 8, 11, 5)]
        : const [(6, 8, 3, 3), (7, 8, 7, 5), (8, 8, 11, 4)];
    for (final (i, (x0, y0, x1, y1)) in canes.indexed) {
      px.line(x0, y0, x1, y1, i == 1 ? bMd : bDk);
      px.p(x1, y1, bLt);
      px.r(x1, y1 - 1, 2, 1, i.isEven ? kWhite : kSnow);
    }
    for (final (x, y)
        in side ? const [(9, 5), (5, 7)] : const [(4, 6), (9, 6)]) {
      px.p(x, y, v == 0 ? kRed : kSnowSh);
    }
    px.outline(kInk);
    return;
  }
  px.r(side ? 7 : 6, 9, 2, 2, kOakBark.$4);
  px.p(side ? 7 : 6, 10, kOakBark.$3);
  final leaf = switch (t.season) {
    GardenSeason.spring => natureBushRamp(GardenSeason.spring),
    GardenSeason.summer => const NatureRamp(
        Color(0xFF143C20),
        Color(0xFF215A2A),
        Color(0xFF367E38),
        Color(0xFF58A64C),
        Color(0xFF84CE68)),
    _ => const NatureRamp(Color(0xFF4D3E1C), Color(0xFF6E5826),
        Color(0xFF947432), Color(0xFFB89444), Color(0xFFD6B45A)),
  };
  final up = v == 0 ? 0.0 : .5;
  natureCanopy(
      px,
      side
          ? [
              const NatureClump(5.0, 7.6, 3.0, 2.2, tier: 0),
              const NatureClump(9.8, 7.0, 3.0, 2.6, tier: 0),
              const NatureClump(7.2, 6.4, 3.6, 2.6, tier: 1),
              NatureClump(8.8 - up * 3, 3.9, 3.2, 2.4, tier: 2),
            ]
          : [
              const NatureClump(4.4, 6.8, 3.1, 2.8, tier: 0),
              const NatureClump(9.8, 7.4, 3.0, 2.3, tier: 0),
              const NatureClump(7.0, 6.6, 3.8, 2.7, tier: 1),
              NatureClump(4.9 + up, 4.0, 2.8, 2.2, tier: 2),
              NatureClump(9.4 - up, 4.6, 2.8, 2.2, tier: 2),
            ],
      leaf,
      seed: 541 + v * 19 + dir * 31,
      scallop: .14);
  final roses = switch ((side, v)) {
    (true, 0) => const [(8, 2), (5, 5), (10, 5), (7, 7), (3, 7)],
    (true, _) => const [(6, 2), (9, 4), (4, 6), (10, 7), (7, 6)],
    (false, 0) => const [(4, 3), (9, 3), (7, 5), (3, 7), (10, 7)],
    (false, _) => const [(4, 3), (9, 4), (2, 6), (6, 6), (9, 8)],
  };
  for (final (i, (x, y)) in roses.indexed) {
    switch (t.season) {
      case GardenSeason.spring when i > 0:
        px.p(x, y, hi);
        px.p(x + 1, y, md);
      case GardenSeason.autumn when i > 1:
        // Kuşburnu.
        px.p(x, y, const Color(0xFFFF7A32));
        px.p(x, y + 1, const Color(0xFFC4381E));
      default:
        px.r(x, y + 2, 2, 1, leaf.deep);
        // Arkadan gülün yeşil çanağı altta belirir.
        natureDots(px, x, y, hi, md, side ? dk : leaf.dark);
    }
  }
  px.outline(kInk);
}

// ── Ayçiçekleri (14×22) ──

void paintSunflowersTurned(GPx px, int dir, GardenTime t) {
  final side = dir == 1;
  const stDk = Color(0xFF225B28), stMd = Color(0xFF347C34);
  const stLt = Color(0xFF56A648);
  final (bHi, bLt, bMd, bDk, bDp) = kOakBark;
  final r = natureBushRamp(t.season == GardenSeason.spring
      ? GardenSeason.spring
      : GardenSeason.summer);
  switch (t.season) {
    case GardenSeason.spring:
      px.ellipse(7, 19.6, 4.8, 1.4, kSoil);
      px.r(3, 20, 8, 1, kSoilDp);
      px.p(6, 19, kSoilLt);
      px.p(9, 19, kSoilLt);
      for (final (x, y, c) in side
          ? const [(5, 13, 1), (8, 11, 2), (10, 15, 0)]
          : const [(3, 14, 1), (6, 16, 0), (9, 12, 2)]) {
        px.r(x, y, 1, 20 - y, c == 2 ? stDk : stMd);
        px.r(x + 1, y + 2, 2, 1 + c ~/ 2, r.light);
        px.r(x - 2, y + 3, 2, 1, r.mid);
        px.p(x + 1, y, r.light);
        px.p(x, y - 1, c == 2 ? kGoldLt : r.hi);
        px.p(x - 1, y, r.hi);
      }
    case GardenSeason.summer:
      px.r(3, 19, 8, 2, r.dark);
      px.r(side ? 5 : 4, 18, 5, 2, r.mid);
      if (side) {
        // Uzun sap öne (sağa) kıvrılır, baş profilden ince görünür.
        px.r(4, 8, 2, 13, stMd);
        px.r(4, 8, 1, 13, stLt);
        px.r(5, 6, 2, 2, stMd);
        px.r(8, 13, 1, 8, stDk);
        px.r(9, 12, 1, 8, stMd);
        px.r(1, 14, 3, 2, r.light);
        px.p(1, 14, r.hi);
        px.r(6, 15, 2, 2, r.mid);
        px.r(10, 16, 3, 2, r.mid);
        px.p(12, 17, r.dark);
        px.r(6, 2, 1, 6, stDk);
        px.r(7, 1, 2, 8, kGold);
        px.r(7, 1, 1, 3, kGoldHi);
        px.r(8, 1, 1, 2, kGoldLt);
        px.r(7, 7, 2, 2, kGoldDk);
        px.r(9, 3, 1, 4, bDp);
        px.p(9, 3, bLt);
        px.p(9, 5, bMd);
        px.r(9, 10, 1, 3, stDk);
        px.r(10, 9, 1, 5, kGold);
        px.p(10, 9, kGoldHi);
        px.p(10, 13, kGoldDk);
        px.r(11, 10, 1, 3, bDp);
        px.p(11, 10, bMd);
      } else {
        // Arkadan: çanağın yeşili taçın ortasını örter, sap öne gelir.
        px.r(3, 12, 2, 9, stDk);
        px.r(3, 12, 1, 9, stMd);
        px.r(9, 15, 3, 2, r.light);
        px.p(11, 15, r.hi);
        px.r(5, 15, 2, 2, r.mid);
        px.r(1, 15, 2, 2, r.mid);
        px.r(9, 1, 2, 1, kGoldLt);
        px.r(7, 2, 5, 1, kGoldLt);
        px.r(6, 3, 7, 3, kGold);
        px.r(7, 6, 5, 1, kGold);
        px.r(8, 7, 3, 1, kGoldDk);
        px.p(6, 3, kGoldHi);
        px.p(12, 5, kGoldDk);
        px.r(8, 3, 3, 3, stMd);
        px.p(8, 3, stLt);
        px.p(9, 3, r.light);
        px.p(10, 5, stDk);
        px.r(8, 6, 2, 15, stMd);
        px.r(8, 6, 1, 15, stLt);
        px.r(9, 14, 1, 7, stDk);
        px.r(3, 8, 2, 1, kGoldHi);
        px.r(2, 9, 4, 2, kGold);
        px.r(3, 11, 2, 1, kGoldDk);
        px.r(3, 9, 2, 2, stMd);
        px.p(3, 9, stLt);
      }
    case GardenSeason.autumn:
      const dDk = Color(0xFF665826), dMd = Color(0xFF8C7A34);
      const dLt = Color(0xFFB8A04A);
      px.r(3, 19, 8, 2, dDk);
      px.r(5, 18, 4, 2, dMd);
      if (side) {
        // Başlar öne sarkmış.
        px.r(4, 8, 1, 13, dLt);
        px.r(5, 8, 1, 13, dMd);
        px.r(5, 7, 3, 1, dLt);
        px.p(8, 8, dMd);
        px.r(7, 9, 4, 2, bDk);
        px.r(8, 10, 3, 2, bDp);
        px.p(7, 9, bMd);
        for (final (x, y, c) in const [
          (7, 11, kGold), (8, 12, kGoldDk), (9, 12, kGold), //
          (10, 12, kGoldDk), (11, 10, kGold), (11, 11, kGoldDk),
        ]) {
          px.p(x, y, c);
        }
        px.r(7, 14, 1, 6, dDk);
        px.p(8, 14, dMd);
        px.r(9, 15, 2, 2, bDp);
        px.p(9, 15, bMd);
        px.p(9, 17, kGold);
        px.p(10, 17, kGoldDk);
        px.r(2, 15, 2, 1, dMd);
        px.p(1, 16, dDk);
      } else {
        // Arkadan yalnız çanaklar ve omuzdan sarkan yapraklar.
        px.r(8, 6, 1, 15, dMd);
        px.r(7, 9, 1, 12, dLt);
        px.r(9, 6, 2, 1, dLt);
        px.r(8, 7, 4, 3, dMd);
        px.p(8, 7, dLt);
        px.r(9, 9, 3, 1, bDk);
        px.p(8, 10, kGold);
        px.p(10, 10, kGoldDk);
        px.p(12, 9, kGold);
        px.p(12, 8, kGoldDk);
        px.r(4, 12, 1, 9, dDk);
        px.r(2, 11, 3, 2, dMd);
        px.p(2, 11, dLt);
        px.p(2, 13, kGoldDk);
        px.p(4, 13, kGold);
        px.r(9, 14, 2, 1, dMd);
        px.p(11, 15, dDk);
        px.r(5, 16, 2, 1, dLt);
      }
    case GardenSeason.winter:
      const dk = Color(0xFF6B5B4A), md = Color(0xFF8E7B64);
      const lt = Color(0xFFB8A48A);
      px.ellipse(7, 19.4, 5.2, 1.8, kSnow);
      px.r(side ? 5 : 3, 18, 5, 1, kWhite);
      px.r(side ? 3 : 8, 19, 4, 1, kSnowSh);
      if (side) {
        px.r(4, 11, 1, 8, md);
        px.p(4, 13, lt);
        px.r(5, 10, 3, 1, lt);
        px.r(7, 11, 3, 2, dk);
        px.r(7, 10, 3, 1, kSnow);
        px.r(8, 9, 2, 1, kWhite);
        px.r(8, 15, 1, 4, md);
        px.p(9, 14, lt);
        px.r(10, 15, 2, 1, dk);
        px.r(10, 14, 2, 1, kWhite);
        px.p(3, 15, dk);
      } else {
        px.r(8, 9, 1, 10, md);
        px.p(8, 12, lt);
        px.r(9, 9, 1, 1, lt);
        px.r(8, 8, 4, 2, dk);
        px.p(8, 9, md);
        px.r(8, 7, 4, 1, kWhite);
        px.p(11, 8, kSnowSh);
        px.r(4, 13, 1, 6, md);
        px.p(4, 15, lt);
        px.r(3, 12, 3, 2, dk);
        px.r(3, 11, 3, 1, kSnow);
        px.p(9, 14, dk);
      }
      px.p(6, 17, bHi);
      px.p(6, 18, bDk);
  }
  px.outline(kInk);
}

// ── Uzun otlar (12×8) ──

void paintTallGrassTurned(GPx px, int v, int dir, GardenTime t) {
  // (dip x, uç x, uç y, ton 0 koyu..2 açık)
  final blades = switch ((dir, v)) {
    (1, 0) => const [(4, 3, 3, 1), (5, 6, 1, 2), (7, 8, 2, 1), (8, 10, 4, 0)],
    (1, 1) => const [(4, 2, 4, 1), (5, 4, 2, 2), (6, 6, 1, 1), (8, 9, 4, 0)],
    (1, _) => const [(4, 5, 1, 2), (5, 7, 3, 1), (7, 9, 3, 1), (3, 2, 5, 0)],
    (_, 0) => const [(4, 2, 2, 2), (5, 5, 3, 0), (7, 7, 1, 1), (8, 9, 3, 1)],
    (_, 1) => const [(3, 1, 3, 1), (5, 3, 1, 2), (6, 5, 3, 1), (8, 8, 2, 0)],
    _ => const [(3, 2, 3, 1), (4, 4, 4, 0), (7, 8, 1, 2), (8, 10, 3, 1)],
  };
  if (t.winter) {
    px.r(2, 5, 8, 2, kSnow);
    px.r(dir == 1 ? 5 : 2, 5, 4, 1, kWhite);
    px.r(dir == 1 ? 2 : 6, 6, 4, 1, kSnowSh);
    px.outline(kInk);
    for (final (i, (x0, x1, y1, _)) in blades.indexed) {
      if (i == 3) break;
      px.line(x0, 5, x1, y1 + 1, const Color(0xFF7A7062));
      px.p(x1, y1 + 1, const Color(0xFFB4AA98));
    }
    return;
  }
  final (dk, md, lt, hi) = switch (t.season) {
    GardenSeason.spring => (
        const Color(0xFF225C24),
        const Color(0xFF42983A),
        const Color(0xFF78CE54),
        const Color(0xFFB8F682)
      ),
    GardenSeason.summer => (
        const Color(0xFF1A4E22),
        const Color(0xFF347C32),
        const Color(0xFF5CA844),
        const Color(0xFF8ED664)
      ),
    _ => (
        const Color(0xFF705020),
        const Color(0xFFA67E32),
        const Color(0xFFD4AA4A),
        const Color(0xFFF4DC82)
      ),
  };
  px.r(3, 5, 6, 2, dk);
  for (final (x0, x1, y1, k) in blades) {
    final c = k == 0 ? dk : (k == 1 ? md : lt);
    px.line(x0, 6, x1, y1, c);
    px.line(x0 + 1, 6, x1, y1 + 1, k == 2 ? md : dk);
    px.p(x1, y1, k == 0 ? md : hi);
  }
  if (t.season != GardenSeason.spring) {
    final autumn = t.season == GardenSeason.autumn;
    for (final (_, x, y, k) in blades) {
      if (k == 0 || (k == 1 && y > 2)) continue;
      px.p(x, y, autumn ? const Color(0xFFFFF2BC) : kGoldHi);
      px.p(x, y + 1, autumn ? const Color(0xFFE4BC62) : kGold);
    }
  }
  px.outline(kInk);
}

// ── Sazlar (12×14) ──

void paintReedsTurned(GPx px, int v, int dir, GardenTime t) {
  final (dp, dk, md, lt) = switch (t.season) {
    GardenSeason.spring => (
        const Color(0xFF1E542E),
        const Color(0xFF327C42),
        const Color(0xFF54A654),
        const Color(0xFF84CE72)
      ),
    GardenSeason.summer => (
        const Color(0xFF164228),
        const Color(0xFF28683C),
        const Color(0xFF428E4E),
        const Color(0xFF6AB668)
      ),
    GardenSeason.autumn => (
        const Color(0xFF5E481E),
        const Color(0xFF866A2E),
        const Color(0xFFB49244),
        const Color(0xFFDABC66)
      ),
    GardenSeason.winter => (
        const Color(0xFF746654),
        const Color(0xFF988A74),
        const Color(0xFFBCAE98),
        const Color(0xFFDCD0BA)
      ),
  };
  // Kamışlar (x, tepe y) ve yaprak uçları (dip x, uç x, uç y).
  final (canes, blades) = switch ((dir, v)) {
    (1, 0) => (
        const [(5, 4), (7, 2)],
        const [(4, 2, 5), (8, 10, 5), (6, 4, 8)]
      ),
    (1, _) => (const [(5, 2)], const [(4, 2, 6), (7, 9, 3), (8, 10, 8)]),
    (_, 0) => (
        const [(3, 3), (8, 2)],
        const [(5, 5, 5), (4, 1, 8), (9, 10, 8)]
      ),
    _ => (const [(4, 3)], const [(7, 8, 3), (8, 10, 6), (3, 1, 7), (6, 6, 5)]),
  };
  void head(int x, int y) {
    px.r(x, y + 2, 1, 10 - y, t.winter ? md : dk);
    px.p(x, y - 1, t.winter ? kWhite : lt);
    final (a, b, c) = switch (t.season) {
      GardenSeason.spring => (
          const Color(0xFF7CA856),
          const Color(0xFF547E3A),
          const Color(0xFF547E3A)
        ),
      GardenSeason.winter => (
          const Color(0xFF865436),
          const Color(0xFF5C3620),
          const Color(0xFF5C3620)
        ),
      _ => (
          const Color(0xFF985632),
          const Color(0xFF6B381E),
          const Color(0xFF422010)
        ),
    };
    px.r(x, y + 1, 2, t.season == GardenSeason.spring ? 3 : 4, b);
    px.r(x, y + 1, 1, 2, a);
    px.p(x + 1, y + 3, c);
    if (t.season == GardenSeason.autumn) {
      // Patlamış pamuk: yandan önde, arkadan tepede.
      px.r(dir == 1 ? x + 1 : x, y + 1, 2, 2, const Color(0xFFF6ECD4));
      px.p(dir == 1 ? x + 1 : x, y + 1, kWhite);
    }
    if (t.winter) {
      px.r(x, y, 2, 1, kWhite);
      px.r(x, y + 1, 2, 1, kSnow);
      px.p(x + 1, y + 1, kSnowSh);
    }
  }

  if (t.winter) {
    px.r(2, 11, 8, 2, kSnow);
    px.r(dir == 1 ? 5 : 2, 11, 4, 1, kWhite);
    px.r(dir == 1 ? 2 : 6, 12, 4, 1, kSnowSh);
  } else {
    px.r(3, 11, 6, 2, dp);
    px.r(dir == 1 ? 5 : 3, 10, 4, 2, dk);
    for (final (i, (x0, x1, y1)) in blades.indexed) {
      px.line(x0, 11, x1, y1, i.isEven ? md : dk);
      px.p(x1, y1, i.isEven ? lt : md);
    }
  }
  for (final (x, y) in canes) {
    head(x, y);
  }
  px.outline(kInk);
  if (t.winter) {
    // Kırık kuru yapraklar dış hatsız incecik kalır.
    for (final (x0, x1, y1) in blades.take(2)) {
      px.line(x0, 10, x1, max(6, y1), md);
      px.p(x1, max(6, y1), lt);
    }
  }
}

// ── Kütük (12×9) ──

void paintStumpTurned(GPx px, int dir, GardenTime t) {
  final side = dir == 1;
  final (hi, lt, md, dk, dp) = kOakBark;
  const ring = Color(0xFF8E5B32), cutMd = Color(0xFFD2A068);
  const cutHi = Color(0xFFF8E0B4), cutLt = Color(0xFFEAC48C);
  // Kökler: yandan öne (sağa) uzun, arkadan üç kısa.
  if (side) {
    px.r(2, 6, 9, 2, md);
    px.p(1, 7, lt);
    px.r(2, 6, 2, 2, lt);
    px.r(9, 6, 2, 2, dk);
    px.p(10, 7, dp);
    px.p(6, 7, dp);
  } else {
    px.r(1, 6, 10, 2, md);
    px.r(1, 6, 2, 2, lt);
    px.p(3, 7, dp);
    px.p(6, 7, dp);
    px.p(9, 7, dp);
    px.r(10, 6, 1, 2, dk);
  }
  px.r(2, 3, 8, 4, md);
  px.r(2, 3, 2, 4, lt);
  px.r(8, 3, 2, 4, dk);
  px.r(9, 4, 1, 3, dp);
  if (side) {
    px.p(4, 5, hi);
    px.r(6, 5, 1, 2, dk);
    // Önde balta çentiği.
    px.r(8, 4, 2, 1, cutLt);
    px.r(7, 5, 2, 1, cutMd);
  } else {
    // Arkada budak kovuğu ve yarık.
    px.r(5, 4, 2, 2, dp);
    px.p(4, 4, hi);
    px.p(6, 6, lt);
    px.r(8, 4, 1, 3, dp);
  }
  px.ellipse(6, 2.8, 4, 1.7, cutMd);
  px.ellipse(side ? 6.3 : 5.7, 2.6, 3.2, 1.3, cutHi);
  if (side) {
    px.r(5, 2, 3, 1, ring);
    px.p(5, 3, ring);
    px.p(8, 3, ring);
    px.p(6, 2, cutLt);
    // Kesikte ışınsal çatlak.
    px.p(3, 3, ring);
  } else {
    px.r(3, 2, 4, 1, ring);
    px.p(3, 3, ring);
    px.p(6, 3, ring);
    px.p(5, 2, cutLt);
    px.p(8, 2, ring);
  }
  if (t.winter) {
    px.ellipse(side ? 6.6 : 5.8, 2.3, 3.6, 1.4, kSnow);
    px.r(side ? 5 : 3, 1, 4, 1, kWhite);
    px.r(side ? 3 : 7, 3, 3, 1, kSnowSh);
    px.r(1, 6, 2, 1, side ? kSnow : kWhite);
    px.r(8, 6, 3, 1, kSnowSh);
  } else {
    final moss = natureMossRamp(t.season);
    if (side) {
      px.r(3, 5, 2, 2, moss.mid);
      px.p(3, 5, moss.light);
      px.p(2, 7, moss.dark);
    } else {
      px.r(2, 3, 1, 3, moss.mid);
      px.p(2, 3, moss.light);
      px.p(3, 5, moss.dark);
      px.r(8, 6, 2, 1, moss.mid);
    }
    switch (t.season) {
      case GardenSeason.spring:
        px.p(side ? 2 : 10, 4, moss.light);
        px.p(side ? 1 : 10, 3, moss.hi);
      case GardenSeason.summer:
        px.p(side ? 1 : 10, 5, kGoldLt);
      default:
        final x = side ? 2 : 9;
        px.p(x, 6, kCream);
        px.r(x - 1, 5, 3, 1, kRed);
        px.p(x, 4, kRedLt);
        px.p(x, 5, kWhite);
        px.r(side ? 7 : 4, 2, 2, 1, const Color(0xFFC86420));
    }
  }
  px.outline(kInk);
}

// ── Balkabakları (16×9) ──

void paintPumpkinsTurned(GPx px, int dir, GardenTime t) {
  final side = dir == 1;
  final r = natureBushRamp(t.season);
  void gourd(double cx, double cy, double rx, double ry,
      (Color, Color, Color, Color) c, Color stalk, int lean) {
    final (hi, lt, md, dk) = c;
    px.ellipse(cx, cy, rx, ry, md);
    final x0 = (cx - rx).round(), y0 = (cy - ry).round();
    final h = (ry * 2).round();
    // Dilimler: ışık solda, derzler dolanır.
    px.r(x0 + 1, y0 + 1, 1, h - 2, lt);
    px.p(x0 + 1, y0 + 1, hi);
    px.r(cx.round() + lean, y0 + 1, 1, h - 1, dk);
    px.r((cx + rx).round() - 1, y0 + 1, 1, h - 2, dk);
    px.r(x0 + 1, y0 + h - 1, (rx * 2).round() - 2, 1, dk);
    px.r(cx.round() - 1 + lean, y0 - 1, 1, 2, stalk);
    px.p(cx.round() - 1 + lean * 2 + (lean == 0 ? 1 : 0), y0 - 1, stalk);
  }

  switch (t.season) {
    case GardenSeason.spring:
      px.ellipse(8, 6.6, 6.2, 1.6, kSoil);
      px.r(3, 7, 10, 1, kSoilDp);
      px.p(6, 6, kSoilLt);
      px.p(11, 6, kSoilLt);
      for (final (x, y) in side
          ? const [(5, 3), (9, 4), (11, 5)]
          : const [(3, 5), (6, 4), (11, 3)]) {
        px.r(x, y + 1, 1, 7 - y, r.dark);
        px.p(x - 1, y, r.hi);
        px.p(x, y, r.light);
        px.p(x + 1, y, r.mid);
        px.p(x + (side ? 1 : -1), y + 2, r.light);
      }
    case GardenSeason.summer:
      px.r(2, 6, 12, 2, r.deep);
      px.p(side ? 14 : 1, 6, r.dark);
      px.p(side ? 3 : 12, 5, r.mid);
      const c = (
        Color(0xFFD6FA96),
        Color(0xFFA2E666),
        Color(0xFF68BE46),
        Color(0xFF2E7834)
      );
      if (side) {
        gourd(4.6, 5.2, 2.5, 2.1, c, kOakBark.$4, 0);
        gourd(9.6, 4.9, 3.5, 2.7, c, kOakBark.$4, 1);
      } else {
        gourd(5.0, 5.6, 2.7, 2.0, c, kOakBark.$4, 0);
        gourd(10.4, 5.0, 3.5, 2.6, c, kOakBark.$4, -1);
      }
      // Kabak çiçeği.
      final fx = side ? 13 : 7;
      px.p(fx, 5, kGoldHi);
      px.p(fx + 1, 5, kGoldLt);
      px.p(fx, 6, kGold);
      px.p(fx + 1, 6, const Color(0xFFE8861E));
    case GardenSeason.autumn:
      const c = (
        Color(0xFFFFD878),
        Color(0xFFFFAA3C),
        Color(0xFFEA7C20),
        Color(0xFFC45616)
      );
      const vine = Color(0xFF4A5C22), vineLt = Color(0xFF728A32);
      px.r(2, 6, 12, 2, vine);
      px.p(side ? 13 : 2, 5, vineLt);
      px.p(side ? 1 : 14, 6, vineLt);
      if (side) {
        gourd(4.6, 5.2, 2.6, 2.2, c, vine, 0);
        gourd(9.8, 4.9, 3.6, 2.7, c, vine, 1);
      } else {
        gourd(10.4, 5.0, 3.6, 2.6, c, vine, -1);
        gourd(4.8, 5.6, 2.8, 2.1, c, vine, 0);
      }
    case GardenSeason.winter:
      px.r(2, 7, 12, 1, kSoilDk);
      if (side) {
        px.ellipse(9.8, 5.4, 4.2, 2.5, kSnow);
        px.ellipse(4.8, 6.1, 3.2, 1.8, kSnow);
        px.ellipse(9.2, 4.4, 2.8, 1.3, kWhite);
        px.r(3, 5, 2, 1, kWhite);
        px.r(9, 6, 5, 1, kSnowSh);
      } else {
        px.ellipse(5.0, 6.0, 3.4, 1.9, kSnow);
        px.ellipse(10.4, 5.6, 4.4, 2.3, kSnow);
        px.ellipse(10.0, 4.6, 2.8, 1.2, kWhite);
        px.r(4, 5, 2, 1, kWhite);
        px.r(6, 6, 3, 1, kSnowSh);
      }
      px.r(3, 7, 10, 1, kSnowSh);
      px.r(side ? 9 : 11, 2, 1, 2, kOakBark.$4);
      px.p(side ? 10 : 10, 2, kOakBark.$3);
  }
  px.outline(kInk);
}

// ── Kaya (14×9) ──

void paintRockTurned(GPx px, int v, int dir, GardenTime t) {
  final Stone s = t.winter
      ? const (
          Color(0xFF9EA6B5),
          Color(0xFF8890A0),
          Color(0xFF6F7788),
          Color(0xFF555D6E),
          Color(0xFF3E4554)
        )
      : const (
          Color(0xFFDFD8C8),
          Color(0xFFC8C0B0),
          Color(0xFFA59C8C),
          Color(0xFF7D7567),
          Color(0xFF595247)
        );
  final (moss, mossHi, mossDk) = switch (t.season) {
    GardenSeason.autumn => (
        const Color(0xFF8A9438),
        const Color(0xFFAAB44A),
        const Color(0xFF606824)
      ),
    GardenSeason.winter => (s.$3, s.$3, s.$4),
    _ => (
        const Color(0xFF58B14C),
        const Color(0xFF7FD15E),
        const Color(0xFF3C8A36)
      ),
  };
  final rows = switch ((dir, v)) {
    // Yan: dik ön yüz sağda, sırtı sola iner; yavru taş önde.
    (1, 0) => const [
        '.....nnhl...',
        '...hnnmllmd.',
        '..hhlllmmdd.',
        '.hhllpmmddp.',
        '.llllmpmddp.',
        'lhlmmmmpddpp',
        'mmddppppppp.',
      ],
    (1, _) => const [
        '...hhl......',
        '..nnhlld....',
        '..nmlllmdd..',
        '.hhllpmmdddp',
        '.hlllmpmdhld',
        '.llmmmmpdlmd',
        '.pppppppppp.',
      ],
    // Arka: geniş sırt, ortasında derin çatlak, yosun sağda.
    (_, 0) => const [
        '....hhllnn..',
        '..hhhlllnnm.',
        '.hhllpmmmkdd',
        '.hlllmpmmddp',
        'hlkllmpmddpp',
        'llkdmmmpddpp',
        '.ppppppppp..',
      ],
    _ => const [
        '......hhl...',
        '.....hhllnn.',
        '..hlhhlllnkd',
        '.hhllhlpmmdd',
        '.hllmllmpmdd',
        '.lmmdlmmmpdp',
        '.ppppppppppp',
      ],
  };
  stamp(px, 1, 1, rows, {
    'h': s.$1,
    'l': s.$2,
    'm': s.$3,
    'd': s.$4,
    'p': s.$5,
    'n': mossHi,
    'k': dir == 1 ? moss : mossDk,
  });
  if (t.winter) {
    snowOn(px, 2, 11, y1: 5, deep: (x) => (x + v + dir) % 4 != 0);
  } else {
    // Yosunun kenarı.
    for (final (x, y)
        in dir == 1 ? const [(4, 3), (3, 4)] : const [(11, 3), (10, 2)]) {
      if (px.c.pixel(x, y).a > 0) px.p(x, y, moss);
    }
    if (t.season == GardenSeason.autumn) {
      px.r(dir == 1 ? 7 : 4, dir == 1 ? 4 : 5, 2, 1, const Color(0xFFE0812B));
    }
  }
  px.outline(kInkWarm);
}

// ── Mantarlar (11×8) ──

void paintMushroomsTurned(GPx px, int dir, GardenTime t) {
  final side = dir == 1;
  const cap = Color(0xFFE23A4A), hi = Color(0xFFFF7A86);
  const dk = Color(0xFFB02636), spot = Color(0xFFFFF8EC);
  void big(int x, int y, int h) {
    px.r(x + 2, y + 3, 2, h, kCream);
    px.r(x + 3, y + 3, 1, h, kCreamDk);
    px.r(x, y + 1, 6, 2, cap);
    px.r(x + 1, y, 4, 1, t.winter ? kWhite : hi);
    if (t.winter) px.r(x, y + 1, 5, 1, kSnow);
    px.r(x + 4, y + 2, 2, 1, dk);
    // Benekler dönüşle yer değiştirir; yanda şapkanın altı sağda görünür.
    if (side) {
      px.p(x + 2, y + (t.winter ? 2 : 1), spot);
      px.p(x + 4, y + 2, spot);
      px.p(x + 5, y + 2, kCreamDk);
    } else {
      px.p(x + 1, y + 2, spot);
      px.p(x + 3, y + 1, spot);
    }
  }

  void small(int x, int y, int h) {
    px.r(x + 1, y + 2, 1, h, kCream);
    px.p(x + 1, y, t.winter ? kWhite : hi);
    px.r(x, y + 1, 3, 1, t.winter ? kSnow : cap);
    if (t.winter) {
      px.r(x, y + 2, 3, 1, cap);
      px.p(x + 2, y + 2, dk);
    } else {
      px.p(x + (side ? 0 : 1), y + 1, spot);
      px.p(x + 2, y + 1, dk);
    }
  }

  switch (t.season) {
    case GardenSeason.autumn:
      if (side) {
        small(1, 3, 2);
        big(4, 1, 3);
        small(3, 4, 1);
      } else {
        small(7, 2, 3);
        big(2, 1, 3);
        small(7, 4, 1);
      }
      px.p(side ? 8 : 1, 6, const Color(0xFF7B8C3B));
      px.p(side ? 2 : 5, 6, const Color(0xFF566628));
    case GardenSeason.winter:
      px.r(2, 6, 7, 1, kSnowSh);
      px.r(3, 5, 5, 1, kSnow);
      if (side) {
        big(4, 1, 2);
        small(1, 3, 1);
      } else {
        small(1, 2, 2);
        big(4, 2, 1);
      }
      px.r(side ? 2 : 5, 6, 3, 1, kSnow);
    default:
      // Orta boy mantar ve yanında tomurcuk.
      final x = side ? 4 : 3;
      px.r(x + 1, 5, 2, 2, kCream);
      px.p(x + 2, 6, kCreamDk);
      px.r(x, 3, 4, 2, cap);
      px.r(x + 1, side ? 2 : 3, 2, 1, hi);
      px.p(x + 3, 4, dk);
      px.p(side ? x + 3 : x + 1, side ? 3 : 4, spot);
      px.p(side ? x + 1 : x + 3, side ? 4 : 3, spot);
      small(side ? 1 : 7, side ? 4 : 3, side ? 1 : 2);
      px.p(side ? 4 : 1, 6, const Color(0xFF3C8A36));
      px.p(side ? 9 : 7, 6, const Color(0xFF58B14C));
      px.p(side ? 1 : 8, 6, const Color(0xFF3C8A36));
  }
  px.outline(kInkWarm);
}

// ── Yaprak yığını (18×9) ──

void paintLeafPileTurned(GPx px, int dir, GardenTime t) {
  final side = dir == 1;
  final cols = switch (t.season) {
    GardenSeason.autumn => const [kLeafO, kLeafR, kLeafY, kLeafB],
    GardenSeason.winter => const [kLeafB, kLeafO, kLeafB, kLeafR],
    _ => const [kLeafB, kLeafO, Color(0xFF6A7A3A), kLeafB],
  };
  // Yandan tepe sağa kayar, sola yayılır; arkadan iki tümsek.
  bool inside(int x, int y) {
    bool el(double cx, double cy, double rx, double ry) =>
        pow((x + .5 - cx) / rx, 2) + pow((y + .5 - cy) / ry, 2) <= 1;
    return side
        ? el(10.6, 4.8, 5.4, 3.7) || el(6.4, 6.4, 5.2, 2.2)
        : el(6.0, 4.9, 4.6, 3.3) || el(11.6, 5.6, 4.9, 2.8);
  }

  for (var y = 1; y <= 7; y++) {
    for (var x = 1; x <= 16; x++) {
      if (!inside(x, y)) continue;
      var c = cols[natureHash(x ~/ 2 + (side ? 40 : 0), y) % 4];
      if (!inside(x - 1, y - 1)) c = Color.lerp(c, kWhite, .28)!;
      if (!inside(x + 1, y + 1)) c = Color.lerp(c, kInk, .3)!;
      px.p(x, y, c);
      if (t.winter && y <= 4 && !(side ? x < 6 && y == 4 : x == 9)) {
        px.p(x, y, (x * 2 + y) % 6 == 0 ? kSnowSh : kSnow);
      }
    }
  }
  if (t.season == GardenSeason.autumn) {
    // Yığından taşan iri yaprak ve sapı.
    final x = side ? 3 : 14;
    px.r(x, 4, 2, 1, kLeafR);
    px.p(x + (side ? 0 : 1), 3, kLeafY);
    px.p(x + (side ? -1 : 2), 3, kOakBark.$4);
  }
  px.outline(kInk);
}

// ── Engeller ──

const _gDk = [
  Color(0xFF4A402A),
  Color(0xFF2F6E2A),
  Color(0xFF225220),
  Color(0xFF5A4C24)
];
const _gMd = [
  Color(0xFF6C5F42),
  Color(0xFF4FA040),
  Color(0xFF3E8C34),
  Color(0xFF887236)
];
const _gLt = [
  Color(0xFF8C7E5E),
  Color(0xFFA6E076),
  Color(0xFF7EC85A),
  Color(0xFFB4984C)
];

/// Yabani ot (14×10).
void paintWeedsTurned(GPx px, int v, int dir, GardenTime t) {
  final s = t.season.index;
  final dk = _gDk[s], md = _gMd[s], lt = _gLt[s];
  // Ot uçları (dip x, uç x, uç y) ve karahindibalar (dip x, baş x, baş y).
  final (blades, heads) = switch ((dir, v)) {
    (1, 0) => (
        const [(3, 1, 5), (4, 4, 3), (8, 9, 4), (9, 12, 5), (7, 7, 5)],
        const [(6, 6, 1)]
      ),
    (1, 1) => (
        const [(3, 2, 4), (5, 5, 5), (8, 7, 4), (10, 12, 6)],
        const [(9, 10, 1), (4, 4, 3)]
      ),
    (1, _) => (
        const [(2, 1, 6), (6, 5, 4), (8, 8, 5), (10, 12, 4)],
        const [(4, 3, 2)]
      ),
    (_, 0) => (
        const [(2, 1, 6), (5, 6, 3), (7, 8, 5), (9, 10, 3), (11, 12, 5)],
        const [(4, 3, 2)]
      ),
    (_, 1) => (
        const [(3, 1, 5), (6, 6, 4), (7, 8, 3), (10, 11, 5)],
        const [(9, 10, 2), (4, 3, 4)]
      ),
    _ => (
        const [(3, 2, 3), (5, 5, 5), (9, 9, 6), (11, 12, 6)],
        const [(8, 8, 1), (6, 6, 5)]
      ),
  };
  px.r(2, 8, 9, 1, dk);
  px.r(1 + (v + dir) % 2, 7, 11, 1, md);
  px.p(dir == 1 ? 7 : 4, 8, kSoilDk);
  for (final (i, (x0, x1, y1)) in blades.indexed) {
    px.line(x0, 7, x1, y1, i.isEven ? md : dk);
    px.p(x0 + 1, 6, dk);
    px.p(x1, y1, lt);
  }
  for (final (i, (x0, x, y)) in heads.indexed) {
    px.line(x0, 7, x, y + 2, i.isEven ? dk : md);
    final (a, b, c) = switch (t.season) {
      GardenSeason.winter => (kWhite, kSnowSh, const Color(0xFF887236)),
      GardenSeason.autumn => (_gLt[3], kLeafY, kLeafO),
      GardenSeason.summer when i == 1 || v == 2 => (kWhite, kSnow, kSnowSh),
      _ => (
          const Color(0xFFFFF08A),
          const Color(0xFFF6CA2A),
          const Color(0xFFD9822B)
        ),
    };
    px.p(x, y, a);
    px.p(x - 1, y + 1, b);
    px.p(x, y + 1, dir == 1 ? b : _gMd[s]);
    px.p(x + 1, y + 1, c);
  }
  if (t.winter) {
    px.r(dir == 1 ? 1 : 3, 7, 4, 1, kSnow);
    px.r(8, 7, 4, 1, kSnow);
    px.r(dir == 1 ? 7 : 2, 8, 4, 1, kSnowSh);
  } else if (t.season == GardenSeason.autumn) {
    px.p(dir == 1 ? 3 : 9, 7, kLeafO);
    px.p(dir == 1 ? 8 : 5, 8, kLeafR);
    px.p(dir == 1 ? 11 : 2, 7, kLeafY);
  }
  px.outline(kInk);
}

/// Taşlar (14×9).
void paintStonesTurned(GPx px, int v, int dir, GardenTime t) {
  const s = (
    Color(0xFFE2E6EC),
    Color(0xFFC2C8D0),
    Color(0xFF989EA6),
    Color(0xFF6E737C),
    Color(0xFF52565E)
  );
  // (x, y, en, boy, sol köşe, sağ köşe); arkadan öne.
  final all = switch ((dir, v)) {
    (1, 0) => const [
        (6, 2, 5, 5, 1, 1),
        (1, 4, 5, 4, 1, 1),
        (9, 5, 4, 3, 1, 1),
        (5, 6, 3, 2, 1, 0)
      ],
    (1, 1) => const [
        (3, 1, 5, 6, 1, 1),
        (8, 4, 5, 4, 1, 1),
        (1, 5, 4, 3, 1, 1),
        (6, 6, 3, 2, 0, 1)
      ],
    (1, _) => const [
        (8, 2, 4, 5, 1, 1),
        (3, 3, 5, 5, 1, 1),
        (1, 6, 3, 2, 1, 0),
        (9, 5, 4, 3, 1, 1)
      ],
    (_, 0) => const [
        (1, 4, 4, 4, 1, 1),
        (5, 2, 7, 6, 1, 1),
        (10, 6, 3, 2, 0, 1)
      ],
    (_, 1) => const [
        (7, 4, 6, 4, 1, 1),
        (2, 1, 6, 7, 1, 1),
        (6, 6, 2, 2, 0, 0)
      ],
    _ => const [
        (1, 5, 4, 3, 1, 1),
        (9, 4, 4, 4, 1, 1),
        (5, 2, 5, 6, 1, 1),
        (3, 6, 3, 2, 1, 0)
      ],
  };
  for (final (i, (x, y, w, h, l, r)) in all.indexed) {
    if (i > 0) px.r(x, y + max(l, 1), w, h - max(l, 1), s.$5);
    boulder(px, x + (i > 0 ? 1 : 0), y, w - (i > 0 ? 1 : 0), h, s,
        cutL: l, cutR: r);
  }
  // En iri taşta çatlak.
  final (bx, by, bw, bh, _, _) =
      all.reduce((a, b) => a.$3 * a.$4 >= b.$3 * b.$4 ? a : b);
  px.p(bx + bw ~/ 2, by + bh ~/ 2, s.$4);
  px.p(bx + bw ~/ 2 + (dir == 1 ? 1 : -1), by + bh ~/ 2 + 1, s.$5);
  if (t.winter) {
    snowOn(px, 1, 12, y1: 6, deep: (x) => (x + v) % 4 == dir);
  } else {
    final (a, b) = switch (t.season) {
      GardenSeason.autumn => (kLeafO, kLeafR),
      GardenSeason.spring => (const Color(0xFF7EC85A), const Color(0xFFF28AB0)),
      _ => (const Color(0xFF4FA040), const Color(0xFF2F6E2A)),
    };
    for (final (i, (x, y)) in (dir == 1
            ? const [(5, 7), (9, 5), (12, 7)]
            : const [(1, 7), (6, 4), (9, 7)])
        .indexed) {
      px.p(x, y, i.isEven ? a : b);
    }
  }
  px.outline(kInk);
}

/// Köstebek yuvası (12×8).
void paintMolehillTurned(GPx px, int v, int dir, GardenTime t) {
  const dp = Color(0xFF3A2114), dk = Color(0xFF54321E), md = Color(0xFF73482C);
  final hi = t.season == GardenSeason.summer
      ? const Color(0xFFB27B52)
      : const Color(0xFF94603D);
  // Her satırın (sol, sağ) kenarı, y = 1'den.
  final rows = switch ((dir, v)) {
    (1, 0) => const [(6, 7), (5, 8), (4, 9), (2, 9), (1, 10), (1, 10)],
    (1, 1) => const [(6, 8), (6, 9), (3, 9), (2, 10), (1, 10), (1, 10)],
    (1, _) => const [(3, 5), (3, 7), (2, 8), (2, 9), (1, 9), (1, 10)],
    (_, 0) => const [(4, 5), (3, 6), (2, 8), (2, 9), (1, 10), (1, 10)],
    (_, 1) => const [(7, 8), (6, 9), (2, 9), (1, 9), (1, 10), (1, 10)],
    _ => const [(4, 7), (3, 8), (3, 9), (2, 10), (1, 10), (2, 10)],
  };
  for (final (j, (a, b)) in rows.indexed) {
    for (var x = a; x <= b; x++) {
      final u = (x - a) / (b - a);
      final n = natureHash(x + dir * 17 + v * 7, j);
      px.p(
          x,
          j + 1,
          j == 5
              ? (n < 30 ? dp : dk)
              : u < .28
                  ? hi
                  : u < .68
                      ? (n < 16 ? dk : md)
                      : (n > 80 ? md : dk));
    }
  }
  // Oyuk yanda öne (sağa) bakar; arkadan yalnız atılmış toprak görünür.
  if (dir == 1) {
    final x = rows[2].$2 - 1;
    px.r(x - 1, 4, 2, 2, dp);
    px.p(x - 2, 5, dp);
    px.p(x + 1, 6, hi);
  } else {
    px.p(rows[1].$1 + 2, 3, dp);
    px.p(3, 5, hi);
    px.p(8, 5, hi);
    px.p(9, 6, md);
  }
  if (v == 0) px.p(dir == 1 ? 3 : 7, 5, const Color(0xFFC2C8D0));
  if (v == 2) {
    px.p(dir == 1 ? 9 : 2, 3, const Color(0xFFA36D46));
    px.p(dir == 1 ? 10 : 1, 2, const Color(0xFF7D4E30));
  }
  if (t.winter) {
    for (final (j, (a, b)) in rows.indexed) {
      if (j > 2) break;
      final n = j == 2 ? (b - a) ~/ 2 : b - a;
      px.r(a, j + 1, n + 1, 1, j == 0 ? kWhite : (j == 1 ? kSnow : kSnowSh));
    }
  } else {
    final (a, b) = switch (t.season) {
      GardenSeason.autumn => (kLeafO, kLeafR),
      GardenSeason.spring => (const Color(0xFF7EC85A), const Color(0xFFF28AB0)),
      _ => (const Color(0xFF2F6E2A), const Color(0xFF4FA040)),
    };
    px.p(1, 6, a);
    px.p(10, 6, dir == 1 ? a : b);
    px.p(dir == 1 ? 2 : 10, 5, b);
  }
  px.outline(kInk);
}

/// Mantar halkası (16×8): halka döner, iri mantar yer değiştirir.
void paintMushroomRingTurned(GPx px, int v, int dir, GardenTime t) {
  const red = (Color(0xFFD9364A), Color(0xFFFF7A88), Color(0xFF9E1F2E));
  const honey = (Color(0xFFD08A3C), Color(0xFFF2BE72), Color(0xFF94561E));
  const gold = (Color(0xFFE8A632), Color(0xFFFFD86E), Color(0xFFB47218));
  const brick = (Color(0xFFD25644), Color(0xFFF08674), Color(0xFF963426));
  final (a, b) = switch (v) {
    0 => (red, red),
    1 => (honey, honey),
    _ => (gold, brick),
  };
  // (x, tepe y, iri mi); arkadan öne.
  final at = switch ((dir, v)) {
    (1, 0) => const [
        (8, 1, false),
        (3, 2, false),
        (12, 2, true),
        (5, 4, false),
        (10, 4, false)
      ],
    (1, 1) => const [
        (5, 1, false),
        (9, 1, false),
        (2, 3, false),
        (12, 3, false),
        (6, 3, true)
      ],
    (1, _) => const [
        (4, 1, false),
        (9, 1, false),
        (12, 2, true),
        (2, 4, false),
        (7, 4, false)
      ],
    (_, 0) => const [
        (7, 1, true),
        (2, 2, false),
        (13, 2, false),
        (4, 4, false),
        (11, 4, false)
      ],
    (_, 1) => const [
        (5, 1, false),
        (10, 1, true),
        (2, 3, false),
        (13, 4, false),
        (7, 4, false)
      ],
    _ => const [
        (5, 1, false),
        (10, 1, false),
        (2, 3, true),
        (13, 3, false),
        (8, 4, false)
      ],
  };
  final (g1, g2) = switch (t.season) {
    GardenSeason.spring => (const Color(0xFF7EC85A), const Color(0xFF4FA040)),
    GardenSeason.summer => (const Color(0xFF4FA040), const Color(0xFF2F6E2A)),
    GardenSeason.autumn => (kLeafO, kLeafY),
    GardenSeason.winter => (kSnow, kSnowSh),
  };
  for (final (i, (x, y, big)) in at.indexed) {
    final (cap, hi, dk) = i.isEven ? a : b;
    final w = big ? 4 : 3;
    px.r(x, y, big ? 2 : 1, 1, t.winter ? kWhite : hi);
    px.r(x - 1, y + 1, w, 1, cap);
    px.p(x + w - 2, y + 1, dk);
    if (big || i.isEven) px.p(x, y + 1, v == 1 ? kCream : kWhite);
    px.r(x, y + 2, 1, big ? 2 : 1, kCream);
    if (big) px.r(x + 1, y + 2, 1, 2, kCreamDk);
    px.p(x + (i.isEven ? 1 : -1) * (big && i.isEven ? 2 : 1), y + (big ? 3 : 2),
        i.isEven ? g1 : g2);
  }
  px.outline(kInk);
}
