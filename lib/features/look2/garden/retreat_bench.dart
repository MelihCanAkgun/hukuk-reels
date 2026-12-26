// Salıncaklı bank (38 × 40; yandan 22 × 48) ve beş seviyeli kalpli bank
// (28 × 26; yandan 16 × 34).

import '../kit.dart';
import 'retreat_kit.dart';

// ── Salıncaklı bank ──

/// Bir yana açılan A ayak: tepe ([cx], [top]), tabanda iki yana [spread].
void _legs(Art a, int cx, int top, int bottom, int spread, Mat m,
    {bool tie = true}) {
  for (var y = top; y <= bottom; y++) {
    final k = (y - top) / (bottom - top);
    final d = (spread * k).round();
    a.rect(cx - d - 1, y, 2, 1, m.mid);
    a.dot(cx - d - 1, y, m.hi);
    a.rect(cx + d, y, 2, 1, m.low);
    a.dot(cx + d + 1, y, m.deep);
  }
  if (!tie) return;
  final y = top + (bottom - top) * 2 ~/ 3;
  final d = (spread * 2 / 3).round();
  a.rect(cx - d, y, d * 2, 1, m.mid);
  a.rect(cx - d, y + 1, d * 2, 1, m.deep);
}

Art swingBenchFront(int dir, S s) {
  final back = dir == 2;
  final a = Art(38, 40);
  final winter = s == S.winter;

  _legs(a, 4, 5, 39, 3, kDark);
  _legs(a, 33, 5, 39, 3, kDark);
  beam(a, 0, 3, 38, kWood, 4);
  // Zincirler.
  for (final x in const [10, 27]) {
    for (var y = 7; y < 28; y++) {
      a.dot(x, y, y % 3 == 0 ? Tone.stone1 : Tone.stone2);
    }
  }
  // Sırtlık: yuvarlak tepeli, ortasında kalp oyuğu.
  a.rect(9, 17, 20, 2, Tone.wood4);
  a.rect(8, 19, 22, 9, Tone.wood3);
  a.rect(8, 19, 2, 9, Tone.wood4);
  a.rect(28, 19, 2, 9, Tone.wood2);
  a.rect(8, 23, 22, 1, Tone.wood2);
  if (!back) {
    a.sprite(16, 19, const [
      '.oo.oo',
      'oooooo',
      'oooooo',
      '.oooo.',
      '..oo..',
    ], const {
      'o': Tone.wood0
    });
  } else {
    // Arkadan: iki kuşak ve çiviler.
    a.rect(13, 18, 2, 10, Tone.wood2);
    a.rect(23, 18, 2, 10, Tone.wood2);
    for (final x in const [13, 23]) {
      a.dot(x, 20, Tone.stone1);
      a.dot(x, 25, Tone.stone1);
    }
  }
  // Oturak, kolçak ve minderler.
  a.rect(7, 28, 24, 2, back ? Tone.wood3 : Tone.wood4);
  a.rect(7, 30, 24, 2, Tone.wood2);
  a.rect(8, 32, 22, 1, Tone.wood0);
  for (final x in const [5, 30]) {
    a.rect(x, 24, 4, 1, Tone.wood4);
    a.rect(x, 25, 4, 1, Tone.wood2);
    a.rect(x + 1, 26, 2, 2, Tone.wood1);
  }
  if (!back) {
    a.rect(11, 25, 7, 3, Tone.roof2);
    a.rect(11, 25, 6, 1, Tone.roof3);
    a.rect(20, 26, 7, 2, Tone.water1);
    a.rect(20, 26, 6, 1, Tone.water2);
  }
  climber(
      a,
      back
          ? const [(33, 24), (34, 12), (30, 4), (22, 3), (14, 4)]
          : const [(4, 24), (3, 12), (7, 4), (15, 3), (23, 4)],
      back
          ? const [(30, 9), (27, 2), (20, 1), (12, 2)]
          : const [(2, 9), (5, 2), (12, 1), (20, 2)],
      s,
      roses: true);
  if (winter) {
    snowRun(a, 0, 2, 37, 2, seed: 2);
    snowRun(a, 9, 16, 28, 16, seed: 5);
    snowRun(a, 6, 27, 10, 27);
    snowRun(a, 27, 27, 32, 27, seed: 3);
  }
  foot(a, 9, 38, s);
  foot(a, 26, 39, s, 1);
  return a;
}

/// İki piksellik eğik ayak: ([x0], [y0]) → ([x1], [y1]).
void _leg(Art a, int x0, int y0, int x1, int y1, Tone lit, Tone shade) {
  for (var y = y0; y <= y1; y++) {
    final x = (x0 + (x1 - x0) * (y - y0) / (y1 - y0)).round();
    a.dot(x, y, lit);
    a.dot(x + 1, y, shade);
  }
}

/// Yandan: öndeki A ayak geniş açılır, oturak arasında kalır; uzaktaki ayak
/// kısa ve koyu.
Art swingBenchSide(S s) {
  final a = Art(26, 48);
  final winter = s == S.winter;

  // Uzaktaki A ayak.
  _leg(a, 11, 5, 3, 24, Tone.wood2, Tone.wood1);
  _leg(a, 13, 5, 21, 24, Tone.wood1, Tone.wood0);
  // Derinliğe uzanan üst kiriş.
  a.rect(11, 3, 4, 9, Tone.wood3);
  a.rect(11, 3, 1, 9, Tone.wood4);
  a.rect(14, 3, 1, 9, Tone.wood1);
  a.rect(11, 3, 4, 1, Tone.wood4);

  // Sırtlık solda dar bir şerit, yanında derinliğe uzanan oturak.
  a.rect(7, 31, 1, 10, Tone.wood4);
  a.rect(8, 22, 1, 19, Tone.wood4);
  a.rect(9, 22, 1, 19, Tone.wood3);
  a.rect(10, 23, 1, 18, Tone.wood0);
  a.rect(11, 25, 7, 14, Tone.wood3);
  a.rect(11, 25, 7, 1, Tone.wood4);
  a.rect(14, 26, 1, 13, Tone.wood2);
  a.rect(17, 26, 1, 13, Tone.wood4);
  // Yakın uç: oturağın kalınlığı.
  a.rect(11, 39, 7, 2, Tone.wood2);
  a.rect(8, 41, 10, 1, Tone.wood0);
  // Tek küme minder.
  a.sprite(11, 27, const [
    '.hhhh.',
    'hmmmmd',
    'hmmmmd',
    'hmmmmd',
    'hmmmmd',
    '.dddd.',
  ], const {
    'h': Tone.roof3,
    'm': Tone.roof2,
    'd': Tone.roof1
  });
  // Kolçaklar: uzaktaki silik, yakındaki belirgin.
  a.rect(11, 24, 8, 1, Tone.wood2);
  a.rect(10, 35, 9, 1, Tone.wood4);
  a.rect(10, 36, 9, 1, Tone.wood2);
  a.rect(17, 37, 1, 2, Tone.wood1);
  // Yakın uçtaki zincirler: kirişten sırtlığa ve oturağın önüne.
  a.line(11, 15, 9, 34, Tone.stone3);
  a.line(14, 15, 18, 34, Tone.stone2);

  // Öndeki A ayak: tepesinde bağ, ayakları iki yana açık.
  a.rect(10, 11, 6, 1, Tone.wood4);
  a.rect(8, 12, 10, 1, Tone.wood4);
  a.rect(8, 13, 10, 1, Tone.wood3);
  a.rect(8, 14, 10, 1, Tone.wood1);
  _leg(a, 8, 15, 0, 47, Tone.wood4, Tone.wood3);
  _leg(a, 16, 15, 24, 47, Tone.wood3, Tone.wood1);
  a.dot(12, 13, Tone.stone1);
  a.dot(13, 13, Tone.stone1);

  climber(a, const [(12, 11), (11, 7), (13, 3)], const [(9, 7), (11, 1)], s,
      roses: true);
  if (winter) {
    snowRun(a, 11, 2, 14, 2, seed: 1);
    snowRun(a, 8, 11, 9, 11, seed: 3);
    snowRun(a, 16, 11, 17, 11, seed: 5);
    snowRun(a, 11, 22, 18, 22, seed: 2);
    snowRun(a, 11, 34, 18, 34, seed: 6);
    a.rect(8, 21, 2, 1, Tone.cream);
  }
  foot(a, 0, 46, s);
  foot(a, 23, 47, s, 1);
  return a;
}

// ── Kalpli bank ──

/// Kalbin satır satır aralıkları: [w] eni için (sol, sağ) çiftleri.
const _heart = [
  '..####...####..',
  '.######.######.',
  '###############',
  '###############',
  '###############',
  '.#############.',
  '..###########..',
  '...#########...',
  '....#######....',
  '.....#####.....',
  '......###......',
];

/// Kalp biçimli sırtlık: kenar açık solda, koyu sağda; içi [face].
void _heartBack(Art a, int x, int y, Mat frame, Tone face, Tone faceLow) {
  bool at(int c, int r) =>
      r >= 0 &&
      r < _heart.length &&
      c >= 0 &&
      c < _heart[r].length &&
      _heart[r][c] == '#';
  for (var r = 0; r < _heart.length; r++) {
    for (var c = 0; c < _heart[r].length; c++) {
      if (!at(c, r)) continue;
      final edge =
          !at(c - 1, r) || !at(c + 1, r) || !at(c, r - 1) || !at(c, r + 1);
      var t = face;
      if (c > 9 || r > 6) t = faceLow;
      if (edge) {
        t = c < 7 && r < 7 ? frame.hi : frame.low;
        if (r > 7 && c > 7) t = frame.deep;
      }
      a.dot(x + c, y + r, t);
    }
  }
}

/// Küçük kalp (7 × 6).
void _smallHeart(Art a, int x, int y, Tone hi, Tone mid, Tone low) =>
    a.sprite(x, y, const [
      '.hm.mm.',
      'hmmmmmd',
      'mmmmmmd',
      '.mmmmd.',
      '..mmd..',
      '...d...',
    ], {
      'h': hi,
      'm': mid,
      'd': low
    });

void _seat(Art a, Mat m, int level) {
  // Oturak: üst yüz, alın; yerden 8 piksel.
  a.rect(3, 17, 22, 2, m.hi);
  a.rect(3, 19, 22, 2, m.mid);
  a.rect(3, 21, 22, 1, m.deep);
  for (final x in const [5, 20]) {
    if (level >= 4) {
      // Kıvrık demir ayak.
      a.sprite(x - 1, 22, const [
        '.kkk.',
        '..k..',
        '.k.k.',
        'kk.kk',
      ], const {
        'k': Tone.stone1
      });
    } else {
      post(a, x, 22, 25, m, 3);
    }
  }
}

Art heartBenchFront(int dir, int level, S s) {
  final a = Art(28, 26);
  final back = dir == 2;
  final m = switch (level) {
    1 => kWorn,
    2 => kWood,
    _ => kPaint,
  };
  switch (level) {
    case 1:
      // İki tahtalı eski sırtlık; kalp kazınıp boyanmış.
      post(a, 4, 8, 22, m, 2);
      post(a, 22, 9, 22, m, 2);
      a.rect(3, 9, 12, 4, m.mid);
      a.rect(15, 10, 10, 4, m.mid);
      a.rect(3, 9, 12, 1, m.hi);
      a.rect(15, 10, 10, 1, m.hi);
      a.rect(3, 12, 12, 1, m.low);
      a.rect(15, 13, 10, 1, m.low);
      if (!back) {
        _smallHeart(a, 11, 9, Tone.roof3, Tone.roof2, Tone.roof1);
      }
    case 2:
      post(a, 4, 7, 22, m, 2);
      post(a, 22, 7, 22, m, 2);
      beam(a, 3, 8, 22, m, 7);
      a.rect(3, 11, 22, 1, m.low);
      _smallHeart(a, 11, 9, m.deep, m.deep, back ? m.low : m.deep);
    default:
      post(a, 6, 12, 18, m, 2);
      post(a, 20, 12, 18, m, 2);
      _heartBack(a, 7, level >= 4 ? 4 : 6, m,
          level >= 4 ? Tone.plaster2 : Tone.plaster2, Tone.plaster1);
      if (!back) {
        _smallHeart(
            a, 11, level >= 4 ? 6 : 8, Tone.roof3, Tone.roof2, Tone.roof1);
      } else {
        a.rect(14, level >= 4 ? 7 : 9, 1, 7, Tone.plaster0);
      }
  }
  _seat(a, m, level);
  if (level >= 3) {
    // Yuvarlak kolçaklar ve kırmızı minder.
    for (final (x, side) in const [(2, 0), (23, 1)]) {
      a.rect(x, 13, 3, 1, m.hi);
      a.rect(x, 14, 3, 1, m.low);
      a.rect(x + side * 2, 15, 1, 3, m.mid);
    }
    a.rect(6, 15, 16, 2, Tone.roof2);
    a.rect(6, 15, 14, 1, Tone.roof3);
    a.dot(21, 16, Tone.roof1);
  }
  if (level == 5) {
    // Bankın arkasında güllü kemer.
    for (final x in const [1, 25]) {
      post(a, x, 8, 25, kDark, 2);
    }
    a.line(2, 8, 6, 3, Tone.wood2);
    a.line(6, 3, 14, 1, Tone.wood2);
    a.line(14, 1, 22, 3, Tone.wood2);
    a.line(22, 3, 26, 8, Tone.wood1);
    climber(
        a,
        const [(1, 20), (1, 9), (6, 3), (14, 1)],
        const [
          (0, 17), (0, 10), (3, 5), (8, 1), (15, 0), (20, 2), (23, 7),
          (23, 16), //
        ],
        s,
        roses: true);
  }
  if (s == S.winter) {
    snowRun(a, 3, 16, 10, 16, seed: 1);
    snowRun(a, 19, 16, 24, 16, seed: 3);
    if (level >= 4) {
      a.rect(9, level >= 4 ? 3 : 5, 4, 2, Tone.cream);
      a.rect(16, level >= 4 ? 3 : 5, 4, 2, Tone.cream);
    } else if (level == 3) {
      a.rect(9, 5, 4, 2, Tone.cream);
      a.rect(16, 5, 4, 2, Tone.cream);
    } else {
      snowRun(a, 4, level == 1 ? 8 : 7, 23, level == 1 ? 9 : 7, seed: 2);
    }
    if (level == 5) {
      a.rect(11, 0, 6, 1, Tone.cream);
    }
  }
  foot(a, 0, 24, s);
  foot(a, 24, 25, s, 1);
  return a;
}

/// Yandan: bahçe bankının yan görünüşüyle aynı kuruluş; uzun oturak yukarı
/// doğru iner, arkalık solda dar bir şerit. Kalp, arkalığın üst kenarında
/// küçük bir çıkıntıdır.
Art heartBenchSide(int level, S s) {
  final a = Art(16, 32);
  final m = switch (level) {
    1 => kWorn,
    2 => kWood,
    _ => kPaint,
  };
  final edge = m.deep.darker();
  final key = {'A': m.hi, 'B': m.mid, 'C': m.low, 'D': m.deep, 'E': edge};

  if (level == 5) {
    // Arkadaki güllü kemer: uzak ayağı yukarıda, yakını aşağıda.
    post(a, 5, 1, 5, dim(kDark), 2);
    a.line(5, 1, 1, 5, Tone.wood2);
    post(a, 0, 5, 31, kDark, 2);
  }
  // Arkalık şeridi ve oturakla arasındaki gölge.
  final top = level < 3 ? 5 : 3;
  a.rect(2, top, 1, 19 - top, m.hi);
  a.rect(3, top, 1, 19 - top, m.mid);
  a.rect(4, top, 1, 19 - top, m.low);
  a.rect(5, 9, 1, 13, edge);
  // Oturak: derinliğe iki tahta, sağ kenarında kalınlık.
  a
    ..rect(6, 8, 8, 16, m.mid)
    ..rect(6, 8, 8, 1, m.hi)
    ..rect(6, 9, 1, 15, m.hi)
    ..rect(9, 9, 1, 15, m.low)
    ..rect(10, 9, 1, 15, m.deep)
    ..rect(11, 9, 1, 15, m.hi)
    ..rect(13, 9, 1, 15, m.low)
    ..rect(14, 10, 1, 15, m.deep);
  // Yakın uç: arkaya yatan yüksek dikme, oturak kalınlığı, ön ayak.
  a.sprite(
      1,
      16,
      const [
        '.AB..........',
        'ABCD.........',
        'ABCD.........',
        'BBCD.........',
        '.BCD.........',
        '.BCD.........',
        '..BCD........',
        '..BCD........',
        '..BCDAAAAAAAB',
        '..BCDBBBBBBBC',
        '..BCDDDDDDDDE',
      ],
      key);
  if (level >= 4) {
    // Demir ayaklar, uçları kıvrık.
    for (final x in const [4, 12]) {
      a.rect(x, 27, 2, 4, Tone.stone1);
      a.rect(x, 27, 1, 4, Tone.stone2);
      a.rect(x - 1, 31, 4, 1, Tone.stone1);
    }
  } else {
    a.sprite(
        1,
        27,
        const [
          '..BCD.....BCD',
          '..BCD.....BCD',
          '..BCDCCCCCBCD',
          '..BCD.....BCD',
          '..CDE.....CDE',
        ],
        key);
  }
  if (level >= 3) {
    // Uzak kolçak silik ve alçak, yakın kolçak belirgin.
    a.rect(7, 8, 8, 1, m.low);
    a.rect(13, 9, 2, 1, m.deep);
    a.sprite(
        5,
        20,
        const [
          '.AAAAAAAAB',
          'CCCCCCCBCD',
          '.......BD.',
          '.......BD.',
        ],
        key);
  }
  // Kalp: arkalığın üst kenarından dışa taşan tek küme.
  final (hh, hm, hd) = level == 2
      ? (m.deep, m.deep, edge)
      : (Tone.roof3, Tone.roof2, Tone.roof1);
  a.rect(1, 8, 2, 1, m.hi);
  a.rect(1, 14, 2, 1, m.low);
  a.sprite(0, 9, const [
    '.h.m.',
    'hhmmd',
    'hmmmd',
    '.mmd.',
    '..d..',
  ], {
    'h': hh,
    'm': hm,
    'd': hd
  });
  if (level == 5) {
    climber(a, const [(1, 28), (1, 16), (1, 5), (5, 1)],
        const [(0, 24), (0, 16), (0, 3), (5, 0)], s,
        roses: true);
  }
  if (s == S.winter) {
    a.rect(2, top - 1, 3, 2, Tone.cream);
    a.sprite(7, 11, const ['.cc...', 'cccc..', 'cccccc', '.ccccc', '..sccs'],
        const {'c': Tone.cream, 's': Tone.stone4});
    if (level >= 3) {
      a.rect(7, 7, 6, 1, Tone.cream);
      a.rect(6, 19, 7, 1, Tone.cream);
    }
  }
  foot(a, 0, 30, s);
  foot(a, 13, 31, s, 1);
  return a;
}
