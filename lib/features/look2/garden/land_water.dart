// Gölet: koyu derinden açık kıyıya üç ton, kuzeyde görünen toprak yar ve
// gölgesi, birkaç yatay parıltı. Kışın buz. Su köyün verdiği elipsin dışına
// taşmaz: ördekler orada yüzer.

import 'dart:math' as math;

import '../kit.dart';
import 'land.dart';
import 'land_kit.dart';

void paintPond(Art a, LandView v) {
  final cx = v.side + v.village.pond.x + .0, cy = v.ground + v.village.pond.y;
  final rx = v.village.pondRx + .0, ry = v.village.pondRy + .0;
  if (rx <= 0 || ry <= 0) return;

  /// Merkezden uzaklık; kıyıda 1. Kıyı elipsten yalnız içeri sapar.
  double far(int x, int y) {
    final dx = (x + .5 - cx) / rx, dy = (y + .5 - cy) / ry;
    final d = math.sqrt(dx * dx + dy * dy);
    if (d == 0) return 0;
    final cut = noise(dx / d * 2.4 + 9, dy / d * 2.4 + 9, 121) * .15 +
        noise(dx / d * 6 + 9, dy / d * 6 + 9, 124) * .08;
    return d / (1 - cut);
  }

  bool wet(int x, int y) => far(x, y) <= 1;

  /// Kıyıdan [n] piksel dışarıya kadar mı?
  bool near(int x, int y, int n) =>
      wet(x - n, y) ||
      wet(x + n, y) ||
      wet(x, y - n) ||
      wet(x, y + n) ||
      wet(x - n + 1, y - n + 1) ||
      wet(x + n - 1, y - n + 1) ||
      wet(x - n + 1, y + n - 1) ||
      wet(x + n - 1, y + n - 1);

  for (var y = (cy - ry).floor() - 6; y <= cy + ry + 6; y++) {
    for (var x = (cx - rx).floor() - 6; x <= cx + rx + 6; x++) {
      if (wet(x, y)) {
        a.dot(x, y, _water(v, x, y, far, wet));
      } else if (y < cy && (wet(x, y + 4) || near(x, y, 2))) {
        // Kuzey kıyısı: yukarıdan bakınca yarın yüzü görünür.
        final Tone t;
        if (wet(x, y + 1)) {
          t = Tone.earth0;
        } else if (wet(x, y + 3)) {
          t = Tone.earth1;
        } else {
          t = v.winter ? Tone.grass4 : Tone.earth2;
        }
        a.dot(x, y, t);
      } else if (near(x, y, 1)) {
        a.dot(x, y, v.winter ? Tone.grass2 : Tone.earth1);
      } else if (near(x, y, 2)) {
        a.dot(x, y, v.winter ? Tone.grass4 : Tone.earth2);
      } else if (v.winter && near(x, y, 4)) {
        a.dot(x, y, Tone.grass4);
      }
    }
  }

  // Parıltı ve çatlaklar, yarıçapa oranlı yerlerde.
  void dash(double fx, double fy, int len, Tone t) {
    final x = (cx + fx * rx).round(), y = (cy + fy * ry).round();
    for (var i = 0; i < len; i++) {
      if (wet(x + i, y)) a.dot(x + i, y, t);
    }
  }

  if (v.winter) {
    for (final (fx, fy, pts) in const [
      (-.55, -.1, [(0, 0), (5, 1), (8, 3), (14, 3)]),
      (.1, .45, [(0, 0), (4, -2), (10, -2), (13, -5)]),
      (.3, -.45, [(0, 0), (3, 2), (8, 2)]),
    ]) {
      final x0 = (cx + fx * rx).round(), y0 = (cy + fy * ry).round();
      for (var i = 0; i + 1 < pts.length; i++) {
        final (ax, ay) = pts[i];
        final (bx, by) = pts[i + 1];
        a.line(x0 + ax, y0 + ay, x0 + bx, y0 + by, Tone.water2);
        a.line(x0 + ax, y0 + ay + 1, x0 + bx - 1, y0 + by + 1, Tone.cream);
      }
    }
    dash(-.7, -.35, 7, Tone.cream);
    dash(-.62, -.22, 4, Tone.cream);
    dash(.35, .15, 8, Tone.cream);
    dash(.42, .28, 4, Tone.cream);
  } else {
    dash(-.62, -.18, 8, Tone.water3);
    dash(-.45, -.05, 4, Tone.water3);
    dash(.18, .28, 10, Tone.water3);
    dash(.34, .4, 5, Tone.water3);
    dash(.3, -.3, 4, Tone.water3);
    dash(-.28, .62, 6, Tone.water3);
  }

  // Kıyıya oturmuş taşlar ve aralarından sarkan ot.
  const key = {'h': Tone.stone4, 's': Tone.stone3, 'e': Tone.stone1};
  for (final (deg, k) in const [
    (14, 1),
    (27, 4),
    (38, 0),
    (108, 3),
    (158, 0),
    (170, 2),
    (184, 0),
    (248, 1),
    (318, 0),
  ]) {
    final t = deg * math.pi / 180;
    final x = (cx + math.cos(t) * (rx + 1)).round();
    final y = (cy + math.sin(t) * (ry + 1)).round();
    final rows = kStones[k];
    a.sprite(x - rows.first.length ~/ 2, y - 2, rows, key);
    if (v.winter) a.rect(x - 2, y - 2, 3, 1, Tone.cream);
  }
  if (v.winter) return;
  for (var deg = 4; deg < 360; deg += 27) {
    final t = deg * math.pi / 180;
    // Kuzeyde yarın üstünde, güneyde suyun hemen kıyısında.
    final out = math.sin(t) < 0 ? 6 : 4;
    final x = (cx + math.cos(t) * (rx + 3)).round();
    final y = (cy + math.sin(t) * (ry + out)).round();
    if (roll(deg, 0, 122, 3) > 0) edgeGrass(a, x, y + 1, flip: deg.isOdd);
  }
  // Güney kıyısında suyun üstüne sarkan otlar.
  for (final deg in const [52, 74, 131, 144]) {
    final t = deg * math.pi / 180;
    edgeGrass(
        a, (cx + math.cos(t) * rx).round(), (cy + math.sin(t) * ry).round() + 1,
        flip: deg.isEven);
  }
}

Tone _water(LandView v, int x, int y, double Function(int, int) far,
    bool Function(int, int) wet) {
  // Derinlik halka halka değil: merkez sol üste kayık, sınırı yatay dişli.
  final rx = v.village.pondRx, ry = v.village.pondRy;
  final shift = (wave((y ~/ 2) * 5.3, 123) * 4).round();
  final d = far(x + shift + rx ~/ 6, y + 1 + ry ~/ 10) +
      (noise(x / 11, y / 5, 125) - .5) * .42;
  if (v.winter) {
    if (!wet(x, y - 1)) return Tone.water1;
    if (!wet(x, y - 3)) return Tone.water2;
    if (!wet(x - 2, y) || !wet(x + 2, y) || !wet(x, y + 2)) return Tone.cream;
    return d < .34 ? Tone.water2 : Tone.water3;
  }
  // Yarın suya düşen gölgesi.
  if (!wet(x, y - 2)) return Tone.water0;
  if (!wet(x, y - 4)) return Tone.water1;
  if (d < .4) return Tone.water0;
  return d < .78 ? Tone.water1 : Tone.water2;
}
