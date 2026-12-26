// Hamak: önden 48 × 36, yandan (dar ve uzun) 16 × 56. Beş seviye: ip ağından
// tenteli dokuma salıncağa.

import 'dart:math' as math;

import '../kit.dart';
import 'retreat_kit.dart';

/// Kumaşın takımı: (açık, orta, gölge, şerit, şeridin gölgesi).
typedef _Cloth = (Tone, Tone, Tone, Tone, Tone);

_Cloth _cloth(int level) => switch (level) {
      1 => (
          Tone.plaster1,
          Tone.plaster0,
          Tone.wood2,
          Tone.plaster0,
          Tone.wood2
        ),
      2 => (
          Tone.plaster3,
          Tone.plaster2,
          Tone.plaster1,
          Tone.roof3,
          Tone.roof2
        ),
      3 => (
          Tone.plaster3,
          Tone.plaster2,
          Tone.plaster1,
          Tone.water2,
          Tone.water1
        ),
      4 => (Tone.roof3, Tone.roof2, Tone.roof1, Tone.plaster2, Tone.plaster1),
      _ => (
          Tone.water3,
          Tone.water2,
          Tone.water1,
          Tone.plaster2,
          Tone.plaster1
        ),
    };

void _pillow(Art a, int x, int y, S s) {
  a.sprite(x, y, const [
    '.ccccc.',
    'cccccpp',
    'cpppppq',
    '.qqqqq.',
  ], const {
    'c': Tone.plaster3,
    'p': Tone.plaster2,
    'q': Tone.plaster0
  });
}

/// Önden: iki direk arasında sarkan kumaş.
Art hammockFront(int dir, int level, S s) {
  final a = Art(48, 36);
  final winter = s == S.winter;
  final wood = switch (level) {
    1 => kWorn,
    2 || 3 => kWood,
    _ => kDark,
  };
  final (hi, mid, low, stripe, stripeLow) = _cloth(level);
  final top = switch (level) { 1 => 14, 2 => 12, 3 => 10, 4 => 9, _ => 7 };

  // Direkler.
  for (final (x, side) in const [(2, -1), (43, 1)]) {
    if (level == 1) {
      // Eğri kütükler: tepeleri dışa yatmış.
      post(a, x + side, top, 24, wood, 3);
      post(a, x, 24, 35, wood, 3);
      a.rect(x - 1, 34, 5, 2, Tone.earth0);
    } else {
      post(a, x, top, 35, wood, level >= 4 ? 4 : 3);
      a.rect(x - 1, top - 1, level >= 4 ? 6 : 5, 2, wood.hi);
      a.rect(x - 1, top + 1, level >= 4 ? 6 : 5, 1, wood.deep);
      // Toprağa bağlayan taş ya da payanda.
      if (level >= 4) {
        a.rect(x - 1, 32, 6, 4, Tone.stone3);
        a.rect(x - 1, 32, 5, 1, Tone.stone4);
        a.rect(x - 1, 35, 6, 1, Tone.stone1);
      } else {
        a.rect(x - 2, 34, 2, 2, wood.low);
        a.rect(x + 3, 34, 2, 2, wood.deep);
      }
    }
  }

  // En üst seviyede iki direği bağlayan kemer ve bez tente.
  if (level == 5) {
    beam(a, 2, 4, 45, kDark, 3);
    for (var x = 4; x < 45; x++) {
      final scallop = const [0, 1, 1, 2, 1, 1][(x - 4) % 6];
      final red = ((x - 4) ~/ 6).isEven;
      a.dot(x, 1, red ? Tone.roof3 : Tone.plaster3);
      for (var y = 2; y < 5 + scallop; y++) {
        a.dot(x, y, red ? Tone.roof2 : Tone.plaster2);
      }
      a.dot(x, 5 + scallop, red ? Tone.roof1 : Tone.plaster1);
    }
    a.rect(4, 0, 41, 1, Tone.wood2);
    hangLantern(a, 9, 8, s, chain: 2);
  }

  // Kumaşın sarkması: sütun sütun üst kenar.
  const left = 9, right = 38;
  int sag(int x) {
    final t = (x - left) / (right - left);
    return 19 + (4 * 6 * t * (1 - t)).round();
  }

  // İpler: direk tepesinden kumaşın ucuna.
  final ropeX = level >= 4 ? 6 : 5;
  a.line(ropeX, top + 2, left, sag(left), Tone.plaster0);
  a.line(47 - ropeX, top + 2, right, sag(right), Tone.plaster0);
  a.line(ropeX, top + 4, left, sag(left) + 1, Tone.plaster1);
  a.line(47 - ropeX, top + 4, right, sag(right) + 1, Tone.plaster1);

  if (level == 1) {
    // İp ağı: çapraz örgü, iki kenarda kalın halat.
    for (var x = left; x <= right; x++) {
      final y = sag(x);
      for (var k = 0; k < 5; k++) {
        if ((x + k) % 4 == 0 || (x - k) % 4 == 0) {
          a.dot(x, y + k, Tone.plaster0);
        }
      }
      a.dot(x, y, Tone.plaster2);
      a.dot(x, y + 1, Tone.plaster1);
      a.dot(x, y + 5, Tone.wood2);
    }
    // Yamalı çuval parçası.
    for (var x = 14; x <= 24; x++) {
      a.rect(x, sag(x) + 1, 1, 4, Tone.earth3);
      a.dot(x, sag(x) + 4, Tone.earth1);
    }
    a.dot(16, sag(16) + 2, Tone.earth1);
    a.dot(21, sag(21) + 3, Tone.earth1);
  } else {
    final depth = level >= 4 ? 7 : 6;
    for (var x = left; x <= right; x++) {
      final y = sag(x);
      final edge = x < left + 3 || x > right - 3 ? depth - 2 : depth;
      final band = ((x - left) ~/ 4).isOdd;
      a.dot(x, y, band ? Tone.plaster2 : hi);
      for (var k = 1; k < edge - 1; k++) {
        a.dot(x, y + k, band ? stripe : mid);
      }
      a.dot(x, y + edge - 1, band ? stripeLow : low);
      // Püskül.
      if (level >= 4 && x % 2 == 0 && x > left + 2 && x < right - 2) {
        a.rect(x, y + edge, 1, 2, Tone.plaster1);
      }
    }
  }
  // Uçlardaki yaylar.
  a.rect(left - 1, sag(left) - 1, 1, 7, Tone.wood2);
  a.rect(right + 1, sag(right) - 1, 1, 7, Tone.wood1);

  if (level >= 3) {
    _pillow(a, dir == 2 ? 28 : 11, sag(dir == 2 ? 31 : 14) - 3, s);
  }
  if (level >= 4 && dir != 2) {
    // Kumaşın üstünde unutulmuş kitap.
    a.rect(26, sag(29) - 2, 6, 2, Tone.roof1);
    a.rect(26, sag(29) - 2, 5, 1, Tone.plaster3);
  }
  if (level == 5) {
    climber(a, const [(45, 34), (46, 24), (44, 14), (46, 7)],
        const [(43, 27), (42, 18), (43, 9), (38, 3)], s,
        roses: true);
  }

  if (winter) {
    snowRun(a, left + 1, sag(left + 1) - 1, 19, sag(19) - 1, seed: 1);
    snowRun(a, 20, sag(20) - 1, right - 1, sag(right - 1) - 1, seed: 2);
    if (level == 5) {
      snowRun(a, 4, 1, 44, 1, seed: 3);
    } else {
      for (final x in [level == 1 ? 1 : 2, level == 1 ? 44 : 43]) {
        a.rect(x, top - 2, 3, 2, Tone.cream);
      }
    }
  }
  foot(a, 6, 34, s);
  foot(a, 38, 35, s, 1);
  return a;
}

/// Yandan: arkada ince, önde kalın direk. Kumaş derinliğe uzanır: ortası
/// geniş, iki ucu yelpaze gibi açılan iplerle direğe toplanır; sol kenarı
/// kalkık, sağ kenarı gölgede.
Art hammockSide(int level, S s) {
  final a = Art(18, 56);
  final wood = switch (level) {
    1 => kWorn,
    2 || 3 => kWood,
    _ => kDark,
  };
  final (hi, mid, low, stripe, stripeLow) = _cloth(level);
  final wide = level >= 4 ? 5 : 4;
  final farTop = const [4, 3, 2, 1, 1][level - 1];
  final nearTop = const [41, 40, 40, 39, 39][level - 1];
  final farKnot = farTop + 2;
  final from = farKnot + 5, to = nearTop - 11;

  // Uzaktaki ince direk; dibi kumaşın arkasında kalır.
  post(a, 8, farTop, from + 4, dim(wood), 2);
  a.rect(7, farTop, 4, 1, dim(wood).hi);

  // Kumaş, sütun sütun: kenarlar ortada açılır, uçlar çukura doğru bükülür.
  int half(int y) {
    final t = ((y - from) / (to - from)).clamp(0.0, 1.0);
    return 4 + (3.6 * math.pow(math.sin(math.pi * t), .8)).round();
  }

  // Ortadan kenarlara doğru yükselen belirgin yay.
  int bend(int x) =>
      const [5, 5, 4, 3, 2, 1, 0, 0][((x - 8.5).abs() - .5).round()];

  // Sol kenar ağzıdır: ortada kalkar (yukarı taşar).
  int lift(int x, int left, int v) =>
      x > left + 1 ? 0 : (2 * math.sin(math.pi * v / (to - from))).round();

  for (var x = 1; x <= 16; x++) {
    final d = bend(x);
    for (var v = 0; v <= to - from; v++) {
      final w = half(from + v);
      final left = 9 - w, right = 8 + w;
      if (x < left || x > right) continue;
      final y = from + v + d - lift(x, left, v);
      // Enine şeritler çukurla birlikte bükülür.
      final band = (v ~/ 3).isOdd;
      final Tone tone;
      if (level == 1) {
        // İp ağı ve ortasında yamalı çuval.
        final knot = (x + v) % 4 == 0 || (x - v) % 4 == 0;
        final patch = v > (to - from) * .36 &&
            v < (to - from) * .72 &&
            x > left + 1 &&
            x < right - 1;
        tone = x <= left + 1
            ? Tone.plaster2
            : x >= right - 1
                ? Tone.wood2
                : patch
                    ? (x < left + 4 ? Tone.earth1 : Tone.earth3)
                    : knot
                        ? Tone.plaster0
                        : Tone.none;
      } else if (x <= left + 1) {
        // Kalkık kenar ve dibindeki kıvrım gölgesi.
        tone = hi;
      } else if (x == left + 2 || x >= right) {
        tone = stripeLow;
      } else if (x == left + 3 || x >= right - 2) {
        tone = band ? stripeLow : low;
      } else {
        tone = band ? stripe : mid;
      }
      if (tone == Tone.none) continue;
      a.dot(x, y, tone);
      // Kalkan kenarın altı boş kalmasın.
      for (var k = 1; k <= lift(x, left, v); k++) {
        a.dot(x, y + k, tone);
      }
    }
    if (level >= 4) {
      // Sağ kenardan sarkan püskül.
      for (var v = 3; v < to - from - 2; v += 2) {
        if (x == 8 + half(from + v)) {
          a.dot(x + 1, from + v + d, Tone.plaster1);
        }
      }
    }
  }
  // Baş yastığı.
  if (level >= 3) {
    a.sprite(6, from + 3, const ['.cccc.', 'cccccp', 'cppppq', '.qqqq.'],
        const {'c': Tone.plaster3, 'p': Tone.plaster2, 'q': Tone.plaster0});
  }

  // Yakındaki kalın direk: başlığı ve dolanmış ipi.
  post(a, 7, nearTop, 55, wood, wide);
  a.rect(6, nearTop, wide + 2, 2, wood.hi);
  a.rect(6, nearTop + 2, wide + 2, 1, wood.deep);
  a.rect(7, nearTop + 4, wide, 1, Tone.plaster1);
  if (level >= 4) {
    a.rect(6, 52, 7, 4, Tone.stone3);
    a.rect(6, 52, 6, 1, Tone.stone4);
    a.rect(6, 55, 7, 1, Tone.stone1);
  } else {
    a.rect(5, 54, 2, 2, wood.low);
    a.rect(11, 54, 2, 2, wood.deep);
  }

  // Yelpaze ipler: kumaşın iki ucu direk başındaki düğümde toplanır.
  final ends = half(from);
  for (final (x, tone) in [
    (9 - ends, Tone.plaster2),
    (9, Tone.plaster1),
    (8 + ends, Tone.plaster2),
  ]) {
    final knotX = x < 9 ? 8 : 9;
    a.line(knotX, farKnot, x, from + bend(x) - 1, tone);
    a.line(x, to + bend(x) + 1, knotX, nearTop - 1, tone);
  }
  a.rect(8, farKnot - 1, 2, 2, Tone.plaster2);
  a.rect(8, nearTop - 1, 2, 2, Tone.plaster2);

  if (level == 5) {
    // Baş ucunun üstünde küçük, dilimli güneşlik.
    const rows = [
      (5, 12), (3, 14), (1, 16), (1, 16), (1, 16), (1, 16), (1, 16), //
    ];
    for (final (i, (x0, x1)) in rows.indexed) {
      for (var x = x0; x <= x1; x++) {
        final red = ((x - 1) ~/ 4).isEven;
        if (i == 6 && ((x - 1) % 4 == 0 || (x - 1) % 4 == 3)) continue;
        a.dot(x, i + 3, red ? Tone.roof2 : Tone.plaster2);
        if (i == 0) a.dot(x, i + 3, red ? Tone.roof3 : Tone.plaster3);
        if (i == 5) a.dot(x, i + 3, red ? Tone.roof1 : Tone.plaster1);
      }
    }
    climber(a, [(12, 52), (11, 48), (12, 45)], [(10, 48), (10, 44)], s,
        roses: true);
  }

  if (s == S.winter) {
    // Kumaşın çukuruna birikmiş kar.
    a.sprite(6, (from + to) ~/ 2 + 2, const ['.ccc..', 'ccccc.', '.sccs.'],
        const {'c': Tone.cream, 's': Tone.stone4});
    if (level == 5) {
      a.rect(5, 3, 8, 1, Tone.cream);
      a.rect(3, 4, 12, 1, Tone.cream);
      a.rect(1, 5, 16, 1, Tone.cream);
    } else {
      a.rect(8, farTop - 1, 2, 2, Tone.cream);
    }
  }
  foot(a, 2, 54, s);
  foot(a, 14, 55, s, 1);
  return a;
}
