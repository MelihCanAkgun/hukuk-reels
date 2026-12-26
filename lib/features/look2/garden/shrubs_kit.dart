// Alçak bitkilerin ortak fırçaları: yaprak kümeleri, gölge kenarı, kar ve dal.

import 'dart:math' as math;

import '../kit.dart';

/// Yaprak rampası; kümelerdeki harfler bunun basamaklarıdır.
const kLeaves = [
  Tone.leaf0,
  Tone.leaf1,
  Tone.leaf2,
  Tone.leaf3,
  Tone.leaf4,
];
const _steps = {'K': 0, 'D': 1, 'M': 2, 'L': 3, 'H': 4};

/// Büyükten küçüğe yaprak kümeleri: sol üstü ışıklı, sağ altı koyu, kenarı
/// kırık.
const kClumpA = [
  '...HHL....',
  '.HHLLLLM..',
  '.HLLLLLMM.',
  'HLLLMLMMMD',
  'LLMMMMMMDD',
  '.MMDMMDDD.',
  '..DD.DD...',
];
const kClumpB = [
  '..HHL...',
  '.HLLLMM.',
  'HLLLMMMD',
  'LLMMMMDD',
  '.MDMMDD.',
  '..DD.D..',
];
const kClumpC = [
  '.HHL...',
  'HLLMMM.',
  'LLMMMDD',
  '.MMDDD.',
  '..D.D..',
];
const kClumpD = [
  '.HL..',
  'HLMM.',
  'LMMDD',
  '.DD..',
];

/// Bir küme: (harita, x, y, ton kaydırma).
typedef Clump = (List<String>, int, int, int);

void stampClump(Art a, int x, int y, List<String> rows, [int lift = 0]) {
  for (final (dy, row) in rows.indexed) {
    for (var dx = 0; dx < row.length; dx++) {
      final s = _steps[row[dx]];
      if (s == null) continue;
      a.dot(x + dx, y + dy, kLeaves[(s + lift).clamp(0, 4)]);
    }
  }
}

void stampClumps(Art a, List<Clump> clumps) {
  for (final (rows, x, y, lift) in clumps) {
    stampClump(a, x, y, rows, lift);
  }
}

/// Kümelerin yerini aynalar; her küme kendi ışığını korur.
List<Clump> flipClumps(List<Clump> c, int w) =>
    [for (final (rows, x, y, l) in c) (rows, w - x - rows.first.length, y, l)];

/// Yalnız gölge tarafındaki (sağ ve alt) kenarı kendi rampasının koyusuyla
/// ayırır.
void rimShade(Art a, [bool Function(Tone t)? test]) {
  final edge = <(int, int)>[];
  for (var y = 0; y < a.h; y++) {
    for (var x = 0; x < a.w; x++) {
      final t = a.at(x, y);
      if (t == Tone.none || (test != null && !test(t))) continue;
      if (a.at(x + 1, y) == Tone.none || a.at(x, y + 1) == Tone.none) {
        edge.add((x, y));
      }
    }
  }
  for (final (x, y) in edge) {
    a.dot(x, y, a.at(x, y).darker());
  }
}

/// Yumuşak kenarlı kar yığını: tepesi beyaz, sağ altı taş gölgesi.
/// ([cx], [bottom]) tabanın ortası; [half] yarı genişlik, [h] yükseklik.
void snowMound(Art a, double cx, int bottom, double half, int h) {
  for (var r = 0; r < h; r++) {
    final y = bottom - h + 1 + r;
    final k = (r + 1) / h;
    final reach = half * math.sqrt(1 - (1 - k) * (1 - k) * .86);
    final x0 = (cx - reach).round(), x1 = (cx + reach).round() - 1;
    for (var x = x0; x <= x1; x++) {
      final right = x > x1 - math.max(1, (reach * .5).round());
      var t = Tone.cream;
      if (right && r > 0) t = Tone.stone4;
      if (r == h - 1) t = right ? Tone.water3 : Tone.stone4;
      a.dot(x, y, t);
    }
  }
}

/// Bir yüzeyin üstüne oturan küçük kar takkesi ([w] piksel).
void snowCap(Art a, int x, int y, int w) {
  a.rect(x, y, w, 1, Tone.cream);
  if (w > 2) {
    a
      ..rect(x + 1, y - 1, w - 2, 1, Tone.cream)
      ..dot(x + w - 1, y, Tone.stone4);
  }
}

/// Dipten uca giden ince dal; ortasından hafifçe büküülür.
void bentLine(Art a, int x0, int y0, int x1, int y1, Tone t, [int bend = 0]) {
  final mx = (x0 + x1) ~/ 2 + bend, my = (y0 + y1) ~/ 2;
  a
    ..line(x0, y0, mx, my, t)
    ..line(mx, my, x1, y1, t);
}
