// Reçel ocağı: bakır kazan, ocak, sundurma, kavanoz rafı ve meyve sepeti.
// 1 üç taş ve sacayağı, 2 taş halka, 3 tahta sundurmalı taş ocak, 4 tuğla
// bacalı, 5 kiremit sundurmalı usta ocağı.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'homes_parts.dart' show Roof, awning, chimney, foundation;
import 'works_kit.dart';

const int _w = 36, _h = 38, _cx = 18;

/// Reçelin yüzü (kabarcık ve buhar): (x, y, yarım en), yön 0, 1, 2.
const kJamTop = [
  [(18, 26, 6), (18, 25, 7), (18, 22, 8), (17, 22, 8), (18, 22, 9)],
  [(18, 26, 6), (18, 25, 7), (18, 22, 8), (19, 22, 8), (18, 22, 9)],
  [(18, 26, 6), (18, 25, 7), (18, 22, 8), (18, 22, 8), (18, 22, 9)],
];

/// Ocağın ateşi: (x, taban y), yön 0 ve 1 (arkada görünmez).
const kJamFire = [
  [(18, 36), (18, 36), (18, 36), (17, 36), (18, 36)],
  [(18, 36), (18, 36), (24, 36), (25, 36), (24, 36)],
];

Piece jamPotPiece(int dir, int level, GardenSeason s) {
  final a = Art(_w, _h);
  final lv = level.clamp(1, 5);
  final winter = winterIn(s);
  final (cx, cy, half) = kJamTop[dir.clamp(0, 2)][lv - 1];
  if (lv >= 3) _roof(a, lv, s);
  if (lv >= 4) _flue(a, lv, dir, s);
  if (lv >= 3 && dir != 2) _shelf(a, dir == 1 ? 4 : 28, lv, s);
  switch (lv) {
    case 1:
      _tripod(a, cx, cy, half, s);
    case 2:
      _ring(a, cx, cy + 6, s);
    default:
      _hearth(a, lv, dir, s);
  }
  _cauldron(a, cx, cy, half, s);
  if (lv == 1) _chain(a, cx, cy);
  if (lv >= 2 && dir != 2) _spoon(a, cx + half - 3, cy);
  _goods(a, lv, dir, s);
  if (winter) {
    snowPile(a, 0, _h - 1, 7);
    snowPile(a, 29, _h - 1, 7);
  } else if (lv < 3) {
    tufts(a, 3, _h - 1, s);
    tufts(a, 29, _h - 1, s);
  }
  return Piece(a, ax: _cx, ay: _h - 1, tall: tallOf(a));
}

/// Bakır kazan: ağız halkası, içinde reçel, altında yuvarlak karın.
void _cauldron(Art a, int cx, int y, int half, GardenSeason s) {
  final deep = half + 1;
  for (var dy = 0; dy <= deep; dy++) {
    final w = (half * math.sqrt(math.max(0, 1 - math.pow(dy / (deep + 1), 2))))
        .round();
    for (var dx = -w; dx <= w; dx++) {
      a.dot(
          cx + dx,
          y + dy,
          dy >= deep - 1
              ? Tone.wood2
              : dx < -w + 2
                  ? Tone.roof4
                  : dx < -w + 4 && dy < deep ~/ 2
                      ? Tone.gold1
                      : dx > w - 3
                          ? Tone.wood2
                          : Tone.gold0);
    }
  }
  // Ağız: ışıklı bakır dudak, içinde reçel.
  a
    ..rect(cx - half + 1, y - 2, half * 2 - 1, 1, Tone.gold1)
    ..rect(cx - half, y - 1, half * 2 + 1, 2, Tone.roof2)
    ..rect(cx - half - 1, y - 1, 2, 2, Tone.gold1)
    ..rect(cx + half, y - 1, 2, 2, Tone.gold0)
    ..rect(cx - half + 2, y - 1, half, 1, Tone.roof3)
    ..rect(cx - half - 1, y + 1, half * 2 + 3, 1, Tone.gold1)
    ..rect(cx + half - 1, y + 1, 3, 1, Tone.gold0)
    ..rect(cx - half - 2, y + 2, 2, 3, Tone.stone1)
    ..rect(cx + half + 1, y + 2, 2, 3, Tone.stone1);
}

/// Karıştırma kaşığı.
void _spoon(Art a, int x, int y) {
  a
    ..line(x, y - 1, x + 4, y - 7, Tone.wood4)
    ..line(x + 1, y - 1, x + 5, y - 7, Tone.wood2)
    ..rect(x + 4, y - 9, 2, 2, Tone.wood3);
}

/// 1: çatılmış üç sırık ve altında ateş taşları.
void _tripod(Art a, int cx, int cy, int half, GardenSeason s) {
  a
    ..line(cx - 12, _h - 1, cx - 1, cy - 14, Tone.wood2)
    ..line(cx - 11, _h - 1, cx, cy - 14, Tone.wood1)
    ..line(cx + 12, _h - 1, cx + 1, cy - 14, Tone.wood2)
    ..line(cx + 11, _h - 1, cx, cy - 14, Tone.wood1)
    ..rect(cx - 2, cy - 15, 5, 2, Tone.wood3)
    // Küller, odun ve köz.
    ..rect(cx - 6, _h - 2, 13, 2, Tone.wood0)
    ..line(cx - 5, _h - 1, cx + 3, _h - 3, Tone.wood2)
    ..line(cx + 5, _h - 1, cx - 3, _h - 3, Tone.wood3)
    ..rect(cx - 1, _h - 3, 3, 1, Tone.gold0)
    ..rect(cx - 3, _h - 2, 2, 1, Tone.roof2);
  for (final (x, w) in [(cx - 10, 4), (cx + 6, 5)]) {
    a
      ..rect(x, _h - 3, w, 3, Tone.stone2)
      ..rect(x, _h - 3, w, 1, Tone.stone3)
      ..rect(x + w - 1, _h - 2, 1, 2, Tone.stone1);
  }
}

void _chain(Art a, int cx, int cy) {
  a
    ..rect(cx, cy - 13, 1, 8, Tone.stone1)
    ..line(cx, cy - 7, cx - 5, cy - 2, Tone.stone1)
    ..line(cx, cy - 7, cx + 5, cy - 2, Tone.stone1);
}

/// 2: kazanın oturduğu taş halka.
void _ring(Art a, int cx, int top, GardenSeason s) {
  foundation(a, cx - 9, cx + 10, top, _h - top, seed: 3);
  a
    ..rect(cx - 3, _h - 4, 7, 4, Tone.wood0)
    ..rect(cx - 2, _h - 2, 3, 1, Tone.gold0)
    ..rect(cx + 1, _h - 2, 2, 1, Tone.roof2);
  if (winterIn(s)) {
    a
      ..rect(cx - 9, top, 3, 1, Tone.cream)
      ..rect(cx + 7, top, 3, 1, Tone.cream);
  }
}

/// 3+: örme ocak; 3 taş, 4 ve 5 tuğla.
void _hearth(Art a, int lv, int dir, GardenSeason s) {
  const top = 27;
  final (x0, x1) = (7, 29);
  if (lv == 3) {
    foundation(a, x0, x1, top, _h - top, seed: 1);
  } else {
    a.rect(x0, top, x1 - x0, _h - top, Tone.roof2);
    for (var y = top + 2; y < _h; y += 3) {
      a.rect(x0, y, x1 - x0, 1, Tone.roof1);
      for (var x = x0 + 2 + (y % 6 == 2 ? 3 : 0); x < x1 - 1; x += 7) {
        a.rect(x, y - 2, 1, 2, Tone.roof1);
      }
    }
    a
      ..rect(x0, top, 2, _h - top, Tone.roof3)
      ..rect(x1 - 2, top, 2, _h - top, Tone.roof1);
  }
  ledge(a, x0 - 1, top, x1 - x0 + 2, snow: winterIn(s));
  final (fx, _) = dir == 2 ? (-1, 0) : kJamFire[dir.clamp(0, 1)][lv - 1];
  if (dir == 0) {
    for (var y = _h - 7; y < _h; y++) {
      for (var x = x0; x < x1; x++) {
        if (inArch(x, y, fx + 0.0, _h, 4.5, 7)) a.dot(x, y, Tone.wood0);
      }
    }
    a
      ..rect(fx - 4, _h - 2, 8, 1, Tone.wood2)
      ..rect(fx - 2, _h - 3, 3, 1, Tone.gold0)
      ..rect(fx + 1, _h - 2, 2, 1, Tone.roof3);
  } else if (dir == 1) {
    // Ağız sağ yanda, kesitten görünür.
    a
      ..rect(x1 - 5, _h - 8, 5, 8, Tone.stone2)
      ..rect(x1 - 5, _h - 8, 5, 1, Tone.stone4)
      ..rect(x1 - 2, _h - 6, 2, 6, Tone.wood0)
      ..rect(x1 - 2, _h - 2, 2, 1, Tone.gold0);
  }
}

/// Sundurma: 3 ve 4 tahta, 5 kiremit.
void _roof(Art a, int lv, GardenSeason s) {
  final top = lv >= 5 ? 2 : (lv == 4 ? 5 : 7);
  post(a, 2, top + 6, _h - top - 6);
  post(a, 32, top + 6, _h - top - 6, dark: true);
  if (lv >= 5) {
    final roof = Roof(top, top + 10, 6, 30, 1, 35, seed: 2);
    roof.paint(a, rafters: false);
    if (winterIn(s)) roof.snow(a, cover: .7);
    a
      ..line(4, top + 13, 7, top + 10, Tone.wood2)
      ..line(31, top + 13, 28, top + 10, Tone.wood1);
    return;
  }
  awning(a, 1, 35, top, s, braces: false);
  a
    ..line(4, top + 10, 7, top + 7, Tone.wood2)
    ..line(31, top + 10, 28, top + 7, Tone.wood1);
}

/// Ocağın bacası (4 ve 5).
void _flue(Art a, int lv, int dir, GardenSeason s) {
  final x = dir == 1 ? 24 : 6;
  final top = lv >= 5 ? 0 : 2;
  chimney(a, x, top, 7, 25 - top - 2, s, pot: lv >= 5);
}

/// Dikmeye asılı kavanoz rafları.
void _shelf(Art a, int x, int lv, GardenSeason s) {
  final rows = lv >= 4 ? const [22, 29] : const [24];
  for (final (i, y) in rows.indexed) {
    a
      ..rect(x, y, 8, 1, Tone.wood4)
      ..rect(x, y + 1, 8, 1, Tone.wood1);
    jar(a, x, y - 1, body: i == 0 ? Tone.roof2 : Tone.gold0);
    jar(a, x + 4, y - 1, body: i == 0 ? Tone.bloom0 : Tone.roof2);
  }
}

/// Dipteki kavanozlar ve meyve sepeti.
void _goods(Art a, int lv, int dir, GardenSeason s) {
  final winter = winterIn(s);
  switch (lv) {
    case 1:
      // Ters sandık üstünde iki kavanoz.
      final x = dir == 1 ? 1 : 27;
      boards(a, x, _h - 5, 8, 5, old: true);
      a.rect(x, _h - 6, 8, 1, Tone.wood4);
      jar(a, x, _h - 7);
      jar(a, x + 4, _h - 7, body: Tone.gold0);
    case 2:
      final x = dir == 1 ? 1 : 28;
      a
        ..rect(x, _h - 7, 8, 1, Tone.wood4)
        ..rect(x, _h - 6, 8, 1, Tone.wood1)
        ..rect(x + 1, _h - 5, 1, 5, Tone.wood2)
        ..rect(x + 6, _h - 5, 1, 5, Tone.wood1);
      jar(a, x, _h - 8);
      jar(a, x + 4, _h - 8, body: Tone.bloom0);
      if (dir == 0) basket(a, 0, _h - 1, winter: winter);
    default:
      if (dir == 2) {
        // Arkada kütükler.
        logs(a, 1, _h - 1, 3, 2, winter: winter);
        if (lv >= 4) basket(a, 25, _h - 1, winter: winter);
        return;
      }
      basket(a, 0, _h - 1, winter: winter);
      if (dir == 0) {
        jar(a, 27, _h - 1);
        jar(a, 31, _h - 1, body: Tone.gold0);
        if (lv >= 5) jar(a, 29, _h - 6, body: Tone.bloom0);
      }
      if (lv >= 5 && dir == 1) basket(a, 8, _h - 1, winter: winter);
  }
}
