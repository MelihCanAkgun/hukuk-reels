// Sıra hâlindeki bitkilerin yan ve arka görünümleri: kır çiçekleri, çiçek
// tarhı, lavanta, lale tarhı, saksı kasası, kalp tarhı, devrik ağaç, kuru dal.
//
// Yatay sıra yan dönünce derinliğe uzanır: ekranda dar ve uzundur. Bitkiler
// arkadan öne (yukarıdan aşağıya) çizilir, öndeki arkadakinin dibini örter.

import 'dart:math';
import 'dart:ui';

import 'garden_decor_nature.dart';
import 'garden_px.dart';
import 'garden_side_nature_kit.dart';
import 'garden_time.dart';

// ── Kır çiçekleri (yan 10×18, arka 12×10) ──

enum _Head { daisy, tulip, sun }

/// Varyantın mevsim çiçekleri (paintFlowers ile aynı renkler).
List<(_Head, Petals)> _wild(GardenTime t, int v) {
  const brown = Color(0xFF5A3420), brownLt = Color(0xFF7A4A2E);
  const gold = Color(0xFFFFD24A), goldLt = Color(0xFFFFEC94);
  const pal = (kWhite, Color(0xFFE6ECF2), gold);
  const blue = (Color(0xFFC2D6FF), Color(0xFF8AA8FF), kWhite);
  const corn = (Color(0xFF8EC2FF), Color(0xFF3E7AE0), Color(0xFF1A3678));
  const sun = (goldLt, gold, brown);
  return switch ((t.season, v)) {
    (GardenSeason.spring, 0) => const [
        (_Head.tulip, (Color(0xFFFFB0C6), Color(0xFFFF6B96), kWhite)),
        (_Head.tulip, (Color(0xFFF08892), Color(0xFFE23A4A), kWhite)),
        (_Head.tulip, (Color(0xFFFFC8DB), Color(0xFFFF9EC0), kWhite)),
      ],
    (GardenSeason.spring, 1) => const [(_Head.daisy, pal)],
    (GardenSeason.spring, 2) => const [
        (_Head.tulip, (Color(0xFFFFE595), gold, kWhite)),
        (_Head.tulip, (Color(0xFFFFB59E), Color(0xFFFF7A52), kWhite)),
      ],
    (GardenSeason.spring, _) => const [
        (_Head.daisy, blue),
        (_Head.daisy, (Color(0xFFDDC8FF), Color(0xFFB492FF), gold)),
      ],
    (GardenSeason.summer, 0) => const [
        (_Head.sun, sun),
        (_Head.daisy, sun),
      ],
    (GardenSeason.summer, 1) => const [(_Head.daisy, corn)],
    (GardenSeason.summer, 2) => const [
        (_Head.daisy, sun),
        (_Head.daisy, (Color(0xFFFFB85C), Color(0xFFFF822E), brownLt)),
      ],
    (GardenSeason.summer, _) => const [
        (_Head.daisy, (Color(0xFF8EC0FF), Color(0xFF4A86E8), kWhite)),
        (
          _Head.daisy,
          (Color(0xFFFF7A86), Color(0xFFE23A4A), Color(0xFF262430))
        ),
        (_Head.daisy, (goldLt, gold, brownLt)),
      ],
    (_, 0) => const [
        (_Head.daisy, (Color(0xFFC29BFF), Color(0xFF905CD4), gold)),
        (_Head.daisy, (Color(0xFFB588FF), Color(0xFF7D48C4), gold)),
      ],
    (_, 1) => const [
        (_Head.daisy, (Color(0xFFF590B8), Color(0xFFD25288), gold)),
        (_Head.daisy, (Color(0xFFEE7AA8), Color(0xFFC23E78), gold)),
      ],
    (_, 2) => const [
        (_Head.daisy, (Color(0xFFFFC054), Color(0xFFE68C28), brownLt)),
        (_Head.daisy, (Color(0xFFFFA844), Color(0xFFD86C24), brownLt)),
      ],
    _ => const [
        (_Head.daisy, (Color(0xFFD8B8FF), Color(0xFFAA7AE8), gold)),
        (_Head.daisy, (Color(0xFFE86A84), Color(0xFFBA3858), gold)),
        (_Head.daisy, (Color(0xFFFFCA64), Color(0xFFE69A32), brownLt)),
      ],
  };
}

void _wildHead(GPx px, int x, int y, (_Head, Petals) f, int dir, Color stem) {
  final (shape, c) = f;
  switch (shape) {
    case _Head.daisy:
      turnedBloom(px, x, y, c, dir, stem);
    case _Head.tulip:
      px.p(x - 1, y - 1, c.$1);
      px.p(dir == 1 ? x : x + 1, y - 1, c.$2);
      px.r(x - 1, y, dir == 1 ? 2 : 3, 2, c.$2);
      px.p(x - 1, y, c.$1);
      px.p(x, y + 1, Color.lerp(c.$2, kInk, .22)!);
    case _Head.sun:
      // Yandan ince teker, arkadan yeşil çanaklı taç.
      if (dir == 1) {
        px.r(x - 1, y - 1, 2, 4, c.$2);
        px.r(x, y - 2, 1, 1, c.$1);
        px.p(x - 1, y - 1, c.$1);
        px.r(x + 1, y - 1, 1, 3, c.$3);
        px.p(x - 1, y + 1, stem);
      } else {
        px.r(x - 1, y - 1, 4, 2, c.$2);
        px.r(x, y - 2, 2, 4, c.$2);
        px.p(x, y - 2, c.$1);
        px.p(x - 1, y - 1, c.$1);
        px.r(x, y - 1, 2, 2, stem);
        px.p(x, y - 1, const Color(0xFF7FD15E));
      }
  }
}

void paintWildFlowersTurned(GPx px, int v, int dir, GardenTime t) {
  final side = dir == 1;
  if (t.winter) {
    _winterWild(px, v, side, t);
    px.outline(kInkWarm);
    return;
  }
  final (dk, md, lt) = t.season == GardenSeason.autumn
      ? (
          const Color(0xFF566628),
          const Color(0xFF7B8C3B),
          const Color(0xFF9EAB4E)
        )
      : (
          const Color(0xFF3C8A36),
          const Color(0xFF58B14C),
          const Color(0xFF7FD15E)
        );
  final stem = t.season == GardenSeason.autumn ? dk : const Color(0xFF2E7A33);
  final heads = _wild(t, v);

  if (side) {
    // Öndeki üç çiçek arka arkaya dizilir: her birinin kendi yaprak tutamı
    // vardır, aralarından çimen görünür.
    final at = v.isEven
        ? const [(4, 6), (6, 11), (4, 16)]
        : const [(6, 6), (4, 11), (6, 16)];
    for (final (i, (x, base)) in at.indexed) {
      px.r(x - 2, base - 1, 5, 2, dk);
      px.r(x - 2, base - 1, 3, 1, md);
      px.p(x + (i.isEven ? 2 : -2), base - 2, md);
      px.p(x - 1, base, lt);
      px.r(x, base - 3, 1, 3, stem);
      _wildHead(px, x, base - 4, heads[i % heads.length], 1, stem);
    }
  } else {
    px.r(2, 7, 8, 2, dk);
    px.r(v.isEven ? 4 : 3, 6, 5, 2, md);
    px.p(v.isEven ? 7 : 4, 6, lt);
    px.p(2, 8, md);
    px.p(v.isEven ? 3 : 9, 6, dk);
    // Arkadan bakınca sıra tersine döner; öndeki kısa, arkadaki uzundur.
    final at = switch (v) {
      0 => const [(5, 2), (9, 3), (2, 4)],
      1 => const [(4, 2), (8, 2), (6, 5)],
      2 => const [(3, 2), (7, 3), (9, 5)],
      _ => const [(5, 2), (9, 3), (3, 5)],
    };
    final n = v == 2 ? 2 : 3;
    for (var i = 0; i < n; i++) {
      final (x, y) = at[i];
      px.line(x, y + 1, x, 7, stem);
    }
    for (var i = 0; i < n; i++) {
      final (x, y) = at[i];
      _wildHead(px, x, y, heads[(n - 1 - i) % heads.length], 2, stem);
    }
    px.p(4, 7, lt);
  }
  px.outline(kInkWarm);
}

void _winterWild(GPx px, int v, bool side, GardenTime t) {
  const stem = Color(0xFF3E8454), stemHi = Color(0xFF62AD74);
  const green = Color(0xFF2F7D4A), greenLt = Color(0xFF4CA864);
  const greenDk = Color(0xFF1F5A34);
  if (side) {
    // Uzunlamasına ince kar sırtı; aralarından yapraklar görünür.
    const deep = Color(0xFF2C5E3C), fresh = Color(0xFF4A8A54);
    for (var y = 5; y <= 16; y++) {
      final end = y == 5 || y == 16, gap = y == 8 || y == 12;
      final x0 = end || gap ? 4 : (y % 5 < 2 ? 2 : 3);
      final x1 = end || gap ? 6 : (y % 4 < 2 ? 7 : 6);
      px.r(x0, y, x1 - x0 + 1, 1, kSnow);
      if (!end) px.r(x0, y, 2, 1, kWhite);
      px.r(x1 - 1, y, 2, 1, kSnowSh);
      if (gap) {
        px.r(2, y, 2, 1, deep);
        px.r(7, y, 1, 1, fresh);
      } else if (y % 5 == 1) {
        px.p(x0 - 1, y, fresh);
        px.p(x1 + 1, y, deep);
      }
    }
  } else {
    px.r(4, 7, 5, 1, kWhite);
    px.r(2, 8, 8, 1, kSnow);
    px.r(5, 8, 5, 1, kSnowSh);
  }
  void drop(int x, int y, int s) {
    // Boynu [s] yanına eğik kardelen.
    px.r(x, y, 1, 4, stem);
    px.p(x, y, stemHi);
    px.p(x + s, y, stem);
    px.p(x + s, y + 1, kWhite);
    px.p(x + s, y + 2, kSnowSh);
  }

  void holly(int x, int y, bool berry) {
    px.r(x - 1, y, 3, 2, green);
    px.p(x - 2, y - 1, greenLt);
    px.p(x + 2, y - 1, green);
    px.p(x, y - 1, greenLt);
    px.p(x + 1, y + 1, greenDk);
    if (berry) {
      px.p(x, y, kRedLt);
      px.p(x + 1, y, const Color(0xFFE23A4A));
    }
  }

  if (v.isEven) {
    if (side) {
      drop(4, 3, 1);
      drop(6, 7, 1);
      drop(3, 11, 1);
      if (v == 2) drop(6, 12, 1);
    } else {
      drop(8, 3, -1);
      if (v == 2) {
        drop(3, 4, -1);
      } else {
        drop(5, 4, -1);
      }
    }
  } else if (side) {
    holly(5, 5, true);
    holly(4, 9, v == 3 || t.christmas);
    holly(6, 14, true);
  } else {
    holly(4, 4, v == 3);
    holly(7, 5, true);
    if (v == 3 || t.christmas) px.p(4, 6, const Color(0xFFE23A4A));
  }
}

// ── Çiçek tarhı (yan 14×28, arka 26×12) ──

/// Taş kenarlı oval yatak: ön kenarda taşın yüzü, yanlarda yalnız üstü görünür.
void _stoneOval(GPx px, double cx, double cy, double rx, double ry, int v,
    GardenTime t, int phase) {
  final (hi, lt, md, dk, dp) = natureFlowerBedRim(v, t);
  px.ellipse(cx, cy + 1.6, rx, ry, dk);
  for (var y = 0; y < px.c.height; y++) {
    for (var x = 0; x < px.c.width; x++) {
      final u = (x + .5 - cx) / rx, w = (y + .5 - cy) / ry;
      if (u * u + w * w > 1) {
        // Ön yüz: taş derzleri.
        final below = (y - 1.1 - cy) / ry;
        if (y > cy && u * u + below * below <= 1) {
          px.p(x, y, (x + phase) % 4 == 0 ? dp : (u > .2 ? dp : dk));
        }
        continue;
      }
      final a = atan2(w * ry, u * rx);
      final joint = ((a + pi) * (rx + ry) / 2 / 3.6 + phase * .5) % 1 < .24;
      px.p(
          x,
          y,
          joint
              ? dk
              : u + w < -.7
                  ? hi
                  : u + w < .3
                      ? lt
                      : md);
    }
  }
  px.ellipse(cx, cy, rx - 1.7, ry - 1.3, t.winter ? kSoilDk : kSoil);
  px.ellipse(cx + .2, cy + .3, rx - 2.4, ry - 1.9, kSoilDp);
}

void paintFlowerBedTurned(GPx px, int v, int dir, GardenTime t) {
  final side = dir == 1;
  if (side) {
    _stoneOval(px, 7, 14.4, 5.9, 11.6, v, t, v);
  } else {
    // Arkadan: aynı taş çember, derzleri kaymış.
    _stoneOval(px, 13, 6.8, 11.8, 3.0, v, t, v + 2);
  }
  final ramp = natureBushRamp(t.season);
  if (t.winter) {
    if (side) {
      px.ellipse(6.8, 13.2, 4.0, 9.4, kSnow);
      px.ellipse(6.0, 10.5, 2.4, 6.0, kWhite);
      px.ellipse(8.6, 19.0, 2.0, 3.6, kSnowSh);
      px.r(3, 23, 3, 1, kWhite);
      px.r(8, 4, 2, 1, kSnow);
    } else {
      px.ellipse(13.8, 5.8, 9.0, 2.0, kSnow);
      px.ellipse(15.4, 5.0, 5.4, 1.2, kWhite);
      px.ellipse(8.4, 6.4, 3.4, 1.2, kSnowSh);
      px.r(3, 7, 3, 1, kWhite);
    }
    final at = side
        ? const [(5, 4), (8, 9), (5, 14), (8, 19)]
        : const [(18, 3), (12, 2), (7, 3)];
    for (final (i, (x, y)) in at.indexed) {
      switch (v) {
        case 0:
          px.r(x - 1, y, 4, 3, ramp.dark);
          px.r(x, y, 2, 1, ramp.light);
          px.p(x, y + 1, ramp.mid);
          px.p(x + (i.isEven ? 2 : 0), y + 1, kRed);
          px.p(x + 1, y + 1, kRedLt);
        case 1:
          px.r(x, y - 1, 1, 4, ramp.light);
          px.p(x + 1, y - 1, kWhite);
          px.p(x + 1, y, kSnowSh);
        default:
          // Karda yatan alçak çam dalı.
          px.r(x - 2, y + 1, 5, 2, ramp.dark);
          px.r(x - 1, y + 1, 3, 1, ramp.light);
          px.r(x - 1, y, 2, 1, kWhite);
      }
    }
    px.outline(kInk);
    return;
  }

  final pal = natureFlowerBedPalette(v, t);
  if (side) {
    px.ellipse(7, 14.2, 3.9, 9.8, ramp.deep);
    px.ellipse(6.6, 13.4, 3.1, 9.0, ramp.mid);
    for (final (x, y) in const [(4, 8), (8, 8), (6, 12), (4, 15), (8, 21)]) {
      px.r(x, y, 2, 1, ramp.light);
    }
    final at = switch (v) {
      0 => const [
          (5, 3),
          (8, 5),
          (5, 8),
          (9, 11),
          (5, 13),
          (8, 16),
          (5, 19),
          (8, 22)
        ],
      1 => const [
          (8, 3),
          (5, 5),
          (9, 8),
          (5, 11),
          (8, 13),
          (4, 16),
          (8, 19),
          (5, 22)
        ],
      _ => const [
          (6, 3),
          (9, 6),
          (5, 8),
          (8, 11),
          (4, 13),
          (8, 16),
          (5, 18),
          (8, 22)
        ],
    };
    for (final (i, (x, y)) in at.indexed) {
      px.r(x - 1, y + 1, 3, 2, ramp.deep);
      turnedBloom(px, x, y, pal[i % pal.length], 1, ramp.dark);
    }
    px.p(3, 24, ramp.mid);
    px.p(10, 23, ramp.dark);
  } else {
    px.ellipse(13, 5.5, 8.8, 1.9, ramp.deep);
    px.ellipse(13.6, 5.0, 7.6, 1.5, ramp.mid);
    for (final x in const [7, 11, 15, 19]) {
      px.p(x, 4, ramp.light);
    }
    // Arkadakiler uzun, öndekiler kısa; başlar öbür yana bakar.
    final at = switch (v) {
      0 => const [(8, 2), (12, 3), (16, 2), (19, 4), (6, 4), (14, 5), (10, 5)],
      1 => const [(8, 3), (12, 2), (16, 3), (20, 4), (5, 4), (15, 5), (10, 5)],
      _ => const [(7, 2), (11, 4), (15, 2), (19, 3), (5, 4), (17, 5), (13, 5)],
    };
    for (final (i, (x, y)) in at.indexed) {
      px.p(x, y + 2, ramp.deep);
      turnedBloom(px, x, y, pal[(i + 1) % pal.length], 2, ramp.dark);
    }
    px.p(20, 7, ramp.mid);
    px.p(5, 7, ramp.dark);
  }
  px.outline(kInk);
}

// ── Lavanta sırası (yan 10×28, arka 24×10) ──

void paintLavenderTurned(GPx px, int dir, GardenTime t) {
  const dp = Color(0xFF284838);
  final (dk, md, lt) = t.season == GardenSeason.autumn
      ? (
          const Color(0xFF5A6242),
          const Color(0xFF7B845A),
          const Color(0xFFA0A876)
        )
      : (
          const Color(0xFF3E6A52),
          const Color(0xFF5D8F70),
          const Color(0xFF86B896)
        );

  void spike(int x, int y, int foot, bool tall) {
    switch (t.season) {
      case GardenSeason.spring:
        px.r(x, y + 2, 1, max(1, foot - y - 2), md);
        px.p(x, y + 2, const Color(0xFFCBB4F4));
        if (tall) px.p(x, y + 1, const Color(0xFFE8DCFF));
      case GardenSeason.summer:
        px.r(x, y + 3, 1, max(1, foot - y - 3), dk);
        px.p(x, y, tall ? const Color(0xFFE8D8FF) : const Color(0xFFBC96FF));
        px.p(x, y + 1, const Color(0xFFBC96FF));
        px.p(x, y + 2, const Color(0xFF885CE0));
        px.p(x, y + 3, const Color(0xFF422086));
      case GardenSeason.autumn:
        px.r(x, y + 3, 1, max(1, foot - y - 3), dk);
        px.p(
            x, y + 1, tall ? const Color(0xFFA890B6) : const Color(0xFF826890));
        px.p(x, y + 2, const Color(0xFF826890));
        px.p(x, y + 3, const Color(0xFF5E4A68));
      case GardenSeason.winter:
        px.p(x, y + 2, const Color(0xFFA89EB8));
        px.p(x, y + 3, md);
    }
  }

  /// Bir öbek: (cx, cy) dip ortası.
  void tuft(double cx, double cy, double rx, double ry) {
    px.ellipse(cx, cy, rx, ry, dp);
    px.ellipse(cx - .3, cy - .6, rx - .4, ry - .3, dk);
    if (t.winter) {
      px.ellipse(cx, cy - 1.6, rx - .6, ry - .4, kSnow);
      px.r(cx.round() - 2, cy.round() - 3, 2, 1, kWhite);
      px.p(cx.round() + 1, cy.round() - 2, kSnowSh);
      return;
    }
    px.ellipse(cx - .6, cy - 1.1, rx - 1.2, ry - .7, md);
    px.p(cx.round() - 1, cy.round() - 2, lt);
  }

  if (dir == 1) {
    px.ellipse(5, 16.4, 3.6, 10.2, dp);
    for (final (i, cy) in const [8.6, 13.8, 19.0, 24.2].indexed) {
      final s = i.isEven ? 0 : 1;
      final f = cy.round() - 2;
      // Arkadaki başaklar öbeğin ardından, öndeki ortasından çıkar.
      spike(3 + s, f - 6 + s, f, i.isEven);
      spike(6 + (1 - s), f - 6 + (1 - s), f, i.isOdd);
      tuft(5, cy, 3.9, 2.8);
      spike(4 + s, f - 3, f + 1, true);
      if (!t.winter) spike(2 + s * 5, f - 3 + s, f + 1, false);
    }
  } else {
    for (final cx in const [4.5, 9.5, 14.5, 19.5]) {
      tuft(cx, 7.2, 3.1, 1.9);
    }
    // Arka sıranın başakları: kümeler üçerli açılır.
    const at = [
      (2, 3), (4, 1), (7, 2), (8, 3), (10, 1), //
      (12, 2), (15, 1), (17, 3), (18, 2), (20, 1), (22, 3),
    ];
    for (final (i, (x, y)) in at.indexed) {
      if (t.winter && i % 3 != 1) continue;
      spike(x, y, 6, y == 1);
    }
    if (!t.winter) {
      for (final x in const [5, 11, 16, 21]) {
        px.p(x, 7, lt);
      }
    }
  }
  px.outline(kInk);
}

// ── Lale tarhı (yan 10×28, arka 24×10) ──

const _tulips = [
  Color(0xFFD9364A),
  Color(0xFFF2C23A),
  Color(0xFFF28AB0),
  Color(0xFF9A6AD8),
];

void paintTulipBedTurned(GPx px, int dir, GardenTime t) {
  const wood = Color(0xFF8A5A34), woodDk = Color(0xFF5A3A22);
  const woodLt = Color(0xFFB07A4C), soil = Color(0xFF6B4428);
  const green = Color(0xFF4FA040), greenDk = Color(0xFF2F6B2A);
  const greenLt = Color(0xFF7CC860);
  final side = dir == 1;

  if (side) {
    px.r(1, 5, 8, 21, soil);
    px.r(1, 5, 1, 21, woodLt);
    px.r(8, 5, 1, 21, woodDk);
    px.r(1, 5, 8, 1, wood);
    px.r(2, 6, 1, 18, kSoilDp);
    for (var y = 8; y < 24; y += 3) {
      px.r(3 + y % 2, y, 3, 1, kSoilDk);
    }
    // Ön tahta: yüzü ve köşe kazıkları.
    px.r(1, 24, 8, 3, wood);
    px.r(1, 24, 8, 1, woodLt);
    px.r(1, 26, 8, 1, woodDk);
    px.r(1, 23, 1, 4, woodLt);
    px.r(8, 23, 1, 4, woodDk);
  } else {
    px.r(1, 7, 22, 1, soil);
    px.r(1, 8, 22, 1, woodDk);
    px.r(1, 6, 1, 3, wood);
    px.r(22, 6, 1, 3, wood);
    // Arka tahtanın ortasındaki çıta.
    px.r(8, 7, 1, 2, wood);
    px.r(15, 7, 1, 2, wood);
  }
  if (t.winter) {
    if (side) {
      px.r(2, 6, 6, 17, kSnow);
      px.r(2, 6, 2, 12, kWhite);
      px.r(6, 11, 2, 5, kSnowSh);
      px.r(4, 20, 4, 2, kSnowSh);
      px.r(2, 23, 5, 1, kWhite);
      px.p(5, 9, greenDk);
      px.p(4, 17, greenDk);
    } else {
      px.r(2, 6, 20, 2, kSnow);
      px.r(13, 7, 6, 1, kSnowSh);
      px.p(6, 5, kWhite);
      px.p(12, 5, kSnow);
      px.p(18, 5, kSnow);
    }
    px.outline(kInk);
    return;
  }

  void tulip(int x, int y, Color c, int stem) {
    if (t.season == GardenSeason.autumn) {
      px.r(x, y + 2, 1, stem, kLeafB);
      px.p(x + (x.isEven ? 1 : -1), y + 3, kLeafO);
      return;
    }
    px.r(x, y + 2, 1, stem, green);
    px.p(x - 1, y + 1 + stem, greenDk);
    px.p(x + 1, y + stem, greenLt);
    final dk = Color.lerp(c, kInk, .3)!, lt = Color.lerp(c, kWhite, .4)!;
    px.r(x - 1, y, 3, 2, c);
    if (side) {
      // Yandan: iki yaprak ucu, ön yüz sağda.
      px.p(x - 1, y - 1, c);
      px.p(x + 1, y - 1, lt);
      px.p(x, y, dk);
      px.p(x - 1, y + 1, lt);
    } else {
      // Arkadan: ortadaki dış yaprak önde.
      px.p(x, y - 1, lt);
      px.p(x - 1, y, dk);
      px.p(x + 1, y, dk);
      px.p(x, y, c);
      px.p(x - 1, y + 1, lt);
    }
  }

  if (side) {
    for (var i = 0; i < 7; i++) {
      tulip(i.isEven ? 3 : 6, 3 + i * 3, _tulips[i % 4], 3);
    }
  } else {
    for (var i = 0; i < 7; i++) {
      tulip(
          3 + i * 3, i.isEven ? 3 : 2, _tulips[(6 - i) % 4], i.isEven ? 2 : 3);
    }
  }
  px.outline(kInk);
}

// ── Saksı kasası (yan 10×26, arka 20×12) ──

void paintPlanterTurned(GPx px, int v, int dir, GardenTime t) {
  const woodHi = Color(0xFFE2B07E), woodLt = Color(0xFFD19A68);
  const wood = Color(0xFFB07A4C), woodDk = Color(0xFF7A4A2E);
  const woodDp = Color(0xFF5A3420), iron = Color(0xFF3E3C4A);
  const ironHi = Color(0xFF6E6C7E);
  final side = dir == 1;
  final autumn = t.season == GardenSeason.autumn;
  final (dk, md, lt) = autumn
      ? (
          const Color(0xFF566628),
          const Color(0xFF7B8C3B),
          const Color(0xFF9EAB4E)
        )
      : (
          const Color(0xFF3C8A36),
          const Color(0xFF58B14C),
          const Color(0xFF7FD15E)
        );

  if (side) {
    // Derinliğe uzanan sandık: üstten toprağı, önde kısa yüzü görünür.
    px.r(1, 5, 8, 16, const Color(0xFF5A3622));
    px.r(1, 5, 1, 16, woodHi);
    px.r(8, 5, 1, 16, woodDk);
    px.r(1, 5, 8, 1, woodLt);
    px.r(1, 20, 8, 5, wood);
    px.r(1, 20, 8, 1, woodHi);
    px.r(1, 22, 8, 1, woodDk);
    px.r(1, 24, 8, 1, woodDp);
    px.r(1, 19, 1, 6, woodLt);
    px.r(8, 19, 1, 6, woodDk);
    px.p(2, 21, ironHi);
    px.p(7, 21, iron);
    px.p(2, 23, iron);
    px.p(7, 23, iron);
  } else {
    px.r(1, 7, 18, 4, wood);
    px.r(1, 7, 18, 1, woodLt);
    px.r(1, 9, 18, 1, woodDk);
    px.r(1, 10, 18, 1, woodDp);
    // Arka yüz: iki dikey destek çıtası.
    for (final x in const [4, 14]) {
      px.r(x, 7, 2, 4, woodLt);
      px.p(x + 1, 8, iron);
      px.r(x + 1, 9, 1, 2, woodDk);
    }
    px.r(1, 6, 1, 5, woodLt);
    px.r(18, 6, 1, 5, woodDk);
    px.r(2, 6, 16, 1, t.winter ? kSnow : const Color(0xFF5A3622));
  }

  final at = side
      ? const [(4, 4), (6, 7), (3, 10), (6, 13), (4, 16)]
      : const [(4, 3), (8, 2), (12, 3), (16, 2)];

  if (t.winter) {
    const pine = Color(0xFF2F7D4A), pineDk = Color(0xFF1F5A34);
    const pineLt = Color(0xFF4CA864);
    if (side) {
      px.r(2, 6, 6, 14, kSnow);
      px.r(2, 6, 3, 9, kWhite);
      px.r(6, 9, 2, 10, kSnowSh);
      px.r(2, 20, 5, 1, kWhite);
    } else {
      px.r(3, 5, 14, 2, kSnow);
      px.r(8, 5, 8, 1, kWhite);
      px.r(3, 6, 4, 1, kSnowSh);
    }
    for (final (i, (x, y)) in at.indexed) {
      switch (v) {
        case 0:
          px.r(x - 1, y + 1, 3, 2, pine);
          px.r(x, y - 1, 1, 2, pine);
          px.p(x, y - 1, kWhite);
          px.p(x + 1, y + 2, pineDk);
          if (i.isEven) px.p(x, y + 1, kRed);
        case 1:
          for (final d in const [-1, 1]) {
            px.r(x + d, y, 1, 3, const Color(0xFF588A6A));
            px.p(x + d, y, kWhite);
          }
        default:
          px.r(x - 1, y, 3, 3, pineDk);
          px.p(x - 1, y, pineLt);
          px.p(x + 1, y, pineLt);
          px.p(x, y + 1, i.isEven ? kRedLt : kRed);
      }
    }
    px.outline(kInk);
    if (t.christmas) {
      const bulbs = [Color(0xFFFFD24A), Color(0xFFFF4A5A), Color(0xFF5AB8FF)];
      final spots = side
          ? const [(7, 7), (2, 12), (7, 17)]
          : const [(6, 4), (10, 4), (14, 4)];
      for (final (i, (x, y)) in spots.indexed) {
        t.dark ? px.lit(x, y, 1, 1, bulbs[i]) : px.p(x, y, bulbs[i]);
      }
    }
    return;
  }

  if (side) {
    for (var y = 5; y <= 19; y++) {
      final x0 = y % 4 == 1 ? 1 : 2, x1 = y % 3 == 0 ? 8 : 7;
      px.r(x0, y, x1 - x0 + 1, 1, dk);
      px.r(x0, y, 3 + y % 2, 1, md);
      if (y % 3 == 0) px.r(x0 + 1, y, 2, 1, lt);
    }
  } else {
    px.r(2, 4, 16, 3, dk);
    px.r(3, 4, 13, 2, md);
    px.r(9, 4, 5, 1, lt);
  }

  const red = Color(0xFFE23A4A), redHi = Color(0xFFFF7A86);
  const gold = Color(0xFFFFD24A), goldHi = Color(0xFFFFEC94);
  const aut = Color(0xFFE07F28), autLt = Color(0xFFF4AE36);
  const autHi = Color(0xFFFFD662), autRed = Color(0xFFC43A22);
  switch (v) {
    case 0 when t.season == GardenSeason.spring:
      const cols = [Color(0xFFFF6E9C), red, Color(0xFFFF8A5C)];
      for (final (i, (x, y)) in at.indexed) {
        px.r(x, y + 1, 1, 3, const Color(0xFF2E7A33));
        _wildHead(
            px,
            x,
            y - 1,
            (_Head.tulip, (const Color(0xFFFFC8DC), cols[i % 3], kWhite)),
            dir,
            dk);
      }
    case 1:
      // Dik lavanta ya da sümbül başakları.
      final (main, hi) = switch (t.season) {
        GardenSeason.spring => (
            const Color(0xFF7098F0),
            const Color(0xFFB8D0FF)
          ),
        GardenSeason.summer => (
            const Color(0xFF8B62D8),
            const Color(0xFFC4A6FF)
          ),
        _ => (const Color(0xFF9C4EB8), const Color(0xFFDCA6F0)),
      };
      final spikes = side
          ? const [
              (3, 2, 4), (6, 3, 4), (4, 6, 4), (7, 8, 3), //
              (3, 10, 4), (6, 12, 4), (4, 15, 3), (7, 16, 3),
            ]
          : const [
              (3, 2, 3), (6, 1, 4), (9, 2, 3), (11, 1, 4), (14, 2, 3), //
              (17, 1, 4),
            ];
      for (final (x, y, h) in spikes) {
        px.r(x, y, 1, h, main);
        px.p(x, y, hi);
        if (h >= 4) px.p(x + (side ? 1 : -1), y + 1, main);
      }
    default:
      final cols = switch ((v, t.season)) {
        (0, GardenSeason.summer) => const [
            (redHi, red, gold),
            (goldHi, gold, woodDk),
            (goldHi, Color(0xFFFF822E), woodDk),
          ],
        (0, _) => const [
            (autHi, aut, woodDk),
            (autLt, autRed, gold),
            (autLt, aut, woodDk),
          ],
        (_, GardenSeason.spring) => const [
            (kWhite, Color(0xFFF3EBDC), gold),
          ],
        (_, GardenSeason.summer) => const [(goldHi, gold, woodDp)],
        _ => const [
            (autHi, autLt, woodDp),
            (autLt, autRed, gold),
            (autHi, aut, woodDp),
          ],
      };
      for (final (i, (x, y)) in at.indexed) {
        px.p(x, y + 2, dk);
        turnedBloom(
            px, x, y, cols[i % cols.length], dir, const Color(0xFF2E7A33));
      }
      if (v == 2) {
        // Kenardan sarkan mutfak otları.
        for (final (x, y, w, h) in side
            ? const [(1, 9, 1, 3), (8, 13, 1, 3), (3, 20, 2, 2)]
            : const [(7, 7, 2, 2), (11, 7, 2, 1), (16, 7, 1, 2)]) {
          px.r(x, y, w, h, md);
          px.p(x, y, lt);
        }
      }
  }
  px.outline(kInk);
}

// ── Kalp tarhı (yan 14×26, arka 26×14) ──

void paintHeartBedTurned(GPx px, int dir, GardenTime t) {
  const stone = Color(0xFF9AA0A8), stoneLt = Color(0xFFC4C9CF);
  const stoneDk = Color(0xFF6E727A);
  const green = Color(0xFF4FA040), greenDk = Color(0xFF2F6B2A);
  final (a, b) = switch (t.season) {
    GardenSeason.spring => (const Color(0xFFF28AB0), kWhite),
    GardenSeason.summer => (const Color(0xFFD9364A), const Color(0xFFF28AA0)),
    GardenSeason.autumn => (const Color(0xFFE0822A), kLeafY),
    GardenSeason.winter => (const Color(0xFFD9364A), const Color(0xFFD9364A)),
  };
  // Kalbin ucu öne bakar: yanda sağa, arkada ufka döner. Yanda satırlar
  // ortadan (uç ve girinti) dışa doğru sol, sağ kenarlarıyla verilir.
  const span = [
    (4, 12), (3, 12), (2, 11), (1, 10), (1, 10), (1, 9), //
    (1, 8), (1, 8), (1, 7), (1, 6), (2, 5), (3, 4),
  ];
  bool inside(double x, double y) {
    if (dir == 1) {
      final j = y.floor(), k = j <= 12 ? 12 - j : j - 13;
      if (k >= span.length || j < 1) return false;
      return x >= span[k].$1 && x < span[k].$2 + 1;
    }
    final u = (x - 12.5) / 10.5, v = (y - 6.4) / 5.3, q = u * u + v * v - 1;
    return q * q * q - u * u * v * v * v <= 0;
  }

  for (var y = 1; y < px.c.height - 1; y++) {
    for (var x = 1; x < px.c.width - 1; x++) {
      if (!inside(x + .5, y + .5)) continue;
      if (!inside(x - .5, y + .5) ||
          !inside(x + 1.5, y + .5) ||
          !inside(x + .5, y - .5) ||
          !inside(x + .5, y + 1.5)) {
        final front = !inside(x + .5, y + 1.5);
        px.p(
            x,
            y,
            front && y.isEven
                ? stoneDk
                : (x + y).isEven
                    ? stoneLt
                    : stone);
        continue;
      }
      if (t.winter) {
        px.p(x, y, (x * 5 + y * 2) % 7 == 0 ? kSnowSh : kSnow);
        if ((x * 3 + y * 5) % 11 == 0) {
          px.p(x, y, b);
          px.p(x - 1, y, greenDk);
        }
        continue;
      }
      // Yanda sıralar derinliğe dizilir.
      final k = dir == 1 ? y + x * 2 : x + y * 2 + 1;
      px.p(x, y, k % 4 == 0 ? greenDk : green);
      if (k % 3 == 0) px.p(x, y, (k ~/ 6).isEven ? a : b);
    }
  }
  if (!t.winter) {
    final hi = Color.lerp(a, kWhite, .35)!;
    for (final (x, y) in dir == 1
        ? const [(4, 7), (4, 17), (9, 12)]
        : const [(8, 9), (17, 9), (12, 4)]) {
      px.p(x, y, hi);
    }
  }
  px.outline(kInk);
}

// ── Devrik ağaç (yan 10×22, arka 20×8) ──

void paintLogTurned(GPx px, int dir, GardenTime t) {
  final (hi, lt, md, dk, dp) = kOakBark;
  const cutHi = Color(0xFFF8E0B4), cutLt = Color(0xFFEAC48C);
  const cutMd = Color(0xFFD2A068), ring = Color(0xFF8E5B32);
  final moss = natureMossRamp(t.season);

  if (dir == 1) {
    // Kesik ucu izleyiciye bakar, gövde arkaya uzanır.
    for (var y = 1; y <= 17; y++) {
      final x0 = y <= 2 ? 3 - (y - 1) : (y < 10 ? 2 : 1);
      final x1 = y <= 2 ? 6 + (y - 1) : 8;
      for (var x = x0; x <= x1; x++) {
        final u = (x - x0) / (x1 - x0);
        px.p(
            x,
            y,
            u < .18
                ? lt
                : u < .4
                    ? hi
                    : u < .62
                        ? md
                        : u < .85
                            ? dk
                            : dp);
      }
    }
    px.r(4, 1, 2, 1, dk);
    // Boyuna kabuk yarıkları.
    for (final (x, y, h) in const [
      (3, 4, 3),
      (5, 6, 4),
      (7, 3, 4),
      (3, 10, 3),
      (6, 12, 3)
    ]) {
      px.r(x, y, 1, h, dp);
    }
    // Sağda kırık budak.
    px.p(8, 6, lt);
    px.p(8, 7, dk);
    px.ellipse(5, 17.2, 4.0, 3.7, dk);
    px.ellipse(5, 17.2, 3.4, 3.1, cutMd);
    px.ellipse(4.8, 16.9, 2.7, 2.4, cutLt);
    px.ellipse(5, 17.2, 1.9, 1.7, ring);
    px.ellipse(5, 17.2, 1.2, 1.1, cutHi);
    px.p(5, 17, ring);
    if (t.winter) {
      px.r(3, 2, 4, 9, kSnow);
      px.r(2, 4, 3, 8, kWhite);
      px.r(6, 4, 1, 6, kSnowSh);
      px.r(3, 12, 4, 1, kSnowSh);
      px.r(3, 13, 3, 1, kWhite);
      px.p(5, 8, md);
    } else {
      px.r(3, 5, 3, 4, moss.mid);
      px.r(3, 5, 2, 2, moss.light);
      px.p(3, 5, moss.hi);
      px.p(5, 9, moss.dark);
      px.r(2, 11, 2, 2, moss.mid);
      px.p(2, 11, moss.light);
      if (t.season == GardenSeason.spring) {
        px.p(6, 3, moss.hi);
        px.p(7, 2, moss.light);
      } else {
        // Üstte benekli mantar(lar).
        px.p(6, 10, kCream);
        px.r(5, 9, 3, 1, kRed);
        px.p(6, 8, kRedLt);
        px.p(7, 9, kWhite);
        if (t.season == GardenSeason.autumn) {
          px.p(4, 4, kCream);
          px.r(3, 3, 3, 1, kRed);
          px.p(3, 3, kRedLt);
          px.r(5, 12, 2, 1, const Color(0xFFC86420));
          px.p(2, 8, const Color(0xFFEA9A2E));
        }
      }
    }
  } else {
    // Kesik uç sağa geçer; gövdenin öbür yanında budak kovuğu vardır.
    px.r(3, 2, 14, 5, md);
    px.r(3, 2, 14, 1, lt);
    px.r(7, 2, 7, 1, hi);
    px.r(3, 5, 14, 1, dk);
    px.r(3, 6, 14, 1, dp);
    px.r(1, 3, 2, 3, md);
    px.p(1, 3, lt);
    px.p(2, 5, dk);
    px.p(5, 1, lt);
    px.p(4, 1, md);
    for (final (x, y, w) in const [
      (4, 4, 4),
      (12, 4, 3),
      (6, 5, 2),
      (13, 3, 2)
    ]) {
      px.r(x, y, w, 1, dp);
    }
    px.r(9, 3, 2, 2, dp);
    px.p(8, 3, lt);
    px.p(10, 5, lt);
    px.r(16, 2, 2, 5, cutMd);
    px.r(18, 3, 1, 3, ring);
    px.r(16, 3, 2, 3, cutLt);
    px.p(17, 4, ring);
    if (t.winter) {
      px.r(6, 1, 11, 1, kWhite);
      px.r(3, 2, 14, 1, kSnow);
      px.r(13, 2, 4, 1, kSnowSh);
      px.p(8, 3, kSnow);
      px.p(3, 3, kSnow);
    } else {
      px.r(11, 2, 4, 1, moss.light);
      px.r(12, 3, 3, 1, moss.mid);
      px.p(11, 2, moss.hi);
      px.r(3, 5, 3, 1, moss.mid);
      px.p(4, 6, moss.dark);
      if (t.season == GardenSeason.spring) {
        px.p(7, 1, moss.hi);
        px.p(8, 1, moss.light);
      } else {
        // Gövde yanında kat kat ağaç mantarı.
        px.r(6, 3, 3, 1, kCream);
        px.r(7, 4, 2, 1, kCreamDk);
        if (t.season == GardenSeason.autumn) {
          px.p(13, 1, kRedLt);
          px.p(14, 1, kRed);
          px.r(3, 6, 2, 1, const Color(0xFFEA9A2E));
          px.p(14, 6, const Color(0xFFC86420));
        }
      }
    }
  }
  px.outline(kInk);
}

// ── Kuru dal (yan 10×20, arka 20×8) ──

void paintBranchTurned(GPx px, int v, int dir, GardenTime t) {
  const lt = Color(0xFFA36D46), md = Color(0xFF7D4E30);
  const dk = Color(0xFF5D3720), dp = Color(0xFF422515);
  const cut = Color(0xFFE2BE86);
  final (stem, twigs, tips) = switch ((dir, v)) {
    // Yan: kalın ucu önde, incelerek arkaya gider.
    (1, 0) => (
        const [(5, 18, 5, 12), (5, 12, 4, 7), (4, 7, 5, 2)],
        const [(5, 13, 8, 9), (4, 9, 2, 6), (4, 6, 7, 3)],
        const [(8, 8), (1, 5), (7, 2), (5, 1)]
      ),
    (1, 1) => (
        const [(4, 18, 5, 13), (5, 13, 6, 8), (6, 8, 4, 3)],
        const [(5, 14, 2, 11), (6, 9, 8, 6), (5, 5, 2, 3)],
        const [(1, 10), (8, 5), (1, 2), (4, 2)]
      ),
    (1, _) => (
        const [(5, 18, 4, 13), (4, 13, 4, 9)],
        const [(4, 9, 1, 3), (4, 9, 7, 3), (4, 13, 7, 11), (7, 11, 8, 9)],
        const [(1, 2), (7, 2), (8, 8), (2, 6)]
      ),
    // Arka: kalın uç öbür yanda, çatallar başka yerden çıkar.
    (_, 0) => (
        const [(17, 5, 9, 5), (9, 5, 3, 4)],
        const [(8, 4, 4, 1), (13, 4, 15, 2), (5, 5, 2, 6)],
        const [(3, 1), (15, 1), (1, 6), (2, 3)]
      ),
    (_, 1) => (
        const [(2, 5, 8, 4), (8, 4, 14, 5)],
        const [(13, 5, 17, 2), (7, 4, 9, 1), (13, 5, 18, 6)],
        const [(18, 1), (9, 1), (18, 6), (15, 3)]
      ),
    _ => (
        const [(17, 5, 6, 5)],
        const [(7, 5, 3, 1), (7, 5, 1, 5), (12, 4, 11, 1), (11, 2, 13, 1)],
        const [(2, 1), (1, 5), (13, 1), (4, 3)]
      ),
  };
  for (final (x0, y0, x1, y1) in twigs) {
    px.line(x0, y0, x1, y1, md);
    px.p(x1, y1, lt);
  }
  for (final (i, (x0, y0, x1, y1)) in stem.indexed) {
    if (dir == 1) {
      px.line(x0 + 1, y0, x1 + 1, y1, i == 2 ? md : dp);
      if (i == 0) px.line(x0 - 1, y0, x1 - 1, y1, lt);
      px.line(x0, y0, x1, y1, i == 0 ? md : lt);
    } else {
      px.line(x0, y0 + 1, x1, y1 + 1, dp);
      px.line(x0, y0, x1, y1, md);
      if (i == 0) px.line(x0, y0 - 1, (x0 + x1) ~/ 2, (y0 + y1) ~/ 2 - 1, lt);
    }
  }
  final (sx, sy, _, _) = stem.first;
  if (dir == 1) {
    px.r(sx - 1, sy, 3, 1, dk);
    px.r(sx - 1, sy - 1, 2, 1, cut);
  } else {
    px.r(sx, sy - 1, 1, 2, cut);
    px.p(sx, sy + 1, dk);
  }
  final (a, b) = switch (t.season) {
    GardenSeason.spring => (const Color(0xFF7EC85A), const Color(0xFF4FA040)),
    GardenSeason.summer => (const Color(0xFF4FA040), const Color(0xFF2F6E2A)),
    GardenSeason.autumn => (kLeafO, kLeafR),
    GardenSeason.winter => (kWhite, kSnow),
  };
  for (final (i, (x, y)) in tips.indexed) {
    if (t.season == GardenSeason.summer && i > 1) break;
    px.p(x, y, i.isEven ? a : b);
  }
  if (t.winter) {
    if (dir == 1) {
      for (final (x0, y0, x1, y1) in stem) {
        px.line(x0, y0 - 2, x1, y1 + 1, kSnow);
      }
      px.p(stem.last.$3, stem.last.$4 + 2, kWhite);
    } else {
      for (final (x0, y0, x1, y1) in stem) {
        final s = x1 > x0 ? 1 : -1;
        px.line(x0 + 2 * s, y0 - 1, x1 - 2 * s, y1 - 1, kSnow);
      }
    }
  } else if (t.season == GardenSeason.autumn) {
    px.p(dir == 1 ? 7 : 12, dir == 1 ? 15 : 6, kLeafY);
  }
  px.outline(kInk);
}
