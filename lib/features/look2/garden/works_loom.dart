// Dokuma tezgâhı: çatkılı ahşap çerçeve, gerili çözgü, yarım kumaş ve yün
// yumakları. 1 sırıklardan çatma, 2 düz çerçeve, 3 şeritli kilim ve sepet,
// 4 tahta sundurmalı, 5 kiremit sundurmalı desenli halı tezgâhı.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'homes_parts.dart' show Roof, awning;
import 'works_kit.dart';

const int _w = 36, _h = 36, _cx = 18;

/// Mekiğin gezdiği aralık: (sol, sağ, satır), yön 0 ve 2.
const kLoomShuttle = [
  (10, 25, 24),
  (9, 27, 22),
  (8, 28, 20),
  (8, 28, 20),
  (8, 28, 20),
];

/// Yandan gücü (kalkıp inen çıta): (x, y).
const kLoomHeddle = [(19, 21), (19, 19), (19, 18), (19, 18), (19, 18)];

Piece loomPiece(int dir, int level, GardenSeason s) {
  final a = Art(_w, _h);
  final lv = level.clamp(1, 5);
  final winter = winterIn(s);
  switch (dir) {
    case 1:
      _side(a, lv, s);
    case 2:
      _front(a, lv, s, back: true);
    default:
      _front(a, lv, s);
  }
  if (winter) {
    snowPile(a, 0, _h - 1, 7);
    snowPile(a, 29, _h - 1, 7);
  } else if (lv < 3) {
    tufts(a, 1, _h - 1, s);
    tufts(a, 31, _h - 1, s);
  }
  return Piece(a, ax: _cx, ay: _h - 1, tall: tallOf(a));
}

/// Kumaşın [row] satırındaki (yukarıdan) rengi; [col] desen için.
Tone _weft(int lv, int row, int col) {
  switch (lv) {
    case 1:
      return const [Tone.plaster1, Tone.plaster0, Tone.earth2][row % 3];
    case 2:
      return row % 4 < 2
          ? Tone.plaster2
          : (row % 8 < 4 ? Tone.roof2 : Tone.water1);
    case 3:
    case 4:
      return const [
        Tone.roof2,
        Tone.roof2,
        Tone.cream,
        Tone.water1,
        Tone.water2,
        Tone.cream,
        Tone.gold0,
        Tone.gold1,
      ][row % 8];
    default:
      // Baklava desenli halı: kenar bordür, ortada sıra sıra göbek.
      if (row == 0 || row == 8) return Tone.gold1;
      final d = ((col % 8) - 4).abs() + ((row % 8) - 4).abs();
      return d < 2
          ? Tone.cream
          : d < 4
              ? Tone.roof2
              : Tone.water1;
  }
}

/// Gerili çözgü: [y0]–[y1] arası, iki pikselde bir iplik. Kışın iplik bir
/// ton koyudur: açığı karın önünde kaybolur.
void _warp(Art a, int x0, int x1, int y0, int y1, GardenSeason s,
    {bool sparse = false}) {
  final (lit, plain) = winterIn(s)
      ? (Tone.plaster1, Tone.plaster0)
      : (Tone.plaster3, Tone.plaster2);
  for (var x = x0; x <= x1; x++) {
    final i = x - x0;
    if (sparse ? i % 3 != 0 : i.isOdd) continue;
    a.rect(x, y0, 1, y1 - y0, i % 4 == 0 ? lit : plain);
  }
}

/// Yumak (4 × 4); ([x], [y]) sol üst.
void _ball(Art a, int x, int y, Tone light, Tone mid) {
  a
    ..rect(x + 1, y, 2, 1, light)
    ..rect(x, y + 1, 4, 2, mid)
    ..rect(x, y + 1, 2, 1, light)
    ..rect(x + 1, y + 3, 2, 1, mid.darker());
}

void _yarnBasket(Art a, int x, int lv, GardenSeason s) {
  _ball(a, x, _h - 8, Tone.bloom2, Tone.bloom1);
  _ball(a, x + 4, _h - 9, Tone.gold2, Tone.gold0);
  if (lv >= 3) _ball(a, x + 2, _h - 11, Tone.water3, Tone.water2);
  a
    ..rect(x - 1, _h - 5, 10, 1, Tone.wood4)
    ..rect(x, _h - 4, 8, 4, Tone.wood3)
    ..rect(x + 7, _h - 4, 1, 4, Tone.wood1);
  for (var i = x + 1; i < x + 8; i += 2) {
    a.rect(i, _h - 3, 1, 2, Tone.wood2);
  }
  if (winterIn(s)) a.rect(x, _h - 5, 4, 1, Tone.cream);
}

/// Çerçeve: iki dikme, üst kiriş, altta kumaş merdanesi.
void _frame(Art a, int lv, int x0, int x1, int top, GardenSeason s) {
  if (lv == 1) {
    // Eğik sırıklar, ipe bağlı üst dal.
    a
      ..line(x0 - 2, _h - 1, x0 + 1, top - 2, Tone.wood2)
      ..line(x0 - 1, _h - 1, x0 + 2, top - 2, Tone.wood1)
      ..line(x1 + 2, _h - 1, x1 - 1, top - 1, Tone.wood2)
      ..line(x1 + 3, _h - 1, x1, top - 1, Tone.wood1)
      ..line(x0 - 1, top, x1 + 1, top + 1, Tone.wood3)
      ..line(x0 - 1, top + 1, x1 + 1, top + 2, Tone.wood1)
      ..rect(x0 + 1, top - 1, 1, 4, Tone.plaster0)
      ..rect(x1 - 1, top, 1, 4, Tone.plaster0);
  } else {
    post(a, x0, top, _h - top);
    post(a, x1, top, _h - top, dark: true);
    beam(a, x0 - 2, top, x1 - x0 + 6);
    // Kiriş uçlarındaki ahşap çiviler.
    a
      ..rect(x0 - 2, top - 1, 2, 1, Tone.wood3)
      ..rect(x1 + 2, top - 1, 2, 1, Tone.wood3)
      ..rect(x0 - 1, _h - 2, 4, 2, Tone.wood1)
      ..rect(x1 - 1, _h - 2, 4, 2, Tone.wood1);
    if (lv >= 4) {
      a
        ..rect(x0, top + 5, 2, 1, Tone.gold0)
        ..rect(x1, top + 5, 2, 1, Tone.gold0);
    }
  }
  if (winterIn(s) && lv < 4) {
    a
      ..rect(x0 - 2, top - 1, (x1 - x0) ~/ 2 + 4, 1, Tone.cream)
      ..rect(
          x0 + (x1 - x0) * 2 ~/ 3, top - 1, (x1 - x0) ~/ 3 + 4, 1, Tone.cream)
      ..rect(x0, top - 2, 6, 1, Tone.cream);
  }
}

void _canopy(Art a, int lv, GardenSeason s) {
  if (lv >= 5) {
    post(a, 1, 8, _h - 8);
    post(a, 33, 8, _h - 8, dark: true);
    final roof = Roof(0, 9, 6, 30, 0, 36, seed: 6);
    roof.paint(a, rafters: false);
    if (winterIn(s)) roof.snow(a, cover: .7);
  } else {
    post(a, 2, 8, _h - 8);
    post(a, 32, 8, _h - 8, dark: true);
    awning(a, 1, 35, 2, s, braces: false);
  }
}

void _front(Art a, int lv, GardenSeason s, {bool back = false}) {
  final (x0, x1, top) = switch (lv) {
    1 => (8, 26, 15),
    2 => (7, 27, 12),
    3 => (6, 28, 9),
    4 => (6, 28, 11),
    _ => (6, 28, 11),
  };
  if (lv >= 4) _canopy(a, lv, s);
  final (sx0, sx1, row) = kLoomShuttle[lv - 1];
  final bottom = lv == 1 ? 31 : 30;
  _warp(a, sx0, sx1 - 1, top + 2, row, s, sparse: lv == 1);
  // Kumaş: mekiğin altında dokunmuş kısım.
  final end = lv == 1 ? row + 5 : bottom;
  for (var y = row + 1; y < end; y++) {
    for (var x = sx0; x < sx1; x++) {
      var t = _weft(lv, y - row - 1, x - sx0);
      if (back) t = t == Tone.cream ? Tone.plaster1 : t.darker();
      a.dot(x, y, t);
    }
  }
  if (lv == 1) _warp(a, sx0, sx1 - 1, end, bottom, s, sparse: true);
  // Tarak ve merdane.
  a
    ..rect(sx0 - 1, row, sx1 - sx0 + 2, 1, Tone.wood4)
    ..rect(x0, bottom, x1 - x0 + 2, 1, Tone.wood4)
    ..rect(x0, bottom + 1, x1 - x0 + 2, 2, Tone.wood2)
    ..rect(x0 - 1, bottom, 2, 3, Tone.wood1)
    ..rect(x1 + 1, bottom, 2, 3, Tone.wood1);
  _frame(a, lv, x0, x1, top, s);
  if (back) {
    // Arkadan: çapraz bağ ve sarılı çözgü topu.
    a
      ..line(x0 + 2, _h - 3, x1 - 1, bottom + 3, Tone.wood1)
      ..rect(sx0, top + 2, sx1 - sx0, 2, Tone.plaster1)
      ..rect(sx0, top + 3, sx1 - sx0, 1, Tone.plaster0);
    return;
  }
  if (lv >= 2) _yarnBasket(a, lv >= 5 ? 27 : 26, lv, s);
  if (lv == 1) _ball(a, 28, _h - 4, Tone.plaster2, Tone.plaster0);
  if (lv >= 3) {
    // Dikmeye asılı yün çileleri.
    for (final (i, (light, mid)) in [
      (Tone.roof3, Tone.roof2),
      if (lv >= 4) (Tone.water3, Tone.water2),
      if (lv >= 5) (Tone.gold2, Tone.gold1),
    ].indexed) {
      final y = top + 4 + i * 6;
      a
        ..rect(x0 - 3, y, 1, 1, Tone.wood1)
        ..rect(x0 - 4, y + 1, 3, 3, mid)
        ..rect(x0 - 4, y + 1, 1, 3, light)
        ..rect(x0 - 3, y + 4, 1, 1, mid);
    }
  }
}

/// Yandan: arkada uzun dikme, önde kısa; çözgü eğik iner.
void _side(Art a, int lv, GardenSeason s) {
  final top = switch (lv) { 1 => 15, 2 => 12, 3 => 9, _ => 11 };
  if (lv >= 4) _canopy(a, lv, s);
  const back = 9, front = 25, roll = 26;
  if (lv == 1) {
    a
      ..line(back - 2, _h - 1, back + 2, top - 2, Tone.wood2)
      ..line(back - 1, _h - 1, back + 3, top - 2, Tone.wood1)
      ..line(back + 7, _h - 1, back + 2, top + 4, Tone.wood1)
      ..line(front + 1, _h - 1, front, roll - 2, Tone.wood2);
  } else {
    post(a, back, top, _h - top);
    post(a, front, roll - 3, _h - roll + 3, dark: true);
    a
      ..rect(back - 1, top - 1, 5, 3, Tone.wood3)
      ..rect(back - 1, top + 1, 5, 1, Tone.wood1)
      // Ayak kirişi.
      ..rect(back + 2, _h - 4, front - back - 2, 1, Tone.wood3)
      ..rect(back + 2, _h - 3, front - back - 2, 1, Tone.wood1)
      ..line(back + 2, _h - 12, back + 8, _h - 4, Tone.wood1);
  }
  // Eğik çözgü ve öne yakın dokunmuş kumaş.
  final x0 = back + 3, y0 = top + 1;
  for (var x = x0; x <= front; x++) {
    final k = (x - x0) / (front - x0);
    final y = (y0 + (roll - 3 - y0) * k).round();
    if (k < .52) {
      final winter = winterIn(s);
      a
        ..dot(x, y, winter ? Tone.plaster1 : Tone.plaster3)
        ..dot(x, y + 1, winter ? Tone.plaster0 : Tone.plaster2)
        ..dot(x, y + 3, winter ? Tone.plaster0 : Tone.plaster1);
    } else {
      final t = _weft(lv, (x - x0) ~/ 2, x);
      a
        ..rect(x, y, 1, 3, t)
        ..dot(x, y + 3, t.darker());
    }
  }
  // Merdane ve sarkan kumaş ucu.
  a.ellipse(roll + .5, roll - 1.5, 2.6, 2.6, Tone.wood2);
  a
    ..rect(roll - 1, roll - 3, 2, 1, Tone.wood4)
    ..dot(roll, roll - 2, Tone.wood0);
  for (var y = roll + 1; y < _h - 3; y++) {
    a.rect(roll, y, 3, 1, _weft(lv, y - roll, 2).darker());
  }
  if (lv >= 2) _yarnBasket(a, 14, lv, s);
  if (winterIn(s) && lv < 4) {
    a
      ..rect(back - 1, top - 2, 5, 1, Tone.cream)
      ..rect(roll - 1, roll - 4, 4, 1, Tone.cream);
  }
}
