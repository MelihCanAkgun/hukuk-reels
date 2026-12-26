// Yem değirmeni: tahta ambar gövde, çatıdan taşan huni, taş çark ve çuvallar.
// 1 dört direk ve el değirmeni, 2 tahta sandık, 3 ambar ve büyük çark,
// 4 ikinci huni çemberli, 5 taş katlı, kiremitli usta değirmeni.

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'homes_parts.dart' show Roof, foundation;
import 'works_kit.dart';

const int _w = 40, _h = 44, _cx = 20;

/// Huni: (ağız satırı, ağız yarım eni, boğaz satırı).
const _hopper = [
  (17, 8, 26),
  (13, 9, 23),
  (6, 10, 17),
  (4, 11, 16),
  (3, 11, 15),
];

/// Taş çark: (merkez x, y, yarıçap). Yön 0.
const kFeedWheel = [
  (19, 35, 4),
  (28, 36, 6),
  (31, 35, 7),
  (31, 35, 7),
  (31, 34, 8),
];

/// Yandan görünen çarkın (kenarından) merkezi.
const kFeedWheelSide = [(29, 35), (33, 36), (35, 35), (35, 35), (35, 34)];

/// Yemin döküldüğü oluk ağzı: yön 0, 1, 2.
const kFeedChute = [
  [(19, 27), (19, 27), (14, 29), (14, 29), (14, 29)],
  [(31, 30), (32, 29), (32, 28), (32, 28), (32, 28)],
  [(-1, -1), (-1, -1), (-1, -1), (-1, -1), (-1, -1)],
];

/// Huninin ağzındaki tane yığını (titrer): (x, y, yarım en).
(int, int, int) feedGrain(int level) {
  final (top, half, _) = _hopper[level.clamp(1, 5) - 1];
  return (_cx, top, half);
}

Piece feedMillPiece(int dir, int level, GardenSeason s) {
  final a = Art(_w, _h);
  final lv = level.clamp(1, 5);
  final winter = winterIn(s);
  // Arkadan bakınca çark gövdenin ardında, solda yarım görünür.
  if (dir == 2 && lv >= 2) _wheel(a, 8, kFeedWheel[lv - 1].$2, 6, lv);
  _house(a, lv, dir, s);
  _funnel(a, lv, s);
  switch (dir) {
    case 1:
      _sideParts(a, lv, s);
    case 2:
      sack(a, 28, _h - 1, winter: winter);
      if (lv >= 3) sack(a, 20, _h - 1, winter: winter);
    default:
      _frontParts(a, lv, s);
  }
  if (winter) {
    snowPile(a, 0, _h - 1, 7);
    snowPile(a, 33, _h - 1, 7);
  } else if (lv < 4) {
    tufts(a, 3, _h - 1, s);
    tufts(a, 33, _h - 1, s);
  }
  return Piece(a, ax: _cx, ay: _h - 1, tall: tallOf(a));
}

/// Gövde ve çatı.
void _house(Art a, int lv, int dir, GardenSeason s) {
  final winter = winterIn(s);
  final side = dir == 1;
  switch (lv) {
    case 1:
      // Açık iskele: dört direk, çapraz, tahta zemin.
      post(a, 9, 24, _h - 24);
      post(a, 29, 24, _h - 24, dark: true);
      a
        ..line(11, 41, 18, 28, Tone.wood1)
        ..line(28, 41, 22, 28, Tone.wood1);
      beam(a, 7, 26, 27);
      a.rect(7, 42, 27, 1, Tone.wood2);
      if (winter) a.rect(7, 25, 6, 1, Tone.cream);
    case 2:
      final (x0, x1) = side ? (11, 30) : (9, 31);
      boards(a, x0, 27, x1 - x0, _h - 27, old: true);
      a
        ..rect(x0, 27, x1 - x0, 1, Tone.wood1)
        ..rect(x0 - 1, 24, x1 - x0 + 2, 2, Tone.wood3)
        ..rect(x0 - 1, 26, x1 - x0 + 2, 1, Tone.wood1);
      if (winter) {
        a.rect(x0 - 1, 23, 7, 1, Tone.cream);
        a.rect(x1 - 8, 23, 9, 1, Tone.cream);
      }
    case 3:
    case 4:
      final (x0, x1) = side ? (9, 31) : (6, 31);
      boards(a, x0, 24, x1 - x0, _h - 24);
      // Çapraz payandalı kuşak.
      a
        ..rect(x0, 30, x1 - x0, 1, Tone.wood1)
        ..line(x0 + 1, 29, x0 + 6, 25, Tone.wood2)
        ..line(x1 - 3, 29, x1 - 8, 25, Tone.wood2);
      _shingles(a, x0 - 3, x1 + 3, 17, s);
    default:
      final (x0, x1) = side ? (8, 32) : (6, 32);
      boards(a, x0, 23, x1 - x0, 11);
      foundation(a, x0, x1, 34, _h - 34, seed: 2);
      a
        ..rect(x0, 33, x1 - x0, 1, Tone.stone4)
        ..rect(x0, 23, x1 - x0, 1, Tone.wood1);
      final roof = Roof(14, 25, x0 + 4, x1 - 4, x0 - 3, x1 + 3, seed: 5);
      roof.paint(a, rafters: false);
      if (winter) roof.snow(a, cover: .65);
  }
}

/// Tahta padavralı alçak çatı ([top] + 7 satır).
void _shingles(Art a, int x0, int x1, int top, GardenSeason s) {
  for (var i = 0; i < 7; i++) {
    final inset = (6 - i) * 2 ~/ 3;
    a.rect(x0 + inset, top + i, x1 - x0 - inset * 2, 1,
        i % 3 == 2 ? Tone.wood1 : Tone.wood2);
    if (i % 3 == 0) {
      a.rect(x0 + inset, top + i, x1 - x0 - inset * 2, 1, Tone.wood3);
    }
    for (var x = x0 + inset + 2 + (i ~/ 3) * 2; x < x1 - inset - 2; x += 5) {
      a.dot(x, top + i, Tone.wood1);
    }
  }
  a
    ..rect(x0, top + 7, x1 - x0, 1, Tone.wood1)
    ..rect(x0 + 1, top + 8, x1 - x0 - 2, 1, Tone.wood0);
  if (winterIn(s)) {
    // Tek parça kar örtüsü; alt kenarı yer yer sarkar.
    a
      ..rect(x0 + 6, top - 1, x1 - x0 - 12, 1, Tone.cream)
      ..rect(x0 + 4, top, x1 - x0 - 8, 1, Tone.cream)
      ..rect(x0 + 3, top + 1, x1 - x0 - 6, 1, Tone.cream)
      ..rect(x0 + 2, top + 2, x1 - x0 - 4, 1, Tone.stone4);
    for (var x = x0 + 4; x < x1 - 6; x += 9) {
      a
        ..rect(x, top + 2, 4, 1, Tone.cream)
        ..rect(x, top + 3, 4, 1, Tone.stone4);
    }
  }
}

/// Huni: yukarı açılan tahta tekne, ağzında tane yığını.
void _funnel(Art a, int lv, GardenSeason s) {
  final (top, half, neck) = _hopper[lv - 1];
  for (var y = top + 2; y <= neck; y++) {
    final k = (y - top - 2) / (neck - top - 2);
    final h = (half - (half - 3) * k).round();
    for (var dx = -h; dx < h; dx++) {
      a.dot(
          _cx + dx,
          y,
          dx < -h + 2
              ? Tone.wood4
              : dx >= h - 3
                  ? Tone.wood2
                  : Tone.wood3);
      // Tahta derzleri huniyle birlikte daralır.
      if (h > 4 && (dx == -h ~/ 2 || dx == h ~/ 3)) {
        a.dot(_cx + dx, y, Tone.wood1);
      }
    }
  }
  // Boğaz ve demir çemberler.
  a.rect(_cx - 3, neck + 1, 6, 2, Tone.wood1);
  if (lv >= 4) {
    for (final y in [top + 4, neck - 2]) {
      for (var x = 0; x < a.w; x++) {
        if (a.at(x, y) != Tone.none && (x - _cx).abs() <= half) {
          a.dot(x, y, x < _cx ? Tone.stone3 : Tone.stone1);
        }
      }
    }
  }
  // Ağız kenarı ve tane.
  a
    ..rect(_cx - half - 1, top + 1, half * 2 + 2, 1, Tone.wood4)
    ..rect(_cx - half - 1, top + 2, half * 2 + 2, 1, Tone.wood1)
    ..rect(_cx - half + 1, top, half * 2 - 2, 1, Tone.gold1)
    ..rect(_cx - half + 3, top - 1, half * 2 - 6, 1, Tone.gold1)
    ..rect(_cx - half + 4, top - 2, half - 2, 1, Tone.gold2)
    ..rect(_cx + 2, top, half - 4, 1, Tone.gold0);
  if (winterIn(s)) {
    a
      ..rect(_cx - half + 1, top, half * 2 - 2, 1, Tone.cream)
      ..rect(_cx - half + 3, top - 1, half * 2 - 6, 1, Tone.cream)
      ..rect(_cx - half + 4, top - 2, half - 2, 1, Tone.cream)
      ..rect(_cx + 3, top, half - 4, 1, Tone.stone4)
      ..rect(_cx - half - 1, top + 1, 4, 1, Tone.cream);
  }
}

/// Taş çark: ortasında demir göbek, dişleri açılmış yüz.
void _wheel(Art a, int cx, int cy, int r, int lv) {
  for (var y = cy - r; y <= cy + r; y++) {
    for (var x = cx - r; x <= cx + r; x++) {
      final dx = (x - cx).toDouble(), dy = (y - cy).toDouble();
      final q = dx * dx + dy * dy;
      if (q > r * r + r * .6) continue;
      final rim = q > (r - 1.3) * (r - 1.3);
      final t = rim
          ? (dx + dy < -r * .4
              ? Tone.stone4
              : dx + dy > r * .5
                  ? Tone.stone1
                  : Tone.stone2)
          : (dx + dy < 0 ? Tone.stone3 : Tone.stone2);
      a.dot(x, y, t);
    }
  }
  // Oluklar ve göbek.
  for (var i = 2; i < r - 1; i++) {
    a
      ..dot(cx - i, cy, Tone.stone1)
      ..dot(cx + i, cy, Tone.stone1)
      ..dot(cx, cy - i, Tone.stone1)
      ..dot(cx, cy + i, Tone.stone1);
  }
  a
    ..rect(cx - 1, cy - 1, 3, 3, lv >= 4 ? Tone.wood3 : Tone.wood2)
    ..dot(cx, cy, Tone.wood0);
}

/// Oluk: huniden aşağı inen eğik tahta.
void _spout(Art a, int x0, int y0, int x1, int y1) {
  a
    ..line(x0, y0, x1, y1, Tone.wood3)
    ..line(x0, y0 + 1, x1, y1 + 1, Tone.wood1);
  a.rect(x1 - 1, y1 + 1, 3, 2, Tone.wood2);
}

void _frontParts(Art a, int lv, GardenSeason s) {
  final winter = winterIn(s);
  final (wx, wy, r) = kFeedWheel[lv - 1];
  final (sx, sy) = kFeedChute[0][lv - 1];
  if (lv >= 3) {
    // Ambarın karanlık gözü: çuval ve oluk içinde durur. 5'te dar, taş kat
    // iki yanında görünür.
    final (x0, w) = lv >= 5 ? (12, 9) : (9, 13);
    a
      ..rect(x0, 31, w, _h - 31, Tone.wood0)
      ..rect(x0 - 1, 30, w + 2, 1, lv >= 5 ? Tone.stone4 : Tone.wood4)
      ..rect(x0 - 1, 31, 1, _h - 31, lv >= 5 ? Tone.stone3 : Tone.wood1)
      ..rect(x0 + w, 31, 1, _h - 31, lv >= 5 ? Tone.stone1 : Tone.wood1);
  }
  if (lv == 1) {
    // El değirmeni: iki taş üst üste, kulplu.
    _wheel(a, wx, wy, r, lv);
    a
      ..rect(wx - 5, wy + 4, 11, 3, Tone.stone2)
      ..rect(wx - 5, wy + 4, 11, 1, Tone.stone3)
      ..rect(wx + 5, wy + 6, 1, 1, Tone.stone1)
      ..rect(wx + 4, wy - 6, 2, 4, Tone.wood3)
      ..rect(wx - 6, wy + 7, 13, 2, Tone.wood1);
    sack(a, 27, _h - 1, winter: winter);
    return;
  }
  _spout(a, _cx - 2, _hopper[lv - 1].$3 + 2, sx, sy);
  sack(a, sx - 4, _h - 1, open: true, winter: winter);
  if (lv >= 4) {
    sack(a, 1, _h - 1, winter: winter);
    _hoist(a, s);
  }
  // Kasnaklı ahşap dişli, taşın arkasında.
  if (lv >= 5) _gear(a, 33, 24);
  _wheel(a, wx, wy, r, lv);
}

/// Çatıdan uzanan makara kolu ve yukarı çekilen çuval.
void _hoist(Art a, GardenSeason s) {
  a
    ..rect(1, 17, 8, 1, Tone.wood4)
    ..rect(1, 18, 8, 1, Tone.wood1)
    ..rect(2, 19, 2, 1, Tone.stone1)
    ..rect(2, 20, 1, 2, Tone.wood3);
  // Alttaki çuvala değmesin: asılı olduğu aradaki boşluktan okunur.
  sack(a, 0, 31, winter: winterIn(s));
  if (winterIn(s)) a.rect(1, 16, 6, 1, Tone.cream);
}

void _gear(Art a, int cx, int cy) {
  a.sprite(cx - 3, cy - 3, const [
    '..h.h..',
    '.hHHHm.',
    'hHmdmHm',
    '.Hd.dm.',
    'hHmdmmm',
    '.mmmmm.',
    '..m.m..',
  ], const {
    'h': Tone.wood4,
    'H': Tone.wood3,
    'm': Tone.wood2,
    'd': Tone.wood1,
  });
}

/// Yandan: çark kenarından, oluk sağa, çuvallar önde.
void _sideParts(Art a, int lv, GardenSeason s) {
  final winter = winterIn(s);
  final (wx, wy) = kFeedWheelSide[lv - 1];
  final r = kFeedWheel[lv - 1].$3;
  final (sx, sy) = kFeedChute[1][lv - 1];
  _spout(a, _cx + 2, _hopper[lv - 1].$3 + 1, sx, sy);
  // Taş yandan: basık bir teker, önünde yüzünün ince şeridi.
  a
    ..ellipse(wx + 1.0, wy + .5, 3.6, r + .6, Tone.stone1)
    ..ellipse(wx + .2, wy + .5, 2.8, r + .2, Tone.stone3)
    ..ellipse(wx + .4, wy + .8, 1.6, r - 1.6, Tone.stone2)
    ..rect(wx - 1, wy - r, 3, 1, Tone.stone4)
    ..rect(wx - 1, wy - 1, 3, 3, Tone.wood2)
    ..rect(wx - 5, wy, 4, 2, Tone.wood1);
  if (lv >= 3) {
    a.rect(12, 33, 8, _h - 33, Tone.wood0);
    a.rect(11, 32, 10, 1, Tone.wood4);
  }
  sack(a, lv >= 3 ? 1 : 3, _h - 1, winter: winter);
  if (lv >= 4) {
    sack(a, 10, _h - 1, open: true, winter: winter);
    _hoist(a, s);
  }
}
