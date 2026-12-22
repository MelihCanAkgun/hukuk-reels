// Yere sürülmüş toprak: satın alınan tarlalar ve ekim yatakları. Çerçeve ya
// da kutu yoktur; soldaki sürülmüş alanla (garden_terrain.dart _paintField)
// aynı topraktan çizilir, kenarı seyrelerek zemine dağılır. Yan yana konan
// tarlaların arasında kenar çizilmez: tek tarla olurlar.

import 'dart:math';

import 'package:flutter/painting.dart';

import '../../core/utils/pixel_canvas.dart';
import 'garden_items.dart';
import 'garden_time.dart';

/// Komşu tarla olan yönler (o yönde kenar çizilmez).
const int kPlotN = 1, kPlotE = 2, kPlotS = 4, kPlotW = 8;

/// Tarla görünüşü sayısı: 16 komşuluk × 2 doğal kenar biçimi.
const int kPlotLooks = 32;

/// [it] tarlasının görünüş numarası; [items] içinden bitişik tarlalara bakar.
/// [skip]: elde taşınan (yerinde sayılmayan) eşyalar.
int plotLook(GardenItem it, Iterable<GardenItem> items,
    {bool Function(String uid)? skip}) {
  var mask = 0;
  if (skip?.call(it.uid) != true) {
    for (final o in items) {
      if (o.kind != it.kind || o.uid == it.uid) continue;
      final dx = o.x - it.x, dy = o.y - it.y;
      final side = switch ((dx, dy)) {
        (0, -12) => kPlotN,
        (28, 0) => kPlotE,
        (0, 12) => kPlotS,
        (-28, 0) => kPlotW,
        _ => 0,
      };
      if (side != 0 && skip?.call(o.uid) != true) mask |= side;
    }
  }
  return mask | (it.uid.hashCode & 1) << 4;
}

// Toprak (garden_terrain.dart tarla paletiyle birebir), koyudan açığa.
const _loam = [
  Color(0xFF3A2114),
  Color(0xFF4B2B1A),
  Color(0xFF5A3622),
  Color(0xFF6E442B),
  Color(0xFF845538),
  Color(0xFF9A6846),
];
const _crumb = Color(0xFFB98052);
const _snowLip = Color(0xFFC6D5EA), _snow = Color(0xFFDFE9F6);
const _white = Color(0xFFFFFFFF);

void _dot(PixelCanvas c, int x, int y, Color col) =>
    c.fillRect(Rect.fromLTWH(x + .0, y + .0, 1, 1), col);

double _noise(int x, int y, int seed) {
  var h = (x * 73 + 911) ^ (y * 151 + 377) ^ (seed * 89 + 53);
  h = (h * 31 + (h >> 5)) & 0xFFFF;
  h = (h * 73 + (h >> 7)) & 0xFFFF;
  return h / 0xFFFF;
}

/// [x0]..[x1] × [y0]..[y1] (dahil) toprağı; [mask] yönlerinde kenar yoktur,
/// öbür yönlerde toprak 2-3 piksel dışarı seyrelerek biter.
void _till(PixelCanvas c, GardenTime t, int x0, int y0, int x1, int y1,
    {required int mask, required int seed, double rich = 0}) {
  final n = mask & kPlotN != 0, e = mask & kPlotE != 0;
  final s = mask & kPlotS != 0, w = mask & kPlotW != 0;
  const far = 99.0;
  for (var y = max(0, y0 - 3); y <= min(c.height - 1, y1 + 3); y++) {
    for (var x = max(0, x0 - 3); x <= min(c.width - 1, x1 + 3); x++) {
      // Komşu tarafına taşma: orası komşunun toprağı.
      if ((n && y < y0) || (s && y > y1) || (w && x < x0) || (e && x > x1)) {
        continue;
      }
      final dl = w ? far : x - x0 + 0.0, dr = e ? far : x1 - x + 0.0;
      final dt = n ? far : y - y0 + 0.0, db = s ? far : y1 - y + 0.0;
      final h = min(dl, dr), v = min(dt, db);
      var d = min(h, v);
      if (h < 5 && v < 4) d = min(d, (h + v) * .62 - 1.3); // yumuşak köşe
      d += sin(x * .55 + seed * 2.1) * .5 +
          sin(y * .9 + x * .21 + seed) * .45 +
          (_noise(x, y, seed) - .5) * .9;
      if (d < -2.4) continue;

      // Karıklar 4 pikselde bir: ekin sıraları sırtlara basar, alt alta
      // tarlalarda (12) faz bozulmaz.
      final row = switch (y % 4) { 3 => .92, 0 => .40, 1 => -.18, _ => -.86 };
      final g = _noise(x, y, 7);
      final tone = row * .70 +
          sin(x * .65 + y * 1.3) * .16 +
          sin(x * .23 + y * .4 + 1) * .12 +
          (g - .5) * .55 -
          rich * .28;
      var i = tone < -.58
          ? 0
          : tone < -.20
              ? 2
              : tone < .22
                  ? 3
                  : tone < .60
                      ? 4
                      : 5;
      var a = 0xFF;
      if (d < .2) {
        // Dağılan kesekler: dışarı doğru hem seyrelir hem saydamlaşır.
        if (_noise(x, y, seed + 3) > (d + 2.6) / 2.6) continue;
        i = min(i, 3);
        a = d < -1.2 ? 0x78 : 0xC0;
      } else if (d < 1.2) {
        i = max(0, i - 1);
      }
      var col = _loam[i];
      if (d >= 1.2 && _noise(x, y, 31 + mask * 2 + seed) > .988) {
        col = const Color(0xFFB2A896); // minik taş
      }
      if (t.winter && a == 0xFF && y % 4 == 3) {
        final k = sin(x * .31 + y * .7 + (mask * 5 + seed) * 1.3) +
            (_noise(x ~/ 2, y, 5 + mask) - .5) * 1.6;
        if (k > .1) col = k > .8 ? _snow : _snowLip;
      }
      _dot(c, x, y, t.shade(col).withAlpha(a));
    }
  }
}

/// Tarla görünüşü (34×20; ayak izi x=3..30, ekin sıraları y=8, 12, 16).
/// Seviye arttıkça toprak koyulaşır, yalnız açık kenarlara küçük süsler gelir.
PixelCanvas paintPlotSoil(int look, int level, GardenTime t) {
  final c = PixelCanvas(34, 20);
  final mask = look & 15, seed = (look >> 4) & 1;
  const x0 = 3, x1 = 30, y0 = 6, y1 = 17;
  _till(c, t, x0, y0, x1, y1,
      mask: mask, seed: seed, rich: level >= 4 ? 1 : (level - 1) * .3);
  if (level < 2) return c;

  void p(int x, int y, Color col) {
    if (x >= 0 && y >= 0 && x < c.width && y < c.height) {
      _dot(c, x, y, t.soft(col));
    }
  }

  final n = mask & kPlotN == 0, e = mask & kPlotE == 0;
  final s = mask & kPlotS == 0, w = mask & kPlotW == 0;
  const ink = Color(0xFF3B2416);
  final leaf = t.winter ? const Color(0xFF7F9385) : const Color(0xFF5E9A40);

  void stake(int x, int y) {
    p(x, y - 2, const Color(0xFFE2B07E));
    p(x, y - 1, const Color(0xFFB07A4C));
    p(x, y, const Color(0xFF7A4A2E));
    p(x + 1, y - 2, const Color(0xFFB07A4C));
    p(x + 1, y - 1, const Color(0xFF7A4A2E));
    p(x + 1, y, ink);
  }

  void flower(int x, int y, Color petal) {
    p(x, y + 1, leaf);
    p(x + 1, y + 1, leaf);
    p(x, y, petal);
    p(x + 1, y, Color.lerp(petal, _white, .45)!);
  }

  void stone(int x, int y, Color hi, Color md, Color dk) {
    p(x, y, hi);
    p(x + 1, y, md);
    p(x, y + 1, md);
    p(x + 1, y + 1, dk);
    p(x + 2, y + 1, dk);
  }

  void corners(void Function(int x, int y) f) {
    if (n && w) f(3, 6);
    if (n && e) f(29, 6);
    if (s && w) f(3, 18);
    if (s && e) f(29, 18);
  }

  const pink = Color(0xFFFF87B4), gold = Color(0xFFFFCB45);
  switch (level) {
    case 2:
      corners(stake);
    case 3:
      corners(stake);
      for (final (i, x) in const [8, 15, 23].indexed) {
        if (s) flower(x, 17, i.isOdd ? gold : pink);
        if (n) flower(x + 3, 5, i.isOdd ? pink : gold);
      }
    case 4:
      const hi = Color(0xFFDFD8C8), md = Color(0xFFA59C8C);
      const dk = Color(0xFF7D7567);
      for (final x in const [5, 12, 19, 26]) {
        if (s) stone(x + (x & 1), 17, hi, md, dk);
        if (n) stone(x + 2 - (x & 1), 5, hi, md, dk);
      }
      if (s) flower(16, 17, pink);
    default:
      const hi = Color(0xFFFFFFFF), md = Color(0xFFDFDAD2);
      const dk = Color(0xFFB8B2A8);
      for (final x in const [4, 10, 21, 27]) {
        if (s) stone(x, 17, hi, md, dk);
        if (n) stone(x + 1, 5, hi, md, dk);
      }
      if (n) flower(16, 5, gold);
      if (s) {
        flower(7, 17, pink);
        flower(25, 17, pink);
        // Ön kenarda küçük altın kalp.
        for (final (x, y) in const [
          (15, 16), (17, 16), (14, 17), (15, 17), (16, 17), (17, 17), //
          (18, 17), (15, 18), (16, 18), (17, 18), (16, 19),
        ]) {
          p(x, y, gold);
        }
        p(15, 17, const Color(0xFFFFF0B0));
      }
  }
  return c;
}

/// Ekim yatağı (28×12): tahta kasa yok, hafif kabarık bir toprak tümseği.
PixelCanvas paintBedSoil(GardenTime t) {
  final c = PixelCanvas(28, 12);
  _till(c, t, 2, 2, 25, 9, mask: 0, seed: 1, rich: 1.5);
  // Tümsek etkisi: üstte ışık alan kesekler, altta ince gölge.
  for (var x = 3; x < 25; x++) {
    final g = _noise(x, 3, 11);
    final top = 2 + (x < 6 || x > 21 ? 1 : 0) + (g > .8 ? 1 : 0);
    _dot(c, x, top, t.shade(g > .3 ? _crumb : _loam[5]));
    if (g < .6) _dot(c, x, top + 1, t.shade(_loam[4]));
    final low = 9 - (x < 5 || x > 22 ? 1 : 0);
    _dot(c, x, low, t.shade(_loam[g > .5 ? 0 : 1]));
    if (x > 4 && x < 23) _dot(c, x, low + 1, t.shade(_loam[0]).withAlpha(0xB0));
  }
  if (t.winter) {
    for (final (x, y, w) in const [(5, 2, 4), (17, 2, 6), (9, 9, 3)]) {
      for (var i = 0; i < w; i++) {
        _dot(c, x + i, y, t.shade(i == 0 ? _snowLip : _snow));
      }
    }
  }
  return c;
}
