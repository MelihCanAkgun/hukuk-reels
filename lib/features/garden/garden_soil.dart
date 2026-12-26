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
/// Yönler ekrana göredir: yan duran tarlada da kuzey yukarı, doğu sağdır.
/// [skip]: elde taşınan (yerinde sayılmayan) eşyalar.
int plotLook(GardenItem it, Iterable<GardenItem> items,
    {bool Function(String uid)? skip}) {
  final fw = it.spec.fw, fh = it.spec.fh; // yanda 12 × 28
  var mask = 0;
  if (skip?.call(it.uid) != true) {
    for (final o in items) {
      if (o.kind != it.kind || o.uid == it.uid) continue;
      // Karıkları başka doğrultuda giden tarlayla birleşmez.
      if (o.dir.isOdd != it.dir.isOdd) continue;
      final dx = o.x - it.x, dy = o.y - it.y;
      final side = dx == 0 && dy == -fh
          ? kPlotN
          : dx == fw && dy == 0
              ? kPlotE
              : dx == 0 && dy == fh
                  ? kPlotS
                  : dx == -fw && dy == 0
                      ? kPlotW
                      : 0;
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
    {required int mask,
    required int seed,
    double rich = 0,
    bool upright = false,
    int grain = 7}) {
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
      // Yanda karıklar dikeydir: sırtlar x = 5-6, 9-10, 13-14.
      final row = upright
          ? switch (x % 4) { 1 => .92, 2 => .50, 3 => -.30, _ => -.86 }
          : switch (y % 4) { 3 => .92, 0 => .40, 1 => -.18, _ => -.86 };
      final g = _noise(x, y, grain);
      final tone = row * .70 +
          sin(upright ? y * .65 + x * 1.3 : x * .65 + y * 1.3) * .16 +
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
      if (t.winter && a == 0xFF && (upright ? x % 4 == 1 : y % 4 == 3)) {
        final k = sin((upright ? y * .31 + x * .7 : x * .31 + y * .7) +
                (mask * 5 + seed) * 1.3) +
            (_noise(upright ? x : x ~/ 2, upright ? y ~/ 2 : y, 5 + mask) -
                    .5) *
                1.6;
        if (k > .1) col = k > .8 ? _snow : _snowLip;
      }
      _dot(c, x, y, t.shade(col).withAlpha(a));
    }
  }
}

/// Tarla kenarındaki küçük süsler: kazık, çiçek, taş.
class _PlotBits {
  _PlotBits(this.c, this.t);
  final PixelCanvas c;
  final GardenTime t;

  late final leaf =
      t.winter ? const Color(0xFF7F9385) : const Color(0xFF5E9A40);

  void stake(int x, int y) {
    p(x, y - 2, const Color(0xFFE2B07E));
    p(x, y - 1, const Color(0xFFB07A4C));
    p(x, y, const Color(0xFF7A4A2E));
    p(x + 1, y - 2, const Color(0xFFB07A4C));
    p(x + 1, y - 1, const Color(0xFF7A4A2E));
    p(x + 1, y, const Color(0xFF3B2416));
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

  void p(int x, int y, Color col) {
    if (x >= 0 && y >= 0 && x < c.width && y < c.height) {
      _dot(c, x, y, t.soft(col));
    }
  }
}

/// Tarla görünüşü (34×20; ayak izi x=3..30, ekin sıraları y=8, 12, 16).
/// Seviye arttıkça toprak koyulaşır, yalnız açık kenarlara küçük süsler gelir.
/// [dir] 1 yan, 2 arka görünümdür ([_paintPlotTurned]).
PixelCanvas paintPlotSoil(int look, int level, GardenTime t, {int dir = 0}) {
  if (dir != 0) return _paintPlotTurned(look, level, dir, t);
  final c = PixelCanvas(34, 20);
  final mask = look & 15, seed = (look >> 4) & 1;
  const x0 = 3, x1 = 30, y0 = 6, y1 = 17;
  _till(c, t, x0, y0, x1, y1,
      mask: mask, seed: seed, rich: level >= 4 ? 1 : (level - 1) * .3);
  if (level < 2) return c;

  final _PlotBits(:p, :stake, :flower, :stone) = _PlotBits(c, t);
  final n = mask & kPlotN == 0, e = mask & kPlotE == 0;
  final s = mask & kPlotS == 0, w = mask & kPlotW == 0;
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
/// [dir] 1 yan (14×28), 2 arka.
PixelCanvas paintBedSoil(GardenTime t, {int dir = 0}) {
  if (dir != 0) return _paintBedTurned(dir, t);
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

// ── Yan ve arka ──

/// Tarla: yanda 20×34 (toprak x=4..15, y=4..31), arkada 34×20 (öndekiyle
/// aynı yer). [look] komşuluğu ekrandaki yönlere göredir (bkz. plotLook);
/// yön 3 yatay aynalandığı için orada doğu ve batı biti yer değiştirir.
PixelCanvas _paintPlotTurned(int look, int level, int dir, GardenTime t) {
  final side = dir == 1;
  final c = side ? PixelCanvas(20, 34) : PixelCanvas(34, 20);
  final mask = look & 15, seed = ((look >> 4) & 1) + dir * 2;
  final rich = level >= 4 ? 1.0 : (level - 1) * .3;
  if (side) {
    _till(c, t, 4, 4, 15, 31,
        mask: mask, seed: seed, rich: rich, upright: true, grain: 9);
  } else {
    _till(c, t, 3, 6, 30, 17, mask: mask, seed: seed, rich: rich, grain: 13);
  }
  if (level < 2) return c;

  final _PlotBits(:p, :stake, :flower, :stone) = _PlotBits(c, t);
  final n = mask & kPlotN == 0, e = mask & kPlotE == 0;
  final s = mask & kPlotS == 0, w = mask & kPlotW == 0;
  if (level <= 3) {
    const x0 = 3;
    final (x1, y0, y1) = side ? (15, 5, 32) : (29, 6, 18);
    if (n && w) stake(x0, y0);
    if (n && e) stake(x1, y0);
    if (s && w) stake(x0, y1);
    if (s && e) stake(x1, y1);
  }

  const pink = Color(0xFFFF87B4), gold = Color(0xFFFFCB45);
  // Öndeki süslü kenar yanda sağa, arkada ufka döner.
  final (front, back) = side ? (e, w) : (n, s);
  void fore(int k, void Function(int x, int y) f) {
    if (front) side ? f(16, k) : f(k, 5);
  }

  void rear(int k, void Function(int x, int y) f) {
    if (back) side ? f(1, k) : f(k, 17);
  }

  switch (level) {
    case 2:
      break;
    case 3:
      for (final (i, k) in const [9, 16, 23].indexed) {
        fore(k, (x, y) => flower(x, y, i.isOdd ? gold : pink));
        rear(k + 2, (x, y) => flower(x, y, i.isOdd ? pink : gold));
      }
    case 4:
      const hi = Color(0xFFDFD8C8), md = Color(0xFFA59C8C);
      const dk = Color(0xFF7D7567);
      for (final k in const [6, 13, 20, 27]) {
        fore(k, (x, y) => stone(x, y, hi, md, dk));
        rear(k + 1, (x, y) => stone(x, y, hi, md, dk));
      }
      fore(17, (x, y) => flower(x, y, pink));
    default:
      const hi = Color(0xFFFFFFFF), md = Color(0xFFDFDAD2);
      const dk = Color(0xFFB8B2A8);
      for (final k in const [5, 11, 22, 28]) {
        fore(k, (x, y) => stone(x, y, hi, md, dk));
        rear(k - 1, (x, y) => stone(x, y, hi, md, dk));
      }
      rear(16, (x, y) => flower(x, y, gold));
      fore(8, (x, y) => flower(x, y, pink));
      fore(25, (x, y) => flower(x, y, pink));
      if (front) {
        // Altın kalbin ucu dışarı bakar: yanda sağa, arkada yukarı.
        for (final (u, v) in const [
          (-1, 0), (1, 0), (-2, 1), (-1, 1), (0, 1), (1, 1), (2, 1), //
          (-1, 2), (0, 2), (1, 2), (0, 3),
        ]) {
          side ? p(15 + v, 17 + u, gold) : p(16 + u, 6 - v, gold);
        }
        side
            ? p(16, 16, const Color(0xFFFFF0B0))
            : p(15, 5, const Color(0xFFFFF0B0));
      }
  }
  return c;
}

/// Ekim yatağı: yanda 14×28 dikey tümsek, arkada 28×12.
PixelCanvas _paintBedTurned(int dir, GardenTime t) {
  final side = dir == 1;
  final c = side ? PixelCanvas(14, 28) : PixelCanvas(28, 12);
  if (side) {
    _till(c, t, 2, 2, 11, 25,
        mask: 0, seed: 1, rich: 1.5, upright: true, grain: 9);
    // Tümseğin sol sırtı ışık alır, sağı gölgede kalır; önü yuvarlanır.
    for (var y = 3; y < 25; y++) {
      final g = _noise(3, y, 11), end = y < 5 || y > 22 ? 1 : 0;
      final l = 2 + end + (g > .8 ? 1 : 0), r = 11 - end;
      _dot(c, l, y, t.shade(g > .3 ? _crumb : _loam[5]));
      if (g < .6) _dot(c, l + 1, y, t.shade(_loam[4]));
      _dot(c, r, y, t.shade(_loam[g > .5 ? 0 : 1]));
    }
    for (var x = 3; x < 11; x++) {
      _dot(c, x, 2, t.shade(x < 8 ? _crumb : _loam[4]));
      _dot(c, x, 25, t.shade(_loam[x.isEven ? 0 : 1]));
      if (x > 3 && x < 10) _dot(c, x, 26, t.shade(_loam[0]).withAlpha(0xB0));
    }
    if (t.winter) {
      for (final (x, y, h) in const [(2, 6, 5), (3, 16, 6), (10, 11, 3)]) {
        for (var i = 0; i < h; i++) {
          _dot(c, x, y + i, t.shade(i == 0 ? _snowLip : _snow));
        }
      }
    }
    return c;
  }
  _till(c, t, 2, 2, 25, 9, mask: 0, seed: 4, rich: 1.5, grain: 13);
  for (var x = 3; x < 25; x++) {
    final g = _noise(x, 8, 17);
    final top = 2 + (x < 5 || x > 22 ? 1 : 0) + (g > .75 ? 1 : 0);
    _dot(c, x, top, t.shade(g > .3 ? _crumb : _loam[5]));
    if (g < .6) _dot(c, x, top + 1, t.shade(_loam[4]));
    final low = 9 - (x < 5 || x > 22 ? 1 : 0);
    _dot(c, x, low, t.shade(_loam[g > .5 ? 0 : 1]));
    if (x > 4 && x < 23) _dot(c, x, low + 1, t.shade(_loam[0]).withAlpha(0xB0));
  }
  if (t.winter) {
    for (final (x, y, w) in const [(8, 2, 6), (20, 2, 3), (15, 9, 4)]) {
      for (var i = 0; i < w; i++) {
        _dot(c, x + i, y, t.shade(i == 0 ? _snowLip : _snow));
      }
    }
  }
  return c;
}
