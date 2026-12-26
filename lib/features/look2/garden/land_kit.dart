// Zemin ressamının ortak araçları: yumuşak dalga, değer gürültüsü ve zemine
// küçük parça koyma.

import 'dart:math' as math;

import '../kit.dart';

/// Kenarları oynatan yumuşak dalga (-1..1); piksel gürültüsü üretmez.
double wave(num v, int seed) =>
    math.sin(v * .29 + seed * 1.7) * .6 + math.sin(v * .71 + seed * 4.1) * .4;

/// Yere bağlı yumuşak gürültü (0..1). Kenar oynaması yola değil yere bağlı
/// olunca kesişen yolların ek yeri görünmez.
double noise(double x, double y, int seed) {
  final x0 = x.floor(), y0 = y.floor();
  final fx = x - x0, fy = y - y0;
  final a = hash2(x0, y0, seed), b = hash2(x0 + 1, y0, seed);
  final c = hash2(x0, y0 + 1, seed), d = hash2(x0 + 1, y0 + 1, seed);
  final u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy);
  return (a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v;
}

/// Aynı yere hep aynı sayı: 0..[n]−1.
int roll(int x, int y, int seed, int n) =>
    math.min(n - 1, (hash2(x, y, seed) * n).floor());

bool isGrass(Tone t) =>
    t == Tone.grass2 || t == Tone.grass3 || t == Tone.grass4;

/// Kutunun tamamı çimen mi (yol, taş, su yok)?
bool grassBox(Art a, int x, int y, int w, int h) {
  if (x < 0 || y < 0 || x + w > a.w || y + h > a.h) return false;
  for (var yy = y; yy < y + h; yy++) {
    for (var xx = x; xx < x + w; xx++) {
      if (!isGrass(a.at(xx, yy))) return false;
    }
  }
  return true;
}

/// Yassı taş: üstü açık, altında ince gölge. Anahtarı çağıran seçer.
const kStones = [
  ['.hhs.', 'hssse', '.eee.'],
  ['.hhhs.', 'hsssse', '.eeee.'],
  ['.hhhhs.', 'hssssss', 'sssssse', '.eeeee.'],
  ['..hhhs..', '.hssssss', 'esssssse', '..eeee..'],
  ['..hhhhs..', '.hsssssss', 'essssssse', '..eeeee..'],
];

/// Toprağın kenarını ısıran küçük ot öbeği.
void edgeGrass(Art a, int x, int y, {bool flip = false}) => a.sprite(
    x - 3,
    y - 3,
    const [
      '..d....',
      '..d..d.',
      'd.ggdd.',
      'ddggggg',
      '.gggg..',
    ],
    const {'d': Tone.grass2, 'g': Tone.grass3},
    flip: flip);
