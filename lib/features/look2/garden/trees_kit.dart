// Ağaçların ortak fırçası: yaprak kütlesi, odun, kar. Işık sol üstten.

import 'dart:math' as math;

import '../kit.dart';

const double _lx = -.55, _ly = -.83;

/// Bir yaprak (ya da çiçek) kütlesinin tonları. [puffs]: gölgeden ışığa üç
/// basamak, her biri (üst, alt). [edge]: kenardan taşan uçlar (gölge, orta,
/// ışık). [glint]: parıltının altındaki tonu neye çevirdiği.
class Foliage {
  const Foliage(this.base, this.puffs, this.edge, this.glint);
  final Tone base;
  final List<(Tone, Tone)> puffs;
  final (Tone, Tone, Tone) edge;
  final Map<Tone, Tone> glint;
}

const kLeaves = Foliage(
  Tone.leaf1,
  [
    (Tone.leaf1, Tone.leaf0),
    (Tone.leaf2, Tone.leaf1),
    (Tone.leaf3, Tone.leaf2)
  ],
  (Tone.leaf1, Tone.leaf2, Tone.leaf3),
  {Tone.leaf3: Tone.leaf4, Tone.leaf2: Tone.leaf3},
);

/// Huş: daha açık ve ince.
const kPaleLeaves = Foliage(
  Tone.leaf3,
  [
    (Tone.leaf2, Tone.leaf1),
    (Tone.leaf3, Tone.leaf2),
    (Tone.leaf4, Tone.leaf3)
  ],
  (Tone.leaf2, Tone.leaf3, Tone.leaf4),
  {Tone.leaf3: Tone.leaf4},
);

/// Pembe çiçek bulutu.
const kBlossom = Foliage(
  Tone.bloom2,
  [
    (Tone.bloom1, Tone.bloom0),
    (Tone.bloom2, Tone.bloom1),
    (Tone.bloom3, Tone.bloom2)
  ],
  (Tone.bloom1, Tone.bloom2, Tone.bloom3),
  {Tone.bloom3: Tone.cream, Tone.bloom2: Tone.bloom3},
);

const _wide = [
  [
    '...aaa...',
    '.aaaaaaa.',
    'aaaaaaaab',
    'aaaaaaabb',
    '.aaaabbb.',
    '..bb.bb..'
  ],
  ['..aaaa..', '.aaaaaa.', 'aaaaaaab', 'aaaaabbb', '.abbabb.', '..b..b..'],
  ['.aaaa..', 'aaaaaa.', 'aaaaabb', '.aabbbb', '..b.b..'],
  ['.aa.....', 'aaaa.aa.', 'aaaaaaaa', '.aaaabbb', '.aabbbb.', '..bb....'],
  ['...aa.', '.aaaaa', 'aaaaab', 'aaabbb', '.bb.b.'],
];

const _narrow = [
  ['.aaa.', 'aaaab', 'aaabb', '.bb..'],
  ['..aa.', 'aaaaa', 'aaabb', '.b.b.'],
  ['.aa..', 'aaaab', '.abbb', '..b..'],
];

const _sprigLeft = ['a..', 'aa.', '.aa'];
const _sprigRight = ['..a', '.aa', 'aa.'];
const _sprigDown = ['aa.aa', '.a.a.'];
const _sprigUp = ['.a.a.', 'aaaaa'];

const _glints = [
  ['.aa..', 'aaa.a', '.a.aa'],
  ['aa....', 'aaaa..', '..aaaa', '....a.'],
  ['a.a', 'aaa', '.a.'],
];

/// Tek bir kütle: kırık kenarlı elips, ışığa göre dizilmiş pufflar, sol
/// üstte parıltı. Altındaki her şeye gölge düşürür; kütleleri bu ayırır.
void leafMass(Art into, double cx, double cy, double rx, double ry, int seed,
    {Foliage f = kLeaves, bool cast = true}) {
  final c = Art(into.w, into.h)..ellipse(cx, cy, rx, ry, f.base);
  final n = math.max(6, ((rx + ry) * math.pi / 4.6).round());
  for (var i = 0; i < n; i++) {
    final t = (i + hash2(i, seed) * .7) / n * 2 * math.pi;
    final dx = math.cos(t), dy = math.sin(t);
    final light = dx * _lx + dy * _ly;
    final tone = light > .45
        ? f.edge.$3
        : light > -.3
            ? f.edge.$2
            : f.edge.$1;
    final shape = dy > .55
        ? _sprigDown
        : dy < -.75
            ? _sprigUp
            : dx < 0
                ? _sprigLeft
                : _sprigRight;
    c.sprite((cx + dx * (rx - .2) - shape[0].length / 2).round(),
        (cy + dy * (ry - .2) - shape.length / 2).round(), shape, {'a': tone});
  }
  final small = rx < 8 || ry < 6;
  final shapes = small ? _narrow : _wide;
  final stepX = small ? 4.5 : 6.2, stepY = small ? 3.4 : 4.3;
  final spots = <(double, double, int, int)>[];
  var row = 0;
  for (var y = cy - ry + stepY * .55; y < cy + ry; y += stepY, row++) {
    for (var x = cx - rx + (row.isEven ? stepX * .45 : stepX * .95);
        x < cx + rx;
        x += stepX) {
      final h = hash2(x.round(), y.round(), seed);
      final jx = x + (h - .5) * 2.6;
      final jy = y + (hash2(x.round(), y.round(), seed + 3) - .5) * 2;
      final nx = (jx - cx) / rx, ny = (jy - cy) / ry;
      if (nx * nx + ny * ny > .8) continue;
      final light = nx * _lx + ny * _ly;
      final level = light > .32
          ? 2
          : light > -.1
              ? 1
              : light > -.58
                  ? 0
                  : -1;
      if (level < 0) continue;
      spots.add((jx, jy, level, (h * 97).floor() % shapes.length));
    }
  }
  // Gölgeliler altta kalır; aynı basamakta sol üstteki en üsttedir.
  spots.sort((a, b) => a.$3 != b.$3
      ? a.$3 - b.$3
      : (b.$2 + b.$1 * .35).compareTo(a.$2 + a.$1 * .35));
  for (final (x, y, level, s) in spots) {
    final shape = shapes[s];
    final (top, under) = f.puffs[level];
    c.sprite((x - shape[0].length / 2).round(), (y - shape.length / 2).round(),
        shape, {'a': top, 'b': under});
  }
  for (final (i, (gx, gy)) in const [
    (-.46, -.5),
    (-.02, -.72),
    (-.66, -.06),
  ].indexed) {
    if (small && i == 2) continue;
    final shape = _glints[(seed + i) % _glints.length];
    final x0 = (cx + gx * rx - shape[0].length / 2).round();
    final y0 = (cy + gy * ry - shape.length / 2).round();
    for (final (dy, line) in shape.indexed) {
      for (var dx = 0; dx < line.length; dx++) {
        if (line[dx] != 'a') continue;
        final to = f.glint[c.at(x0 + dx, y0 + dy)];
        if (to != null) c.dot(x0 + dx, y0 + dy, to);
      }
    }
  }
  _rim(c);
  if (cast) {
    into.shade((x, y) =>
        c.at(x, y) == Tone.none &&
        (c.at(x, y - 1) != Tone.none || c.at(x - 1, y - 2) != Tone.none));
  }
  into.blit(c, 0, 0);
}

/// Yalnız gölge tarafındaki kenarı kendi rampasının koyusuyla ayırır.
void _rim(Art a) {
  final edge = <(int, int)>[];
  for (var y = 0; y < a.h; y++) {
    for (var x = 0; x < a.w; x++) {
      if (a.at(x, y) == Tone.none) continue;
      if (a.at(x + 1, y) == Tone.none || a.at(x, y + 1) == Tone.none) {
        edge.add((x, y));
      }
    }
  }
  for (final (x, y) in edge) {
    a.dot(x, y, a.at(x, y).darker());
  }
}

/// Tek başına kalan pikseli komşularının en sık tonuna katar.
void tidy(Art a) {
  for (var y = 0; y < a.h; y++) {
    for (var x = 0; x < a.w; x++) {
      final t = a.at(x, y);
      if (t == Tone.none) continue;
      final near = <Tone, int>{};
      var same = false;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          if (dx == 0 && dy == 0) continue;
          final o = a.at(x + dx, y + dy);
          if (o == t) same = true;
          if (o != Tone.none) near[o] = (near[o] ?? 0) + 1;
        }
      }
      if (same || near.isEmpty) continue;
      var best = near.keys.first;
      for (final k in near.keys) {
        if (near[k]! > near[best]!) best = k;
      }
      a.dot(x, y, best);
    }
  }
}

/// Elle verilen gök boşlukları (`o`); boşluğun üstü yaprağın altıdır.
void carve(Art a, int x, int y, List<String> rows) {
  for (final (dy, row) in rows.indexed) {
    for (var dx = 0; dx < row.length; dx++) {
      if (row[dx] != 'o') continue;
      a.dot(x + dx, y + dy, Tone.none);
      final above = a.at(x + dx, y + dy - 1);
      if (above != Tone.none) a.dot(x + dx, y + dy - 1, above.darker());
    }
  }
}

const kHoles = [
  ['.ooo.', 'ooooo', 'oooo.', '.oo..'],
  ['..oo', 'oooo', 'ooo.', '.o..'],
  ['oo..', 'oooo', '.ooo'],
];

/// Sonbahar seyrelmesi: her kütlede bir iki boşluk, dallar görünsün.
void thin(Art a, List<(double, double, double, double)> masses, int seed) {
  for (final (i, (cx, cy, rx, ry)) in masses.indexed) {
    for (var k = 0; k < (rx > 9 ? 2 : 1); k++) {
      final t = hash2(i, k, seed) * 2 * math.pi;
      final x = (cx + math.cos(t) * rx * .45).round() - 2;
      final y = (cy + math.sin(t) * ry * .45).round() - 1;
      carve(a, x, y, kHoles[(i + k) % kHoles.length]);
    }
  }
}

/// Gövde ve dallar. Önce bütün biçim kurulur, sonra tek seferde gölgelenir;
/// ek yerleri dikişsiz kalır.
class Wood {
  Wood(this.w, this.h) : _m = List.filled(w * h, false);
  final int w, h;
  final List<bool> _m;

  bool at(int x, int y) => x >= 0 && y >= 0 && x < w && y < h && _m[y * w + x];

  void _set(int x, int y) {
    if (x >= 0 && y >= 0 && x < w && y < h) _m[y * w + x] = true;
  }

  void _stamp(double x, double y, double width) {
    if (width <= 1.25) return _set(x.floor(), y.floor());
    if (width <= 2.25) {
      // İki piksel: yatay yan yana, her açıda kesintisiz kalır.
      _set((x - .5).floor(), y.floor());
      _set((x - .5).floor() + 1, y.floor());
      return;
    }
    final r = width / 2;
    for (var yy = (y - r).floor(); yy <= (y + r).ceil(); yy++) {
      for (var xx = (x - r).floor(); xx <= (x + r).ceil(); xx++) {
        final dx = xx + .5 - x, dy = yy + .5 - y;
        if (dx * dx + dy * dy <= r * r) _set(xx, yy);
      }
    }
  }

  /// Noktalar (x, y, kalınlık) boyunca uzanan dal.
  void limb(List<(num, num, num)> p) {
    for (var i = 0; i + 1 < p.length; i++) {
      final (x0, y0, w0) = p[i];
      final (x1, y1, w1) = p[i + 1];
      final n =
          math.max(1, (math.max((x1 - x0).abs(), (y1 - y0).abs()) * 2).ceil());
      for (var k = 0; k <= n; k++) {
        final t = k / n;
        _stamp(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, w0 + (w1 - w0) * t);
      }
    }
  }

  /// [c] denetim noktasından geçerek kıvrılan dal.
  void bough((num, num) a, (num, num) c, (num, num) b, num w0, num w1) {
    final pts = <(num, num, num)>[];
    for (var i = 0; i <= 8; i++) {
      final t = i / 8, u = 1 - t;
      pts.add((
        u * u * a.$1 + 2 * u * t * c.$1 + t * t * b.$1,
        u * u * a.$2 + 2 * u * t * c.$2 + t * t * b.$2,
        w0 + (w1 - w0) * t,
      ));
    }
    limb(pts);
  }

  /// Elle çizilmiş gövde haritası (boşluk ve nokta dışındaki her harf odun).
  void shape(int x, int y, List<String> rows) {
    for (final (dy, row) in rows.indexed) {
      for (var dx = 0; dx < row.length; dx++) {
        if (row[dx] != ' ' && row[dx] != '.') _set(x + dx, y + dy);
      }
    }
  }

  int _run(int x, int y, int dx, int dy) {
    var n = 0;
    while (n < 24 && at(x + dx * (n + 1), y + dy * (n + 1))) {
      n++;
    }
    return n;
  }

  /// Sol üstü açık, sağ altı koyu kabuk; kalın yerlerde boyuna yarıklar.
  Art paint({int seed = 0, bool bark = true}) {
    final a = Art(w, h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (!at(x, y)) continue;
        final l = _run(x, y, -1, 0), r = _run(x, y, 1, 0);
        final u = _run(x, y, 0, -1), d = _run(x, y, 0, 1);
        final across = l + r + 1, tall = u + d + 1;
        Tone t;
        if (across > tall * 1.4) {
          // Yatık dal: üstü açık, altı koyu.
          t = u == 0
              ? Tone.wood3
              : d == 0
                  ? Tone.wood1
                  : Tone.wood2;
          if (tall == 1) t = Tone.wood2;
          if (tall >= 4 && d == 0) t = Tone.wood0;
        } else if (across >= 7) {
          t = r == 0
              ? Tone.wood0
              : r <= 2
                  ? Tone.wood1
                  : l <= 1
                      ? Tone.wood3
                      : Tone.wood2;
        } else if (across >= 3) {
          t = r == 0
              ? Tone.wood1
              : l == 0
                  ? Tone.wood3
                  : Tone.wood2;
          if (across >= 5 && r == 1) t = Tone.wood1;
        } else if (across == 2) {
          t = r == 0 ? Tone.wood1 : Tone.wood2;
        } else {
          t = Tone.wood1;
        }
        a.dot(x, y, t);
      }
    }
    if (!bark) return a;
    for (var gx = 0; gx < w; gx += 3) {
      for (var gy = (gx ~/ 3).isEven ? 0 : 3; gy < h; gy += 7) {
        final r = hash2(gx, gy, seed);
        final x = gx + (hash2(gx, gy, seed + 1) * 2).floor();
        final len = 3 + (r * 3).floor();
        if (r > .82) continue;
        for (var y = gy; y < gy + len; y++) {
          if (!at(x, y) || _run(x, y, -1, 0) < 2 || _run(x, y, 1, 0) < 2) {
            continue;
          }
          final t = a.at(x, y);
          if (t == Tone.wood2) a.dot(x, y, Tone.wood1);
          if (t == Tone.wood3) a.dot(x, y, Tone.wood2);
        }
      }
    }
    return a;
  }
}

/// Bir dalın eğrisi: başlangıç, denetim noktası, uç.
typedef Curve = ((num, num), (num, num), (num, num));

/// Dalın sırtı boyunca kesintisiz kar: yatık yerde iki piksel, dikçe yerde
/// bir, dik yerde yok. Kopuk benek olmaz.
void snowLine(Art art, Wood w, Curve curve) {
  final (a, c, b) = curve;
  (double, double) at(double t) {
    final u = 1 - t;
    return (
      u * u * a.$1 + 2 * u * t * c.$1 + t * t * b.$1,
      u * u * a.$2 + 2 * u * t * c.$2 + t * t * b.$2,
    );
  }

  int? done;
  for (var i = 0; i <= 48; i++) {
    final t = i / 48;
    final (x, y) = at(t);
    final (nx, ny) = at(math.min(1, t + .04));
    final (px, py) = at(math.max(0, t - .04));
    final col = x.floor();
    if (col == done) continue;
    final dx = (nx - px).abs(), dy = (ny - py).abs();
    if (dy > dx * 1.7) continue;
    // Bu sütunda dalın sırtı.
    var top = y.floor() - 3;
    while (top <= y + 2 && !w.at(col, top)) {
      top++;
    }
    if (!w.at(col, top) || w.at(col, top - 1)) continue;
    done = col;
    // İnce şerit kirli beyazdır: ormanın derininde parlayıp benek olmaz.
    art.dot(col, top - 1, Tone.stone4);
    if (dy < dx * .75 && t > .14 && t < .8 && w.at(col, top + 1)) {
      art.dot(col, top - 2, Tone.cream);
    }
  }
}

/// Çatalda biriken kar. ([x], [y]) yığının alt ortasıdır.
void snowHeap(Art a, int x, int y, [bool big = false]) {
  a.sprite(
      x - (big ? 3 : 2),
      y - (big ? 2 : 1),
      big
          ? const ['.ccc..', 'cccccs', '.ssss.']
          : const ['.cc.', 'cccs', '.ss.'],
      const {'c': Tone.cream, 's': Tone.stone4});
}

/// Dipteki düşmüş yaprak ya da taç yaprağı kümeleri.
void fallen(Art a, List<(int, int)> at, Tone lit, Tone shade) {
  for (final (i, (x, y)) in at.indexed) {
    a.sprite(x, y, i.isEven ? const ['aa.', '.bb'] : const ['.aa', 'bb.'],
        {'a': lit, 'b': shade});
  }
}

/// Bir kütlenin içine yelpaze gibi yayılan ince dallar: kışın taç silüeti
/// yazdaki alanı kaplar.
List<Curve> twigs(Wood w, (num, num) from, double cx, double cy, double rx,
    double ry, int seed,
    {List<int> degrees = const [190, 250, 310, 355]}) {
  final curves = <Curve>[];
  for (final (i, deg) in degrees.indexed) {
    final t = (deg + (hash2(i, seed) - .5) * 16) * math.pi / 180;
    final reach = .86 + hash2(i, seed, 2) * .14;
    final end = (cx + math.cos(t) * rx * reach, cy + math.sin(t) * ry * reach);
    final mid = (
      (from.$1 + end.$1) / 2 + math.cos(t) * 1.5,
      (from.$2 + end.$2) / 2 - 2.0
    );
    w.bough(from, mid, end, 2, 1);
    curves.add((from, mid, end));
    for (final (at, turn) in [(i.isEven ? .46 : .6, -.75)]) {
      final u = 1 - at;
      final p = (
        u * u * from.$1 + 2 * u * at * mid.$1 + at * at * end.$1,
        u * u * from.$2 + 2 * u * at * mid.$2 + at * at * end.$2,
      );
      final dir = t + turn * (i.isEven ? 1 : -1);
      final len = 3 + hash2(i, seed, 4) * math.min(rx, ry) * .45;
      w.limb([
        (p.$1, p.$2, 1),
        (p.$1 + math.cos(dir) * len, p.$2 + math.sin(dir) * len - 1, 1),
      ]);
    }
  }
  return curves;
}
