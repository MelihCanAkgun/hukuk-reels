// Asma çardağı: önden 46 × 44, yandan (derinliğe uzanır) 24 × 60. Ahşap
// sabit, yaprak ve salkım mevsimle değişir; üzüm yalnız yazın ve sonbaharda.

import '../kit.dart';
import 'retreat_kit.dart';
import 'trees_kit.dart';

/// Asılı salkım (5 × 7).
const _bunch = [
  '..s..',
  '.hpp.',
  'hpphp',
  '.pdpd',
  '.hpd.',
  '..pd.',
  '..d..',
];
const _ripe = {
  's': Tone.wood1,
  'h': Tone.bloom1,
  'p': Tone.bloom0,
  'd': Tone.roof0,
};

void _grapes(Art a, List<(int, int)> at, S s) {
  for (final (i, (x, y)) in at.indexed) {
    if (s == S.summer || s == S.autumn) {
      a.sprite(x, y, _bunch, _ripe, flip: i.isOdd);
    } else if (s == S.spring && i.isEven) {
      // Henüz ham: küçük yeşil koruk.
      a.sprite(x + 1, y, const ['.s.', 'hgh', 'ghg', '.g.'],
          const {'s': Tone.wood1, 'h': Tone.leaf4, 'g': Tone.leaf3});
    }
  }
}

/// Yaprak örtüsü: yassı kütleler. Sonbaharda seyrelir.
void _canopy(
    Art a, List<(double, double, double, double)> masses, S s, int seed) {
  if (s == S.winter) return;
  final crown = Art(a.w, a.h);
  for (final (i, (cx, cy, rx, ry)) in masses.indexed) {
    leafMass(crown, cx, cy, rx, ry, seed + i * 11);
  }
  tidy(crown);
  if (s == S.autumn) {
    thin(crown, [for (var i = 0; i < masses.length; i += 2) masses[i]], seed);
  }
  a.shade((x, y) =>
      a.at(x, y) != Tone.none &&
      crown.at(x, y) == Tone.none &&
      (crown.at(x, y - 1) != Tone.none || crown.at(x, y - 2) != Tone.none));
  a.blit(crown, 0, 0);
}

/// Dikmeye dolanmış asma kütüğü.
void _trunk(Art a, List<(int, int)> path) {
  for (var i = 1; i < path.length; i++) {
    final (x0, y0) = path[i - 1];
    final (x1, y1) = path[i];
    a.line(x0, y0, x1, y1, Tone.wood2);
    a.line(x0 + 1, y0, x1 + 1, y1, Tone.wood1);
  }
}

/// Kışın çıplak asma: kirişlerin üstünde kıvrılan dallar ve sülükler.
void _bare(Art a, List<List<(int, int)>> stems) {
  for (final path in stems) {
    for (var i = 1; i < path.length; i++) {
      final (x0, y0) = path[i - 1];
      final (x1, y1) = path[i];
      a.line(x0, y0, x1, y1, i.isEven ? Tone.wood2 : Tone.wood1);
    }
    final (x, y) = path.last;
    a.sprite(x - 1, y, const ['w.w', 'w.w', '.w.'], const {'w': Tone.wood1});
  }
}

Art pergolaFront(int dir, S s) {
  final back = dir == 2;
  final a = Art(46, 44);
  final winter = s == S.winter;

  // Zemindeki yassı taşlar.
  for (final (x, y, w) in const [(9, 40, 8), (19, 41, 9), (30, 40, 7)]) {
    a.rect(x, y, w, 2, Tone.stone3);
    a.rect(x, y, w - 1, 1, Tone.stone4);
    a.rect(x + 1, y + 2, w - 1, 1, Tone.stone2);
  }

  // Arka dikmeler ve kiriş: bir ton koyu.
  final dimmed = dim(kWood);
  post(a, 9, 9, 37, dimmed);
  post(a, 34, 9, 37, dimmed);
  beam(a, 6, 7, 34, dimmed);

  // İçeride küçük bank; arkadan bakınca yalnız sırtlığı.
  post(a, 14, 35, 40, kDark, 2);
  post(a, 30, 35, 40, kDark, 2);
  // Sırtlık direkleri ve iki tahtası.
  post(a, 13, 25, 34, kDark, 2);
  post(a, 31, 25, 34, kDark, 2);
  beam(a, 13, 26, 20, kWood);
  if (!back) {
    beam(a, 15, 29, 16, kDark, 2);
    // Oturak: üst yüzü görünür, altında alın tahtası.
    a.rect(12, 33, 22, 2, Tone.wood4);
    a.rect(12, 35, 22, 2, Tone.wood2);
    a.rect(12, 36, 22, 1, Tone.wood1);
    // Kolçaklar.
    for (final x in const [11, 32]) {
      a.rect(x, 30, 3, 1, Tone.wood4);
      a.rect(x, 31, 3, 1, Tone.wood1);
      a.rect(x + 1, 32, 1, 1, Tone.wood2);
    }
    // Bahçe motoru roof3'ü baharda pembeye boyar; minder koyu iki tonda.
    a.rect(16, 31, 6, 2, Tone.roof1);
    a.rect(16, 31, 5, 1, Tone.roof2);
  } else {
    beam(a, 13, 30, 20, kWood);
    beam(a, 12, 34, 22, kWood);
    a.rect(22, 26, 2, 8, Tone.wood1);
  }
  if (winter) snowRun(a, 13, 25, 32, 25, seed: 2);

  // Ön dikmeler, destekleri ve ana kiriş.
  for (final (x, side) in const [(3, 1), (40, -1)]) {
    post(a, x, 14, 43, kWood, 4);
    for (var k = 0; k < 5; k++) {
      final bx = (side > 0 ? x + 4 : x - 1) + side * k;
      a.rect(bx, 19 - k, 1, 2, side > 0 ? Tone.wood3 : Tone.wood2);
    }
    // Dipte taş pabuç.
    a.rect(x - 1, 41, 6, 3, Tone.stone3);
    a.rect(x - 1, 41, 5, 1, Tone.stone4);
    a.rect(x - 1, 43, 6, 1, Tone.stone2);
  }
  beam(a, 0, 11, 46, kWood, 4);
  a.rect(0, 14, 2, 1, Tone.wood1);
  // Kirişin üstünden taşan mertek uçları.
  for (var x = 5; x < 42; x += 7) {
    a.rect(x, 7, 3, 4, Tone.wood3);
    a.rect(x, 7, 3, 1, Tone.wood4);
    a.rect(x + 2, 8, 1, 3, Tone.wood2);
  }

  // Asma: soldaki dikmeye dolanıp üste yayılır.
  _trunk(
      a,
      back
          ? const [(40, 43), (42, 35), (39, 27), (42, 19), (38, 12)]
          : const [(4, 43), (2, 35), (5, 27), (2, 19), (6, 12)]);
  if (winter) {
    _bare(a, const [
      [(5, 12), (11, 8), (17, 10), (24, 6), (30, 9), (38, 7)],
      [(6, 11), (3, 7), (6, 4)],
      [(18, 9), (16, 5), (20, 3)],
      [(31, 9), (34, 5), (39, 4), (43, 7)],
      [(40, 11), (44, 15), (43, 21)],
    ]);
    snowRun(a, 0, 10, 45, 10, seed: 1);
    for (var x = 5; x < 42; x += 7) {
      a.rect(x, 6, 3, 1, Tone.cream);
    }
    a.rect(12, 7, 4, 1, Tone.cream);
    a.rect(33, 4, 4, 1, Tone.cream);
    foot(a, 1, 42, s);
    foot(a, 40, 43, s);
    return a;
  }
  _canopy(
      a,
      back
          ? const [
              (37, 9, 8, 6),
              (25, 6, 9, 5),
              (13, 8, 10, 5),
              (4, 13, 4, 6),
              (43, 18, 3, 5),
            ]
          : const [
              (9, 8, 9, 6),
              (21, 6, 9, 5),
              (33, 8, 10, 5),
              (42, 13, 4, 6),
              (3, 17, 3, 5),
            ],
      s,
      back ? 341 : 311);
  _grapes(
      a,
      back
          ? const [(9, 14), (19, 14), (33, 13)]
          : const [(10, 14), (22, 14), (30, 13), (36, 15)],
      s);
  foot(a, 0, 42, s);
  foot(a, 42, 43, s, 1);
  return a;
}

Art pergolaSide(S s) {
  final a = Art(24, 60);
  final winter = s == S.winter;

  // Uzayıp giden taş döşeme.
  for (var y = 35, i = 0; y < 56; y += 7, i++) {
    final x = i.isEven ? 10 : 9;
    a.rect(x, y, 8, 5, Tone.stone3);
    a.rect(x, y, 7, 1, Tone.stone4);
    a.rect(x + 1, y + 5, 7, 1, Tone.stone2);
  }

  // Arka dikmeler.
  final dimmed = dim(kWood);
  post(a, 3, 8, 36, dimmed);
  post(a, 18, 8, 36, dimmed);

  // Sol boyunca uzanan bank: sırtlık solda, oturak yanında, iki uçta kolçak.
  a.rect(5, 34, 2, 18, Tone.wood3);
  a.rect(5, 34, 1, 18, Tone.wood4);
  a.rect(7, 40, 5, 14, Tone.wood3);
  a.rect(7, 40, 1, 14, Tone.wood1);
  a.rect(11, 40, 1, 14, Tone.wood2);
  for (var y = 44; y < 53; y += 4) {
    a.rect(8, y, 3, 1, Tone.wood2);
  }
  a.rect(7, 54, 5, 2, Tone.wood1);
  post(a, 7, 56, 58, kDark, 1);
  post(a, 11, 56, 58, kDark, 1);
  for (final y in const [39, 52]) {
    a.rect(6, y - 3, 6, 2, Tone.wood4);
    a.rect(6, y - 1, 6, 1, Tone.wood1);
    a.rect(11, y, 1, 2, Tone.wood2);
  }
  a.rect(7, 42, 3, 6, Tone.roof1);
  a.rect(7, 42, 1, 6, Tone.roof2);
  if (winter) {
    snowRun(a, 5, 33, 6, 33, seed: 4);
    snowRun(a, 6, 35, 11, 35, seed: 1);
  }

  // Tavan: iki uzun kiriş ve aralarında mertekler.
  for (final x in const [2, 19]) {
    a.rect(x, 5, 3, 25, Tone.wood2);
    a.rect(x, 5, 1, 25, Tone.wood3);
    a.rect(x + 2, 5, 1, 25, Tone.wood1);
  }
  // Mertekler seyrek: aralarından bank ve döşeme görünür.
  for (var y = 5; y < 27; y += 7) {
    beam(a, 0, y, 24, kWood, 2);
    a.rect(1, y + 2, 22, 1, Tone.wood0);
  }

  // Ön dikmeler ve alın kirişi.
  for (final x in const [1, 19]) {
    post(a, x, 32, 59, kWood, 4);
    a.rect(x, 57, 4, 3, Tone.stone3);
    a.rect(x, 57, 3, 1, Tone.stone4);
    a.rect(x, 59, 4, 1, Tone.stone2);
  }
  for (var k = 0; k < 4; k++) {
    a.rect(5 + k, 36 - k, 1, 2, Tone.wood3);
    a.rect(18 - k, 36 - k, 1, 2, Tone.wood2);
  }
  beam(a, 0, 29, 24, kWood, 4);

  _trunk(a, const [(20, 59), (22, 50), (19, 42), (22, 34), (19, 29)]);
  if (winter) {
    _bare(a, const [
      [(20, 30), (16, 24), (19, 17), (13, 12), (15, 6)],
      [(16, 22), (8, 19), (6, 13), (10, 9)],
    ]);
    snowRun(a, 0, 28, 23, 28, seed: 2);
    for (var y = 5; y < 27; y += 7) {
      snowRun(a, 1, y - 1, y % 2 == 0 ? 14 : 9, y - 1, seed: y);
      snowRun(a, 15 + y % 3, y - 1, 22, y - 1, seed: y + 2);
    }
    foot(a, 1, 58, s);
    foot(a, 19, 59, s);
    return a;
  }
  _canopy(
      a,
      const [
        (6, 8, 6, 5),
        (18, 13, 5, 5),
        (6, 21, 5, 5),
        (17, 27, 6, 4),
        (21, 35, 3, 5),
      ],
      s,
      371);
  _grapes(a, const [(2, 31), (12, 31), (6, 25), (15, 16)], s);
  foot(a, 0, 58, s);
  foot(a, 20, 59, s, 1);
  return a;
}
