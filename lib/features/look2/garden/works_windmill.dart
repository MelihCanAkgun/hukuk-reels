// Yel değirmeni: yukarı doğru daralan gövde, külah, ahşap balkon. Kanatlar
// durağan resimde yoktur; works_anim.dart her karede [sailArt]'ı çizer.
// 1 yamalı tahta gövde ve saman külah, 2 badanalı ve padavralı, 3 sıvalı,
// balkonlu ve kiremitli, 4 iki pencereli, 5 taş katlı usta değirmeni.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'homes_parts.dart' show foundation;
import 'works_kit.dart';

const int _w = 46, _h = 62, _cx = 23;

/// Kanat göbeği (önden ve arkadan) ve kanat boyu, seviyeye göre.
const kMillHub = [
  (23, 26, 17),
  (23, 24, 18),
  (23, 21, 19),
  (23, 20, 19),
  (23, 20, 20),
];

/// Yandan bakınca göbek sağa taşar.
const kMillSideX = [35, 36, 36, 36, 36];

/// Gövde: (külahın altı, üstte yarım en, dipte yarım en, külahın tepesi).
const _tower = [
  (27, 7, 10, 14),
  (25, 7, 10, 11),
  (22, 8, 11, 6),
  (21, 8, 11, 4),
  (21, 8, 12, 3),
];

int _half(int lv, int y) {
  final (top, t, b, _) = _tower[lv - 1];
  return (t + (b - t) * ((y - top) / (_h - 1 - top))).round();
}

Piece windmillPiece(int dir, int level, GardenSeason s) {
  final a = Art(_w, _h);
  final lv = level.clamp(1, 5);
  final winter = winterIn(s);
  _walls(a, lv, s);
  _cap(a, lv, s);
  switch (dir) {
    case 1:
      _sideFace(a, lv, s);
    case 2:
      _window(a, _cx - 2, _tower[lv - 1].$1 + 6, s);
      if (lv >= 4) _window(a, _cx - 2, 46, s);
    default:
      _frontFace(a, lv, s);
  }
  if (lv >= 3) _balcony(a, lv, s);
  // Kanat göbeği: kanatlar buraya oturur.
  final (hx, hy, _) = kMillHub[lv - 1];
  if (dir == 0) {
    _hubBlock(a, hx, hy);
  } else if (dir == 1) {
    final x = kMillSideX[lv - 1];
    a
      ..rect(_cx + 3, hy - 1, x - _cx - 3, 1, Tone.wood3)
      ..rect(_cx + 3, hy, x - _cx - 3, 1, Tone.wood1);
    _hubBlock(a, x, hy);
  }
  if (lv >= 4 && dir != 1) _leanTo(a, dir == 2, s);
  if (lv >= 3 && dir != 1) {
    sack(a, dir == 2 ? 6 : 32, _h - 1, winter: winter);
    if (lv >= 5 && dir == 0) sack(a, 5, _h - 1, open: true, winter: winter);
  }
  if (winter) {
    snowPile(a, _cx - _tower[lv - 1].$3 - 4, _h - 1, 7);
    snowPile(a, _cx + _tower[lv - 1].$3 - 3, _h - 1, 8);
  } else {
    tufts(a, _cx - _tower[lv - 1].$3 - 3, _h - 1, s);
    if (lv < 3) tufts(a, _cx + _tower[lv - 1].$3 - 1, _h - 1, s);
  }
  return Piece(a, ax: _cx, ay: _h - 1, tall: tallOf(a));
}

void _walls(Art a, int lv, GardenSeason s) {
  final (top, _, base, _) = _tower[lv - 1];
  for (var y = top; y < _h; y++) {
    final half = _half(lv, y);
    for (var dx = -half; dx <= half; dx++) {
      final x = _cx + dx;
      // Yuvarlak gövde: solda ışık, sağda iki basamak gölge.
      final band = dx < -half + 3
          ? 0
          : dx > half - 2
              ? 3
              : dx > half - 6
                  ? 2
                  : 1;
      a.dot(
          x,
          y,
          switch (lv) {
            1 => const [Tone.wood4, Tone.wood3, Tone.wood2, Tone.wood1][band],
            5 when y > 40 => const [
                Tone.stone3,
                Tone.stone2,
                Tone.stone1,
                Tone.stone0
              ][band],
            _ => const [
                Tone.plaster3,
                Tone.plaster2,
                Tone.plaster1,
                Tone.plaster0
              ][band],
          });
    }
  }
  if (lv == 1) {
    // Tahta derzleri, gövdeyle birlikte daralır; yamalar.
    for (final k in const [-.55, -.1, .35, .72]) {
      for (var y = top + 1; y < _h; y++) {
        final x = _cx + (_half(lv, y) * k).round();
        a.dot(x, y, a.at(x, y).darker());
      }
    }
    a
      ..rect(_cx - 7, 46, 6, 4, Tone.wood4)
      ..rect(_cx - 7, 49, 6, 1, Tone.wood1)
      ..rect(_cx + 3, 36, 4, 5, Tone.wood3)
      ..rect(_cx + 3, 40, 4, 1, Tone.wood1);
    return;
  }
  if (lv == 5) {
    // Taş kat: derz sıraları; üstünde taş kuşak.
    for (var y = 45; y < _h - 1; y += 4) {
      final half = _half(lv, y);
      for (var dx = -half + 1; dx < half; dx++) {
        a.dot(_cx + dx, y, a.at(_cx + dx, y).darker());
      }
      for (var dx = -half + 3 + (y % 8 == 1 ? 3 : 0); dx < half - 1; dx += 7) {
        for (var j = 1; j < 4; j++) {
          a.dot(_cx + dx, y + j, a.at(_cx + dx, y + j).darker());
        }
      }
    }
    final half = _half(lv, 40);
    a.rect(_cx - half - 1, 40, half * 2 + 3, 1, Tone.stone4);
    a.rect(_cx - half - 1, 41, half * 2 + 3, 1, Tone.stone2);
    return;
  }
  // Sıvalı gövdenin taş eteği.
  final y = _h - (lv == 2 ? 8 : 10);
  foundation(a, _cx - base, _cx + base + 1, y, _h - y, seed: lv);
  if (lv == 2) {
    // Dökülen sıva.
    a.sprite(_cx - 7, 34, const [
      '.mmm.',
      'mSSmSm',
      'msmsmm',
      '.mmm.',
    ], const {
      'm': Tone.plaster0,
      'S': Tone.stone3,
      's': Tone.stone2,
    });
  }
}

/// Külah: tepeden saçağa genişleyen koni; 1 saman, 2 padavra, sonrası kiremit.
void _cap(Art a, int lv, GardenSeason s) {
  final (top, tHalf, _, peak) = _tower[lv - 1];
  final eave = tHalf + 3;
  final (hi, mid, low, deep) = switch (lv) {
    1 => (Tone.gold1, Tone.gold0, Tone.wood3, Tone.wood2),
    2 => (Tone.wood3, Tone.wood2, Tone.wood1, Tone.wood0),
    _ => (Tone.roof3, Tone.roof2, Tone.roof1, Tone.roof0),
  };
  for (var y = peak; y <= top + 1; y++) {
    // Hafif içbükey külah.
    final k = (y - peak) / (top + 1 - peak);
    final half = (1 + (eave - 1) * math.pow(k, 1.15)).round();
    for (var dx = -half; dx <= half; dx++) {
      var t = dx < -half * .35
          ? hi
          : dx > half * .45
              ? low
              : mid;
      if (lv == 1) {
        // Saman demetleri.
        if ((dx + (y ~/ 3) * 2) % 4 == 0 && y % 3 != 0) t = t.darker();
      } else if ((y - peak) % 4 == 3) {
        t = t.darker();
      } else if ((y - peak) % 4 != 0 && (dx + ((y - peak) ~/ 4) * 3) % 6 == 0) {
        t = t.darker();
      }
      a.dot(_cx + dx, y, t);
    }
  }
  // Saçak dudağı ve gövdeye düşen gölgesi.
  a
    ..rect(_cx - eave, top + 1, eave * 2 + 1, 1, mid)
    ..rect(_cx - eave, top + 2, eave * 2 + 1, 1, deep);
  for (var y = top + 3; y < top + 5; y++) {
    final half = _half(lv, y);
    for (var dx = -half; dx <= half; dx++) {
      final t = a.at(_cx + dx, y);
      a.dot(_cx + dx, y, t.darker());
    }
  }
  if (lv == 1) {
    // Saçaktan sarkan saman uçları.
    for (var dx = -eave + 1; dx < eave; dx += 4) {
      a.rect(_cx + dx, top + 3, 2, 1, Tone.gold0);
    }
  }
  if (lv >= 3) {
    // Tepe topuzu; 5'te yelkovan.
    a
      ..rect(_cx - 1, peak - 2, 3, 2, Tone.stone3)
      ..rect(_cx + 1, peak - 2, 1, 2, Tone.stone1);
    if (lv >= 5) {
      a
        ..rect(_cx, peak - 3, 1, 1, Tone.stone1)
        ..rect(_cx + 1, peak - 3, 4, 2, Tone.gold0)
        ..rect(_cx + 1, peak - 3, 3, 1, Tone.gold1);
    }
  }
  if (winterIn(s)) {
    cover(a, _cx - eave, _cx + eave, deep: 3, maxY: top);
    // Saçaktaki kar dudağı.
    a.rect(_cx - eave, top, eave + 2, 1, Tone.cream);
    a.rect(_cx + 2, top, eave - 1, 1, Tone.stone4);
    a.rect(_cx - eave + 1, top + 3, 2, 2, Tone.water3);
  }
}

void _window(Art a, int x, int y, GardenSeason s) {
  a
    ..rect(x, y, 6, 7, Tone.wood3)
    ..rect(x + 5, y, 1, 7, Tone.wood1)
    ..rect(x + 1, y + 1, 4, 5, Tone.water0)
    ..line(x + 1, y + 3, x + 3, y + 1, Tone.water1)
    ..rect(x + 3, y + 1, 1, 5, Tone.wood3)
    ..rect(x - 1, y + 7, 8, 1, Tone.stone3);
  if (winterIn(s)) a.rect(x - 1, y + 6, 8, 1, Tone.cream);
}

/// Dipteki kapı; 3 ve sonrasında kemerli.
void _doorway(Art a, int x, int lv, GardenSeason s) {
  const top = _h - 14;
  final frame = lv >= 3 ? Tone.stone4 : Tone.wood1;
  a
    ..rect(x - 1, top, 11, 14, frame)
    ..rect(x, top + 1, 9, 13, Tone.wood2);
  for (final dx in const [0, 3, 6]) {
    a
      ..rect(x + dx, top + 1, 1, 13, Tone.wood3)
      ..rect(x + dx + 2, top + 1, 1, 13, Tone.wood1);
  }
  if (lv >= 3) {
    a
      ..rect(x, top + 1, 2, 1, frame)
      ..rect(x + 7, top + 1, 2, 1, frame)
      ..rect(x - 1, top, 1, 1, Tone.none);
  }
  a
    ..rect(x + 6, top + 8, 2, 2, lv >= 4 ? Tone.gold1 : Tone.stone1)
    ..rect(x - 1, _h - 1, 11, 1, Tone.stone2);
  if (winterIn(s)) a.rect(x, _h - 1, 4, 1, Tone.cream);
}

void _frontFace(Art a, int lv, GardenSeason s) {
  _doorway(a, _cx - 4, lv, s);
  final (top, _, _, _) = _tower[lv - 1];
  if (lv >= 2) _window(a, _cx - 3, top + 9, s);
  if (lv >= 4) {
    // Pencere kepenkleri.
    for (final x in [_cx - 6, _cx + 3]) {
      a
        ..rect(x, top + 9, 3, 7, Tone.leaf3)
        ..rect(x + 2, top + 9, 1, 7, Tone.leaf2)
        ..rect(x, top + 12, 2, 1, Tone.leaf2);
    }
  }
}

/// Yandan: kapı sağ kenarda dar bir kesit, pencere ortada.
void _sideFace(Art a, int lv, GardenSeason s) {
  final (top, _, base, _) = _tower[lv - 1];
  final x = _cx + base - 4;
  a
    ..rect(x, _h - 14, 5, 14, lv >= 3 ? Tone.stone3 : Tone.wood1)
    ..rect(x + 1, _h - 13, 3, 13, Tone.wood1)
    ..rect(x + 1, _h - 13, 1, 13, Tone.wood3);
  if (lv >= 2) _window(a, _cx - 4, top + 9, s);
  if (lv >= 4) _window(a, _cx - 4, 46, s);
}

/// 4. seviyeden sonra yana yaslanan küçük çuval sundurması; [left] arkadan
/// bakınca soldadır.
void _leanTo(Art a, bool left, GardenSeason s) {
  final shed = Art(_w, _h);
  boards(shed, 33, 50, 11, 12);
  shed.rect(35, 52, 6, 10, Tone.wood0);
  for (var y = 46; y < 52; y++) {
    final x = 34 - (y - 46) ~/ 2;
    shed.rect(x, y, 45 - x, 1, y == 46 ? Tone.roof3 : Tone.roof2);
    if (y.isEven) {
      for (var i = x + 2; i < 43; i += 4) {
        shed.dot(i, y, Tone.roof1);
      }
    }
  }
  shed
    ..rect(31, 52, 14, 1, Tone.roof1)
    ..rect(32, 53, 12, 1, Tone.wood0);
  if (winterIn(s)) {
    shed
      ..rect(31, 45, 14, 1, Tone.cream)
      ..rect(31, 46, 9, 1, Tone.cream)
      ..rect(40, 46, 5, 1, Tone.stone4);
  }
  a.blit(shed, left ? -(_w - 46) : 0, 0, flip: left);
}

/// Gövdeyi saran ahşap balkon.
void _balcony(Art a, int lv, GardenSeason s) {
  const deck = 45;
  final half = _half(lv, deck) + 5;
  final x0 = _cx - half, x1 = _cx + half;
  // Altındaki gölge ve payandalar.
  for (var y = deck + 2; y < deck + 4; y++) {
    final h = _half(lv, y);
    for (var dx = -h; dx <= h; dx++) {
      a.dot(_cx + dx, y, a.at(_cx + dx, y).darker());
    }
  }
  a
    ..line(x0 + 2, deck + 2, _cx - _half(lv, deck + 6), deck + 6, Tone.wood2)
    ..line(x1 - 2, deck + 2, _cx + _half(lv, deck + 6), deck + 6, Tone.wood1);
  // Korkuluk.
  for (var x = x0; x <= x1; x += 5) {
    a
      ..rect(x, deck - 4, 1, 4, Tone.wood3)
      ..rect(x + 1, deck - 4, 1, 4, Tone.wood1);
  }
  if (lv >= 5) a.rect(x0, deck - 2, x1 - x0, 1, Tone.wood2);
  a
    ..rect(x0 - 1, deck - 5, x1 - x0 + 3, 1, Tone.wood4)
    ..rect(x0 - 1, deck - 4, x1 - x0 + 3, 1, Tone.wood2)
    ..rect(x0 - 1, deck, x1 - x0 + 3, 1, Tone.wood3)
    ..rect(x0 - 1, deck + 1, x1 - x0 + 3, 1, Tone.wood1);
  if (winterIn(s)) {
    a
      ..rect(x0 - 1, deck - 6, half + 2, 1, Tone.cream)
      ..rect(_cx + 4, deck - 6, half - 3, 1, Tone.cream)
      ..rect(x0, deck - 1, 5, 1, Tone.cream)
      ..rect(x1 - 6, deck - 1, 6, 1, Tone.cream);
  }
}

void _hubBlock(Art a, int x, int y) {
  a.sprite(x - 2, y - 2, const [
    '.hhm.',
    'hmmmm',
    'hmSsd',
    'mmssd',
    '.ddd.',
  ], const {
    'h': Tone.wood4,
    'm': Tone.wood2,
    'd': Tone.wood1,
    'S': Tone.stone3,
    's': Tone.stone1,
  });
}

/// Kanatların bir karesi: tuval kutunun boyunda, göbek [cx]'te. Çeyrek tur
/// [frames] karedir. [squash] yandan görünüşte kanadı daraltır.
Art sailArt(int level, int frame, int frames,
    {required int cx, double squash = 1}) {
  final lv = level.clamp(1, 5);
  final (_, cy, r) = kMillHub[lv - 1];
  final a = Art(_w, _h);
  final turn = (frame % frames) / frames * math.pi / 2;
  for (var y = 0; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      final dx = (x - cx) / squash, dy = (y - cy).toDouble();
      for (var k = 0; k < 4; k++) {
        final th = turn + .35 + k * math.pi / 2;
        final u = dx * math.cos(th) + dy * math.sin(th);
        final v = -dx * math.sin(th) + dy * math.cos(th);
        if (u < 0 || u > r + .4) continue;
        if (v > -1 && v <= .6) {
          a.dot(x, y, Tone.wood2);
          continue;
        }
        // Kanadın bezi: ağaç çıtalı kafes, kolun bir yanında.
        if (u < r * .26 || v <= .6 || v > 5.2) continue;
        final rung = (u - r * .26) % 4.2 < 1.1 || u > r - .8;
        final torn = lv == 1 && k.isOdd && u > r * .55 && u < r * .75;
        if (torn && v > 1.8) continue;
        a.dot(
            x,
            y,
            v > 4.1 || rung
                ? Tone.wood3
                : lv == 1
                    ? (k.isEven ? Tone.plaster1 : Tone.plaster0)
                    : lv >= 5 && u > r * .72
                        ? Tone.roof3
                        : (k < 2 ? Tone.plaster2 : Tone.cream));
      }
    }
  }
  a.sprite(cx - 2, cy - 2, const [
    '.mm..',
    'hmmmd',
    'hmSdd',
    'mmddd',
    '.dd..',
  ], const {
    'h': Tone.wood4,
    'm': Tone.wood2,
    'd': Tone.wood1,
    'S': Tone.stone3,
  });
  return a;
}
