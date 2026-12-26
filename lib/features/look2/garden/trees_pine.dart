// Çamlar: sarkık uçlu, düzensiz katlar. Mevsimle renk değiştirmez, kışın
// katlarında kar taşır.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'trees_kit.dart';

/// Bir kat: tepe (x, y), etek satırı, sola ve sağa uzanış.
typedef _Tier = (int, int, int, int, int);

/// Katın dış çizgisi: tepeden dış bükülmeden uca iner, etek tırtıklıdır.
List<(num, num)> _outline(_Tier t, int seed) {
  final (x, top, base, left, right) = t;
  final h = base - top;
  final pts = <(num, num)>[
    (x + .5, top),
    (x - left * .46, top + h * .46),
    (x - left * .78, top + h * .72),
    (x - left - .5, base - .2),
    (x - left + 1.6, base + .9),
  ];
  var px = x - left + 1.6;
  var i = 0;
  while (px < x + right - 4) {
    final step = 3.2 + hash2(i, seed) * 1.6;
    pts
      ..add((px + step * .45, base - 1.6 - hash2(i, seed, 1)))
      ..add((px + step, base + .6 + hash2(i, seed, 2) * 1.2));
    px += step;
    i++;
  }
  return pts
    ..addAll([
      (x + right - 1.4, base + .8),
      (x + right + .5, base - .4),
      (x + right * .78, top + h * .71),
      (x + right * .46, top + h * .44),
    ]);
}

/// İğne tutamları: uca doğru yatan üç piksellik vuruşlar.
const _needleL = ['..a', '.aa', 'a..'];
const _needleR = ['a..', 'aa.', '..a'];
const _needleDown = ['a.a', '.a.'];

Art _tier(int w, int h, _Tier t, int seed) {
  final (x, top, base, left, right) = t;
  final a = Art(w, h)..poly(_outline(t, seed), Tone.leaf1);
  final height = base - top;
  // Tutamlar satır satır, ortadan uca doğru dizilir.
  var row = 0;
  for (var y = top + 3; y < base; y += 3, row++) {
    final k = (y - top) / height;
    final l = (left * k).round(), r = (right * k).round();
    for (var sx = x - l + (row.isEven ? 1 : 3); sx < x + r - 1; sx += 4) {
      final j = (hash2(sx, y, seed) * 2).floor();
      final nx = (sx - x) / math.max(left, right);
      final ny = (k - .5);
      final light = -nx * .9 - ny * .7 + (hash2(sx, y, seed + 9) - .5) * .25;
      final tone = light > .3
          ? Tone.leaf3
          : light > -.18
              ? Tone.leaf2
              : light > -.6
                  ? Tone.leaf0
                  : null;
      if (tone == null) continue;
      final shape = sx < x - 1
          ? _needleL
          : sx > x + 1
              ? _needleR
              : _needleDown;
      for (final (dy, line) in shape.indexed) {
        for (var dx = 0; dx < line.length; dx++) {
          if (line[dx] != 'a') continue;
          final px = sx - 1 + dx, py = y - 1 + dy + j;
          if (a.at(px, py) != Tone.none) a.dot(px, py, tone);
        }
      }
    }
  }
  // Sol sırt ışık alır, sağ alt ve etek altı koyu kalır.
  for (var y = 0; y < h; y++) {
    for (var px = 0; px < w; px++) {
      if (a.at(px, y) == Tone.none) continue;
      final openLeft = a.at(px - 1, y - 1) == Tone.none;
      final under = a.at(px, y + 1) == Tone.none;
      final openRight = a.at(px + 1, y) == Tone.none;
      if (openLeft && px < x && !under) {
        a.dot(px, y, y < base - 3 ? Tone.leaf3 : Tone.leaf2);
        if (a.at(px + 1, y) != Tone.none) a.dot(px + 1, y, Tone.leaf2);
      } else if (under || (openRight && px > x)) {
        a.dot(px, y, Tone.leaf0);
      }
    }
  }
  return a;
}

/// Katın sırtına serilen kar: ortadan uca doğru sarkan yumuşak yığınlar.
/// Sol yan aydınlık, sağ yan gölgeli; aralarında yeşil kalır.
void _snow(Art a, _Tier t, int seed) {
  final (x, top, base, left, right) = t;
  final h = base - top;
  bool patch(int px) {
    final k = px < x ? (x - px) / left : (px - x) / right;
    // Uçlar hep karlıdır, arada boşluklar kalır.
    return k > .62 || hash2((px + seed) ~/ 4, top, seed) > .34;
  }

  for (var px = x - left - 1; px <= x + right + 1; px++) {
    if (!patch(px)) continue;
    final k = px < x ? (x - px) / left : (px - x) / right;
    var y = (top + h * (.5 + .44 * k * k)).round();
    // İnce uçta çizginin altında yaprak kalmamışsa yukarı kayar.
    while (y > top && a.at(px, y) == Tone.none) {
      y--;
    }
    if (a.at(px, y) == Tone.none) continue;
    final end = !patch(px - 1) || !patch(px + 1);
    final lit = px <= x + 1;
    final thick = end ? 1 : (h > 9 ? 3 : 2);
    for (var i = 0; i < thick; i++) {
      final py = y - i;
      if (a.at(px, py) == Tone.none) continue;
      a.dot(
          px,
          py,
          i == 0 && thick > 1
              ? (lit ? Tone.stone4 : Tone.water3)
              : (lit ? Tone.cream : Tone.stone4));
    }
  }
}

Art _pine({
  required int w,
  required int h,
  required List<_Tier> tiers,
  required (int, int, int) trunk,
  required GardenSeason s,
  required int seed,
}) {
  final (tx, ty, tw) = trunk;
  final wood = Wood(w, h)
    ..limb([(tx, ty - 6, tw - 1), (tx, h - 3, tw)])
    ..bough(
        (tx - 1, h - 4), (tx - 2, h - 1.5), (tx - tw / 2 - 2, h - .5), 2.5, 1)
    ..bough(
        (tx + 1, h - 4), (tx + 2, h - 1.5), (tx + tw / 2 + 2, h - .5), 2.5, 1);
  final art = wood.paint(seed: seed, bark: tw > 5);
  final low = tiers.last.$3;
  art.shade((x, y) => y > low - 4 && y <= low + 3 && art.at(x, y) != Tone.none);
  // Alttan üste: her kat altındakinin üstüne sarkar ve gölge düşürür.
  for (final (i, t) in tiers.reversed.indexed) {
    final layer = _tier(w, h, t, seed + i * 5);
    art.shade((x, y) =>
        art.at(x, y) != Tone.none &&
        layer.at(x, y) == Tone.none &&
        (layer.at(x, y - 1) != Tone.none || layer.at(x, y - 2) != Tone.none));
    tidy(layer);
    if (s == GardenSeason.winter) _snow(layer, t, seed + i);
    art.blit(layer, 0, 0);
  }
  if (s == GardenSeason.winter) {
    final (x, top, _, _, _) = tiers.first;
    art.sprite(x - 1, top - 1, const ['.c.', 'ccs', 'css'],
        const {'c': Tone.cream, 's': Tone.stone4});
  }
  tidy(art);
  return art;
}

// ── Küçük çam (26 × 42) ──

const _small0 = <_Tier>[
  (13, 1, 9, 4, 3),
  (13, 5, 15, 7, 6),
  (12, 11, 21, 8, 9),
  (13, 16, 28, 11, 9),
  (13, 23, 35, 11, 12),
];

/// Daha kısa ve tıknaz; tepesi bir yana kaçık, ortada bir katı cılız.
const _small1 = <_Tier>[
  (16, 7, 15, 3, 4),
  (14, 11, 22, 8, 8),
  (13, 18, 25, 5, 6),
  (13, 21, 33, 12, 10),
  (12, 27, 37, 11, 13),
];

List<_Tier> _turned(List<_Tier> t, int dir) => switch (dir) {
      1 => [
          for (final (i, (x, top, base, l, r)) in t.indexed)
            (
              x + (i.isOdd ? 1 : 0),
              top,
              base + const [0, -1, 1, 0, 0, 0, 0, 0][i % 8],
              i == 0 ? l : l + (i.isOdd ? -1 : 1),
              i == 0 ? r : r + (i.isOdd ? 0 : -1),
            )
        ],
      2 => [for (final (x, top, base, l, r) in t) (x, top, base, r, l)],
      _ => t,
    };

Piece smallPine(int variant, int dir, GardenSeason s) {
  final v = variant.isOdd;
  return Piece(
    _pine(
      w: 26,
      h: 42,
      tiers: _turned(v ? _small1 : _small0, dir),
      trunk: (13, 36, 4),
      s: s,
      seed: (v ? 23 : 3) + dir * 11,
    ),
    ax: 13,
  );
}

// ── Büyük çam (52 × 76) ──

const _big = <_Tier>[
  (26, 1, 12, 5, 4),
  (26, 7, 20, 9, 8),
  (25, 15, 28, 12, 13),
  (27, 23, 37, 17, 14),
  (25, 31, 47, 18, 21),
  (27, 41, 56, 23, 19),
  (26, 49, 66, 24, 24),
];

Piece bigPine(int dir, GardenSeason s) => Piece(
      _pine(
        w: 52,
        h: 76,
        tiers: _turned(_big, dir),
        trunk: (26, 67, 8),
        s: s,
        seed: 31 + dir * 7,
      ),
      ax: 26,
    );
