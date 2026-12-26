// Gökyüzü: gündüz düz gök ve altı düz bulutlar; akşam ve şafak geniş yatay
// bantlar; gece seyrek yıldız ve hilal. Tonlar olduğu gibi görünür, evreyi
// burası seçer.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'land_kit.dart';

/// [w] × [h] gökyüzü. [sun]: güneşin (gece ayın) yay üzerindeki yeri, 0–1.
Art paintSky(int w, int h, GardenPhase phase, double sun, GardenSeason s) {
  final a = Art(w, h);
  final winter = s == GardenSeason.winter;
  // Güneşin ve ayın yeri.
  final k = sun.clamp(0.0, 1.0);
  final sx = 70 + k * (w - 140), sy = 30 - math.sin(math.pi * k) * 18;
  switch (phase) {
    case GardenPhase.day:
      _bands(a, [
        (0, Tone.water3),
        if (winter) (53, Tone.stone4),
      ]);
      a.ellipse(sx, sy, winter ? 5 : 6, winter ? 5 : 6,
          winter ? Tone.plaster3 : Tone.gold2);
      if (winter) _overcast(a);
      _clouds(a, winter, Tone.cream, winter ? Tone.stone4 : Tone.plaster3);
      _wisps(a, winter ? Tone.cream : Tone.plaster3);
    case GardenPhase.dusk:
      _bands(
          a,
          winter
              ? const [
                  (0, Tone.water2),
                  (24, Tone.water3),
                  (36, Tone.bloom3),
                  (48, Tone.plaster3),
                ]
              : const [
                  (0, Tone.water2),
                  (22, Tone.bloom2),
                  (36, Tone.bloom3),
                  (47, Tone.gold2),
                ]);
      _disc(a, sx, 40, 7, winter ? Tone.bloom3 : Tone.gold1);
      _clouds(a, winter, Tone.bloom3, winter ? Tone.bloom2 : Tone.gold1);
      _wisps(a, Tone.bloom3);
    case GardenPhase.dawn:
      _bands(a, const [
        (0, Tone.water3),
        (26, Tone.bloom3),
        (40, Tone.plaster3),
        (52, Tone.plaster2),
      ]);
      _disc(a, sx, 42, 6, Tone.gold2);
      _clouds(a, winter, Tone.plaster3, Tone.bloom3);
      // Sis: ufka yakın uzun açık şeritler.
      for (final (y, from, len) in const [
        (34, .02, 130),
        (44, .2, 180),
        (38, .47, 110),
        (48, .62, 190),
        (36, .84, 120),
      ]) {
        final x = (from * w).round();
        a
          ..rect(x + 14, y - 1, len ~/ 2, 1, Tone.cream)
          ..rect(x, y, len, 1, Tone.cream)
          ..rect(x + len ~/ 4, y + 1, len ~/ 2, 1, Tone.cream);
      }
    case GardenPhase.night:
      _bands(a, const [(0, Tone.water0), (42, Tone.water1)]);
      _stars(a);
      // Hilal: dolu yuvarlaktan göğe boyalı ikinci yuvarlak çıkar.
      _disc(a, sx, sy, 7, Tone.cream);
      a.ellipse(sx + 3.5, sy - 2, 6, 6, Tone.water0);
      _clouds(a, winter, Tone.water1, Tone.water1, few: true);
  }
  return a;
}

void _disc(Art a, double x, double y, double r, Tone t) =>
    a.ellipse(x, y, r, r, t);

/// Üstten alta bantlar; sınır damalı değil, uzun yatık dillerle geçer.
void _bands(Art a, List<(int, Tone)> bands) {
  for (final (y, t) in bands) {
    a.rect(0, y, a.w, a.h - y, t);
  }
  for (var b = 1; b < bands.length; b++) {
    final y = bands[b].$1;
    final upper = bands[b - 1].$2, lower = bands[b].$2;
    for (final (dy, tone, seed, long) in [
      (-1, lower, 1, 30),
      (-3, lower, 2, 14),
      (0, upper, 3, 24),
      (2, upper, 4, 10),
    ]) {
      var x = -roll(b, seed, 131, 30);
      for (var i = 0; x < a.w; i++) {
        final len = long + roll(i, b * 8 + seed, 132, long);
        a.rect(x, y + dy, len, 1, tone);
        x += len + 6 + roll(i, b * 8 + seed, 133, 44 - long);
      }
    }
  }
}

/// Kışın bulutların arkasında alçak, yayvan, soluk bir ikinci kat.
void _overcast(Art a) {
  for (final (i, (left, base)) in const [
    (30, 50),
    (182, 21),
    (318, 53),
    (520, 45),
    (648, 15),
    (770, 52),
    (930, 47),
  ].indexed) {
    _cloud(a, left + .0, base, _shapes[i % _shapes.length], 1.7, .55,
        Tone.stone4, Tone.stone4);
  }
}

/// (sol, taban, kalıp): bulutlar gökte hiç yinelenmeyen aralıklarla.
const _places = [
  (-14, 26, 2),
  (96, 19, 0),
  (236, 31, 1),
  (330, 17, 2),
  (452, 28, 0),
  (598, 20, 1),
  (700, 33, 2),
  (806, 22, 0),
  (952, 27, 1),
];

/// (x, tabandan yükseklik, yarı en, yarı boy).
const _shapes = [
  [
    (4.0, -1.0, 14.0, 4.0),
    (21.0, -3.0, 14.0, 6.0),
    (35.0, -7.0, 11.0, 8.0),
    (48.0, -3.0, 12.0, 6.0),
    (60.0, -1.0, 15.0, 3.5),
    (78.0, 0.0, 10.0, 1.5),
  ],
  [
    (10.0, -1.0, 12.0, 2.5),
    (22.0, -3.0, 10.0, 4.0),
    (33.0, -6.0, 10.0, 7.0),
    (45.0, -3.0, 10.0, 5.0),
    (58.0, -1.0, 14.0, 2.5),
  ],
  [
    (14.0, -1.0, 18.0, 2.5),
    (33.0, -3.0, 11.0, 5.0),
    (45.0, -6.0, 10.0, 7.0),
    (56.0, -3.0, 9.0, 5.0),
  ],
];

/// Altı düz bulutlar. Kışın alçak ve yayvan.
void _clouds(Art a, bool winter, Tone body, Tone under, {bool few = false}) {
  for (final (i, (left, at, kind)) in _places.indexed) {
    if (few && i.isEven) continue;
    _cloud(a, left + .0, winter ? at + 9 : at, _shapes[kind], winter ? 1.3 : 1,
        winter ? .75 : 1, body, under);
  }
}

/// Tek bulut: [shape] yuvarlakları, [base] satırında düz kesik.
void _cloud(
    Art a,
    double left,
    int base,
    List<(double, double, double, double)> shape,
    double sx,
    double sy,
    Tone body,
    Tone under) {
  final puffs = [
    for (final (cx, cy, rx, ry) in shape)
      (left + cx * sx, base + cy * sy, rx * sx, ry * sy)
  ];
  bool inside(double x, double y) => puffs.any((p) {
        final dx = (x - p.$1) / p.$3, dy = (y - p.$2) / p.$4;
        return dx * dx + dy * dy <= 1;
      });
  final from = left.floor() - 12, to = left.floor() + (100 * sx).ceil();
  for (var y = base - 16; y < base; y++) {
    for (var x = from; x < to; x++) {
      if (!inside(x + .5, y + .5)) continue;
      // Alt karın bir ton koyu; sınır bulutla birlikte dalgalanır.
      final low =
          y >= base - 3 - wave(x, 3).round() || !inside(x + 1.5, y + 2.5);
      a.dot(x, y, low ? under : body);
    }
  }
}

/// İnce, uçları sivrilen tüller.
void _wisps(Art a, Tone t) {
  for (final (x, y, w) in const [
    (58, 8, 34),
    (184, 40, 40),
    (288, 7, 28),
    (398, 42, 46),
    (540, 10, 36),
    (668, 44, 30),
    (756, 6, 42),
    (884, 41, 38),
    (990, 9, 30),
  ]) {
    a
      ..rect(x + w ~/ 3, y - 1, w ~/ 4, 1, t)
      ..rect(x + 4, y, w - 7, 1, t)
      ..rect(x, y + 1, w ~/ 2, 1, t);
  }
}

void _stars(Art a) {
  const cw = 23, ch = 15;
  for (var row = 0; row * ch < 46; row++) {
    for (var col = 0; col * cw < a.w; col++) {
      final r = roll(col, row, 134, 12);
      if (r > 4) continue;
      final x = col * cw + roll(col, row, 135, cw - 3);
      final y = row * ch + roll(col, row, 136, ch - 3) + 2;
      if (r == 0) {
        // Parlak yıldız: küçük artı.
        a
          ..dot(x, y, Tone.cream)
          ..dot(x - 1, y, Tone.water3)
          ..dot(x + 1, y, Tone.water3)
          ..dot(x, y - 1, Tone.water3)
          ..dot(x, y + 1, Tone.water3);
      } else {
        a.dot(x, y, r < 3 ? Tone.cream : Tone.water3);
      }
    }
  }
}
