// Yeni görünümün arka planı: gökyüzü, zemin, gölgeler, ev ve orman tek resme
// pişer. Gölgeyi eşyanın kendisi çizmez; hepsi burada aynı hesapla zemine
// düşer, bu yüzden üst üste binen gölge kararmaz ve oyunda ek yük olmaz.

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Color;

import '../../core/utils/pixel_canvas.dart';
import '../garden/garden_frame.dart' show kFrameSide, onTrail;
import '../garden/garden_lands.dart';
import '../garden/garden_world.dart';
import 'garden/homes.dart';
import 'garden/land.dart';
import 'kit.dart';
import 'look.dart';
import 'palette.dart';

/// Gölgesi zemine düşmeyenler: toprağın kendisi olanlar.
const _flat = {'bed', 'cropPlot'};

/// Eşya taşınınca değişmeyen katmanlar: zemin, orman ve gökyüzü. Taşımada
/// yalnız gölgeler yeniden düşer.
class _Still {
  _Still(this.key, this.ground, this.forest, this.sky);
  final Object key;
  final _Sheet ground, forest;
  final Art sky;
}

_Still? _still;

class _Sheet {
  _Sheet(this.w, this.h) : cells = Uint8List(w * h);
  final int w, h;
  final Uint8List cells;

  _Sheet copy() => _Sheet(w, h)..cells.setAll(0, cells);

  void ground(Art a) {
    for (var i = 0; i < cells.length; i++) {
      if (a.cells[i] != 0) cells[i] = a.cells[i] | kWildBit;
    }
  }

  /// [i] hücresini [n] basamak koyultur.
  void dim(int i, [int n = 1]) {
    final c = cells[i];
    if (c == 0) return;
    cells[i] = Tone.values[c & (kWildBit - 1)].darker(n).index | (c & kWildBit);
  }

  /// [far] basamak koyu; ormanın derini için. 3'ten sonrası yalnız iki
  /// tonlu, sakin bir kütledir.
  void put(Piece p, int x, int y, {int far = 0}) {
    final a = p.art, bit = p.wild ? kWildBit : 0;
    for (var sy = 0; sy < a.h; sy++) {
      final gy = y - p.ay + sy;
      if (gy < 0 || gy >= h) continue;
      for (var sx = 0; sx < a.w; sx++) {
        final gx = x - p.ax + sx;
        if (gx < 0 || gx >= w) continue;
        final t = a.at(sx, sy);
        if (t == Tone.none) continue;
        if (far >= 3) {
          final lit = t == Tone.leaf3 || t == Tone.leaf4 || t == Tone.cream;
          cells[gy * w + gx] = (lit ? Tone.leaf1 : Tone.leaf0).index | kWildBit;
          continue;
        }
        cells[gy * w + gx] = (far == 0 ? t : t.darker(far)).index | bit;
      }
    }
  }

  void shadow(Piece p, int x, int y, Uint8List dark, {bool deep = false}) {
    final a = p.art;
    if (p.tall == 0) {
      if (!deep) return;
      // Derinliğe uzanan alçak eşya: sağ kenarı boyunca ince gölge.
      for (var sy = 1; sy < a.h; sy++) {
        var right = a.w - 1;
        while (right >= 0 && a.at(right, sy) == Tone.none) {
          right--;
        }
        final gy = y - p.ay + sy + 1;
        if (right < 0 || gy < 0 || gy >= h) continue;
        var left = 0;
        while (a.at(left, sy) == Tone.none) {
          left++;
        }
        for (var gx = x - p.ax + left; gx <= x - p.ax + right + 2; gx++) {
          if (gx >= 0 && gx < w) dark[gy * w + gx] = 1;
        }
      }
      return;
    }
    for (var sy = 0; sy <= p.ay && sy < a.h; sy++) {
      final up = p.ay - sy;
      final gy = y + (up * .10).round() + 1;
      if (gy < 0 || gy >= h) continue;
      for (var sx = 0; sx < a.w; sx++) {
        if (a.at(sx, sy) == Tone.none) continue;
        final gx = x + sx - p.ax + (up * .42).round();
        if (gx >= 0 && gx < w) dark[gy * w + gx] = 1;
      }
    }
  }
}

/// Bahçenin tamamı; sol üstü dünyada (−[kFrameSide], 0).
PixelCanvas paintBackground2(GardenLayout l, GardenTime t, {int below = 0}) {
  const side = kFrameSide;
  final w = l.w + side * 2, h = l.h + below, s = t.season;
  final key = (l.village, s, t.phase, t.sky, w, h, l.owned.join(','));
  var still = _still;
  if (still == null || still.key != key) {
    final ground = _Sheet(w, h)
      ..ground(paintLand(LandView(l.village,
          w: w,
          h: h,
          side: side,
          horizon: l.horizon,
          ground: l.ground,
          season: s)));
    final forest = _Sheet(w, h);
    _forest(ground, forest, l, s, below);
    still = _still =
        _Still(key, ground, forest, paintSky(w, l.ground, t.phase, t.sky, s));
  }
  final sheet = still.ground.copy();

  final home = homePiece(l.house, s);
  final homeX = l.village.cottageX + 19 + side, homeY = l.ground;
  final dark = Uint8List(w * h);
  sheet.shadow(home, homeX, homeY, dark);
  for (final it in l.items) {
    if (_flat.contains(it.kind) || (it.kind == 'snowman' && !t.winter)) {
      continue;
    }
    final p = look2(it.kind, it.variant, it.dir, 1, s);
    if (p == null) continue;
    sheet.shadow(p, it.x + side, l.ground + it.y, dark, deep: it.dir.isOdd);
  }
  for (var i = 0; i < dark.length; i++) {
    if (dark[i] != 0) sheet.dim(i);
  }
  sheet.put(home, homeX, homeY);

  final out = PixelCanvas(w, h);
  // Gökyüzünün renkleri evreye göre çizilir, ayrıca koyultulmaz.
  final sky = still.sky;
  out.paintCells(sky.cells, sky.w, sky.h,
      toneTable(GardenTime(s, GardenPhase.day, false, 0)));
  final tones = toneTable(t);
  out.paintCells(sheet.cells, w, h, tones);
  out.paintCells(still.forest.cells, w, h, tones);
  if (t.christmas) _garland(out, l, t);
  if (t.dark) _pools(out, l, t);
  return out;
}

double _wave(double v) => .6 * sin(v / 23) + .4 * sin(v / 9.5 + 1.7);

/// Haritanın dışı ve satılmamış araziler: dışa doğru koyulaşan orman.
void _forest(
    _Sheet sheet, _Sheet trees, GardenLayout l, GardenSeason s, int below) {
  const side = kFrameSide;
  final vh = l.village.h;
  final locked = [
    if (l.w == kLandWorldW)
      for (final land in kGardenLands)
        if (!l.owned.contains(land.id)) land.rect(vh)
  ];

  /// Bahçenin sınırından ormana doğru uzaklık; eksi ise bahçedeyiz.
  double depth(int x, int y) {
    var d = max(max(-x, x - l.w), y - vh - 18).toDouble();
    for (final r in locked) {
      final bottom = r.bottom >= vh ? 1 << 20 : r.bottom;
      final inside = min(min(x - r.left, r.right - x), min(y + 40, bottom - y));
      // Yan yana iki kilitli arazinin arası da ormandır.
      final e = inside >= 0 ? max(inside.toDouble(), 12.0) : inside.toDouble();
      d = max(d,
          x >= r.left && x < r.right && y < bottom && y >= r.top ? e : -99.0);
    }
    return d;
  }

  // Orman zemini.
  for (var y = l.ground; y < sheet.h; y++) {
    for (var gx = 0; gx < sheet.w; gx++) {
      final x = gx - side;
      var d = depth(x, y - l.ground) + 4 * _wave(y + x * .7);
      // Patikanın ağzına ışık düşer; içeri girdikçe o da kararır.
      if (d > 4) {
        final open = 1 - l.village.trailDistance(x, y - l.ground) / 26;
        if (open > 0) d -= 9 * min(1.0, open * 1.6);
      }
      if (d > 4) sheet.dim(y * sheet.w + gx, d > 26 ? 3 : (d > 14 ? 2 : 1));
    }
  }
  for (var y = 2, row = 0; y < vh + below + 60; y += 11, row++) {
    for (var i = 0; i * 17 < sheet.w; i++) {
      final x =
          i * 17 - side + (hash2(i, row) * 12).floor() + (row.isEven ? 0 : 8);
      final d = depth(x, y) - 5 - 5 * _wave(y * 1.3);
      if (d < 0) continue;
      if (onTrail(l.village.trailDistance, x, y, y - vh)) continue;
      final r = hash2(i, row, 7), v = (hash2(i, row, 9) * 4).floor();
      final (kind, n) = d < 9 && r < .45
          ? ('bush', 4)
          : r < (s == GardenSeason.winter ? .8 : .62)
              ? ('smallPine', 2)
              : r < (s == GardenSeason.winter ? .92 : .86)
                  ? ('oak', 2)
                  : ('birch', 2);
      final p = look2(kind, v % n, 0, 1, s);
      if (p == null) continue;
      trees.put(p, x + side, l.ground + y,
          far: d < 10
              ? 0
              : d < 24
                  ? 1
                  : (d < 38 ? 2 : 3));
    }
  }
}

/// Noel: çit ve saçaktaki çam dalı; ampuller ekranda yanıp söner.
void _garland(PixelCanvas c, GardenLayout l, GardenTime t) {
  final green = Art(1, 2)
    ..dot(0, 0, Tone.leaf2)
    ..dot(0, 1, Tone.leaf1);
  final px = bakeArt(green, t);
  for (final group in gardenLightGroups(l).take(2)) {
    for (final p in group.wire) {
      c.blit(px, p.x + kFrameSide, p.y - 1);
    }
  }
}

/// Akşam ve gece: lambaların ve pencerelerin yere düşen ışığı.
void _pools(PixelCanvas c, GardenLayout l, GardenTime t) {
  const warm = Color(0xFFFFC978), side = kFrameSide + .5;
  final k = t.night ? 1.0 : .6;
  for (final it in l.itemsOfKind('lamp')) {
    final y = l.worldY(it.y).toDouble();
    c.glow(it.x + side, y, 24, 10, warm, .42 * k);
    c.glow(it.x + side, y - 28, 10, 10, warm, .30 * k);
  }
  final look = homeLook(l.house), left = l.cottage.left;
  for (final x in look.windows) {
    c.glow(left + x + side, l.ground + 5, 10, 5, warm, .34 * k);
  }
  c.glow(l.village.cottageX + 19 + side, l.ground + 6, 11, 6, warm, .34 * k);
}
