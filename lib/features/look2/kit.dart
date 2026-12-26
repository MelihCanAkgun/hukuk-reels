// Yeni çizim dilinin ortak kuralı: tek palet, tek ölçek, tek ışık.
//
// Her piksel bir [Tone]'dur, serbest renk yazılamaz. Işık sol üstten gelir;
// yer gölgesini parça çizmez, [Scene] hepsine aynı hesapla düşürür. Gölge ve
// (ileride) gece ile solgunluk, tonun rampada kaydırılmasıdır.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';

/// Rampalar koyudan açığa sıralıdır; koyular soğuğa, açıklar sıcağa kayar.
enum Tone {
  none(0x00000000),
  // Ortak uçlar.
  ink(0xFF241E2B),
  cream(0xFFFBF3DF),
  // Çimen: zeminin sakin rengi.
  grass0(0xFF2F4A3A),
  grass1(0xFF44683F),
  grass2(0xFF5F8745),
  grass3(0xFF7FA350),
  grass4(0xFFA3BE63),
  // Yaprak: ağaç ve çalı.
  leaf0(0xFF1F3436),
  leaf1(0xFF2C5044),
  leaf2(0xFF3F6E48),
  leaf3(0xFF5E8F4C),
  leaf4(0xFF8CB35A),
  // Toprak ve yol.
  earth0(0xFF5B4238),
  earth1(0xFF7E5F4A),
  earth2(0xFFA58461),
  earth3(0xFFC7A97C),
  earth4(0xFFE0CB9F),
  // Ahşap.
  wood0(0xFF3A2A2E),
  wood1(0xFF5A3D38),
  wood2(0xFF7F5644),
  wood3(0xFFA57752),
  wood4(0xFFC99C6B),
  // Taş ve metal.
  stone0(0xFF3F4250),
  stone1(0xFF5E6270),
  stone2(0xFF858790),
  stone3(0xFFADABA6),
  stone4(0xFFD1CBBB),
  // Sıva, kumaş, kâğıt.
  plaster0(0xFF9C8372),
  plaster1(0xFFC8AD8E),
  plaster2(0xFFE5D0AA),
  plaster3(0xFFF5E8C8),
  // Kiremit ve bordo.
  roof0(0xFF4A2433),
  roof1(0xFF733346),
  roof2(0xFF9C4650),
  roof3(0xFFC0645A),
  roof4(0xFFDB8A6C),
  // Çiçek pembesi. Az kullanılır.
  bloom0(0xFF8E4A68),
  bloom1(0xFFBE6C85),
  bloom2(0xFFE29AA3),
  bloom3(0xFFF6CBC4),
  // Su, cam, gök, lacivert kumaş.
  water0(0xFF2B3F5C),
  water1(0xFF436A84),
  water2(0xFF6C9DAA),
  water3(0xFFA8CBC4),
  // Uzaktaki tepelerin pusu; göğe yakın, düşük kontrast.
  mist0(0xFF8BB3B4),
  mist1(0xFF9BBFBC),
  // Sıcak ışık ve buğday. Az kullanılır.
  gold0(0xFFC98A3E),
  gold1(0xFFE8B85A),
  gold2(0xFFF8DE92),
  // Ten.
  skin0(0xFFB97A62),
  skin1(0xFFDFA684),
  skin2(0xFFF3CBA6),
  // Yanan cam ve lamba: gündüz buğday sarısı, gece karanlıktan etkilenmez.
  // Yalnız gerçekten ışık veren yerde kullanılır.
  glow0(0xFFE8B85A),
  glow1(0xFFF8DE92);

  const Tone(this.argb);
  final int argb;
  Color get color => Color(argb);

  /// Rampanın adı (`grass`) ve sırası (0 en koyu).
  String get ramp => name.replaceAll(RegExp(r'\d'), '');
  int get step => int.tryParse(name.substring(ramp.length)) ?? 0;

  /// Rampada [n] basamak koyusu; en koyunun altı kendisidir.
  Tone darker([int n = 1]) => switch (this) {
        none || ink => this,
        cream => plaster3.darker(n - 1),
        _ => values[index - math.min(n, step)],
      };
}

/// Ölçek (piksel). Her parça bu tabloya uyar; insan 24 pikseldir.
abstract final class Size2 {
  static const person = 24, doorW = 13, doorH = 24;
  static const bench = 26, seat = 8, table = 11, fence = 11, lamp = 38;
  static const mailbox = 15, barrel = 13, well = 30;
  static const cat = 9, chicken = 8, butterfly = 3;
  static const flower = 5, bush = 14, smallTree = 38, bigTree = 66;
}

/// Ton ızgarası. (0, 0) sol üst.
class Art {
  Art(this.w, this.h) : _t = Uint8List(w * h);
  final int w, h;
  final Uint8List _t;

  /// Ton numaraları, satır satır (0 saydam).
  Uint8List get cells => _t;

  bool inside(int x, int y) => x >= 0 && y >= 0 && x < w && y < h;
  Tone at(int x, int y) =>
      inside(x, y) ? Tone.values[_t[y * w + x]] : Tone.none;

  void dot(int x, int y, Tone t) {
    if (inside(x, y)) _t[y * w + x] = t.index;
  }

  void rect(int x, int y, int rw, int rh, Tone t) {
    for (var yy = y; yy < y + rh; yy++) {
      for (var xx = x; xx < x + rw; xx++) {
        dot(xx, yy, t);
      }
    }
  }

  void line(int x0, int y0, int x1, int y1, Tone t) {
    final n = math.max((x1 - x0).abs(), (y1 - y0).abs());
    for (var i = 0; i <= n; i++) {
      final k = n == 0 ? 0.0 : i / n;
      dot((x0 + (x1 - x0) * k).round(), (y0 + (y1 - y0) * k).round(), t);
    }
  }

  void ellipse(double cx, double cy, double rx, double ry, Tone t) {
    for (var y = (cy - ry).floor(); y <= (cy + ry).ceil(); y++) {
      for (var x = (cx - rx).floor(); x <= (cx + rx).ceil(); x++) {
        final dx = (x + .5 - cx) / rx, dy = (y + .5 - cy) / ry;
        if (dx * dx + dy * dy <= 1) dot(x, y, t);
      }
    }
  }

  void poly(List<(num, num)> p, Tone t) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var odd = false;
        for (var i = 0, j = p.length - 1; i < p.length; j = i++) {
          final (xi, yi) = p[i];
          final (xj, yj) = p[j];
          if ((yi > y + .5) != (yj > y + .5) &&
              x + .5 < (xj - xi) * (y + .5 - yi) / (yj - yi) + xi) {
            odd = !odd;
          }
        }
        if (odd) dot(x, y, t);
      }
    }
  }

  /// Elle dizilmiş piksel haritası: her harf [key]'deki ton, boşluk ve nokta
  /// saydam. En temiz yol budur; küçük parçaları böyle çiz.
  void sprite(int x, int y, List<String> rows, Map<String, Tone> key,
      {bool flip = false}) {
    for (final (dy, row) in rows.indexed) {
      for (var i = 0; i < row.length; i++) {
        final c = row[i];
        if (c == ' ' || c == '.') continue;
        final t = key[c];
        if (t == null) throw ArgumentError('Haritada olmayan harf: $c');
        dot(x + (flip ? row.length - 1 - i : i), y + dy, t);
      }
    }
  }

  void blit(Art src, int dx, int dy, {bool flip = false}) {
    for (var y = 0; y < src.h; y++) {
      for (var x = 0; x < src.w; x++) {
        final t = src.at(flip ? src.w - 1 - x : x, y);
        if (t != Tone.none) dot(dx + x, dy + y, t);
      }
    }
  }

  /// [test] tutan dolu pikselleri [n] basamak koyultur.
  void shade(bool Function(int x, int y) test, [int n = 1]) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (test(x, y)) dot(x, y, at(x, y).darker(n));
      }
    }
  }

  PixelCanvas bake() {
    final c = PixelCanvas(w, h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final t = at(x, y);
        if (t != Tone.none) {
          c.fillRect(Rect.fromLTWH(x + .0, y + .0, 1, 1), t.color);
        }
      }
    }
    return c;
  }
}

/// Sahneye konan parça. ([ax], [ay]): ayağın bastığı nokta, resmin içinde.
/// [tall]: gölgesini belirleyen boy; 0 ise yere yatık, gölgesiz.
class Piece {
  Piece(this.art, {int? ax, int? ay, int? tall, this.wild = false})
      : ax = ax ?? art.w ~/ 2,
        ay = ay ?? art.h - 1,
        tall = tall ?? art.h;
  final Art art;
  final int ax, ay, tall;

  /// Bitki: çimen, yaprak, toprak ve çiçek tonları mevsimle değişir.
  final bool wild;

  /// Yatay aynası.
  Piece get mirrored => Piece(Art(art.w, art.h)..blit(art, 0, 0, flip: true),
      ax: art.w - 1 - ax, ay: ay, tall: tall, wild: wild);
}

/// Zemini ve parçaları birleştirir: önce bütün gölgeler, sonra arkadan öne.
class Scene {
  Scene(this.ground);
  final Art ground;
  final _items = <(Piece, int, int, bool)>[];

  /// Mevsimle renk değiştiren pikseller (zemin ve bitkiler); [paint] doldurur.
  late final Uint8List wild = Uint8List(ground.w * ground.h);

  /// [plant]: bitki; mevsimle renk değiştirir.
  void put(Piece p, int x, int y, {bool flip = false, bool plant = false}) {
    _items.add((p, x, y, flip));
    if (plant) _plants.add(_items.length - 1);
  }

  final _plants = <int>{};

  Art paint() {
    final out = Art(ground.w, ground.h)..blit(ground, 0, 0);
    final order = [..._items]..sort((a, b) => a.$3 - b.$3);
    // Bir piksel yalnız bir kez gölgelenir; üst üste binen gölge kararmaz.
    final dark = <int>{};
    for (final (p, x, y, flip) in order) {
      if (p.tall == 0) continue;
      final a = p.art;
      for (var sy = 0; sy < a.h; sy++) {
        final up = p.ay - sy;
        if (up < 0) continue;
        for (var sx = 0; sx < a.w; sx++) {
          if (a.at(flip ? a.w - 1 - sx : sx, sy) == Tone.none) continue;
          final foot = flip ? a.w - 1 - p.ax : p.ax;
          final gx = x + sx - foot + (up * .42).round();
          final gy = y + (up * .10).round() + 1;
          if (out.inside(gx, gy)) dark.add(gy * out.w + gx);
        }
      }
    }
    for (final i in dark) {
      final x = i % out.w, y = i ~/ out.w;
      out.dot(x, y, out.at(x, y).darker());
    }
    wild.fillRange(0, wild.length, 1);
    final plants = {for (final i in _plants) _items[i].$1};
    for (final (p, x, y, flip) in order) {
      final foot = flip ? p.art.w - 1 - p.ax : p.ax;
      out.blit(p.art, x - foot, y - p.ay, flip: flip);
      for (var sy = 0; sy < p.art.h; sy++) {
        for (var sx = 0; sx < p.art.w; sx++) {
          final gx = x - foot + sx, gy = y - p.ay + sy;
          if (!out.inside(gx, gy)) continue;
          if (p.art.at(flip ? p.art.w - 1 - sx : sx, sy) == Tone.none) continue;
          wild[gy * out.w + gx] = plants.contains(p) ? 1 : 0;
        }
      }
    }
    return out;
  }
}

/// Aynı girdiye hep aynı sonucu veren 0–1 sayı (dağıtmak için).
double hash2(int x, int y, [int seed = 0]) {
  var n = x * 374761393 + y * 668265263 + seed * 1274126177;
  n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff;
  return ((n ^ (n >> 16)) & 0xffff) / 0xffff;
}
