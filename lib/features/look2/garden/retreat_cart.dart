// Çiçek arabası (önden 36 × 32, yandan 20 × 36): tahta kasa, tekerlek, kol
// ve kasadan taşan çiçek demetleri. Kışın çam dalı, kozalak ve kızıl yemiş.

import 'dart:math';

import '../kit.dart';
import 'retreat_kit.dart';

typedef _Sprite = (List<String>, Map<String, Tone>);

const _Sprite _sunflower = (
  ['.ggg.', 'gywyg', 'gwkwg', 'gywyg', '.ggg.'],
  {'g': Tone.gold1, 'y': Tone.gold2, 'w': Tone.wood2, 'k': Tone.wood1},
);
const _Sprite _roseBloom = (
  ['.hh.', 'hmdm', 'mdmd', '.dd.'],
  {'h': Tone.bloom2, 'm': Tone.bloom1, 'd': Tone.bloom0},
);
const _Sprite _daisy = (
  ['.w.', 'wgw', '.w.'],
  {'w': Tone.cream, 'g': Tone.gold1},
);
const _Sprite _lavender = (
  ['.h', 'hm', 'mh', 'hm', '.s'],
  {'h': Tone.water3, 'm': Tone.water2, 's': Tone.leaf1},
);
const _Sprite _redTulip = (
  ['h.h', 'hmm', 'hmd', '.s.'],
  {'h': Tone.roof3, 'm': Tone.roof2, 'd': Tone.roof1, 's': Tone.leaf2},
);
const _Sprite _gold = (
  ['h.h', 'hmm', 'hmd', '.s.'],
  {'h': Tone.gold2, 'm': Tone.gold1, 'd': Tone.gold0, 's': Tone.leaf2},
);
const _Sprite _pinkTulip = (
  ['h.h', 'hmm', 'hmd', '.s.'],
  {'h': Tone.bloom3, 'm': Tone.bloom2, 'd': Tone.bloom1, 's': Tone.leaf2},
);
const _Sprite _mum = (
  ['.hh.', 'hmhm', 'mdmd', '.dd.'],
  {'h': Tone.gold2, 'm': Tone.gold1, 'd': Tone.gold0},
);
const _Sprite _rust = (
  ['.hh.', 'hmhm', 'mdmd', '.dd.'],
  {'h': Tone.roof4, 'm': Tone.roof3, 'd': Tone.roof2},
);
const _Sprite _plum = (
  ['.hh.', 'hmhm', 'mdmd', '.dd.'],
  {'h': Tone.bloom2, 'm': Tone.bloom1, 'd': Tone.bloom0},
);
const _Sprite _pumpkin = (
  ['...s...', '.hhshm.', 'hmdhdmd', 'hmdhdmd', '.ddmdd.'],
  {'s': Tone.wood1, 'h': Tone.gold1, 'm': Tone.gold0, 'd': Tone.roof2},
);
const _Sprite _holly = (
  ['.r.', 'rhr', '.rr'],
  {'r': Tone.roof2, 'h': Tone.roof4},
);
const _Sprite _cone = (
  ['.hh.', 'hmhm', 'mhmd', '.md.'],
  {'h': Tone.wood4, 'm': Tone.wood2, 'd': Tone.wood1},
);

void _put(Art a, _Sprite k, int x, int y) => a.sprite(x, y, k.$1, k.$2);

/// Yeşillik yığını: [cx] ([cy]) merkezli, sol üstü açık.
void _clump(Art a, int cx, int cy, int rx, int ry, S s) {
  final (hi, lit, mid, dark) = switch (s) {
    S.winter => (Tone.leaf3, Tone.leaf2, Tone.leaf1, Tone.leaf0),
    S.autumn => (Tone.gold1, Tone.leaf3, Tone.leaf2, Tone.leaf1),
    _ => (Tone.leaf4, Tone.leaf3, Tone.leaf2, Tone.leaf1),
  };
  for (var y = cy - ry; y <= cy + ry; y++) {
    for (var x = cx - rx; x <= cx + rx; x++) {
      final u = (x - cx) / (rx + .3), v = (y - cy) / (ry + .3);
      if (u * u + v * v > 1) continue;
      var t = mid;
      if (u + v < -.55) t = lit;
      if (u + v > .6) t = dark;
      if (u + v < -.9 && (x + y).isEven) t = hi;
      a.dot(x, y, t);
    }
  }
}

/// Kışlık çam sürgünü: dal ve iki yana iğneler.
void _sprig(Art a, int x0, int y0, int x1, int y1) {
  final n = max((x1 - x0).abs(), (y1 - y0).abs());
  for (var i = 0; i <= n; i++) {
    final x = (x0 + (x1 - x0) * i / n).round();
    final y = (y0 + (y1 - y0) * i / n).round();
    a.dot(x, y, Tone.wood1);
    if (i.isEven && i < n) {
      a.line(x, y, x - 2, y - 2, Tone.leaf2);
      a.line(x, y, x + 2, y - 1, Tone.leaf1);
    }
  }
  a.dot(x1, y1 - 1, Tone.leaf3);
}

/// Ahşap tekerlek: çember, sekiz parmak, göbek.
void _wheel(Art a, int cx, int cy, int r) {
  for (var y = cy - r; y <= cy + r; y++) {
    for (var x = cx - r; x <= cx + r; x++) {
      final d = sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
      if (d > r + .4 || d < r - 1.6) continue;
      final lit = x + y < cx + cy - 2;
      var t = lit ? Tone.wood2 : Tone.wood1;
      if (d > r - .5) t = lit ? Tone.wood1 : Tone.wood0;
      a.dot(x, y, t);
    }
  }
  final k = r - 2, q = (k * .7).round();
  for (final (dx, dy) in [(k, 0), (0, k), (q, q), (q, -q)]) {
    a.line(cx - dx, cy - dy, cx + dx, cy + dy, Tone.wood4);
  }
  a.rect(cx - 1, cy - 1, 3, 3, Tone.stone2);
  a.dot(cx - 1, cy - 1, Tone.stone4);
  a.dot(cx + 1, cy + 1, Tone.stone1);
}

/// Kasadaki demetler. [swap] arkadan bakınca yerleri değiştirir.
void _flowers(Art a, S s, bool swap) {
  int fx(int x, int w) => swap ? 34 - x - w : x;
  for (final (x, y, rx, ry) in const [
    (4, 13, 3, 2),
    (8, 11, 6, 4),
    (17, 8, 7, 5),
    (25, 11, 6, 3),
    (30, 13, 3, 2),
  ]) {
    _clump(a, swap ? 34 - x : x, y, rx, ry, s);
  }
  void at(_Sprite k, int x, int y) => _put(a, k, fx(x, k.$1.first.length), y);
  switch (s) {
    case S.spring:
      at(_redTulip, 5, 4);
      at(_redTulip, 9, 6);
      at(_gold, 14, 3);
      at(_pinkTulip, 19, 4);
      at(_pinkTulip, 23, 6);
      at(_lavender, 27, 6);
      at(_daisy, 3, 10);
      at(_daisy, 13, 9);
      at(_daisy, 17, 10);
      at(_daisy, 25, 11);
    case S.summer:
      at(_sunflower, 9, 3);
      at(_sunflower, 18, 2);
      at(_lavender, 4, 5);
      at(_lavender, 26, 5);
      at(_roseBloom, 4, 10);
      at(_roseBloom, 14, 7);
      at(_roseBloom, 23, 9);
      at(_daisy, 10, 10);
      at(_daisy, 19, 10);
    case S.autumn:
      at(_mum, 6, 6);
      at(_rust, 12, 3);
      at(_plum, 19, 5);
      at(_rust, 24, 8);
      at(_pumpkin, 3, 9);
      at(_pumpkin, 15, 9);
      at(_mum, 10, 9);
      for (final (x, y) in const [(28, 6), (30, 8)]) {
        a.line(fx(x, 1), y + 5, fx(x + 1, 1), y, Tone.gold0);
        a.rect(fx(x + 1, 1), y - 1, 1, 2, Tone.gold2);
      }
    case S.winter:
      for (final (x0, y0, x1, y1) in const [
        (11, 12, 4, 7),
        (15, 11, 11, 3),
        (18, 11, 23, 3),
        (21, 12, 29, 8),
      ]) {
        _sprig(a, fx(x0, 1), y0, fx(x1, 1), y1);
      }
      at(_cone, 9, 9);
      at(_cone, 22, 9);
      at(_holly, 14, 8);
      at(_holly, 17, 10);
      at(_holly, 6, 10);
      at(_holly, 26, 9);
      snowRun(a, fx(8, 8), 8, fx(8, 8) + 7, 8, seed: 3);
  }
}

/// Kasanın ağzından taşıp ön tahtaya yayılan demetler.
void _spill(Art a, S s, bool swap) {
  int fx(int x, int w) => swap ? 34 - x - w : x;
  _clump(a, swap ? 34 - 23 : 23, 16, 5, 2, s);
  _clump(a, swap ? 34 - 5 : 5, 15, 3, 2, s);
  void at(_Sprite k, int x, int y) => _put(a, k, fx(x, k.$1.first.length), y);
  switch (s) {
    case S.spring:
      at(_daisy, 19, 14);
      at(_pinkTulip, 23, 13);
      at(_daisy, 26, 16);
      at(_gold, 3, 12);
    case S.summer:
      at(_roseBloom, 20, 14);
      at(_daisy, 25, 15);
      at(_sunflower, 2, 11);
      at(_daisy, 17, 16);
    case S.autumn:
      at(_pumpkin, 19, 14);
      at(_rust, 2, 13);
      at(_rust, 26, 15);
    case S.winter:
      _sprig(a, fx(20, 1), 14, fx(27, 1), 19);
      at(_holly, 20, 14);
      at(_holly, 4, 13);
  }
}

/// Kasanın kenarından sarkan sürgünler.
void _trail(Art a, S s, List<(int, int, int)> spots) {
  for (final (i, (x, y, len)) in spots.indexed) {
    final stem = s == S.winter ? Tone.leaf1 : Tone.leaf2;
    for (var k = 0; k < len; k++) {
      a.dot(x + (k ~/ 2).isOdd.toInt(), y + k, stem);
    }
    if (s == S.winter) {
      a.dot(x, y + len, Tone.roof2);
      continue;
    }
    leaves(a, x - 2, y + 1, s, i);
    final tip = switch (s) {
      S.autumn => Tone.roof3,
      _ => i.isEven ? Tone.bloom2 : Tone.cream,
    };
    a.rect(x, y + len - 1, 2, 2, tip);
  }
}

extension on bool {
  int toInt() => this ? 1 : 0;
}

/// Uzun eksen yatay: tekerlek önde, kollar bir yanda.
Art flowerCartFront(int dir, S s) {
  final a = Art(36, 32);
  final back = dir == 2;
  int fx(int x, int w) => back ? 34 - x - w : x;
  // Kollar ve tutamak.
  for (var k = 0; k < 8; k++) {
    final y = 18 - k ~/ 2;
    a.rect(fx(27 + k, 1), y, 1, 1, Tone.wood4);
    a.rect(fx(27 + k, 1), y + 1, 1, 1, Tone.wood2);
  }
  a.rect(fx(33, 2), 13, 2, 3, Tone.wood1);
  // Arka ayak.
  post(a, fx(23, 3), 22, 31, kDark, 3);

  _flowers(a, s, back);

  // Kasa: ağzı geniş, tabanı dar; yatay tahtalar.
  for (var y = 15; y <= 23; y++) {
    final inset = (y - 15) ~/ 3;
    final x0 = 2 + inset, x1 = 31 - inset;
    for (var x = x0; x <= x1; x++) {
      var t = Tone.wood3;
      if (y == 15) t = Tone.wood4;
      if (y == 16) t = Tone.wood2;
      if (y == 19) t = Tone.wood2;
      if (y == 23) t = Tone.wood1;
      if (x == x0 && y > 16) t = Tone.wood4;
      if (x >= x1 - 1 && y > 16) t = Tone.wood2;
      a.dot(fx(x, 1), y, t);
    }
  }
  // Köşe demirleri.
  for (final x in const [5, 27]) {
    a.rect(fx(x, 1), 17, 1, 6, Tone.wood1);
    a.dot(fx(x, 1), 18, Tone.stone3);
    a.dot(fx(x, 1), 21, Tone.stone3);
  }
  if (back) {
    // Arka yüze asılmış küçük levha, üstünde bir çiçek.
    a.line(8, 16, 10, 18, Tone.plaster0);
    a.line(14, 16, 12, 18, Tone.plaster0);
    a.rect(7, 18, 9, 5, Tone.plaster2);
    a.rect(7, 18, 9, 1, Tone.plaster3);
    a.rect(7, 22, 9, 1, Tone.plaster0);
    _put(a, _daisy, 10, 19);
  }
  _spill(a, s, back);
  _trail(
      a,
      s,
      back
          ? const [(7, 17, 4), (27, 15, 6)]
          : const [(21, 17, 4), (29, 15, 4)]);
  _wheel(a, fx(11, 1), 24, 7);
  if (s == S.winter) {
    snowRun(a, fx(2, 9), 14, fx(2, 9) + 8, 14, seed: 1);
    snowRun(a, fx(20, 11), 14, fx(20, 11) + 10, 14, seed: 4);
    a.rect(fx(7, 9), 17, 9, 1, Tone.cream);
    a.rect(fx(9, 5), 16, 5, 1, Tone.cream);
  }
  foot(a, fx(2, 3), 30, s);
  foot(a, fx(28, 3), 31, s, 1);
  return a;
}

/// Uzun eksen derinlikte: yukarıdan kasa, iki yanda tekerlek, önde kollar.
Art flowerCartSide(S s) {
  final a = Art(22, 38);
  final winter = s == S.winter;
  // Tekerlekler: yandan ince ve uzun.
  for (final (x, side) in const [(0, 0), (19, 1)]) {
    a.rect(x + 1, 18, 1, 15, Tone.wood1);
    a.rect(x, 20, 3, 11, side == 0 ? Tone.wood2 : Tone.wood1);
    a.rect(x + side * 2, 21, 1, 9, Tone.wood0);
    a.rect(x + 1 - side, 21, 1, 9, Tone.wood3);
    a.rect(x + 1, 24, 1, 3, Tone.stone3);
  }
  // Kasanın üst ağzı: kenar tahtaları ve toprak.
  a.rect(3, 8, 16, 18, Tone.wood3);
  a.rect(3, 8, 1, 18, Tone.wood4);
  a.rect(18, 8, 1, 18, Tone.wood2);
  a.rect(3, 8, 16, 1, Tone.wood4);
  a.rect(5, 10, 12, 14, Tone.earth0);
  // Yakın uç: tahtalar.
  a.rect(3, 26, 16, 7, Tone.wood3);
  a.rect(3, 26, 16, 1, Tone.wood4);
  a.rect(3, 29, 16, 1, Tone.wood2);
  a.rect(3, 32, 16, 1, Tone.wood1);
  a.rect(3, 27, 1, 5, Tone.wood4);
  a.rect(17, 27, 2, 5, Tone.wood2);
  for (final x in const [6, 15]) {
    a.rect(x, 27, 1, 5, Tone.wood1);
    a.dot(x, 28, Tone.stone3);
    a.dot(x, 31, Tone.stone3);
  }

  // Demetler arkadan öne dizilir.
  for (final (x, y, rx, ry) in const [
    (10, 8, 7, 4),
    (6, 14, 5, 3),
    (16, 12, 4, 3),
    (13, 18, 7, 4),
    (7, 22, 7, 3),
    (3, 19, 3, 2),
    (15, 24, 4, 2),
  ]) {
    _clump(a, x, y, rx, ry, s);
  }
  switch (s) {
    case S.spring:
      _put(a, _daisy, 16, 17);
      _put(a, _gold, 2, 16);
      _put(a, _pinkTulip, 7, 2);
      _put(a, _redTulip, 12, 4);
      _put(a, _lavender, 4, 6);
      _put(a, _gold, 9, 9);
      _put(a, _daisy, 14, 11);
      _put(a, _redTulip, 5, 13);
      _put(a, _pinkTulip, 12, 16);
      _put(a, _daisy, 6, 20);
      _put(a, _daisy, 14, 21);
    case S.summer:
      _put(a, _daisy, 2, 17);
      _put(a, _roseBloom, 15, 15);
      _put(a, _sunflower, 8, 2);
      _put(a, _lavender, 15, 5);
      _put(a, _roseBloom, 4, 8);
      _put(a, _daisy, 13, 9);
      _put(a, _sunflower, 11, 13);
      _put(a, _lavender, 4, 13);
      _put(a, _roseBloom, 7, 18);
      _put(a, _daisy, 14, 20);
    case S.autumn:
      _put(a, _mum, 1, 16);
      _put(a, _rust, 16, 11);
      _put(a, _rust, 8, 3);
      _put(a, _mum, 4, 8);
      _put(a, _plum, 13, 8);
      _put(a, _pumpkin, 8, 12);
      _put(a, _rust, 13, 17);
      _put(a, _pumpkin, 5, 19);
      _put(a, _mum, 13, 22);
    case S.winter:
      _sprig(a, 11, 13, 9, 3);
      _sprig(a, 9, 15, 3, 8);
      _sprig(a, 12, 16, 18, 8);
      _sprig(a, 10, 22, 4, 17);
      _sprig(a, 12, 22, 17, 16);
      _put(a, _cone, 7, 13);
      _put(a, _cone, 12, 19);
      _put(a, _holly, 10, 10);
      _put(a, _holly, 13, 13);
      _put(a, _holly, 7, 19);
      snowRun(a, 7, 6, 13, 6, seed: 2);
  }
  _trail(a, s, const [(5, 24, 5), (15, 24, 4)]);
  // Kollar öne uzanır; tutamak iki kolu bağlar.
  for (final x in const [5, 15]) {
    a.rect(x, 33, 2, 4, Tone.wood3);
    a.rect(x + 1, 33, 1, 4, Tone.wood2);
  }
  a.rect(4, 36, 14, 1, Tone.wood4);
  a.rect(4, 37, 14, 1, Tone.wood1);
  if (winter) {
    snowRun(a, 3, 25, 6, 25, seed: 1);
    snowRun(a, 16, 25, 18, 25, seed: 3);
    snowRun(a, 7, 35, 13, 35, seed: 5);
    a.rect(0, 18, 3, 1, Tone.cream);
    a.rect(19, 18, 3, 1, Tone.cream);
  }
  foot(a, 0, 34, s);
  foot(a, 19, 35, s, 1);
  return a;
}
