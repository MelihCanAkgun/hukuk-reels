// Evin ve kulübelerin ortak parçaları: sıva, kiremit, pencere, kapı, baca,
// temel, sarmaşık ve kar. Dil örnek köşedeki evden alınmıştır: ışık sol
// üstten, malzeme başına üç dört basamak, ayrıntı kenarda ve birleşmede.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';

typedef S = GardenSeason;

// ── Duvar ve temel ──

/// Krem sıva: [eave] satırından gölgeyle başlar.
void plaster(Art a, int x, int y, int w, int h, {bool eave = true}) {
  a.rect(x, y, w, h, Tone.plaster2);
  a.rect(x, y, 2, h, Tone.plaster3);
  a.rect(x + w - 3, y, 2, h, Tone.plaster1);
  a.rect(x + w - 1, y, 1, h, Tone.plaster0);
  if (!eave) return;
  a.rect(x, y, w, 2, Tone.plaster0);
  a.rect(x, y + 2, w, 3, Tone.plaster1);
}

/// Güneşin ağarttığı yamalar.
void sunPatch(Art a, int x, int y, [int kind = 0]) {
  a.sprite(
      x,
      y,
      switch (kind) {
        0 => const ['ooooo', 'ooo', 'o'],
        1 => const ['  ooo', 'ooooo', ' oo'],
        _ => const ['oooo', 'oooooo', '  oo'],
      },
      const {'o': Tone.plaster3});
}

/// Sıvası dökülmüş yer, altından örülü taş görünür.
void peel(Art a, int x, int y, [int kind = 0]) {
  const key = {
    'm': Tone.plaster0,
    's': Tone.stone2,
    'S': Tone.stone3,
    'h': Tone.plaster3,
  };
  a.sprite(
      x,
      y,
      switch (kind) {
        0 => const [
            '  mmmmm',
            'mmSSmSSmm',
            'mssmsssmSh',
            ' mmmmmmmm',
            ' mSSmSsmh',
            '  hhhhhh',
          ],
        1 => const [
            'mmmmmm',
            'mSSmSSm',
            'mssmssh',
            ' mmmmh',
            '  hhh',
          ],
        _ => const [
            ' mmm',
            'mSSmm',
            'msshh',
            ' hh',
          ],
      },
      key);
}

/// Dereden toplanmış taş temel: iki sıra, boyu eni eşit değil.
void foundation(Art a, int x0, int x1, int y, int h, {int seed = 0}) {
  a.rect(x0, y, x1 - x0, h, Tone.plaster0);
  const widths = [8, 5, 10, 6, 7, 9, 7, 11, 6, 10];
  const kinds = [2, 0, 3, 2, 3, 2, 0, 2, 2, 3, 0, 2];
  final upper = h >= 6 ? h ~/ 2 + 1 : (h + 1) ~/ 2;
  for (var row = 0; row < 2; row++) {
    final top = row == 0 ? y : y + upper;
    final tall = row == 0 ? upper : h - upper - 1;
    if (tall < 1) continue;
    var x = x0 - (row == 0 ? 0 : 4), i = seed + row * 3;
    while (x < x1) {
      final w = widths[i % widths.length];
      final k = kinds[(i + row) % kinds.length];
      final (body, light, under) = switch (k) {
        0 => (Tone.plaster1, Tone.plaster2, Tone.plaster0),
        3 => (Tone.stone3, Tone.stone3, Tone.stone2),
        _ => (Tone.stone2, Tone.stone3, Tone.stone1),
      };
      final l = math.max(x, x0), r = math.min(x + w - 1, x1);
      if (r - l >= 2) {
        a.rect(l, top, r - l, tall, body);
        a.rect(l + 1, top, r - l - 2, 1, light);
        if (tall > 1) a.rect(l + 1, top + tall - 1, r - l - 2, 1, under);
      }
      x += w;
      i++;
    }
  }
  a.rect(x0, y + h - 1, x1 - x0, 1, Tone.stone1);
}

// ── Kiremit çatı ──

/// Yan yana [n] kiremit: sol çentik, üstte ışık, altta gölge dudağı. [y]
/// sıra çizgisidir.
void tiles(Art a, int x, int y, int n) {
  for (var i = 0; i < n; i++) {
    a.sprite(x + i * 4, y - 2, const [
      'd333',
      'd222',
      ' ddd',
    ], const {
      'd': Tone.roof1,
      '2': Tone.roof2,
      '3': Tone.roof3
    });
  }
}

/// Mahyası yatay çatının bize bakan yüzü. [top] mahya, [bottom] saçağın alt
/// çizgisi; (tl, tr) mahyanın, (bl, br) saçağın uçları (br dahil değil).
class Roof {
  const Roof(this.top, this.bottom, this.tl, this.tr, this.bl, this.br,
      {this.seed = 0});
  final int top, bottom, tl, tr, bl, br, seed;

  double _k(int y) => ((y - top) / (bottom - top - 3)).clamp(0.0, 1.0);
  int left(int y) => (tl + (bl - tl) * _k(y)).round();
  int right(int y) => (tr + (br - tr) * _k(y)).round();

  /// Saçak çizgisinin satırı (ampuller buraya asılır).
  int get lip => bottom - 3;

  void _row(Art a, int y, Tone t, [int inset = 0]) =>
      a.rect(left(y) + inset, y, right(y) - left(y) - inset * 2, 1, t);

  void paint(Art a, {bool rafters = true}) {
    final w = tr - tl;
    for (var y = top + 2; y < bottom - 3; y++) {
      _row(a, y, Tone.roof2);
    }
    // Mahyaya yakın kiremit güneşi daha çok alır, basamak basamak söner.
    _row(a, top + 3, Tone.roof3);
    _row(a, top + 4, Tone.roof3);
    for (var y = top + 5; y < bottom - 5; y++) {
      final step = (y - top - 5) ~/ 3;
      final reach = (w * .42).round() - step * 6;
      if (reach <= 2) break;
      a.rect(left(y), y, reach + (tl - left(y)), 1, Tone.roof3);
    }
    // Sağ alt köşe güneşi en son alır.
    for (var y = bottom - 4; y > top + 6; y--) {
      final step = (bottom - 4 - y) ~/ 3;
      final reach = (w * .34).round() - step * 5;
      if (reach <= 1) break;
      a.rect(right(y) - reach, y, reach, 1, Tone.roof1);
    }
    // Sıra çizgileri kesik kesik; çizgilerin üstünde tek tek kiremitler.
    for (var y = bottom - 7, i = 0; y > top + 5; y -= 6, i++) {
      var x = left(y) + 3 + (hash2(i, 1, seed) * 6).floor();
      var j = 0;
      while (x < right(y) - 6) {
        final len = 5 + (hash2(i, j, seed + 2) * 8).floor();
        final end = math.min(x + len, right(y) - 3);
        a.rect(x, y, end - x, 1, Tone.roof1);
        if (hash2(j, i, seed + 4) > .3) {
          final n = 1 + (hash2(i, j, seed + 5) * 2.4).floor();
          final at = x + (hash2(j, i, seed + 6) * 3).floor();
          if (at + n * 4 < right(y) - 3) tiles(a, at, y, n);
        }
        x = end + 4 + (hash2(j, i, seed + 8) * 9).floor();
        j++;
      }
    }
    // Yan kenarlar: solda ışık tahtası, sağda gölge.
    for (var y = top + 2; y < bottom - 3; y++) {
      a.rect(left(y), y, 2, 1, Tone.roof3);
      a.rect(right(y) - 3, y, 2, 1, Tone.roof1);
      a.dot(right(y) - 1, y, Tone.roof0);
    }
    // Mahya: uzun bir sırt, ek yerleri düzensiz.
    a.rect(tl, top, tr - tl, 1, Tone.roof3);
    a.rect(tl - 1, top + 1, tr - tl + 2, 1, Tone.roof3);
    a.rect(tl - 1, top + 2, tr - tl + 2, 1, Tone.roof1);
    for (var x = tl + 6, i = 0; x < tr - 3; i++) {
      a.rect(x, top, 1, 2, Tone.roof1);
      x += 7 + (hash2(i, 9, seed) * 8).floor();
    }
    // Saçak: dudak, alın tahtası, alt yüz.
    _row(a, bottom - 3, Tone.roof3);
    _row(a, bottom - 2, Tone.roof1);
    a.rect(bl, bottom - 1, br - bl, 1, Tone.wood1);
    a.rect(bl + 1, bottom, br - bl - 2, 1, Tone.roof0);
    // Kiremit uçları.
    for (var x = bl + 5, i = 0; x < br - 4; i++) {
      a.dot(x, bottom - 3, Tone.roof1);
      x += 4 + (hash2(i, 3, seed) * 6).floor();
    }
    if (!rafters) return;
    for (var x = bl + 7, i = 0; x < br - 6; i++) {
      a.rect(x, bottom + 1, 2, 2, Tone.wood1);
      x += 11 + (hash2(i, 5, seed) * 4).floor();
    }
  }

  /// Kar: üstte yumuşak kenarlı kalın örtü, ortada kiremit, saçakta dudak.
  void snow(Art a, {double cover = .5, List<int> icicles = const []}) {
    final depth = ((lip - top) * cover).round() - 1;
    final shade = bl + (br - bl) * .72;
    for (var x = tl - 6; x < br; x++) {
      final edge = math.min(top + depth + _drip(x + seed * 7), lip - 4);
      var painted = false;
      for (var y = top - 1; y <= edge; y++) {
        // Mahyanın köşeleri yuvarlanır.
        final inset = y < top ? 3 : (y == top ? 1 : 0);
        final inRoof = y <= top + 2
            ? x >= tl - 1 + inset && x < tr + 1 - inset
            : x >= left(y) && x < right(y);
        if (!inRoof) continue;
        painted = true;
        a.dot(
            x,
            y,
            y >= edge - 1
                ? (x > shade ? Tone.water3 : Tone.stone4)
                : (x > shade && y > top + 3 ? Tone.stone4 : Tone.cream));
      }
      // Karın kiremide düşürdüğü ince gölge.
      if (painted && x >= left(edge + 1) && x < right(edge + 1) - 1) {
        a.dot(x, edge + 1, Tone.roof1);
      }
    }
    // Mahyada karın yumuşak tümsekleri.
    for (var x = tl + 6, i = 0; x < tr - 12; i++) {
      a.rect(x, top - 2, 5 + i % 2 * 3, 1, Tone.cream);
      x += 15 + (hash2(i, 13, seed) * 8).floor();
    }
    // Rüzgârın açtığı yerden kiremit görünür.
    if (depth >= 7) {
      final x = bl + (br - bl) * 2 ~/ 3;
      a.sprite(x, top + depth - 5, const [
        '  sssss',
        's3333322',
        ' 222222',
      ], const {
        's': Tone.stone4,
        '3': Tone.roof3,
        '2': Tone.roof2
      });
    }
    // Kiremit üstünde kalmış birkaç küme.
    for (var x = bl + 9, i = 0; x < br - 14; i++) {
      final y = lip - 4 - (i.isEven ? 0 : 2);
      if (y > top + depth + 5) {
        a.sprite(x, y, const [
          '  cccc',
          'ccccccs',
          ' ssss',
        ], const {
          'c': Tone.cream,
          's': Tone.stone4
        });
      }
      x += 19 + (hash2(i, 11, seed) * 11).floor();
    }
    // Saçak dudağı: kiremidin önüne sarkan yumuşak kenar.
    // Bir yerde kayıp düşmüş: altından saçak görünür.
    final gap = bl + (br - bl) * (3 + seed % 4) ~/ 10;
    for (var x = bl - 1; x <= br; x++) {
      if (br - bl > 40 && x >= gap && x < gap + 4) continue;
      final end = x < bl || x > br - 1;
      final d = end ? -1 : _drip(x + seed * 3 + 5);
      if (!end) a.dot(x, lip - 1, Tone.cream);
      a.dot(x, lip, x > shade ? Tone.stone4 : Tone.cream);
      if (d >= 1) {
        a.dot(x, lip + 1, x > shade ? Tone.stone4 : Tone.cream);
        a.dot(x, lip + 2, Tone.water3);
      } else if (d == 0) {
        a.dot(x, lip + 1, Tone.stone4);
      }
    }
    for (final x in icicles) {
      icicle(a, x, lip + 2, 3 + x % 3);
    }
  }
}

/// Sarkan kar damlaları: eni ve boyu eşit olmayan yuvarlak tümsekler (0..3).
int _drip(int x) {
  const bumps = [(11, 2), (6, 0), (13, 3), (8, 1), (5, 0), (10, 2), (9, 1)];
  var i = x % 62;
  if (i < 0) i += 62;
  for (final (w, d) in bumps) {
    if (i < w) return (d * math.sin(math.pi * (i + .5) / w)).round();
    i -= w;
  }
  return 0;
}

/// Kar kenarının yumuşak dalgası (-2..2).
int _lobe(int x) => const [
      0, 1, 1, 2, 2, 2, 1, 1, 0, -1, -1, -2, -1, -1, 0, 1, 2, 2, 1, 0, 0, -1, //
      -1, 0
    ][x.abs() % 24];

void icicle(Art a, int x, int y, int len) {
  a.rect(x, y, 2, 2, Tone.water3);
  a.rect(x, y, 1, len, Tone.water3);
  a.dot(x, y, Tone.cream);
  a.dot(x, y + 1, Tone.cream);
}

/// Yatık bir çıkıntının üstüne 2–3 piksellik kar.
void snowCap(Art a, int x, int y, int w, {bool thick = true}) {
  a.rect(x, y, w, 1, Tone.cream);
  a.rect(x + 1, y - 1, w - 2, 1, Tone.cream);
  if (thick && w > 7) a.rect(x + 3, y - 2, w - 7, 1, Tone.cream);
  a.rect(x + w * 2 ~/ 3, y, w - w * 2 ~/ 3, 1, Tone.stone4);
}

// ── Üçgen alınlık ──

/// Cephesi bize bakan çatı: tepe ([cx], [top]), her yana [half] piksel,
/// [rise] yükseklik, [band] çatının görünen kalınlığı. [fill] ise altındaki
/// alınlığı [wall] satırına kadar krem sıvayla doldurur. [wood]: kiremit
/// yerine tahta padavra.
void gable(Art a, int cx, int top, int half, int rise,
    {int band = 4,
    int wall = 0,
    bool fill = true,
    bool wood = false,
    required S s,
    bool snow = true}) {
  final (hi, mid, low, deep) = wood
      ? (Tone.wood3, Tone.wood2, Tone.wood1, Tone.wood0)
      : (Tone.roof3, Tone.roof2, Tone.roof1, Tone.roof0);
  int topAt(int dx) => top + (dx.abs() * rise / half).round();
  for (var dx = -half; dx <= half; dx++) {
    final x = cx + dx, t = topAt(dx);
    if (fill && dx.abs() <= half - 3) {
      for (var y = t + band; y <= wall; y++) {
        a.dot(
            x,
            y,
            y < t + band + 2
                ? Tone.plaster1
                : dx < -half + 6
                    ? Tone.plaster3
                    : dx > half - 7
                        ? Tone.plaster1
                        : Tone.plaster2);
      }
    }
    for (var i = 0; i < band; i++) {
      final left = dx <= 0;
      var tone = left ? hi : mid;
      if (i == band - 1) tone = deep;
      if (!left && i == band - 2) tone = low;
      if (band > 5) {
        // Geniş kanatta kiremit sıraları eğime koşut akar.
        if (i == band ~/ 2 - 1) tone = left ? mid : low;
        if (i < band ~/ 2 - 1 && dx.abs() % 5 == 0) tone = left ? mid : low;
        if (i > band ~/ 2 - 1 && i < band - 2 && dx.abs() % 5 == 2) {
          tone = left ? mid : low;
        }
      }
      a.dot(x, t + i, tone);
    }
  }
  // Kanat uçları.
  final end = topAt(half);
  a.rect(cx - half - 1, end + 1, 2, band - 1, hi);
  a.rect(cx + half, end + 1, 2, band - 1, low);
  // Tepe taşı.
  if (!(snow && s == S.winter)) {
    a.rect(cx - 1, top - 1, 3, 2, hi);
    return;
  }
  a.rect(cx - 1, top - 2, 3, 2, Tone.cream);
  for (var dx = -half - 1; dx <= half + 1; dx++) {
    final t = topAt(dx.abs() > half ? half : dx);
    final d = (band > 5 ? 3 : 2) + (_lobe(dx + cx) > 0 ? 1 : 0);
    for (var i = -1; i < d; i++) {
      a.dot(
          cx + dx,
          t + i,
          i == d - 1
              ? (dx > 0 ? Tone.water3 : Tone.stone4)
              : (dx > 0 && i == d - 2 ? Tone.stone4 : Tone.cream));
    }
  }
}

// ── Baca ──

/// Sıcak taştan baca: her sıra başka yerden bölünür. ([x], [y]) küpün sol
/// üstü, [h] gövdenin boyu, [w] eni (en az 7).
void chimney(Art a, int x, int y, int w, int h, S s, {bool pot = true}) {
  final top = y + 5;
  for (var row = 0; row < h; row++) {
    final course = row ~/ 4, in3 = row % 4;
    if (in3 == 3) {
      a.rect(x, top + row, w, 1, Tone.plaster0);
      continue;
    }
    final cut = (w * const [.34, .62, .45, .3, .66][course % 5]).round();
    final warm = course.isEven;
    for (var i = 0; i < w; i++) {
      final left = i < cut;
      final plasterStone = left == warm;
      var t = plasterStone ? Tone.plaster1 : Tone.stone2;
      if (in3 == 0) t = plasterStone ? Tone.plaster2 : Tone.stone3;
      if (i == cut) t = Tone.plaster0;
      if (i == w - 1) t = plasterStone ? Tone.plaster0 : Tone.stone1;
      a.dot(x + i, top + row, t);
    }
  }
  // Başlık.
  a.rect(x - 2, y + 2, w + 4, 3, Tone.stone2);
  a.rect(x - 2, y + 2, w + 3, 1, Tone.stone3);
  a.rect(x - 2, y + 3, 2, 1, Tone.stone3);
  a.rect(x - 1, y + 5, w + 2, 1, Tone.stone1);
  if (pot) {
    final px = x + (w - 5) ~/ 2;
    a.rect(px, y, 5, 2, Tone.roof2);
    a.rect(px, y, 2, 2, Tone.roof3);
    a.rect(px + 4, y, 1, 2, Tone.roof1);
  }
  if (s == S.winter) {
    a.rect(x - 2, y + 1, w + 4, 2, Tone.cream);
    a.rect(x + w - 2, y + 2, 4, 1, Tone.stone4);
    if (pot) a.rect(x + (w - 5) ~/ 2, y, 5, 1, Tone.cream);
  }
}

// ── Pencere ──

/// Doğramanın sol üstü ([x], [y]). [lit]: içeride lamba yanıyor.
void window(Art a, int x, int y,
    {int w = 11,
    int h = 14,
    required bool lit,
    required S s,
    bool shutters = true,
    bool lintel = true,
    bool sill = true}) {
  if (lintel) {
    a.rect(x - 1, y - 2, w + 2, 2, Tone.wood2);
    a.rect(x - 1, y - 2, w + 1, 1, Tone.wood3);
    if (s == S.winter) snowCap(a, x - 1, y - 3, w + 2, thick: false);
  }
  a.rect(x, y, w, h, Tone.wood3);
  a.rect(x + w - 1, y, 1, h, Tone.wood1);
  a.rect(x + 1, y + 1, w - 2, h - 2, lit ? Tone.glow0 : Tone.water0);
  if (lit) {
    a.rect(x + 1, y + 1, w ~/ 2 - 1, h ~/ 3, Tone.glow1);
    a.rect(x + 1, y + 1 + h ~/ 3, w ~/ 2 - 3, 2, Tone.glow1);
  } else {
    a.line(x + 2, y + h ~/ 2 - 2, x + 4, y + 2, Tone.water1);
    a.line(x + 3, y + h ~/ 2 - 2, x + 4, y + 3, Tone.water1);
    a.line(x + w - 4, y + h - 3, x + w - 3, y + h - 4, Tone.water1);
  }
  final mid = x + w ~/ 2;
  a.rect(mid, y + 1, 1, h - 2, lit ? Tone.wood2 : Tone.wood3);
  a.rect(x + 1, y + h ~/ 2 - 1, w - 2, 1, lit ? Tone.wood2 : Tone.wood3);
  if (shutters) {
    shutter(a, x - 4, y, h);
    shutter(a, x + w, y, h);
  }
  if (sill) {
    a.rect(x - 1, y + h, w + 2, 1, Tone.stone3);
    a.rect(x, y + h + 1, w + 1, 1, Tone.plaster0);
    if (s == S.winter) snowCap(a, x - 1, y + h - 1, w + 2, thick: false);
  }
}

/// Yeşil kepenk (4 piksel), duvara yaslı açık.
void shutter(Art a, int x, int y, int h) {
  a.rect(x, y, 4, h, Tone.leaf3);
  a.rect(x + 3, y, 1, h, Tone.leaf2);
  for (var sy = y + 3; sy < y + h - 2; sy += 3) {
    a.rect(x + 1, sy, 2, 1, Tone.leaf2);
  }
  a.rect(x, y + h - 1, 4, 1, Tone.leaf2);
  a.rect(x + 1, y + h, 4, 1, Tone.plaster1);
}

/// Dantel perde: penceresinin alt yarısını kapatır.
void lace(Art a, int x, int y, int w, int h) {
  final from = y + h ~/ 2 - 1;
  for (var i = 1; i < w - 1; i++) {
    final fold = i % 4 == 2;
    a.dot(x + i, y + 1, Tone.plaster3);
    if (i % 3 == 1) a.dot(x + i, y + 2, Tone.plaster3);
    for (var yy = from + 1; yy < y + h - 1; yy++) {
      if (yy == y + h - 2 && i.isOdd) continue;
      a.dot(x + i, yy, fold ? Tone.plaster1 : Tone.plaster3);
    }
  }
  a.rect(x + 1, from, w - 2, 1, Tone.wood3);
}

/// Camın önünde oturan kedinin gölgesi.
void windowCat(Art a, int x, int y) {
  a.sprite(x, y, const [
    'w w',
    'www',
    ' w',
    'www',
    'www',
    'wwww',
  ], const {
    'w': Tone.wood1
  });
}

/// Pencere altı çiçek kasası; ([x], [y]) çiçeklerin sol üstü, eni [w].
void flowerBox(Art a, int x, int y, int w, S s) {
  final key = switch (s) {
    S.spring => const {
        'r': Tone.bloom2,
        'o': Tone.cream,
        'p': Tone.gold1,
        'g': Tone.leaf3,
        'G': Tone.leaf2
      },
    S.summer => const {
        'r': Tone.roof3,
        'o': Tone.bloom2,
        'p': Tone.roof3,
        'g': Tone.leaf3,
        'G': Tone.leaf2
      },
    S.autumn => const {
        'r': Tone.gold0,
        'o': Tone.gold1,
        'p': Tone.roof3,
        'g': Tone.roof2,
        'G': Tone.leaf2
      },
    S.winter => const {
        'r': Tone.cream,
        'o': Tone.cream,
        'p': Tone.stone4,
        'g': Tone.wood3,
        'G': Tone.wood2
      },
  };
  final rows = switch (s) {
    S.spring => const [
        ' rr  oo  pp  ',
        'rrgoorgpprgoo',
        'gGrrGgooGrrGg',
      ],
    S.winter => const [
        '  g     g    ',
        ' oooo g  oooo',
        'oooopoooooopo',
      ],
    _ => const [
        '  r     o  p ',
        'grrg gg oo pp',
        'GgGgGggGgGgGG',
      ],
  };
  for (final (dy, row) in rows.indexed) {
    for (var i = 0; i < w; i++) {
      final c = row[i % row.length];
      if (c != ' ') a.dot(x + i, y + dy, key[c]!);
    }
  }
  a.rect(x, y + 3, w, 2, Tone.wood2);
  a.rect(x, y + 3, w, 1, Tone.wood3);
  a.dot(x + w - 1, y + 4, Tone.wood1);
}

// ── Kapı ──

/// 13 × 24 tahta kapı; ([l], [t]) kapının sol üstü. [old]: yamalı, sade.
void door(Art a, int l, int t, {bool old = false}) {
  // Söve: taş; eski evde çıplak ahşap.
  a.rect(l - 1, t - 1, 15, 25, old ? Tone.wood1 : Tone.plaster0);
  a.rect(l - 1, t - 1, 1, 25, old ? Tone.wood3 : Tone.plaster1);
  a.rect(l - 1, t - 1, 14, 1, old ? Tone.wood2 : Tone.plaster1);
  a.rect(l, t, Size2.doorW, Size2.doorH, Tone.wood2);
  a.rect(l + 12, t, 1, 24, Tone.wood1);
  for (final x in [l, l + 4, l + 8]) {
    a.rect(x, t, 2, 24, Tone.wood3);
    a.rect(x + 3, t, 1, 24, Tone.wood1);
  }
  // İçeriden ışık alan küçük pencere.
  a.sprite(l + 3, t + 4, const [
    ' kkkkk ',
    'kppkggk',
    'kpgkggk',
    'kggkggk',
    'kkkkkkk',
  ], const {
    'k': Tone.wood1,
    'g': Tone.glow0,
    'p': Tone.glow1
  });
  // Demir menteşeler ve pirinç tokmak.
  for (final y in [t + 11, t + 20]) {
    a.rect(l, y, 5, 1, Tone.wood1);
    a.rect(l, y - 1, 1, 3, Tone.wood1);
  }
  a.rect(l + 9, t + 13, 2, 2, old ? Tone.stone3 : Tone.gold1);
  a.rect(l + 9, t + 15, 2, 1, Tone.wood1);
  if (!old) return;
  // Sonradan çakılmış yama ve aralanmış tahta dibi.
  a.rect(l + 4, t + 15, 5, 5, Tone.wood4);
  a.rect(l + 4, t + 19, 5, 1, Tone.wood1);
  a.dot(l + 5, t + 16, Tone.wood1);
  a.dot(l + 7, t + 18, Tone.wood1);
  a.rect(l + 8, t + 22, 2, 2, Tone.wood0);
}

/// Kapı önündeki taş basamak (iki satır).
void step(Art a, int x, int y, int w, S s) {
  a.rect(x, y, w, 1, Tone.stone3);
  a.rect(x, y + 1, w, 1, Tone.stone2);
  a.rect(x + w - 3, y + 1, 3, 1, Tone.stone1);
  if (s == S.winter) {
    a.rect(x, y, 4, 1, Tone.cream);
    a.rect(x + w - 5, y, 5, 1, Tone.cream);
  }
}

/// Ahşap padavralı sundurma: [y] üst satır, saçağı [y] + 6'da.
void awning(Art a, int x0, int x1, int y, S s, {bool braces = true}) {
  // Aşağı düşen gölgesi.
  for (var yy = y + 7; yy <= y + 9; yy++) {
    for (var x = x0 + 3; x < x1 - 3; x++) {
      final t = a.at(x, yy);
      if (t == Tone.none) continue;
      final d = t.darker();
      a.dot(x, yy, d == Tone.wood0 ? Tone.roof0 : d);
    }
  }
  for (var i = 0; i <= 5; i++) {
    final l = x0 + 4 - (i * 4 / 5).round(), r = x1 - 4 + (i * 4 / 5).round();
    a.rect(l, y + i, r - l, 1, Tone.wood2);
    a.dot(l, y + i, Tone.wood3);
    a.dot(r - 1, y + i, Tone.wood1);
  }
  a.rect(x0 + 4, y, x1 - x0 - 8, 1, Tone.wood1);
  for (var x = x0 + 6; x < x1 - 5; x += 5) {
    a.rect(x, y + 1, 1, 2, Tone.wood1);
    a.rect(x + 1, y + 1, 2, 1, Tone.wood3);
  }
  for (var x = x0 + 3; x < x1 - 4; x += 5) {
    a.rect(x, y + 3, 1, 2, Tone.wood1);
    a.rect(x + 1, y + 3, 2, 1, Tone.wood3);
  }
  a.rect(x0, y + 5, x1 - x0, 1, Tone.wood3);
  a.rect(x0, y + 5, (x1 - x0) ~/ 3, 1, Tone.plaster1);
  a.rect(x0, y + 6, x1 - x0, 1, Tone.wood1);
  a.rect(x0 + 1, y + 7, x1 - x0 - 2, 1, Tone.roof0);
  if (braces) {
    a.rect(x0 + 2, y + 8, 1, 4, Tone.wood2);
    a.line(x0 + 3, y + 10, x0 + 5, y + 8, Tone.wood1);
    a.rect(x1 - 3, y + 8, 1, 4, Tone.wood1);
    a.line(x1 - 4, y + 10, x1 - 6, y + 8, Tone.wood1);
  }
  if (s == S.winter) {
    for (var x = x0 + 3; x < x1 - 3; x++) {
      a.dot(x, y - 1, Tone.cream);
      a.dot(x, y, Tone.cream);
      final d = _lobe(x);
      a.dot(x, y + 1, d >= 0 ? Tone.cream : Tone.stone4);
      if (d > 0) a.dot(x, y + 2, Tone.stone4);
    }
    a.rect(x0, y + 4, x1 - x0, 1, Tone.cream);
    a.rect(x1 - (x1 - x0) ~/ 3, y + 4, (x1 - x0) ~/ 3, 1, Tone.stone4);
    icicle(a, x1 - 3, y + 6, 4);
  }
}

/// Kapı yanında demirden fener (5 × 8).
void lantern(Art a, int x, int y, S s, {bool hook = true}) {
  if (hook) a.rect(x + 2, y - 1, 3, 1, Tone.stone1);
  a.sprite(x, y, const [
    '  k  ',
    ' kkk ',
    'kkkkk',
    ' gpg ',
    ' ggg ',
    ' ggg ',
    ' kkk ',
  ], const {
    'k': Tone.stone1,
    'g': Tone.glow0,
    'p': Tone.glow1
  });
  if (s == S.winter) a.rect(x + 1, y + 1, 3, 1, Tone.cream);
}

// ── Bitki ve eşya ──

/// Duvara tırmanan sarmaşık: [path] yaprak kümelerinin yeri (alttan üste).
/// [roses]: yaz ve baharda gül açar.
void vine(Art a, List<(int, int)> path, S s, {bool roses = false}) {
  final (dark, light) = switch (s) {
    S.autumn => (Tone.roof2, Tone.roof3),
    S.winter => (Tone.wood1, Tone.wood2),
    _ => (Tone.leaf2, Tone.leaf3),
  };
  final stem = s == S.winter ? Tone.wood1 : Tone.leaf1;
  for (var i = 1; i < path.length; i++) {
    final (x0, y0) = path[i - 1];
    final (x1, y1) = path[i];
    a.line(x0 + 2, y0 + 1, x1 + 2, y1 + 1, stem);
    a.line(x0 + 1, y0 + 1, x1 + 1, y1 + 1, stem);
  }
  final key = {'g': light, 'G': dark};
  const shapes = [
    [' gg ', 'ggGg', ' GGG', '  G'],
    ['gg', 'gGgg', 'GGG', ' G '],
    ['  gg', ' gGGg', 'ggGG', ' GG'],
  ];
  for (final (i, (x, y)) in path.indexed) {
    if (s == S.winter) {
      // Kurumuş dallar, üstlerinde ufak kar.
      a.line(x, y, x + 2, y + 2, Tone.wood2);
      a.line(x + 2, y + 2, x + 4, y + (i.isEven ? 0 : 1), Tone.wood2);
      if (i % 3 == 1) a.rect(x + 1, y, 3, 1, Tone.cream);
      continue;
    }
    a.sprite(x, y - 1, shapes[i % 3], key);
    if (s == S.autumn && i % 3 == 0) a.rect(x + 1, y, 2, 1, Tone.gold0);
    if (roses && i % 2 == 0) {
      if (s == S.autumn) {
        a.rect(x + 2, y, 2, 2, Tone.roof4);
      } else {
        a.rect(x + 1, y - 1, 3, 2, Tone.bloom2);
        a.rect(x + 2, y + 1, 2, 1, Tone.bloom1);
        a.dot(x + 1, y - 1, Tone.bloom3);
      }
    } else if (s == S.spring && i % 2 == 1) {
      a.rect(x + 1, y, 2, 2, Tone.bloom2);
    }
  }
}

/// Odun istifi: kabuk koyu, kesik yüz açık. ([x], [y]) sol alt köşe.
void woodpile(Art a, int x, int y, S s, {int base = 3}) {
  const log = [
    ' kk ',
    'kppk',
    'kpfk',
    ' kk ',
  ];
  const key = {'k': Tone.wood1, 'p': Tone.plaster1, 'f': Tone.wood3};
  for (var row = 0; row < base; row++) {
    final n = base - row;
    final left = x + row * 2;
    a.rect(left + 1, y - row * 3 - 2, n * 4 - 2, 2, Tone.wood1);
    for (var i = 0; i < n; i++) {
      a.sprite(left + i * 4, y - 3 - row * 3, log, key);
    }
  }
  if (s == S.winter) {
    final top = y - 3 - (base - 1) * 3;
    a.rect(x + (base - 1) * 2, top - 1, 4, 2, Tone.cream);
    for (var row = 0; row < base - 1; row++) {
      a.rect(x + row * 2, y - 4 - row * 3, 3, 1, Tone.cream);
      a.rect(x + base * 4 - row * 2 - 3, y - 4 - row * 3, 3, 1, Tone.cream);
    }
  }
}

/// Dibinden ot fışkırmış; kışın kuru.
void weeds(Art a, int x, int y, S s, [int kind = 0]) {
  final key = switch (s) {
    S.autumn => const {'g': Tone.gold0, 'G': Tone.wood3},
    S.winter => const {'g': Tone.wood3, 'G': Tone.wood2},
    _ => const {'g': Tone.leaf3, 'G': Tone.leaf2},
  };
  final rows = switch (kind) {
    0 => const [
        ' g    ',
        ' g  g ',
        'gG g g',
        'gGggGg',
        'GGgGGG',
      ],
    1 => const [
        '   g',
        'g  g',
        'gg gG',
        ' gGGG',
      ],
    _ => const [
        ' g g',
        'ggGg',
        'GGGG',
      ],
  };
  final top = y - rows.length + 1;
  a.sprite(x, top, rows, key);
  if (s == S.spring) a.rect(x + 1, top + 1, 2, 2, Tone.cream);
}

/// Sonbaharda dibe düşmüş yaprak kümesi; kışın küçük kar birikintisi.
void litter(Art a, int x, int y, S s) {
  if (s == S.autumn) {
    a.sprite(x, y - 1, const [
      ' oo   r',
      'oorr rr',
    ], const {
      'o': Tone.gold0,
      'r': Tone.roof3
    });
  }
  if (s == S.winter) {
    a.sprite(x - 1, y - 2, const [
      '   cccc',
      ' ccccccs',
      'cccccssss',
    ], const {
      'c': Tone.cream,
      's': Tone.stone4
    });
  }
}

/// Duvar dibine yığılmış kar.
void drift(Art a, int x0, int x1, int y, S s) {
  if (s != S.winter) return;
  for (var x = x0; x < x1; x++) {
    final d = 1 + (_lobe(x) + 2) ~/ 2;
    for (var i = 0; i < d; i++) {
      a.dot(x, y - i, i == 0 ? Tone.stone4 : Tone.cream);
    }
  }
}
