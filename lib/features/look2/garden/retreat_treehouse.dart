// Ağaç ev (68 × 80): ulu ağaçların dilinde gövde ve taç, çatalına oturmuş
// küçük ev, ip merdiven. Yaprak arkada kalır; kışın çıplak dallar arasında ev
// bütünüyle görünür.

import '../kit.dart';
import 'retreat_kit.dart';
import 'trees_broad.dart';
import 'trees_kit.dart';

const int _w = 68, _h = 80;

/// Kiremit: mevsim tablosunun değiştirmediği üç kırmızı.
const Mat _roofTile =
    (hi: Tone.roof2, mid: Tone.roof1, low: Tone.roof0, deep: Tone.wood0);

const _masses = <List<Mass>>[
  [
    (33, 11, 17, 10),
    (15, 21, 13, 10),
    (52, 19, 14, 11),
    (10, 36, 9, 8),
    (58, 35, 9, 8)
  ],
  [
    (29, 10, 16, 10),
    (50, 17, 14, 10),
    (14, 24, 12, 10),
    (59, 34, 8, 8),
    (10, 39, 8, 7)
  ],
  [
    (37, 11, 17, 10),
    (18, 17, 14, 11),
    (55, 24, 12, 10),
    (10, 33, 9, 8),
    (58, 41, 8, 7)
  ],
];

void _trunk(Wood w) {
  w
    ..limb([
      (34, 80, 17),
      (34, 73, 12),
      (33, 64, 11),
      (34, 50, 10),
      (34, 34, 8),
      (35, 22, 5)
    ])
    ..bough((29, 74), (25, 77), (19, 79.5), 5, 1.5)
    ..bough((39, 74), (44, 77), (49, 79.5), 5, 1.5)
    ..limb([(31, 76, 4), (29, 79.5, 3)])
    // Tabanı taşıyan iki kalın dal.
    ..bough((32, 66), (23, 62), (15, 50), 5, 3)
    ..bough((37, 63), (46, 60), (54, 50), 5, 3);
}

/// Dikine kaplama tahtaları: solu ışıkta.
void _planks(Art a, int x0, int x1, int y0, int y1) {
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      var t = x < x0 + 6 ? Tone.wood4 : Tone.wood3;
      if (x > x1 - 6) t = Tone.wood2;
      if ((x - x0) % 4 == 3) t = t.darker();
      a.dot(x, y, t);
    }
  }
}

void _window(Art a, int x, int y, S s, {bool lit = true, int w = 9}) {
  a.rect(x, y, w, 9, Tone.plaster2);
  a.rect(x + w - 1, y, 1, 9, Tone.plaster1);
  a.rect(x + 1, y + 1, w - 2, 7, lit ? Tone.glow0 : Tone.water0);
  if (lit) a.rect(x + 2, y + 2, w - 5, 3, Tone.glow1);
  a.rect(x + w ~/ 2, y + 1, 1, 7, Tone.wood1);
  a.rect(x + 1, y + 4, w - 2, 1, Tone.wood1);
  a.rect(x - 1, y + 9, w + 2, 2, Tone.wood2);
  a.rect(x - 1, y + 9, w + 2, 1, Tone.wood4);
  if (s == S.winter) {
    a.rect(x - 1, y + 8, w + 1, 1, Tone.cream);
    a.rect(x + 1, y + 7, 3, 1, Tone.cream);
  }
}

/// Alınlıklı çatı: tepe ([cx], [top]), iki yana [half], yükseklik [rise].
void _gable(Art a, int cx, int top, int half, int rise, S s) {
  int edge(int dx) => top + (dx.abs() * rise / half).round();
  // Alınlığın tahtaları yalnız çatı çizgisinin altında; arkadaki taç kalır.
  final wall = Art(a.w, a.h);
  _planks(wall, cx - half + 5, cx + half - 4, top + 5, top + rise + 1);
  for (var y = top; y <= top + rise; y++) {
    for (var x = cx - half + 5; x < cx + half - 4; x++) {
      if (y > edge(x - cx) + 4) a.dot(x, y, wall.at(x, y));
    }
  }
  for (var dx = -half; dx <= half; dx++) {
    final x = cx + dx, t = edge(dx);
    final left = dx <= 0;
    for (var i = 0; i < 5; i++) {
      var tone = left ? _roofTile.hi : _roofTile.mid;
      if (i == 4) tone = _roofTile.deep;
      if (i == 3) tone = _roofTile.low;
      if (i == 1 && dx.abs() % 4 == 0) tone = _roofTile.low;
      a.dot(x, t + i, tone);
    }
    // Saçağın alnına düşen gölge.
    if (a.at(x, t + 5).ramp == 'wood') {
      a.dot(x, t + 5, a.at(x, t + 5).darker(2));
    }
  }
  a.rect(cx - 1, top - 2, 3, 3, _roofTile.hi);
  a.rect(cx, top - 4, 1, 2, Tone.wood2);
  if (s == S.winter) {
    for (var dx = -half - 1; dx <= half + 1; dx++) {
      final t = edge(dx.abs() > half ? half : dx);
      final d = 2 + (dx % 9 < 4 ? 1 : 0);
      for (var i = -1; i < d; i++) {
        a.dot(cx + dx, t + i,
            i == d - 1 ? (dx > 0 ? Tone.water3 : Tone.stone4) : Tone.cream);
      }
    }
    a.rect(cx - 2, top - 3, 4, 2, Tone.cream);
  }
}

/// Yandan görünen uzun çatı kanadı.
void _slope(Art a, int cx, int top, int bottom, int ridge, int eave, S s) {
  for (var y = top; y <= bottom; y++) {
    final k = (y - top) / (bottom - top);
    final half = (ridge + (eave - ridge) * k).round();
    for (var x = cx - half; x <= cx + half; x++) {
      final d = bottom - y;
      var t = _roofTile.mid;
      if (x < cx - half ~/ 3) t = _roofTile.hi;
      if (d % 4 == 3) t = _roofTile.low;
      if (d % 4 < 2 && (x + (d ~/ 4) * 3) % 6 == 0) t = _roofTile.low;
      if (x >= cx + half - 1) t = _roofTile.low;
      if (y == top) t = _roofTile.hi;
      if (d == 0) t = _roofTile.deep;
      a.dot(x, y, t);
    }
  }
  if (s == S.winter) {
    for (var x = cx - eave; x <= cx + eave; x++) {
      var y0 = top;
      while (y0 < bottom && a.at(x, y0).ramp != 'roof') {
        y0++;
      }
      final d = 5 + const [0, 1, 2, 2, 1, 0, 0, 1][x % 8];
      for (var y = y0 - 1; y < y0 + d && y < bottom - 2; y++) {
        a.dot(x, y, y >= y0 + d - 2 ? Tone.stone4 : Tone.cream);
      }
      a.dot(x, bottom, Tone.cream);
      if (x % 7 < 3) a.dot(x, bottom + 1, Tone.stone4);
    }
  }
}

/// Döşeme, altındaki gölge ve destek çapraz tahtaları.
void _deck(Art a, S s) {
  for (final (x, side) in const [(17, 1), (51, -1)]) {
    for (var k = 0; k < 11; k++) {
      a.rect(x + side * k, 52 + k, 2, 2, side > 0 ? Tone.wood2 : Tone.wood1);
    }
  }
  a.rect(10, 47, 49, 1, Tone.wood4);
  a.rect(10, 48, 49, 2, Tone.wood3);
  a.rect(10, 50, 49, 1, Tone.wood2);
  a.rect(12, 51, 45, 2, Tone.wood0);
  for (var x = 15; x < 58; x += 7) {
    a.rect(x, 48, 1, 3, Tone.wood2);
  }
}

void _railing(Art a, S s, List<(int, int)> spans) {
  for (final (x0, x1) in spans) {
    for (var x = x0; x <= x1; x += 4) {
      a.rect(x, 41, 1, 6, Tone.wood3);
      a.rect(x + 1, 41, 1, 6, Tone.wood1);
    }
    a.rect(x0 - 1, 40, x1 - x0 + 3, 1, Tone.wood4);
    a.rect(x0 - 1, 41, x1 - x0 + 3, 1, Tone.wood2);
    if (s == S.winter) snowRun(a, x0 - 1, 39, x1 + 1, 39, seed: x0);
  }
}

/// İp merdiven: hafifçe sallanmış iki ip ve basamaklar.
void _ladder(Art a, int x, S s) {
  const sway = [0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, -1, -1, -1, 0, 0];
  for (var y = 47; y < 80; y++) {
    final dx = sway[(y - 47) % sway.length];
    a.dot(x + dx, y, Tone.plaster1);
    a.dot(x + 7 + dx, y, Tone.plaster0);
    if ((y - 52) % 5 == 0) {
      a.rect(x + dx, y, 8, 1, Tone.wood4);
      a.rect(x + dx + 1, y + 1, 7, 1, Tone.wood1);
      if (s == S.winter) a.rect(x + dx + 2, y - 1, 3, 1, Tone.cream);
    }
  }
}

void _frontHouse(Art a, S s) {
  _planks(a, 20, 49, 32, 47);
  _gable(a, 34, 17, 19, 16, s);
  // Alınlıktaki yuvarlak pencere.
  a.sprite(31, 25, const [
    '.ppppp.',
    'pwwkwwp',
    'pkkkkkp',
    'pwwkwwp',
    '.ppppp.',
  ], const {
    'p': Tone.plaster2,
    'w': Tone.water1,
    'k': Tone.wood1
  });
  // Kemerli küçük kapı.
  a.sprite(23, 34, const [
    '..ddd..',
    '.d232d.',
    'd23232d',
    'd23232d',
    'd23232d',
    'd23232d',
    'd2323gd',
    'd23232d',
    'd23232d',
    'd23232d',
    'd23232d',
    'd23232d',
    'ddddddd',
  ], const {
    'd': Tone.wood1,
    '2': Tone.wood2,
    '3': Tone.wood3,
    'g': Tone.gold1
  });
  _window(a, 36, 34, s);
}

void _sideHouse(Art a, S s) {
  _planks(a, 21, 48, 32, 47);
  _window(a, 24, 34, s, lit: false, w: 8);
  _window(a, 37, 34, s, w: 8);
  _slope(a, 34, 19, 33, 12, 18, s);
  for (var x = 21; x < 48; x++) {
    a.dot(x, 34, a.at(x, 34).darker());
  }
}

void _backHouse(Art a, S s) {
  _planks(a, 20, 49, 32, 47);
  _gable(a, 34, 17, 19, 16, s);
  _window(a, 30, 33, s, lit: false, w: 9);
  // Sol duvarda asılı kova ve halat.
  a.sprite(22, 34, const [
    '..r..',
    '..r..',
    '.kkk.',
    'k...k',
    '43332',
    '43332',
    '.332.',
  ], const {
    'r': Tone.plaster0,
    'k': Tone.stone1,
    '4': Tone.wood4,
    '3': Tone.wood3,
    '2': Tone.wood1
  });
}

Art treeHouse(int dir, S s) {
  final winter = s == S.winter;
  return broadTree(
    w: _w,
    h: _h,
    s: s,
    seed: 401 + dir * 9,
    fork: (34, 34),
    masses: _masses[dir],
    boughWidth: 4.5,
    trunk: _trunk,
    dress: (a) {
      switch (dir) {
        case 1:
          _deck(a, s);
          _sideHouse(a, s);
          _railing(a, s, const [(11, 17), (51, 55)]);
          _ladder(a, 50, s);
        case 2:
          _deck(a, s);
          _backHouse(a, s);
          _railing(a, s, const [(11, 19), (49, 55)]);
          _ladder(a, 45, s);
        default:
          _deck(a, s);
          _frontHouse(a, s);
          _railing(a, s, const [(11, 19), (49, 57)]);
          _ladder(a, 12, s);
      }
      hangLantern(a, dir == 0 ? 52 : 14, 52, s);
      if (winter) {
        snowRun(a, 10, 46, 19, 46, seed: 3);
        snowRun(a, 49, 46, 58, 46, seed: 5);
        snowHeap(a, 23, 79);
        snowHeap(a, 44, 78, true);
        return;
      }
      // Evin kenarına taşan iki küçük dal demeti.
      final front = Art(_w, _h);
      for (final (i, (cx, cy, rx, ry)) in (dir == 1
              ? const [(12.0, 30.0, 8.0, 6.0), (54.0, 27.0, 7.0, 6.0)]
              : const [(54.0, 27.0, 8.0, 6.0), (13.0, 29.0, 7.0, 6.0)])
          .indexed) {
        leafMass(front, cx, cy, rx, ry, 451 + i * 13 + dir);
      }
      tidy(front);
      if (s == S.autumn) {
        thin(front, const [(54, 27, 8, 6)], 7);
        fallen(a, const [(21, 77), (45, 76), (57, 78)], Tone.leaf4, Tone.leaf3);
      }
      a.blit(front, 0, 0);
    },
  );
}
