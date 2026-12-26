// Büyük süsler: salıncak (34×36, yandan 20×48), kuyu (30×40) ve çeşme
// (38×32). Beşer seviye.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';
import '../props.dart' as corner;
import 'things_kit.dart';

// ── Salıncak ──

/// Yuvarlak direk: sol yanı aydınlık. İki nokta arasında eğik durabilir.
/// [far]: arkada kalan direk bir ton koyu çizilir.
void _beam(Art a, int x0, int y0, int x1, int y1, int w, {bool far = false}) {
  for (var i = 0; i < w; i++) {
    final t = i == 0 ? Tone.wood3 : (i == w - 1 ? Tone.wood1 : Tone.wood2);
    a.line(x0 + i, y0, x1 + i, y1, far ? t.darker() : t);
  }
}

/// Yatay kiriş: üstü aydınlık, altı gölgeli.
void _bar(Art a, int x, int y, int w, int h) {
  a
    ..rect(x, y, w, h, Tone.wood2)
    ..rect(x, y, w, 1, Tone.wood4)
    ..rect(x, y + h - 1, w, 1, Tone.wood1);
}

/// Halat; kalın hâlinde burgusu okunur.
void _rope(Art a, int x, int y0, int y1) {
  for (var y = y0; y <= y1; y++) {
    a.dot(x, y, y % 3 == 0 ? Tone.earth2 : Tone.earth3);
  }
}

/// Demir zincir.
void _chain(Art a, int x, int y0, int y1) {
  for (var y = y0; y <= y1; y++) {
    a.dot(x, y, y.isEven ? Tone.stone3 : Tone.stone1);
  }
}

const _swingCushion = {
  'R': Tone.roof4,
  'r': Tone.roof3,
  'x': Tone.roof2,
  'c': Tone.cream,
};

/// Salıncağın 8 karelik bir turu, önden ve arkadan: (yükselme, yaklaşma).
/// Yaklaşan oturak iki sütun enli, uzaklaşan dar çizilir.
const _swingDepth = [
  (0, 0),
  (0, 1),
  (1, 1),
  (0, 1),
  (0, 0),
  (0, -1),
  (1, -1),
  (0, -1),
];

/// Yandan gerçek sarkaç: (yana, yukarı).
const _swingArc = [
  (0, 0),
  (2, 0),
  (3, 1),
  (2, 0),
  (0, 0),
  (-2, 0),
  (-3, 1),
  (-2, 0),
];

Piece swingPiece(int dir, int level, GardenSeason s, {int frame = 0}) {
  if (dir == 1) {
    final (sway, lift) = _swingArc[frame % 8];
    return _swingSide(level, s, sway: sway, lift: lift);
  }
  final (lift, grow) = _swingDepth[frame % 8];
  final back = dir == 2;
  return _swingFront(level, s,
      back: back, lift: lift, grow: back ? -grow : grow);
}

/// Sallanan bölümü [m] iskeletin [a] üstüne asar. Kiriş dibindeki zincir
/// yerinde kalır; altı [lift] kadar kalkar, oturak [grow] ile enlenir/daralır.
void _hang(Art a, Art m, int lift, int grow) {
  for (var y = 0; y < m.h; y++) {
    for (var x = 0; x < m.w; x++) {
      final t = m.at(x, y);
      if (t == Tone.none) continue;
      final ny = y < 14 ? y : y - lift;
      if (grow == 0 || y < 16) {
        a.dot(x, ny, t);
      } else if (grow > 0) {
        a.dot(x < 17 ? x - 1 : x + 1, ny, t);
        if (x == 16 || x == 17) a.dot(x, ny, t);
      } else if (x != 16 && x != 17) {
        a.dot(x < 17 ? x + 1 : x - 1, ny, t);
      }
    }
  }
}

Piece _swingFront(int level, GardenSeason s,
    {required bool back, int lift = 0, int grow = 0}) {
  // a: kıpırdamayan iskelet, m: zincir ve oturak.
  final a = Art(34, 36), m = Art(34, 36);
  switch (level) {
    case 1:
      // Eğri iki direk, sarkık kiriş, tek tahta.
      _beam(a, 3, 35, 5, 8, 3);
      _beam(a, 29, 35, 28, 9, 3);
      a
        ..line(3, 8, 17, 10, Tone.wood3)
        ..line(3, 9, 17, 11, Tone.wood2)
        ..line(3, 10, 17, 12, Tone.wood1)
        ..line(17, 10, 31, 9, Tone.wood3)
        ..line(17, 11, 31, 10, Tone.wood2)
        ..line(17, 12, 31, 11, Tone.wood1);
      _rope(m, 12, 12, 27);
      _rope(m, 22, 12, 28);
      // Sol halat düğümlü.
      m
        ..rect(11, 19, 3, 2, Tone.earth2)
        ..sprite(10, 27, const [
          'AAAAAA.......',
          'CCCCCCAAAAAAA',
          '......CCCCCCC'
        ], {
          ...kWoodKey,
        });
    case 2:
      // Düz direkler, köşe destekleri.
      _beam(a, 3, 35, 3, 8, 3);
      _beam(a, 28, 35, 28, 8, 3);
      _bar(a, 1, 6, 32, 3);
      _beam(a, 6, 14, 10, 9, 2);
      _beam(a, 26, 14, 22, 9, 2);
      _rope(m, 11, 9, 27);
      _rope(m, 22, 9, 27);
      _bar(m, 9, 28, 16, 3);
    case 3:
      // A ayaklar, sırtlıklı salıncak.
      _beam(a, 0, 35, 4, 7, 3);
      _beam(a, 8, 33, 4, 7, 2);
      _beam(a, 31, 35, 27, 7, 3);
      _beam(a, 24, 33, 28, 7, 2);
      _bar(a, 1, 5, 32, 4);
      _chain(m, 10, 9, 26);
      _chain(m, 23, 9, 26);
      _bar(m, 8, 20, 18, 3);
      for (var x = 10; x <= 22; x += 4) {
        m
          ..rect(x, 23, 2, 4, Tone.wood2)
          ..rect(x, 23, 1, 4, Tone.wood3);
      }
      _bar(m, 7, 27, 20, 2);
      _bar(m, 7, 29, 20, 3);
    case 4:
      // Kolçaklı geniş oturak, payandalı kalın ayaklar.
      _beam(a, 0, 35, 3, 7, 4);
      _beam(a, 30, 35, 27, 7, 4);
      _beam(a, 3, 16, 9, 8, 2);
      _beam(a, 29, 16, 23, 8, 2);
      _bar(a, 0, 3, 34, 5);
      a
        ..rect(1, 1, 3, 2, Tone.wood3)
        ..rect(30, 1, 3, 2, Tone.wood3)
        ..rect(1, 1, 3, 1, Tone.wood4)
        ..rect(30, 1, 3, 1, Tone.wood4);
      _chain(m, 8, 8, 24);
      _chain(m, 25, 8, 24);
      _bar(m, 7, 17, 20, 3);
      m.rect(9, 20, 16, 8, Tone.wood2);
      for (var x = 12; x <= 22; x += 5) {
        m.rect(x, 20, 1, 8, Tone.wood1);
      }
      _bar(m, 5, 24, 5, 3);
      _bar(m, 24, 24, 5, 3);
      m
        ..rect(7, 27, 2, 2, Tone.wood2)
        ..rect(25, 27, 2, 2, Tone.wood1);
      _bar(m, 6, 28, 22, 2);
      _bar(m, 6, 30, 22, 3);
    default:
      // Küçük beşik çatı, minderli oymalı oturak.
      _beam(a, 1, 35, 3, 9, 3);
      _beam(a, 30, 35, 28, 9, 3);
      _bar(a, 0, 8, 34, 3);
      // Kiremitli çatı: basık üçgen.
      for (var y = 0; y < 9; y++) {
        final half = math.min(17, 3 + y * 2);
        final tone = y % 3 == 2 ? Tone.roof1 : Tone.roof2;
        a.rect(17 - half, y, half * 2, 1, tone);
        a.rect(17 - half, y, 2, 1, Tone.roof3);
        if (y % 3 != 2) {
          for (var x = 17 - half + 3 + y % 2 * 2; x < 17 + half - 2; x += 5) {
            a.rect(x, y, 2, 1, Tone.roof3);
          }
        }
      }
      a.rect(0, 9, 34, 1, Tone.roof0);
      _chain(m, 9, 11, 25);
      _chain(m, 24, 11, 25);
      m.sprite(
          7,
          17,
          const [
            '.......AAAAAA.......',
            '...AAAAABBCBBAAAAA..',
            'AAABBDBBCBBBCBDBBAAC',
            'BCBCBCBCBCBCBCBCBCBD',
          ],
          kWoodKey);
      m.sprite(
          9,
          22,
          const [
            'RRRRRRRRRRRRRRRr',
            'rrcrrrcrrrcrrrcx',
            'xxcxxxcxxxcxxxcx',
          ],
          _swingCushion);
      _bar(m, 6, 25, 4, 3);
      _bar(m, 24, 25, 4, 3);
      _bar(m, 7, 28, 20, 2);
      _bar(m, 7, 30, 20, 3);
  }
  if (back) {
    // Arkadan: oturağın arkası düz tahta, minder görünmez.
    if (level >= 3) {
      final (y, h) =
          switch (level) { 3 => (20, 7), 4 => (17, 10), _ => (19, 9) };
      final x = level == 3 ? 8 : 7, w = level == 3 ? 18 : 20;
      _bar(m, x, y, w, h);
      for (var i = x + 4; i < x + w - 2; i += 5) {
        m.rect(i, y + 1, 1, h - 2, Tone.wood1);
      }
    }
  }
  // Oturağın üstündeki kar ve yaprak onunla sallanır.
  if (s == GardenSeason.winter) {
    final y = switch (level) { 1 => 27, 2 => 28, _ => 29 };
    drift(m, 10, y, '12321');
    drift(m, 18, level == 1 ? 28 : y, '1221');
  }
  if (s == GardenSeason.autumn) leaf(m, 12, level == 1 ? 26 : 27);
  _hang(a, m, lift, grow);
  switch (s) {
    case GardenSeason.winter:
      frost(a, 0, 33);
    case GardenSeason.autumn:
      leaf(a, 20, 34, red: true);
    case GardenSeason.spring:
      bloom(a, 6, 33);
      bloom(a, 25, 33, pink: true);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 17);
}

/// Yandan: uzaktaki "A" ince ve koyu, yakındaki kalın ve açık; aralarında
/// çimen kalır. Oturak yalnız yandan kesitiyle (sırtlık ve oturak, "L") iki
/// ayağın arasında asılıdır. [sway] oturağın yana salınımı, [lift] yukarı.
Piece _swingSide(int level, GardenSeason s, {int sway = 0, int lift = 0}) {
  final a = Art(20, 48);
  // Uzak ayaklar ve derinliğe giden kiriş.
  for (final x in const [3, 16]) {
    a.line(x, 27, x < 10 ? 9 : 10, 5, Tone.wood1);
    if (level >= 4) a.line(x + 1, 27, x < 10 ? 10 : 11, 5, Tone.wood1);
  }
  a
    ..rect(9, 4, 2, 20, Tone.wood2)
    ..rect(9, 4, 1, 20, Tone.wood3);
  // Oturak ve zinciri; yalnız bunlar sallanır. Açık renk, altta ve sağda koyu
  // kenarla arka ayakların önünde seçilir.
  final x = 5 + sway, y = 19 - lift;
  final rope = level >= 3 ? Tone.stone3 : Tone.earth3;
  if (level >= 3) {
    a
      ..line(9, 7, x + 1, y - 9, rope)
      ..line(10, 7, x + 9, y - 1, rope)
      // Önce gölge (bir piksel sağa ve aşağı), üstüne sırtlık ve oturak.
      ..rect(x + 1, y - 7, 3, 11, Tone.wood0)
      ..rect(x + 1, y, 10, 4, Tone.wood0)
      ..rect(x, y - 8, 3, 10, Tone.wood3)
      ..rect(x, y - 8, 1, 10, Tone.wood4)
      ..rect(x, y - 1, 10, 2, Tone.wood4)
      ..rect(x, y + 1, 10, 2, Tone.wood2);
    if (level >= 4) {
      // Kolçak ve dikmesi.
      a
        ..rect(x + 3, y - 6, 6, 1, Tone.wood4)
        ..rect(x + 3, y - 5, 6, 1, Tone.wood1)
        ..rect(x + 7, y - 4, 2, 3, Tone.wood2);
    }
    if (level == 5) {
      a
        ..rect(x + 1, y - 7, 2, 8, Tone.roof3)
        ..rect(x + 1, y - 5, 2, 1, Tone.cream)
        ..rect(x + 1, y - 1, 8, 1, Tone.roof3)
        ..rect(x + 5, y - 1, 1, 1, Tone.cream);
    }
  } else {
    a
      ..line(9, 7, x + 1, y, rope)
      ..line(10, 7, x + 9, y, rope)
      ..rect(x + 1, y + 1, 10, 2, Tone.wood0)
      ..rect(x, y, 10, 1, Tone.wood4)
      ..rect(x, y + 1, 10, 1, Tone.wood2);
    if (level == 1) a.rect(x + 2, y - 6, 2, 2, Tone.earth2);
  }
  // Yakın ayaklar en önde.
  if (level == 1) {
    _beam(a, 0, 47, 7, 25, 2);
    _beam(a, 18, 47, 11, 25, 2);
  } else {
    _beam(a, 0, 47, 7, 25, 3);
    _beam(a, 17, 47, 10, 25, 3);
  }
  _bar(a, 6, 23, 8, 3);
  if (level == 2) _bar(a, 4, 37, 12, 2);
  if (level == 5) {
    // Üstten görünen beşik çatı.
    for (var r = 0; r < 9; r++) {
      final back = r < 4;
      final tone = r % 3 == 2
          ? (back ? Tone.roof2 : Tone.roof1)
          : (back ? Tone.roof3 : Tone.roof2);
      a
        ..rect(2, r, 16, 1, tone)
        ..rect(2, r, 2, 1, back ? Tone.roof4 : Tone.roof3);
      for (var i = 5 + (r ~/ 3) % 2 * 2; i < 15; i += 5) {
        if (r % 3 != 2) a.rect(i, r, 2, 1, back ? Tone.roof4 : Tone.roof3);
      }
    }
    a
      ..rect(2, 4, 16, 1, Tone.roof4)
      ..rect(2, 9, 16, 1, Tone.roof0)
      ..rect(1, 1, 1, 8, Tone.wood3)
      ..rect(18, 1, 1, 8, Tone.wood1);
  }
  switch (s) {
    case GardenSeason.winter:
      if (level == 5) {
        patch(a, 2, 0, const [
          '.WWWWWWWWWWWWWW.',
          'WWWWWWWWWWWWWWWw',
          'WWWWWWWWWWWWWWww',
          '.wwWWWwwwWWWww..',
          '....www...ww....',
        ]);
      } else {
        patch(a, 7, 2, const ['.WWWW.', 'WWWWWw', '.wwww.']);
      }
      patch(a, 6, 21, const ['.WWWWWW.', 'WWWWWWWw', 'w.wwww.w']);
      patch(a, x + 3, y - 3, const ['.WWW.', 'WWWWw']);
    case GardenSeason.autumn:
      leaf(a, x + 3, y - 3);
      leaf(a, 14, 45, red: true);
    case GardenSeason.spring:
      bloom(a, 8, 45);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 10, tall: 0);
}

// ── Kuyu ──

const _stone = {
  'S': Tone.stone4,
  's': Tone.stone3,
  't': Tone.stone2,
  'u': Tone.stone1,
  'v': Tone.stone0,
  'w': Tone.water0,
  'W': Tone.water1,
};

/// Taş bilezik ve su (24×11; örnek köşedeki kuyunun ağzı).
const _ring = [
  '....SSSSSSSSSSSSSSSS....',
  '.SSSwwwwwwwwwwwwwwwwsss.',
  'SSwwWWWWWwwwwwwwwwwwwsst',
  'sSSSwwwwwwwwwwwwwwwwsstt',
  '.sSSSSSSSSSSSSSSSSSsstu.',
  '.sssstttttttttttttttuuv.',
  '.sstuSsssttuSsssttuSttv.',
  '.sttustttttusttttuvstuv.',
  '.uuuuuuuuuuuuuuuuuvvvvv.',
  '..ssssttuSsssttuSstuvv..',
  '....ttttuuttttuuttvv....',
];

const _bucket = [
  '.EEEE.',
  'AAAABC',
  'BBCBCD',
  'uuuuvv',
  'BBCCDD',
  '.CCDD.',
];

const _bucketKey = {...kWoodKey, 'u': Tone.stone1, 'v': Tone.stone0};

/// Basamaklı beşik çatı: [top] tepe satırı, altta saçak gölgesi. Kiremit
/// sıraları üç satırda bir.
void _gable(Art a, int cx, int top, int h, int halfTop, int halfBottom,
    {required bool tiles}) {
  final light = tiles ? Tone.roof3 : Tone.wood4;
  final mid = tiles ? Tone.roof2 : Tone.wood3;
  final dark = tiles ? Tone.roof1 : Tone.wood2;
  final edge = tiles ? Tone.roof0 : Tone.wood0;
  for (var y = 0; y < h; y++) {
    final half = halfTop + (halfBottom - halfTop) * y ~/ math.max(1, h - 1);
    final x = cx - half, w = half * 2;
    a
      ..rect(x, top + y, w, 1, y % 3 == 2 ? dark : mid)
      ..rect(x, top + y, 2, 1, light)
      ..rect(x + w - 2, top + y, 2, 1, dark);
    if (y % 3 != 2) {
      for (var i = x + 3 + (y ~/ 3) % 2 * 2; i < x + w - 3; i += 5) {
        a.rect(i, top + y, 2, 1, light);
      }
    }
  }
  a
    ..rect(cx - halfTop, top, halfTop * 2, 1, light)
    ..rect(cx - halfBottom, top + h, halfBottom * 2, 1, edge);
}

Piece wellPiece(int dir, int level, GardenSeason s) {
  final a = Art(30, 40);
  final winter = s == GardenSeason.winter;
  void ring(int y) => a.sprite(3, y, _ring, _stone);
  void post(int x, int y0, int y1, {int w = 3}) => _beam(a, x, y1, x, y0, w);
  switch (level) {
    case 1:
      // Tek eğik direk, kola asılı kova; yamalı bilezik.
      final left = dir == 2;
      _beam(a, left ? 4 : 23, 33, left ? 2 : 25, 11, 3);
      a
        ..line(left ? 2 : 26, 11, 14, 15, Tone.wood3)
        ..line(left ? 2 : 26, 12, 14, 16, Tone.wood2)
        ..line(left ? 2 : 26, 13, 14, 17, Tone.wood1);
      _rope(a, 14, 17, 24);
      ring(29);
      a
        // Kenardan bir taş kopmuş.
        ..rect(left ? 19 : 7, 29, 4, 1, Tone.none)
        ..rect(left ? 19 : 7, 30, 4, 1, Tone.stone2)
        ..sprite(11, 23, _bucket, _bucketKey)
        ..sprite(left ? 20 : 4, 34, const ['.mm.', 'MmmM', '.MM.'],
            const {'m': Tone.leaf3, 'M': Tone.leaf2});
    case 2:
      // Çatısız: iki dikme, kiriş ve çıkrık.
      post(5, 14, 32);
      post(22, 14, 32);
      _bar(a, 3, 12, 24, 3);
      _bar(a, 8, 20, 14, 2);
      _rope(a, 15, 15, 24);
      ring(29);
      a.sprite(12, 23, _bucket, _bucketKey);
      _crank(a, dir, 24, 20);
    case 3:
      a.blit(corner.well().art, 2, 10);
      if (dir == 2) {
        // Arkadan: kol öbür yanda.
        for (var y = 22; y <= 25; y++) {
          a
            ..dot(22, y, Tone.wood3)
            ..dot(23, y, Tone.wood2)
            ..dot(24, y, Tone.wood1)
            ..dot(25, y, Tone.none);
        }
        a
          ..rect(2, 22, 4, 1, Tone.stone2)
          ..rect(2, 22, 1, 5, Tone.stone1)
          ..rect(1, 26, 2, 2, Tone.wood2);
      }
    case 4:
      // Kiremit çatılı, bir sıra yüksek bilezik, sarmaşık.
      post(4, 14, 31);
      post(23, 14, 31);
      _gable(a, 15, 2, 12, 7, 15, tiles: true);
      _bar(a, 7, 18, 16, 2);
      _rope(a, 15, 20, 23);
      ring(26);
      a
        ..sprite(3, 34, _ring.sublist(5), _stone)
        ..sprite(12, 22, _bucket, _bucketKey);
      _crank(a, dir, 24, 18);
      final x = dir == 2 ? 23 : 4;
      final stem = winter ? Tone.wood1 : Tone.leaf1;
      a
        ..line(x + 2, 35, x, 28, stem)
        ..line(x, 28, x + 2, 22, stem)
        ..line(x + 2, 22, x, 16, stem);
      if (!winter) {
        final key = s == GardenSeason.autumn
            ? const {'H': Tone.gold1, 'h': Tone.roof3}
            : const {'H': Tone.leaf3, 'h': Tone.leaf2};
        for (final (dx, y) in const [(-1, 31), (1, 24), (-1, 18), (2, 34)]) {
          a.sprite(x + dx, y, const ['HH.', 'hhH'], key);
        }
      }
    default:
      // İşlemeli taş, süslü çatı, küçük fener.
      post(4, 16, 31);
      post(23, 16, 31);
      _gable(a, 15, 4, 12, 3, 15, tiles: true);
      a
        ..sprite(13, 0, const ['.GG.', '.gg.', '..g.', '.SS.'],
            const {'G': Tone.gold2, 'g': Tone.gold1, 'S': Tone.stone3})
        // Alınlıkta yuvarlak oyma.
        ..sprite(13, 9, const ['.SS.', 'SwwS', 'SwwS', '.tt.'],
            const {'S': Tone.stone4, 'w': Tone.water1, 't': Tone.stone3});
      _bar(a, 7, 19, 16, 2);
      _rope(a, 15, 21, 23);
      ring(25);
      a
        // İkinci sıra: oyma kuşak ve kaide.
        ..sprite(
            4,
            34,
            const [
              'SsSSsSSsSSsSSsSSsSSsuu',
              'ssuussuussuussuussuuuv',
              'tSSttSSttSSttSSttSSttv',
              'sssssssssttttttttuuuvv',
              '.ttttttttuuuuuuuvvvvv.',
              '...uuuuuuuvvvvvvvv....',
            ],
            _stone)
        ..sprite(12, 21, _bucket, _bucketKey);
      // Saçağa asılı fener.
      final x = dir == 2 ? 3 : 23;
      a
        ..line(x + 1, 17, x + 1, 19, Tone.stone1)
        ..sprite(x, 20, const [
          '111',
          'yyg',
          'yyg',
          '000'
        ], const {
          '1': Tone.stone1,
          '0': Tone.stone0,
          'y': Tone.glow1,
          'g': Tone.glow0,
        });
      _crank(a, dir, dir == 2 ? 24 : 1, 24);
  }
  if (dir == 1) _wellSide(a, level);
  calm(a, const {
    Tone.wood0: Tone.wood1,
    Tone.wood4: Tone.wood3,
    Tone.stone0: Tone.stone1,
    Tone.roof0: Tone.roof1,
    Tone.gold2: Tone.gold1,
    Tone.leaf1: Tone.leaf2,
    Tone.earth3: Tone.wood3,
    Tone.earth2: Tone.wood2,
  });
  switch (s) {
    case GardenSeason.winter:
      final (x0, x1) = switch (level) {
        1 => (2, 27),
        2 => (3, 26),
        3 => (2, 27),
        _ => (0, 29),
      };
      frost(a, x0, x1);
      // Bileziğin ön dudağında kar.
      drift(a, 5, level >= 4 ? (level == 4 ? 30 : 29) : 33, '122321');
      drift(a, 18, level >= 4 ? (level == 4 ? 30 : 29) : 33, '12221');
    case GardenSeason.autumn:
      leaf(a, 8, level == 1 ? 34 : 33);
      leaf(a, 20, level <= 2 ? 29 : 12, red: true);
    case GardenSeason.spring:
      // En işlemeli kuyuda renk payı dolu; çiçek alt seviyelerde.
      if (level < 5) {
        bloom(a, 0, 37);
        bloom(a, 27, 37);
      }
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 15);
}

/// Çıkrık kolu: önde sağa, arkada sola uzanır.
void _crank(Art a, int dir, int x, int y) {
  if (dir == 1) return;
  if (dir == 2) {
    a
      ..rect(1, y, 4, 1, Tone.stone2)
      ..rect(1, y, 1, 5, Tone.stone1)
      ..rect(0, y + 4, 2, 2, Tone.wood2);
  } else {
    a
      ..rect(x + 1, y, 4, 1, Tone.stone2)
      ..rect(x + 4, y, 1, 5, Tone.stone1)
      ..rect(x + 4, y + 4, 2, 2, Tone.wood2);
  }
}

/// Yandan: kalkan duvarı bize döner, tek dikme önde; kol öne uzanır.
void _wellSide(Art a, int level) {
  // Yandan görünüm ön görünümün direk ve çatısını siler, yerine derin
  // yüzünü koyar; bilezik yuvarlak olduğu için aynı kalır.
  final rim = switch (level) { 1 || 2 || 3 => 29, 4 => 26, _ => 25 };
  for (var y = 0; y < rim; y++) {
    for (var x = 0; x < a.w; x++) {
      a.dot(x, y, Tone.none);
    }
  }
  // Uzak dikme ağzın ardında, yakın dikme önde.
  void near(int y0) {
    _beam(a, 13, 33, 13, y0, 3);
  }

  switch (level) {
    case 1:
      _beam(a, 13, rim + 1, 12, 12, 3);
      a
        ..line(13, 12, 15, 17, Tone.wood3)
        ..line(14, 12, 16, 17, Tone.wood2);
      _rope(a, 16, 18, 25);
      a.sprite(13, 23, _bucket, _bucketKey);
    case 2:
      near(14);
      _bar(a, 11, 12, 7, 3);
      _rope(a, 18, 15, 24);
      a.sprite(16, 23, _bucket, _bucketKey);
    default:
      final tiles = level >= 4;
      final top = level == 3 ? 10 : (level == 4 ? 2 : 4);
      near(top + 10);
      // Kalkan: üçgen çatı, iki yamaç.
      for (var y = 0; y < 12; y++) {
        final half = 1 + y * (level == 3 ? 10 : 13) ~/ 11;
        final x = 15 - half;
        a
          ..rect(x, top + y, half * 2, 1, y % 3 == 2 ? Tone.wood1 : Tone.wood2)
          ..rect(x, top + y, 3, 1, tiles ? Tone.roof3 : Tone.wood4)
          ..rect(
              x + half * 2 - 3, top + y, 3, 1, tiles ? Tone.roof1 : Tone.wood1);
      }
      a.rect(15 - (level == 3 ? 11 : 14), top + 12, level == 3 ? 22 : 28, 1,
          tiles ? Tone.roof0 : Tone.wood0);
      _rope(a, 18, top + 13, rim - 5);
      a.sprite(16, rim - 6, _bucket, _bucketKey);
      if (level == 5) {
        a.sprite(13, top - 4, const ['.GG.', '.gg.', '..g.', '.SS.'],
            const {'G': Tone.gold2, 'g': Tone.gold1, 'S': Tone.stone3});
        a.sprite(4, top + 13, const [
          '.1.',
          '111',
          'yyg',
          'yyg',
          '000'
        ], const {
          '1': Tone.stone1,
          '0': Tone.stone0,
          'y': Tone.glow1,
          'g': Tone.glow0,
        });
      }
  }
  // Kol bize doğru uzanır.
  if (level >= 2) {
    final y = level == 2 ? 19 : rim - 9;
    a
      ..rect(9, y, 4, 2, Tone.stone2)
      ..rect(9, y, 1, 6, Tone.stone1)
      ..rect(8, y + 5, 3, 2, Tone.wood3);
  }
}

// ── Çeşme ──

/// Yuvarlak havuz: üstte aydınlık bilezik, içinde su, önde taş duvar.
void _basin(Art a, double cx, double cy, double rx, double ry, int wall,
    {required bool winter, bool carved = false}) {
  final left = (cx - rx).floor(), right = (cx + rx).ceil();
  for (var x = left; x < right; x++) {
    final dx = (x + .5 - cx) / rx;
    if (dx.abs() > 1) continue;
    final y0 = (cy + ry * math.sqrt(1 - dx * dx)).round() - 1;
    final tone = dx < .4 ? Tone.stone2 : Tone.stone1;
    for (var y = y0; y < y0 + wall; y++) {
      final joint = (x - left) % 7 == 3 && y > y0 + 1;
      a.dot(x, y, joint ? tone.darker() : tone);
    }
    // Dip koyu: açık taş döşemede de havuz yerden ayrılır.
    a
      ..dot(x, y0 + 1, dx < -.45 ? Tone.stone3 : tone)
      ..dot(x, y0 + wall - 1, dx < .4 ? Tone.stone1 : Tone.stone0);
    // Oyma kuşak: aralıklı kısa kabartma, altında gölgesi.
    if (carved && (x - left) % 7 < 3) {
      a
        ..dot(x, y0 + 2, Tone.stone4)
        ..dot(x, y0 + 3, tone.darker());
    }
  }
  a
    ..ellipse(cx, cy, rx, ry, Tone.stone4)
    ..ellipse(cx, cy, rx - 3, ry - 2, winter ? Tone.water3 : Tone.water1);
  // Bileziğin uzak kenarı: döşemeye karışmasın.
  for (var x = left; x < right; x++) {
    for (var y = 0; y < cy; y++) {
      if (a.at(x, y) != Tone.stone4) continue;
      a.dot(x, y, Tone.stone2);
      break;
    }
  }
  // Arka bileziğin suya düşen gölgesi.
  for (var y = 0; y < a.h; y++) {
    for (var x = 0; x < a.w; x++) {
      final t = a.at(x, y);
      if ((t == Tone.water1 || t == Tone.water3) &&
          a.at(x, y - 2) == Tone.stone4) {
        a.dot(x, y, winter ? Tone.water2 : Tone.water0);
      }
    }
  }
  final wx = cx.round(), wy = cy.round();
  if (winter) {
    a
      ..rect(wx - 8, wy + 1, 4, 1, Tone.cream)
      ..rect(wx + 4, wy - 1, 5, 1, Tone.cream);
  } else {
    a
      ..rect(wx - 9, wy + 1, 4, 1, Tone.water2)
      ..rect(wx + 5, wy, 4, 1, Tone.water2)
      ..rect(wx + 1, wy + 2, 3, 1, Tone.water3);
  }
}

/// Üst çanak: ağzı yatay, altı kavisli.
void _bowl(Art a, int cx, int y, int half, int depth, {required bool winter}) {
  for (var i = 0; i < depth; i++) {
    final w = half - i * i * half ~/ (depth * depth + 1);
    a
      ..rect(cx - w, y + 1 + i, w * 2, 1, Tone.stone2)
      ..rect(cx - w, y + 1 + i, math.max(1, w ~/ 2), 1, Tone.stone3)
      ..rect(cx + w - math.max(1, w ~/ 3), y + 1 + i, math.max(1, w ~/ 3), 1,
          Tone.stone1);
  }
  a
    ..rect(cx - half, y, half * 2, 1, Tone.stone4)
    ..rect(cx - half + 1, y - 1, half * 2 - 2, 1, Tone.stone4)
    ..rect(cx - half + 2, y - 1, half * 2 - 4, 1,
        winter ? Tone.water3 : Tone.water2);
}

/// Dökülen su; kışın buz sarkıtı. [bend]: yayın dışa açılması, [phase]:
/// aşağı akan parıltının karesi (0–5).
void _stream(Art a, int x, int y0, int y1, int bend,
    {required bool winter, int phase = 0}) {
  if (winter) {
    final end = y0 + math.max(3, (y1 - y0) ~/ 2);
    for (var y = y0; y <= end; y++) {
      a.dot(x, y, y > end - 2 ? Tone.water3 : Tone.cream);
      if (y < y0 + 2) a.dot(x + (bend > 0 ? 1 : -1), y, Tone.water3);
    }
    return;
  }
  for (var y = y0; y <= y1; y++) {
    final k = (y - y0) / math.max(1, y1 - y0);
    final dx = (bend * math.sqrt(k)).round();
    a
      ..dot(x + dx, y, (y - y0 - phase) % 6 < 2 ? Tone.cream : Tone.water3)
      ..dot(x + dx + (bend > 0 ? -1 : 1), y, Tone.water2);
  }
  // Suya değdiği yerde köpük.
  a.rect(x + bend - 1, y1 + 1, 3, 1, Tone.water3);
}

/// Havuzda büyüyen halka: yalnız suyun üstüne düşer.
void _ripple(Art a, int cx, int cy, int phase) {
  final r = 1 + phase, ry = 1 + phase ~/ 3;
  final tone = phase < 3 ? Tone.water3 : Tone.water2;
  for (var x = -r; x <= r; x++) {
    final dy = (ry * math.sqrt(1 - x * x / (r * r))).round();
    for (final y in [cy - dy, cy + dy]) {
      final t = a.at(cx + x, y);
      if (t == Tone.water1 || t == Tone.water0) a.dot(cx + x, y, tone);
    }
  }
}

/// (x, y)'den iki yana sıçrayıp düşen damlalar; 6 karenin üçünde görünür.
void _splash(Art a, int x, int y, int phase) {
  final step = phase % 6;
  if (step < 1 || step > 3) return;
  final up = step == 2 ? 3 : 2;
  a
    ..dot(x - 1 - step, y - up, Tone.cream)
    ..dot(x + 1 + step, y - up + 1, Tone.water3);
}

Piece fountainPiece(int dir, int level, GardenSeason s, {int frame = 0}) {
  final a = Art(38, 32);
  final winter = s == GardenSeason.winter;
  final p = frame % 6;
  // Fıskiyenin bu karede yükselip alçalışı.
  final jet = const [0, 1, 2, 1, 0, -1][p];
  // Suya düşülen yerler: halkalar buradan büyür.
  final hits = switch (level) {
    1 => [(dir == 1 ? 17 : 19, 24)],
    2 => const [(10, 23), (28, 23)],
    3 => const [(8, 23), (29, 23)],
    4 => const [(7, 23), (30, 23)],
    _ => const [(5, 23), (32, 23)],
  };
  void flow(int x, int y0, int y1, int bend) =>
      _stream(a, x, y0, y1, bend, winter: winter, phase: p);
  switch (level) {
    case 1:
      // Alçak yalak ve eğri borulu taş dikme.
      void post(int x, int y) {
        a
          ..rect(x, y, 6, 13, Tone.stone2)
          ..rect(x, y, 2, 13, Tone.stone3)
          ..rect(x + 4, y, 2, 13, Tone.stone1)
          ..rect(x - 1, y - 2, 8, 2, Tone.stone3)
          ..rect(x - 1, y - 2, 8, 1, Tone.stone4)
          ..rect(x + 1, y + 6, 3, 1, Tone.stone1);
      }

      if (dir == 0) post(16, 10);
      if (dir == 1) post(5, 12);
      _basin(a, 19, 23, 14, 5, 5, winter: winter);
      switch (dir) {
        case 0:
          a.rect(18, 15, 2, 2, Tone.stone0);
          flow(19, 17, 23, 0);
        case 1:
          post(5, 12);
          a.rect(11, 16, 3, 2, Tone.stone0);
          flow(13, 18, 23, 4);
        default:
          post(16, 15);
      }
      // Yosun.
      a.sprite(dir == 1 ? 27 : 7, 25, const ['.mm..', 'mMMmm', '.M.M.'],
          const {'m': Tone.leaf3, 'M': Tone.leaf2});
    case 2:
      _basin(a, 19, 23, 15, 5, 5, winter: winter);
      // Ortada dikme ve başlık.
      a
        ..rect(16, 13, 6, 11, Tone.stone2)
        ..rect(16, 13, 2, 11, Tone.stone3)
        ..rect(20, 13, 2, 11, Tone.stone1)
        ..rect(15, 23, 8, 2, Tone.stone3)
        ..rect(15, 11, 8, 2, Tone.stone3)
        ..rect(15, 11, 8, 1, Tone.stone4)
        ..ellipse(19, 9, 3, 2.5, Tone.stone3)
        ..rect(17, 7, 3, 1, Tone.stone4);
      flow(15, 14, 21, -5);
      flow(22, 14, 21, 5);
      if (dir == 0) flow(19, 15, 23, 0);
      if (dir == 1) a.rect(19, 15, 2, 2, Tone.stone0);
    case 3:
      _basin(a, 19, 23, 16, 5, 5, winter: winter);
      a
        ..rect(17, 14, 4, 10, Tone.stone2)
        ..rect(17, 14, 1, 10, Tone.stone3)
        ..rect(20, 14, 1, 10, Tone.stone1)
        ..rect(15, 23, 8, 2, Tone.stone3);
      _bowl(a, 19, 13, 9, 4, winter: winter);
      // Tepedeki fıskiye başı.
      a
        ..rect(18, 8, 2, 5, Tone.stone2)
        ..rect(17, 7, 4, 2, Tone.stone3)
        ..rect(18, 6, 2, 1, Tone.stone4);
      if (!winter) {
        a
          ..rect(18, 3 - jet, 2, 3 + jet, Tone.water3)
          ..dot(18, 3 - jet, Tone.cream);
      }
      flow(10, 14, 22, -2);
      flow(27, 14, 22, 2);
    case 4:
      _basin(a, 19, 23, 17, 6, 5, winter: winter);
      a
        ..rect(16, 15, 6, 10, Tone.stone2)
        ..rect(16, 15, 2, 10, Tone.stone3)
        ..rect(20, 15, 2, 10, Tone.stone1)
        ..rect(15, 18, 8, 2, Tone.stone3)
        ..rect(14, 24, 10, 2, Tone.stone3);
      _bowl(a, 19, 14, 11, 4, winter: winter);
      // Fıskiye başı; su şemsiye gibi açılıp üst çanağa dökülür.
      a
        ..rect(17, 10, 4, 4, Tone.stone2)
        ..rect(17, 10, 1, 4, Tone.stone3)
        ..rect(20, 10, 1, 4, Tone.stone1)
        ..rect(16, 9, 6, 2, Tone.stone3)
        ..rect(16, 9, 6, 1, Tone.stone4);
      if (!winter) {
        a
          ..rect(18, 2 - jet, 1, 7 + jet, Tone.water3)
          ..rect(19, 2 - jet, 1, 7 + jet, Tone.water2)
          ..dot(18, 2 - jet, Tone.cream);
        flow(17, 3 - jet, 12, -7);
        flow(20, 3 - jet, 12, 7);
      }
      flow(8, 15, 22, -2);
      flow(29, 15, 22, 2);
    default:
      _basin(a, 19, 23, 18, 6, 5, winter: winter, carved: dir != 2);
      a
        ..rect(16, 16, 6, 9, Tone.stone2)
        ..rect(16, 16, 2, 9, Tone.stone3)
        ..rect(20, 16, 2, 9, Tone.stone1)
        ..rect(14, 24, 10, 2, Tone.stone3)
        ..rect(15, 19, 8, 2, Tone.stone4);
      _bowl(a, 19, 15, 13, 4, winter: winter);
      a
        ..rect(17, 9, 4, 6, Tone.stone2)
        ..rect(17, 9, 1, 6, Tone.stone3)
        ..rect(20, 9, 1, 6, Tone.stone1);
      _bowl(a, 19, 8, 8, 3, winter: winter);
      // Tepede taş kozalak ve boynu.
      a.rect(18, 6, 2, 1, Tone.stone1);
      a.sprite(
          17,
          0,
          const [
            '.SS.',
            'SssS',
            'stst',
            'tstu',
            '.tu.',
            '.st.',
          ],
          _stone);
      flow(10, 9, 14, -1);
      flow(27, 9, 14, 1);
      flow(5, 16, 22, -1);
      flow(32, 16, 22, 1);
  }
  if (!winter) {
    for (var i = 0; i < hits.length; i++) {
      // İki yan aynı anda değil, sırayla dalgalanır.
      final at = (p + i * 3) % 6;
      final (x, y) = hits[i];
      _ripple(a, x, y, at);
      if (level != 3 && level != 4) _splash(a, x, y, at);
    }
    // Fıskiyenin tepesinden kopan damlalar.
    if ((level == 3 || level == 4) && p >= 2 && p <= 4) {
      a
        ..dot(18 - p, p * 2 - 2, Tone.cream)
        ..dot(19 + p, p * 2 - 1, Tone.water3);
    }
  }
  switch (s) {
    case GardenSeason.winter:
      // Bilezik ve tepedeki taşların üstünde kar.
      drift(a, 6, level == 1 ? 21 : 20, '12221');
      drift(a, 28, level == 1 ? 21 : 20, '12221');
      final (x, y, p) = switch (level) {
        1 => (
            dir == 1 ? 4 : 15,
            dir == 1 ? 10 : (dir == 0 ? 8 : 13),
            '12333321'
          ),
        2 => (16, 7, '123321'),
        3 => (17, 6, '2332'),
        4 => (16, 8, '123321'),
        _ => (17, 1, '2332'),
      };
      drift(a, x, y, p);
      if (level >= 3) {
        final (half, row) = switch (level) {
          3 => (9, 12),
          4 => (11, 13),
          _ => (13, 14),
        };
        drift(a, 19 - half, row, '12221');
        drift(a, 19 + half - 5, row, '12221');
      }
    case GardenSeason.autumn:
      leaf(a, 10, 22);
      leaf(a, 25, 24, red: true);
      leaf(a, 1, 30);
    case GardenSeason.spring:
      bloom(a, 0, 29);
      bloom(a, 35, 29, pink: true);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 19);
}
