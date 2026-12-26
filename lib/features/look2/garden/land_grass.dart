// Çimen: büyük sakin lekeler (kışın kar tümsekleri), ot tutamları, kır
// çiçekleri, sonbahar yaprakları ve kışın karın arasındaki kuru ot.

import 'dart:math' as math;
import 'dart:typed_data';

import '../../garden/garden_items.dart';
import '../../garden/garden_time.dart';
import '../kit.dart';
import 'land.dart';
import 'land_kit.dart';
import 'land_roads.dart';

/// [x], [y] resim noktasındaki bölge. Sınır gürültüyle oynar: dikdörtgen
/// kenarı hiçbir yerde belli olmaz.
GardenZoneStyle? _zoneAt(LandView v, int x, int y) {
  final jx = x - v.side + (noise(x / 23, y / 23, 5) - .5) * 30;
  final jy = y - v.ground + (noise(x / 23, y / 23, 6) - .5) * 24;
  GardenZoneStyle? found;
  for (final z in v.village.zones) {
    final r = z.rect;
    if (jx >= r.left && jx < r.right && jy >= r.top && jy < r.bottom) {
      found = z.style;
    }
  }
  return found;
}

/// Büyük, yatık, kenarı kümeli lekeler; öne doğru büyür.
void paintPatches(Art a, LandView v) {
  const cw = 78, ch = 29;
  for (var row = 0; v.ground + row * ch < a.h; row++) {
    for (var col = -1; col * cw < a.w; col++) {
      final cx = col * cw +
          (row.isOdd ? cw ~/ 2 : 0) +
          roll(col, row, 31, cw * 2 ~/ 3);
      final cy = v.ground + row * ch + 6 + roll(col, row, 32, ch - 8);
      final zone = _zoneAt(v, cx, cy);
      // Lekeler ızgara gibi dizilmesin: kimi yerde toplanır, kimi yer boştur.
      final crowd = .25 + 1.5 * noise(col / 2.1, row / 2.6, 30);
      final chance = switch (zone) {
        GardenZoneStyle.lawn => .46,
        GardenZoneStyle.meadow => .86,
        GardenZoneStyle.orchard => .8,
        _ => .66,
      };
      if (hash2(col, row, 33) > chance * crowd) continue;
      final dark =
          hash2(col, row, 34) < (zone == GardenZoneStyle.orchard ? .7 : .3);
      final near = .7 + .3 * math.min(1.0, (cy - v.ground) / 320);
      // Koyu leke küçük durur: büyüğü bir şeyin gölgesi sanılır.
      final size = near * (dark ? .8 : 1);
      final rx = (11 + roll(col, row, 35, 18)) * size;
      final ry = (3.4 + roll(col, row, 36, 5)) * size;
      final side = roll(col, row, 37, 2) == 0 ? -1 : 1;
      final low = hash2(col, row, 38), high = hash2(col, row, 39);
      _patch(a, v, col * 97 + row, dark ? Tone.grass2 : Tone.grass4, [
        (cx + .0, cy + .0, rx, ry),
        (cx + side * rx * .8, cy + ry * (.2 + low * .7), rx * .6, ry * .65),
        (cx - side * rx * .75, cy - ry * high * .6, rx * .46, ry * .55),
        if (low > .45)
          (cx + side * rx * 1.6, cy + ry * (low + .2), rx * .3, ry * .3),
      ]);
    }
  }
}

void _patch(Art a, LandView v, int seed, Tone tone,
    List<(double, double, double, double)> blobs) {
  var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
  for (final (cx, cy, rx, ry) in blobs) {
    x0 = math.min(x0, cx - rx - 8);
    x1 = math.max(x1, cx + rx + 8);
    y0 = math.min(y0, cy - ry - 3);
    y1 = math.max(y1, cy + ry + 3);
  }
  final left = math.max(0, x0.floor()), top = math.max(v.ground, y0.floor());
  final w = math.min(a.w, x1.ceil()) - left, h = math.min(a.h, y1.ceil()) - top;
  if (w <= 0 || h <= 0) return;
  final mask = Uint8List(w * h);
  for (var j = 0; j < h; j++) {
    final y = top + j;
    // Satırlar ikişer ikişer kayar: kenar yatay dişli, piksel piksel değil.
    final shift = wave((y ~/ 2) * 5.3, seed) * 6;
    for (var i = 0; i < w; i++) {
      final x = left + i;
      final wx = x + .5 + shift;
      final wy = y + .5 + wave(x * .55, seed + 1) * 1.4;
      for (final (cx, cy, rx, ry) in blobs) {
        final dx = (wx - cx) / rx, dy = (wy - cy) / ry;
        if (dx * dx + dy * dy <= 1) {
          mask[j * w + i] = 1;
          break;
        }
      }
    }
  }
  if (!v.winter) {
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final x = left + i, y = top + j;
        if (mask[j * w + i] == 1 && a.at(x, y) == Tone.grass3) {
          a.dot(x, y, tone);
        }
      }
    }
    return;
  }
  // Kar tümseği: güneş gören üst yarı parlak, alt kenar kendi gölgesinde.
  for (var i = 0; i < w; i++) {
    var from = -1, to = -1;
    for (var j = 0; j < h; j++) {
      if (mask[j * w + i] == 0) continue;
      if (from < 0) from = j;
      to = j;
    }
    if (from < 0) continue;
    final high = to - from + 1;
    for (var j = from; j <= to; j++) {
      if (mask[j * w + i] == 0) continue;
      final x = left + i, y = top + j;
      if (j > to - (high > 5 ? 2 : 1)) {
        a.dot(x, y, Tone.grass2);
      } else if (j < from + (high * 3 + 4) ~/ 5) {
        a.dot(x, y, Tone.grass4);
      }
    }
  }
}

/// Ot kümesi biçimleri: ilk ikisi küçük (uzak), sonrakiler öne ait.
const _tufts = [
  ['d...d', '.d.d.'],
  ['..d..', 'd.d..', '.dd..'],
  ['d...d..', '.d..d..', '.dd.d.d', '..ddddd'],
  ['...d...', 'd..d..d', '.d.d.d.', '..ddd..'],
  ['..d......', 'd.d...d..', '.dd..d..d', '.....dddd'],
];

/// Karın arasından çıkan kuru sap: açık uçlu, koyu dipli.
const _straw = [
  ['a...a..', '.b..a.a', '.b.b.b.', '..cbc..', '...c...'],
  ['..a..', 'a.b.a', '.bb.b', '.bcb.', '..c..'],
  ['a...', '.b.a', '.bb.', '..c.'],
];
const _strawKey = {'a': Tone.wood4, 'b': Tone.wood3, 'c': Tone.wood2};

/// Kır çiçeği renkleri: (yaprak, göbek).
const _petals = [
  (Tone.cream, Tone.gold1),
  (Tone.bloom2, Tone.bloom1),
  (Tone.gold2, Tone.gold0),
  (Tone.bloom3, Tone.bloom2),
];

/// Otlar, çiçekler ve mevsimin döktükleri; yalnız boş çimene.
void paintGrowth(Art a, LandView v, RoadMask roads) {
  _scatterTufts(a, v);
  if (v.winter) {
    _scatterStraw(a, v);
    return;
  }
  _scatterFlowers(a, v);
  if (v.season == GardenSeason.autumn) _scatterLeaves(a, v, roads);
}

void _scatterTufts(Art a, LandView v) {
  const cw = 30, ch = 21;
  for (var row = 0; v.ground + row * ch < a.h; row++) {
    for (var col = 0; col * cw < a.w; col++) {
      final x = col * cw + roll(col, row, 41, cw - 9);
      final y = v.ground + 3 + row * ch + roll(col, row, 42, ch - 5);
      final chance = switch (_zoneAt(v, x, y)) {
        GardenZoneStyle.lawn => .12,
        GardenZoneStyle.meadow => .55,
        GardenZoneStyle.orchard => .36,
        _ => .28,
      };
      if (hash2(col, row, 43) > chance * (v.winter ? .35 : 1)) continue;
      final far = y - v.ground < 130;
      final kind = far ? roll(col, row, 44, 3) : 2 + roll(col, row, 44, 3);
      final rows = _tufts[kind];
      final w = rows.first.length, h = rows.length;
      if (!grassBox(a, x - 1, y - 1, w + 2, h + 2)) continue;
      // Kışın ot karın gölgesi kadar belli olur.
      a.sprite(x, y, rows, {'d': a.at(x + 2, y + h - 1).darker()},
          flip: (col + row).isOdd);
    }
  }
}

void _scatterStraw(Art a, LandView v) {
  const cw = 66, ch = 43;
  const spots = [(0, 0), (8, 2), (-6, 4)];
  for (var row = 0; v.ground + row * ch < a.h; row++) {
    for (var col = 0; col * cw < a.w; col++) {
      final x = col * cw + 8 + roll(col, row, 51, cw - 16);
      final y = v.ground + 3 + row * ch + roll(col, row, 52, ch - 10);
      final chance = switch (_zoneAt(v, x, y)) {
        GardenZoneStyle.lawn => .12,
        GardenZoneStyle.meadow => .75,
        _ => .4,
      };
      if (hash2(col, row, 53) > chance) continue;
      // Saplar tek tek değil, iki üçü bir arada çıkar.
      final n = 2 + roll(col, row, 55, 2);
      for (var i = 0; i < n; i++) {
        final (dx, dy) = spots[i];
        final rows = _straw[i == 0 ? roll(col, row, 54, 2) : 2];
        final w = rows.first.length, h = rows.length;
        if (!grassBox(a, x + dx - 1, y + dy, w + 3, h + 1)) continue;
        a.sprite(x + dx, y + dy, rows, _strawKey, flip: (col + row + i).isOdd);
        a.rect(x + dx + 1, y + dy + h, w - 1, 1, Tone.grass2);
      }
    }
  }
}

/// Bir çiçek: iki yaprak, bir göbek, altında sap.
void _flower(Art a, int x, int y, (Tone, Tone) c) {
  a
    ..dot(x, y - 1, c.$1)
    ..dot(x - 1, y, c.$1)
    ..dot(x, y, c.$2)
    ..dot(x + 1, y, c.$1)
    ..dot(x, y + 1, Tone.grass1)
    ..dot(x + 1, y + 1, Tone.grass2);
}

void _scatterFlowers(Art a, LandView v) {
  final many = switch (v.season) {
    GardenSeason.spring => 3.4,
    GardenSeason.summer => 1.0,
    _ => .4,
  };
  const cw = 70, ch = 46;
  const spots = [(0, 0), (9, 4), (-8, 5), (3, 10), (13, -3), (-11, -2)];
  for (var row = 0; v.ground + row * ch < a.h; row++) {
    for (var col = 0; col * cw < a.w; col++) {
      final x = col * cw + 9 + roll(col, row, 61, cw - 18);
      final y = v.ground + 5 + row * ch + roll(col, row, 62, ch - 14);
      final chance = switch (_zoneAt(v, x, y)) {
        GardenZoneStyle.lawn => .13,
        GardenZoneStyle.meadow => .36,
        GardenZoneStyle.orchard => .2,
        _ => .12,
      };
      if (hash2(col, row, 63) > chance * many) continue;
      final color = _petals[roll(col, row, 64, _petals.length)];
      final n = 2 + roll(col, row, 65, 2) + (many > 2 ? 2 : 0);
      for (var i = 0; i < n; i++) {
        final (dx, dy) = spots[i % spots.length];
        if (!grassBox(a, x + dx - 2, y + dy - 2, 5, 5)) continue;
        _flower(a, x + dx, y + dy, color);
      }
    }
  }
}

/// Sonbaharda yol kenarına ve ağaç altına biriken yaprak kümeleri.
void _scatterLeaves(Art a, LandView v, RoadMask roads) {
  const rows = [
    ['.hh...', 'hbbaa.', '.a..hh', '....ab'],
    ['...hh.', 'h..bba', 'bb....', '.a....'],
    ['.hb...', '..a.hh', '....ba'],
  ];
  const key = {'h': Tone.leaf4, 'b': Tone.leaf3, 'a': Tone.leaf2};
  void heap(int x, int y, int k) {
    if (grassBox(a, x, y, 6, 4)) {
      a.sprite(x, y, rows[k % rows.length], key, flip: k.isOdd);
    }
  }

  // Yol kenarları.
  for (final (i, (x, y)) in roads.verge(9).indexed) {
    if (roll(i, 0, 71, 2) == 0) {
      heap(x - 3 + roll(i, 1, 72, 5), y - 2, roll(i, 2, 73, 6));
    }
  }
  // Çitin eteği.
  for (var i = 0; i * 29 < a.w; i++) {
    heap(i * 29 + roll(i, 0, 77, 20), v.ground + 1 + roll(i, 1, 78, 3), i);
  }
  // Meyve bahçesi ve çayır.
  const cw = 26, ch = 19;
  for (var row = 0; v.ground + row * ch < a.h; row++) {
    for (var col = 0; col * cw < a.w; col++) {
      final x = col * cw + roll(col, row, 74, cw - 6);
      final y = v.ground + 3 + row * ch + roll(col, row, 75, ch - 4);
      final chance = switch (_zoneAt(v, x, y)) {
        GardenZoneStyle.orchard => .42,
        GardenZoneStyle.meadow => .2,
        _ => .07,
      };
      if (hash2(col, row, 76) < chance) heap(x, y, col + row * 3);
    }
  }
}
