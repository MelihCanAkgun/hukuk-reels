// Sürülmüş tarla: tek ton toprak, dalgalı yatay karıklar, sırtta kesik açık
// çizgi. Üstüne ekim yatakları geleceği için zıtlığı düşük tutulur. Kışın
// karıklar karla yarı dolar: sırt beyaz, dip toprak.

import 'dart:math' as math;

import '../../garden/garden_items.dart';
import '../kit.dart';
import 'land.dart';
import 'land_kit.dart';

/// Karık aralığı (piksel).
const _pitch = 6;

void paintFields(Art a, LandView v) {
  for (final (n, z) in v.village.zones.indexed) {
    if (z.style != GardenZoneStyle.field) continue;
    final left = z.rect.left + v.side, right = z.rect.right + v.side;
    final top = z.rect.top + v.ground, bottom = z.rect.bottom + v.ground;
    _field(a, v, n, left, top, right, bottom);
  }
}

void _field(
    Art a, LandView v, int n, int left, int top, int right, int bottom) {
  final rows = math.max(2, ((bottom - top) / _pitch).round());
  // Her sıranın iki ucu ayrı yerde biter; köşeler içeri çekilir.
  (int, int) ends(int i) {
    final corner = i == 0 || i == rows - 1
        ? 8
        : i == 1 || i == rows - 2
            ? 2
            : 0;
    return (
      left + corner + roll(n, i, 81, 13) - 6,
      right - corner - roll(n, i, 82, 13) + 6,
    );
  }

  int lineAt(int i, int x) =>
      top + i * _pitch + (wave(x * .16, n * 7 + i ~/ 2) * 1.1).round();

  // Toprak gövdesi: sıra sıra, uçları yuvarlak dil.
  for (var i = 0; i < rows; i++) {
    final (l, r) = ends(i);
    for (var x = l; x <= r; x++) {
      final edge = math.min(x - l, r - x);
      final trim = edge < 1 ? 2 : (edge < 3 ? 1 : 0);
      final y0 = lineAt(i, x) + trim;
      final y1 = lineAt(i + 1, x) - (i == rows - 1 ? trim : 0);
      a.rect(x, y0, 1, y1 - y0 + (i == rows - 1 ? 0 : 1), Tone.earth1);
    }
  }
  for (var i = 0; i < rows; i++) {
    final (l, r) = ends(i);
    // Karığın dibi: uçlarda incelir ve dilden önce biter.
    for (var x = l + 3; x <= r - 3; x++) {
      final edge = math.min(x - l, r - x);
      final y = lineAt(i, x) + 2;
      // Kışın dip kesik kesik görünür: beyazla zıtlık bağırmasın.
      if (v.winter && wave(x * .45, i + 60) < -.1) continue;
      a.dot(x, y, Tone.earth0);
      if (!v.winter && edge > 6 && wave(x * .9, i + 40) > -.45) {
        a.dot(x, y + 1, Tone.earth0);
      }
    }
    // Sırt: kesik kesik açık çizgi; kışın karık aralarını dolduran kar.
    if (v.winter) {
      _snow(a, i, l, r, lineAt);
    } else {
      var x = l + 4 + roll(n, i, 83, 11);
      for (var k = 0; x < r - 6; k++) {
        final end = math.min(r - 3, x + 4 + roll(i, k, 84, 6));
        for (var s = x; s < end; s++) {
          final y = lineAt(i, s) + 5;
          if (a.at(s, y) == Tone.earth1) a.dot(s, y, Tone.earth2);
        }
        x = end + 9 + roll(i, k, 85, 14);
      }
    }
    // Uçları ısıran ot.
    final y = lineAt(i, l) + 4;
    if (roll(n, i, 86, 5) < 3) edgeGrass(a, l + 1, y, flip: true);
    if (roll(n, i, 87, 5) < 3) edgeGrass(a, r, y);
  }
  // Üst ve alt kenar da cetvelle çizilmiş gibi durmasın.
  for (var x = left + 6; x < right - 6; x += 9 + roll(x, n, 88, 12)) {
    edgeGrass(a, x, top + 1, flip: x.isOdd);
    edgeGrass(a, x + 4, bottom + 1, flip: x.isEven);
  }
}

/// Sırtta kesintisiz yatan kar; yalnız tek tük yerde toprak görünür.
void _snow(Art a, int i, int l, int r, int Function(int, int) lineAt) {
  var x = l + 2 + roll(i, l, 89, 5);
  for (var k = 0; x < r - 4; k++) {
    final end = math.min(r - 1, x + 34 + roll(i, k, 90, 60));
    for (var s = x; s < end; s++) {
      final y = lineAt(i, s) + 5;
      final tip = math.min(s - x, end - 1 - s);
      if (tip >= 3) a.dot(s, y - 1, Tone.grass4);
      a.dot(s, y, tip >= 1 ? Tone.grass3 : Tone.grass2);
      if (tip >= 2) {
        a.dot(s, y + 1, wave(s * .7, i) > .35 ? Tone.grass3 : Tone.grass2);
      }
    }
    x = end + 2 + roll(i, k, 91, 5);
  }
}
