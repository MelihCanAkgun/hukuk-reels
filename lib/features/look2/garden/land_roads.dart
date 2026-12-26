// Yollar ve meydan. Toprak yolların hepsi tek uzaklık alanında birleşir:
// kesiştikleri yerde ek yeri kalmaz. Taşlar sonradan her yolun kendi
// çizgisine göre dizilir.

import 'dart:math' as math;
import 'dart:typed_data';

import '../../garden/garden_items.dart';
import '../../garden/garden_time.dart';
import '../kit.dart';
import 'land.dart';
import 'land_kit.dart';

/// Yerdeki dikey uzaklık biraz kısalır: yana giden yol ince görünür.
const _flat = .85;

/// Kavşaklarda iki yolun birbirine kaynadığı pah.
const _melt = 7.0;

/// Cetvel gibi düz durmasın diye yer hafifçe büker: yol, taşlar ve otlar
/// birlikte kıvrılır.
double _warpX(double x, double y) => (noise(x / 37, y / 37, 140) - .5) * 6;
double _warpY(double x, double y) => (noise(x / 37, y / 37, 141) - .5) * 5;

/// Çizgi üstündeki bir noktanın bükülmüş yerdeki karşılığı.
(double, double) _bent(double x, double y) =>
    (x - _warpX(x, y), y - _warpY(x, y));

/// Keskin dönüşleri yayla yumuşatır.
List<(double, double)> _rounded(List<(double, double)> pts) {
  if (pts.length < 3) return pts;
  final out = [pts.first];
  for (var i = 1; i + 1 < pts.length; i++) {
    final (ax, ay) = pts[i - 1];
    final (bx, by) = pts[i];
    final (cx, cy) = pts[i + 1];
    final ab = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
    final bc = math.sqrt((cx - bx) * (cx - bx) + (cy - by) * (cy - by));
    final r = math.min(17.0, math.min(ab, bc) / 2);
    if (r < 1) {
      out.add((bx, by));
      continue;
    }
    final (px, py) = (bx - (bx - ax) / ab * r, by - (by - ay) / ab * r);
    final (qx, qy) = (bx + (cx - bx) / bc * r, by + (cy - by) / bc * r);
    for (var k = 0; k <= 5; k++) {
      final t = k / 5, u = 1 - t;
      out.add((
        u * u * px + 2 * u * t * bx + t * t * qx,
        u * u * py + 2 * u * t * by + t * t * qy,
      ));
    }
  }
  return out..add(pts.last);
}

/// Bir yolun resim koordinatındaki çizgisi.
class _Road {
  _Road(this.style, this.pts, this.half, this.loose);
  final GardenPathStyle style;
  final List<(double, double)> pts;
  final double half;

  /// Başı ve sonu hiçbir yere bağlanmıyor mu (incelerek biter).
  final (bool, bool) loose;

  late final double length = [for (var i = 0; i + 1 < pts.length; i++) _len(i)]
      .fold(0.0, (a, b) => a + b);

  double _len(int i) {
    final dx = pts[i + 1].$1 - pts[i].$1, dy = pts[i + 1].$2 - pts[i].$2;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Baştan [s] uzaklıktaki nokta (bükülmüş yerde) ve yön.
  (double, double, double, double) at(double s) {
    final (x, y, tx, ty) = _straight(s);
    final (bx, by) = _bent(x, y);
    return (bx, by, tx, ty);
  }

  (double, double, double, double) _straight(double s) {
    var left = s;
    for (var i = 0; i + 1 < pts.length; i++) {
      final d = _len(i);
      if (left <= d || i == pts.length - 2) {
        final tx = d == 0 ? 0.0 : (pts[i + 1].$1 - pts[i].$1) / d;
        final ty = d == 0 ? 1.0 : (pts[i + 1].$2 - pts[i].$2) / d;
        return (pts[i].$1 + tx * left, pts[i].$2 + ty * left, tx, ty);
      }
      left -= d;
    }
    return (pts.first.$1, pts.first.$2, 0, 1);
  }

  /// Uca yaklaşırken daralan yarı genişlik.
  double halfAt(double s) {
    var k = 1.0;
    if (loose.$1) k = math.min(k, s / 22);
    if (loose.$2) k = math.min(k, (length - s) / 22);
    return half * (.45 + .55 * k.clamp(0.0, 1.0));
  }
}

/// Toprak yolların kapladığı yer.
class RoadMask {
  RoadMask._(this.w, this.h, this._cells, this._roads);
  final int w, h;
  final Uint8List _cells;
  final List<_Road> _roads;

  bool on(int x, int y) =>
      x >= 0 && y >= 0 && x < w && y < h && _cells[y * w + x] == 1;

  /// Yolların iki yanındaki çimen noktaları, yaklaşık [every] pikselde bir.
  Iterable<(int, int)> verge(int every) sync* {
    for (final (n, road) in _roads.indexed) {
      if (road.style == GardenPathStyle.stepping) continue;
      var s = 4.0 + roll(n, 0, 91, 7);
      for (var i = 0; s < road.length; i++) {
        final side = i.isEven ? 1 : -1;
        final edge = _edge(road, s, side);
        if (edge != null) yield edge;
        s += every * .6 + roll(n, i, 92, every);
      }
    }
  }

  /// Çizgiden dışa yürüyüp bulunan ilk çimen noktası; kavşakta yoktur.
  (int, int)? _edge(_Road road, double s, int side) {
    final (px, py, tx, ty) = road.at(s);
    for (var d = 1.0; d < road.half + 5; d += 1) {
      final x = (px - ty * d * side).floor(), y = (py + tx * d * side).floor();
      if (!on(x, y)) return (x, y);
    }
    return null;
  }
}

List<_Road> _layout(LandView v) {
  final paths = v.village.roads;
  bool joined(GardenPath self, double x, double y) {
    for (final z in v.village.zones) {
      if (z.style == GardenZoneStyle.plaza) {
        final r = z.rect;
        if (x >= r.left - 6 &&
            x <= r.right + 6 &&
            y >= r.top - 6 &&
            y <= r.bottom + 6) {
          return true;
        }
      }
    }
    // Evin kapısı.
    if (y <= 4) return true;
    for (final p in paths) {
      if (identical(p, self)) continue;
      for (var i = 0; i + 1 < p.points.length; i++) {
        final a = p.points[i], b = p.points[i + 1];
        final dx = (b.x - a.x).toDouble(), dy = (b.y - a.y).toDouble();
        final len = dx * dx + dy * dy;
        final t = len == 0
            ? 0.0
            : (((x - a.x) * dx + (y - a.y) * dy) / len).clamp(0.0, 1.0);
        final ex = x - a.x - dx * t, ey = y - a.y - dy * t;
        if (ex * ex + ey * ey <= 49) return true;
      }
    }
    return false;
  }

  return [
    for (final p in paths)
      if (p.points.length > 1)
        _Road(
          p.style,
          _rounded([
            for (final q in p.points)
              (v.side + q.x.toDouble(), v.ground + q.y.toDouble())
          ]),
          switch (p.style) {
            GardenPathStyle.cobble => p.width / 2 + 2.6,
            GardenPathStyle.gravel => p.width / 2 + 2.2,
            GardenPathStyle.dirt => p.width / 2 + 2.6,
            GardenPathStyle.stepping => p.width / 2,
          },
          (
            !joined(p, p.points.first.x + .0, p.points.first.y + .0),
            !joined(p, p.points.last.x + .0, p.points.last.y + .0),
          ),
        ),
  ];
}

/// Toprak yollar, taşları, kenar otları ve basamak taşları.
RoadMask paintRoads(Art a, LandView v) {
  final w = a.w, h = a.h;
  final roads = _layout(v);
  // Kenara uzaklık (eksi: yolun içi) ve o noktadaki yarı genişlik.
  final sd = Float32List(w * h)..fillRange(0, w * h, 99);
  final wide = Float32List(w * h);
  final own = Float32List(w * h)..fillRange(0, w * h, 99);
  var bx0 = w, by0 = h, bx1 = 0, by1 = 0;
  final touched = <int>[];
  for (final road in roads) {
    if (road.style == GardenPathStyle.stepping) continue;
    var from = 0.0;
    for (var i = 0; i + 1 < road.pts.length; i++) {
      final (ax, ay) = road.pts[i];
      final (bx, by) = road.pts[i + 1];
      final dx = bx - ax, dy = (by - ay) / _flat;
      final len2 = dx * dx + dy * dy, len = road._len(i);
      final reach = road.half + 9;
      final x0 = math.max(0, (math.min(ax, bx) - reach).floor());
      final x1 = math.min(w - 1, (math.max(ax, bx) + reach).ceil());
      final y0 = math.max(v.ground, (math.min(ay, by) - reach).floor());
      final y1 = math.min(h - 1, (math.max(ay, by) + reach).ceil());
      bx0 = math.min(bx0, x0);
      by0 = math.min(by0, y0);
      bx1 = math.max(bx1, x1);
      by1 = math.max(by1, y1);
      for (var y = y0; y <= y1; y++) {
        for (var x = x0; x <= x1; x++) {
          final qx = x + .5 + _warpX(x + .5, y + .5);
          final qy = y + .5 + _warpY(x + .5, y + .5);
          final px = qx - ax, py = (qy - ay) / _flat;
          final t =
              len2 == 0 ? 0.0 : ((px * dx + py * dy) / len2).clamp(0.0, 1.0);
          final ex = px - dx * t, ey = py - dy * t;
          final half = road.halfAt(from + len * t);
          final d = math.sqrt(ex * ex + ey * ey) - half;
          final at = y * w + x;
          if (d >= own[at]) continue;
          if (own[at] == 99) touched.add(at);
          own[at] = d;
          if (d < sd[at]) wide[at] = half;
        }
      }
      from += len;
    }
    // Yolun kendisi keskin en küçükle, yollar birbiriyle yumuşakça birleşir.
    for (final at in touched) {
      final a0 = sd[at], b = own[at];
      final near = math.max(0.0, _melt - (a0 - b).abs()) / _melt;
      sd[at] = math.min(a0, b) - near * near * _melt / 4;
      own[at] = 99;
    }
    touched.clear();
  }

  final cells = Uint8List(w * h);
  final mask = RoadMask._(w, h, cells, roads);
  if (bx1 < bx0) return mask;
  // Kenar yere bağlı gürültüyle oynar: hiçbir yol cetvel gibi düz değildir.
  for (var y = by0; y <= by1; y++) {
    for (var x = bx0; x <= bx1; x++) {
      final at = y * w + x;
      if (sd[at] > 6) continue;
      final jag = (noise(x / 9, y / 7, 93) - .5) * 3.6 +
          (noise(x / 3, y / 3, 94) - .5) * 1.2;
      sd[at] += jag;
      if (sd[at] <= 0) cells[at] = 1;
    }
  }

  for (var y = by0; y <= by1; y++) {
    for (var x = bx0; x <= bx1; x++) {
      if (!mask.on(x, y)) continue;
      var t = Tone.earth3;
      // Işığa bakan kenarda çimen dudağının gölgesi iki piksel.
      final lip = !mask.on(x - 1, y) ||
          !mask.on(x, y - 1) ||
          !mask.on(x - 1, y - 1) ||
          !mask.on(x, y - 2);
      if (lip) {
        t = Tone.earth2;
      } else if (!mask.on(x + 1, y) || !mask.on(x, y + 1)) {
        t = Tone.earth2;
      } else {
        // Ayağın aşındırdığı orta: kesik kesik, hafif yalpalayan açıklık.
        final at = y * w + x;
        final deep = -sd[at] / math.max(2.0, wide[at]);
        if (deep > .5 + (noise(x / 9, y / 7, 95) - .5) * 1.1) t = Tone.earth4;
      }
      a.dot(x, y, t);
    }
  }

  if (v.winter) _snowRidge(a, v, sd, mask, bx0, by0, bx1, by1);
  for (final (n, road) in roads.indexed) {
    switch (road.style) {
      case GardenPathStyle.cobble:
        _cobbles(a, mask, road, n);
      case GardenPathStyle.gravel:
        _pebbles(a, mask, road, n);
      case GardenPathStyle.dirt:
        _ruts(a, mask, road, n);
      case GardenPathStyle.stepping:
        break;
    }
  }
  // Kenarı ısıran otlar.
  if (!v.winter) {
    for (final (i, (x, y)) in mask.verge(10).indexed) {
      if (y >= v.ground + 3 && isGrass(a.at(x, y - 3))) {
        edgeGrass(a, x, y, flip: i % 3 == 1);
      }
    }
  }
  for (final (n, road) in roads.indexed) {
    if (road.style == GardenPathStyle.stepping) {
      _stepping(a, v, mask, road, n);
    }
  }
  return mask;
}

/// Küreklenmiş yolun iki yanında küçük kar sırtı.
void _snowRidge(Art a, LandView v, Float32List sd, RoadMask mask, int x0,
    int y0, int x1, int y1) {
  for (var y = math.max(v.ground, y0); y <= y1; y++) {
    for (var x = x0; x <= x1; x++) {
      if (mask.on(x, y)) continue;
      final d = sd[y * a.w + x];
      final wide = 1.2 + noise(x / 7, y / 7, 96) * 3.4;
      if (d > wide) continue;
      // Sırtın yola bakan dibi gölgede.
      final foot = mask.on(x, y + 1) || mask.on(x + 1, y);
      a.dot(x, y, foot ? Tone.grass2 : Tone.grass4);
      if (!foot && d > wide - 1 && a.at(x, y + 1) == Tone.grass3) {
        a.dot(x, y + 1, Tone.grass2);
      }
    }
  }
}

const _stoneKey = {'h': Tone.stone4, 's': Tone.stone3, 'e': Tone.earth2};

/// Taşın oturacağı yer bütünüyle yolda mı?
bool _fits(RoadMask mask, int x, int y, int w, int h) =>
    mask.on(x, y + 1) &&
    mask.on(x + w - 1, y + 1) &&
    mask.on(x + w ~/ 2, y) &&
    mask.on(x + w ~/ 2, y + h - 1);

/// Ana cadde: iki sıra şaşırtmalı yassı taş, araları toprak.
void _cobbles(Art a, RoadMask mask, _Road road, int n) {
  for (var lane = 0; lane < 2; lane++) {
    var s = 2.0 + lane * 3;
    for (var i = 0; s < road.length; i++, s += 6 + roll(n, i, 97 + lane, 3)) {
      // Arada bir taş eksik: toprak görünür.
      if (roll(i, lane, 98, 11) == 0) continue;
      final rows = kStones[2 + roll(i, lane, 99, kStones.length - 2)];
      final sw = rows.first.length, sh = rows.length;
      final (px, py, tx, ty) = road.at(s);
      final off = (lane == 0 ? -1 : 1) * (road.halfAt(s) * .46) +
          roll(i, lane, 100, 3) -
          1;
      final x = (px - ty * off - sw / 2).round();
      final y = (py + tx * off - sh / 2).round();
      if (_fits(mask, x, y, sw, sh)) a.sprite(x, y, rows, _stoneKey);
    }
  }
}

/// Çakıl yol: seyrek yassı taş ve kenara itilmiş çakıllar.
void _pebbles(Art a, RoadMask mask, _Road road, int n) {
  var s = 9.0;
  for (var i = 0; s < road.length; i++, s += 8 + roll(n, i, 101, 8)) {
    final (px, py, tx, ty) = road.at(s);
    final side = roll(n, i, 102, 3) - 1;
    final off = side * road.halfAt(s) * .45;
    final x = (px - ty * off).round(), y = (py + tx * off).round();
    if (i % 3 == 0) {
      final rows = kStones[roll(n, i, 103, 2)];
      final sw = rows.first.length, sh = rows.length;
      if (_fits(mask, x - sw ~/ 2, y - 1, sw, sh)) {
        a.sprite(x - sw ~/ 2, y - 1, rows, _stoneKey);
      }
    } else if (_fits(mask, x, y, 2, 2)) {
      a
        ..rect(x, y, 2, 1, i % 3 == 1 ? Tone.stone3 : Tone.earth4)
        ..rect(x, y + 1, 2, 1, Tone.earth2);
    }
  }
}

/// Toprak patika: iki tekerlek izi, ortada yer yer ot.
void _ruts(Art a, RoadMask mask, _Road road, int n) {
  for (var s = 0.0; s < road.length; s += 1) {
    final (px, py, tx, ty) = road.at(s);
    final half = road.halfAt(s);
    for (final side in const [-1, 1]) {
      if (wave(s * .5, n * 3 + side) < -.3) continue;
      final off = side * half * .42 + wave(s * .2, side + 9) * .5;
      final x = (px - ty * off).floor(), y = (py + tx * off).floor();
      if (mask.on(x, y)) a.dot(x, y, Tone.earth2);
      // İzin güneş gören yanı.
      if (mask.on(x, y + 1) && ty.abs() < .5) a.dot(x, y + 1, Tone.earth4);
    }
  }
  var s = 6.0;
  for (var i = 0; s < road.length - 6; i++, s += 11 + roll(n, i, 104, 16)) {
    final (px, py, _, _) = road.at(s);
    final x = px.round(), y = py.round();
    if (!mask.on(x - 2, y) || !mask.on(x + 2, y)) continue;
    a.sprite(x - 2, y - 1, const ['.d.d.', 'dgggd', '.ggg.'],
        const {'d': Tone.grass2, 'g': Tone.grass3},
        flip: i.isOdd);
  }
}

/// Çimene gömülü basamak taşları.
void _stepping(Art a, LandView v, RoadMask mask, _Road road, int n) {
  const rows = [
    ['..hhhh..', '.hsssss.', 'hsssssss', 'hssssssm', '.mmmmmm.', '..dddd..'],
    [
      '..hhhhh..',
      'hhssssss.',
      'hssssssss',
      '.ssssssmm',
      '..mmmmm..',
      '...ddd...'
    ],
    [
      '...hhhh..',
      '.hhsssss.',
      'hsssssssm',
      'sssssssmm',
      '.mmmmmmm.',
      '..ddddd..'
    ],
  ];
  const key = {
    'h': Tone.stone4,
    's': Tone.stone3,
    'm': Tone.stone2,
    'd': Tone.grass1,
  };
  var s = 4.0;
  for (var i = 0; s < road.length; i++, s += 12 + roll(n, i, 105, 2)) {
    final (px, py, tx, ty) = road.at(s);
    final k = roll(n, i, 106, rows.length);
    final sw = rows[k].first.length;
    final off = i.isEven ? 1.0 : -1.0;
    final x = (px - ty * off - sw / 2).round();
    final y = (py + tx * off - 3).round();
    if (!grassBox(a, x, y, sw, 5)) continue;
    a.sprite(x, y, rows[k], key);
    if (v.winter) {
      a
        ..rect(x + 2, y, 3, 1, Tone.cream)
        ..rect(x + 1, y + 1, 2, 1, Tone.cream);
    }
  }
}

/// Meydan: iri, yassı, boyları değişen taşlar; ortada çeşmeyi saran halka,
/// kenarda çimen taşların arasına girer.
void paintPlaza(Art a, LandView v) {
  for (final (n, z) in v.village.zones.indexed) {
    if (z.style != GardenZoneStyle.plaza) continue;
    final left = z.rect.left + v.side, top = z.rect.top + v.ground;
    final w = z.rect.width, h = z.rect.height;
    final cx = left + w / 2, cy = top + h / 2;

    // Köşeleri yuvarlatılmış, kenarı oynayan alan: 1'den küçükse içeride.
    double reach(double x, double y) {
      final dx = (x - cx).abs() / (w / 2), dy = (y - cy).abs() / (h / 2);
      final r = math.pow(dx, 2.5) + math.pow(dy, 2.5);
      return r * .9 + (noise(x / 17, y / 15, 107) - .5) * .8;
    }

    final rim = <(int, int)>[];
    var y = top;
    for (var row = 0; y < top + h; row++) {
      final sh = 7 + roll(n, row, 108, 4);
      var x = left - roll(n, row, 109, 9);
      for (var i = 0; x < left + w; i++) {
        final sw = 9 + roll(row, i, 110, 12);
        final r = reach(x + sw / 2, y + sh / 2);
        // Kenardaki taşların bir kısmı eksik.
        if (r < .8 || r < 1.04 && roll(row, i, 111, 3) > 0) {
          // Kıyı taşları ufak ve oynak: döşemenin kenarı merdiven olmasın.
          final loose = r > .72;
          final cut = loose ? roll(row, i, 124, 4) : 0;
          final low = loose ? roll(row, i, 125, 3) : 0;
          _flag(a, v, x + cut ~/ 2, y + (low + 1) ~/ 2, sw - cut, sh - low,
              row * 31 + i);
          // Kenardaki taşın dışa bakan yanından ot taşar.
          if (r > .5 && roll(row, i, 112, 5) < 3) {
            final dx = (x + sw / 2 - cx) / w, dy = (y + sh / 2 - cy) / h;
            final jog = roll(row, i, 121, 5) - 2;
            rim.add(dy.abs() > dx.abs()
                ? (x + sw ~/ 2 + jog, dy < 0 ? y : y + sh)
                : (dx < 0 ? x + 1 : x + sw - 2, y + sh ~/ 2 + 2 + jog));
          }
        }
        x += sw;
      }
      y += sh;
    }
    _ring(a, v, cx, cy + 3, math.min(w / 2 - 14, 30), math.min(h / 2 - 12, 21));
    // Derzlerden fışkıran ot.
    if (!v.winter) {
      for (final (i, (x, y)) in rim.indexed) {
        edgeGrass(a, x, y, flip: i.isOdd);
      }
    }
    // Döşemeden kopmuş, çimene kaçmış tek tük taş.
    for (var i = 0; i < 26; i++) {
      final t = i / 26 * math.pi * 2;
      final x = (cx + math.cos(t) * (w / 2 + 3 + roll(n, i, 113, 6))).round();
      final sy = (cy + math.sin(t) * (h / 2 + 2 + roll(n, i, 114, 5))).round();
      final rows = kStones[roll(n, i, 115, 2)];
      if (roll(n, i, 116, 2) == 0 &&
          grassBox(a, x - 3, sy - 1, rows.first.length, rows.length)) {
        a.sprite(x - 3, sy - 1, rows, const {
          'h': Tone.stone4,
          's': Tone.stone3,
          'e': Tone.stone2,
        });
      } else if (!v.winter && isGrass(a.at(x, sy))) {
        edgeGrass(a, x, sy + 2, flip: i.isOdd);
      }
    }
    if (!v.winter) continue;
    // Süpürülen kar meydanın kıyısına yığılır.
    for (var i = 0; i < 30; i++) {
      final t = (i + hash2(n, i, 122)) / 30 * math.pi * 2;
      final c = math.cos(t), s = math.sin(t);
      final out = roll(n, i, 123, 7) - 2;
      final x = cx + c.sign * math.pow(c.abs(), .66) * (w / 2 + out);
      final sy = cy + s.sign * math.pow(s.abs(), .66) * (h / 2 + out * .7);
      if (roll(n, i, 117, 2) == 0) continue;
      final rx = 3.0 + roll(n, i, 118, 8);
      a
        ..ellipse(x, sy + 1.2, rx, 2.2, Tone.grass2)
        ..ellipse(x - .5, sy, rx, 2, Tone.grass4);
    }
  }
}

/// Derz tonu: kışın toprak solduğu için taştan ayrılan bir gri.
Tone _joint(LandView v) => v.winter ? Tone.stone2 : Tone.earth2;

/// Çeşmeyi saran, dilim dilim açık taş halkası.
void _ring(Art a, LandView v, double cx, double cy, double rx, double ry) {
  if (rx < 14 || ry < 10) return;
  const slices = 18;
  // -1: halkanın dışı.
  int slice(int x, int y) {
    final dx = x + .5 - cx, dy = y + .5 - cy;
    final out = (dx * dx) / (rx * rx) + (dy * dy) / (ry * ry);
    final ix = rx - 9, iy = ry - 7;
    final inner = (dx * dx) / (ix * ix) + (dy * dy) / (iy * iy);
    if (out > 1 || inner < 1) return -1;
    final turn = math.atan2(dy / ry, dx / rx) / (math.pi * 2) + .5;
    return (turn * slices + .5).floor() % slices;
  }

  for (var y = (cy - ry).floor() - 1; y <= cy + ry + 1; y++) {
    for (var x = (cx - rx).floor() - 1; x <= cx + rx + 1; x++) {
      final k = slice(x, y);
      if (k < 0) {
        // Halkanın iki yanındaki derz.
        if (slice(x + 1, y) >= 0 ||
            slice(x - 1, y) >= 0 ||
            slice(x, y + 1) >= 0 ||
            slice(x, y - 1) >= 0) {
          a.dot(x, y, _joint(v));
        }
        continue;
      }
      if (slice(x + 1, y) != k && slice(x + 1, y) >= 0 ||
          slice(x, y + 1) != k && slice(x, y + 1) >= 0) {
        a.dot(x, y, _joint(v));
      } else if (slice(x, y + 1) < 0) {
        a.dot(x, y, Tone.stone3);
      } else {
        a.dot(x, y, Tone.stone4);
      }
    }
  }
}

/// Tek döşeme taşı ([w] × [h], derziyle birlikte).
void _flag(Art a, LandView v, int x, int y, int w, int h, int seed) {
  final joint = _joint(v);
  a.rect(x - 1, y - 1, w + 1, h + 1, joint);
  final bw = w - 1, bh = h - 1;
  a.rect(x, y, bw, bh, Tone.stone3);
  // Köşeler kırık: her köşeden bir ya da iki piksel eksik.
  for (final (i, (cx, cy, dx, dy)) in [
    (x, y, 1, 1),
    (x + bw - 1, y, -1, 1),
    (x, y + bh - 1, 1, -1),
    (x + bw - 1, y + bh - 1, -1, -1),
  ].indexed) {
    a.dot(cx, cy, joint);
    if (roll(seed, i, 119, 3) == 0) {
      a
        ..dot(cx + dx, cy, joint)
        ..dot(cx, cy + dy, joint);
    }
  }
  // Sol üst ışıkta, alt gölgede.
  a.rect(x + 2, y, bw * 2 ~/ 3, 1, Tone.stone4);
  a.rect(x + 1, y + 1, bw * 2 ~/ 5, 1, Tone.stone4);
  a.rect(x, y + 2, 1, bh ~/ 3, Tone.stone4);
  a.rect(x + 3, y + bh - 1, bw - 5, 1, Tone.stone2);
  switch (roll(seed, 4, 120, 9)) {
    case 0:
      // Çatlak.
      a
        ..rect(x + bw ~/ 2, y + 2, 2, 1, Tone.stone2)
        ..rect(x + bw ~/ 2 + 2, y + 3, 2, 1, Tone.stone2);
    case 1 when !v.winter:
      // Derzde yosun.
      a
        ..rect(x + 1, y + bh, 3, 1, Tone.grass2)
        ..rect(x + 2, y + bh - 1, 2, 1, Tone.grass2);
    case 2 when v.season == GardenSeason.autumn:
      a
        ..rect(x + 3, y + 2, 2, 1, Tone.leaf4)
        ..rect(x + 4, y + 3, 2, 1, Tone.leaf2);
    case 1 || 2 || 3 when v.winter:
      // Taşın üstünde kalan kar.
      a
        ..rect(x + 1, y, bw * 2 ~/ 3, 2, Tone.grass4)
        ..rect(x + 2, y + 2, bw ~/ 3, 1, Tone.grass4);
  }
}
