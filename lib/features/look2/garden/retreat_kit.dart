// Dinlenme yerlerinin ortak gereçleri: ahşap takımları, dikme, korkuluk, ip,
// sarmaşık ve kar. Işık sol üstten.

import '../../garden/garden_time.dart';
import '../kit.dart';

typedef S = GardenSeason;

/// Bir malzemenin dört basamağı.
typedef Mat = ({Tone hi, Tone mid, Tone low, Tone deep});

/// Güneşte ağarmış, eski tahta.
const Mat kWorn =
    (hi: Tone.earth3, mid: Tone.earth2, low: Tone.earth1, deep: Tone.earth0);

/// Bakımlı ahşap.
const Mat kWood =
    (hi: Tone.wood4, mid: Tone.wood3, low: Tone.wood2, deep: Tone.wood1);

/// Koyu, yağlanmış ahşap.
const Mat kDark =
    (hi: Tone.wood3, mid: Tone.wood2, low: Tone.wood1, deep: Tone.wood0);

/// Krem badanalı ahşap.
const Mat kPaint = (
  hi: Tone.plaster3,
  mid: Tone.plaster2,
  low: Tone.plaster1,
  deep: Tone.plaster0
);

/// Kesme taş.
const Mat kStone =
    (hi: Tone.stone4, mid: Tone.stone3, low: Tone.stone2, deep: Tone.stone1);

/// Koyu kayağan taşı (çatı).
const Mat kSlate =
    (hi: Tone.stone3, mid: Tone.stone2, low: Tone.stone1, deep: Tone.stone0);

/// Kiremit.
const Mat kTile =
    (hi: Tone.roof3, mid: Tone.roof2, low: Tone.roof1, deep: Tone.roof0);

/// Arkada kalan yüz: her tonu bir basamak koyu.
Mat dim(Mat m) => (
      hi: m.hi.darker(),
      mid: m.mid.darker(),
      low: m.low.darker(),
      deep: m.deep.darker()
    );

/// Dikme: ([x], [top]) sol üstü, [bottom] son satırı; sol açık, sağ koyu.
void post(Art a, int x, int top, int bottom, Mat m, [int w = 3]) {
  final h = bottom - top + 1;
  a.rect(x, top, w, h, m.mid);
  a.rect(x, top, 1, h, m.hi);
  a.rect(x + w - 1, top, 1, h, m.low);
  a.rect(x, bottom, w, 1, m.low);
}

/// Yatay kiriş: üst satırı açık, alt satırı gölgeli.
void beam(Art a, int x, int y, int w, Mat m, [int h = 3]) {
  a.rect(x, y, w, h, m.mid);
  a.rect(x, y, w, 1, m.hi);
  a.rect(x, y + h - 1, w, 1, m.low);
}

/// İki taban noktası arasında korkuluk. [h] boyu; [gap] atlanan dikme
/// sırası (kırık korkuluk); [lattice] çapraz örgü.
void rail(Art a, (int, int) from, (int, int) to, Mat m,
    {int h = 9, int step = 4, int? gap, bool lattice = false}) {
  final (x0, y0) = from;
  final (x1, y1) = to;
  if (x1 <= x0) return;
  int base(int x) => (y0 + (y1 - y0) * (x - x0) / (x1 - x0)).round();
  var i = 0;
  if (lattice) {
    for (var x = x0; x <= x1; x++) {
      final b = base(x);
      for (var y = b - h + 2; y < b - 1; y++) {
        final d = (x - x0 + (y - b)) % 6, e = (x - x0 - (y - b)) % 6;
        if (d == 0) a.dot(x, y, m.mid);
        if (e == 0) a.dot(x, y, m.low);
      }
    }
  } else {
    for (var x = x0 + 2; x <= x1 - 2; x += step, i++) {
      if (i == gap) continue;
      final b = base(x);
      a.rect(x, b - h + 2, 1, h - 3, m.mid);
      a.rect(x + 1, b - h + 2, 1, h - 3, m.low);
    }
  }
  for (var x = x0; x <= x1; x++) {
    final b = base(x);
    a.dot(x, b - h, m.hi);
    a.dot(x, b - h + 1, m.low);
    a.dot(x, b - 2, m.mid);
    a.dot(x, b - 1, m.deep);
  }
}

/// Küçük yaprak demeti (5×4), mevsime göre; kışın boştur. [k] biçim.
void leaves(Art a, int x, int y, S s, [int k = 0]) {
  if (s == S.winter) return;
  final (lit, mid, dark) = switch (s) {
    S.autumn => (Tone.gold1, Tone.gold0, Tone.roof2),
    _ => (Tone.leaf4, Tone.leaf3, Tone.leaf2),
  };
  a.sprite(
      x,
      y,
      const [
        ['.ll..', 'llmm.', 'lmmmd', '.mdd.'],
        ['..lm.', '.llmm', 'lmmdd', '.md..'],
        ['.llm.', 'lmmmd', '.mdd.', '..d..'],
      ][k % 3],
      {'l': lit, 'm': mid, 'd': dark});
}

/// Gül (3×3); kışın ve sonbaharda kuşburnu.
void rose(Art a, int x, int y, S s) {
  switch (s) {
    case S.winter:
      a.rect(x + 1, y + 1, 2, 2, Tone.roof2);
    case S.autumn:
      a.sprite(x, y, const ['.h.', 'hrr', '.r.'],
          const {'h': Tone.roof4, 'r': Tone.roof2});
    default:
      a.sprite(x, y, const ['.hh', 'hpp', '.p.'],
          const {'h': Tone.bloom3, 'p': Tone.bloom1});
  }
}

/// Tırmanan sarmaşık: [path] gövdenin noktaları; [bunches] yaprak
/// demetlerinin yeri. Kışın kuru dal ve üstünde kar.
void climber(Art a, List<(int, int)> path, List<(int, int)> bunches, S s,
    {bool roses = false}) {
  final stem = s == S.winter ? Tone.wood1 : Tone.leaf1;
  for (var i = 1; i < path.length; i++) {
    final (x0, y0) = path[i - 1];
    final (x1, y1) = path[i];
    a.line(x0, y0, x1, y1, stem);
  }
  for (final (i, (x, y)) in bunches.indexed) {
    if (s == S.winter) {
      a.line(x + 1, y + 2, x + 3, y + 1, Tone.wood1);
      if (i.isEven) a.rect(x + 1, y, 3, 1, Tone.cream);
      if (roses && i % 3 == 0) rose(a, x + 1, y + 1, s);
      continue;
    }
    leaves(a, x, y, s, i);
    if (roses && i.isEven) rose(a, x + 1, y, s);
  }
}

/// Yatık bir çizginin (a → b) üstüne kar: kalınlık düzensiz, alt satır
/// gölgeli.
void snowRun(Art a, int x0, int y0, int x1, int y1, {int seed = 0}) {
  const depth = '1222211122332221';
  for (var x = x0; x <= x1; x++) {
    final y = x1 == x0 ? y0 : (y0 + (y1 - y0) * (x - x0) / (x1 - x0)).round();
    var d = depth.codeUnitAt((x + seed * 5) % depth.length) - 48;
    if (x == x0 || x == x1) d = 1;
    a.dot(x, y, Tone.stone4);
    for (var k = 1; k < d; k++) {
      a.dot(x, y - k, Tone.cream);
    }
    if (d == 1) a.dot(x, y, Tone.cream);
  }
}

/// Asılı küçük fener: zincir, kapak, cam. ([x], [y]) zincirin tepesi.
void hangLantern(Art a, int x, int y, S s, {int chain = 3}) {
  a.rect(x + 1, y, 1, chain, Tone.stone0);
  a.sprite(x, y + chain, const ['kkk', 'gpg', 'ggg', '.k.'],
      const {'k': Tone.stone1, 'g': Tone.glow0, 'p': Tone.glow1});
  if (s == S.winter) a.rect(x, y + chain, 3, 1, Tone.cream);
}

/// Sonbaharda dibe düşmüş yapraklar; ilkbaharda birkaç çiçek; kışın kar.
void foot(Art a, int x, int y, S s, [int k = 0]) {
  switch (s) {
    case S.autumn:
      a.sprite(x, y - 1, k.isEven ? const ['aa.', '.bb'] : const ['.aa', 'bb.'],
          const {'a': Tone.gold1, 'b': Tone.gold0});
    case S.spring:
      a.sprite(x, y - 2, const ['.w.', 'wgw', '.s.'],
          const {'w': Tone.cream, 'g': Tone.gold1, 's': Tone.leaf3});
    case S.winter:
      a.sprite(x - 1, y - 1, const ['.ccc.', 'cccss'],
          const {'c': Tone.cream, 's': Tone.stone4});
    case S.summer:
      a.sprite(x, y - 1, const ['g.g', 'gGg'],
          const {'g': Tone.leaf3, 'G': Tone.leaf2});
  }
}
